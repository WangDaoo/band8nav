import CoreLocation
import Foundation
import MapKit

struct Place: Identifiable {
    let id = UUID()
    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
}

/// Place search: Apple Maps first, Photon (OpenStreetMap, komoot) as a fallback.
@MainActor
final class SearchModel: ObservableObject {
    @Published var query = ""
    @Published private(set) var results: [Place] = []
    @Published private(set) var isSearching = false

    func search(near location: CLLocation?) async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { results = []; return }
        isSearching = true
        defer { isSearching = false }

        var found = (try? await apple(q, near: location)) ?? []
        if found.isEmpty {
            found = (try? await photon(q, near: location)) ?? []
        }
        results = found
    }

    func clear() {
        query = ""
        results = []
    }

    private func apple(_ q: String, near location: CLLocation?) async throws -> [Place] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = q
        if let location {
            request.region = MKCoordinateRegion(center: location.coordinate,
                                                latitudinalMeters: 50_000, longitudinalMeters: 50_000)
        }
        let response = try await MKLocalSearch(request: request).start()
        return response.mapItems.prefix(15).map { item in
            Place(name: item.name ?? q,
                  address: item.placemark.title ?? "",
                  coordinate: item.placemark.coordinate)
        }
    }

    private func photon(_ q: String, near location: CLLocation?) async throws -> [Place] {
        var c = URLComponents(string: "https://photon.komoot.io/api/")!
        var items = [URLQueryItem(name: "q", value: q), URLQueryItem(name: "limit", value: "15")]
        if let location {
            items.append(URLQueryItem(name: "lat", value: String(location.coordinate.latitude)))
            items.append(URLQueryItem(name: "lon", value: String(location.coordinate.longitude)))
        }
        c.queryItems = items
        var request = URLRequest(url: c.url!, timeoutInterval: 15)
        request.setValue("Band8Nav-iOS (open source)", forHTTPHeaderField: "User-Agent")
        let (data, _) = try await URLSession.shared.data(for: request)
        let decoded = try JSONDecoder().decode(PhotonResponse.self, from: data)
        return decoded.features.compactMap { f in
            guard f.geometry.coordinates.count == 2 else { return nil }
            let p = f.properties
            let address = [p.street, p.district, p.city, p.state, p.country]
                .compactMap { $0 }.joined(separator: ", ")
            return Place(name: p.name ?? p.street ?? q, address: address,
                         coordinate: CLLocationCoordinate2D(latitude: f.geometry.coordinates[1],
                                                            longitude: f.geometry.coordinates[0]))
        }
    }

    private struct PhotonResponse: Decodable {
        let features: [Feature]
        struct Feature: Decodable {
            let geometry: Geometry
            let properties: Props
        }
        struct Geometry: Decodable { let coordinates: [Double] }
        struct Props: Decodable {
            let name: String?
            let street: String?
            let district: String?
            let city: String?
            let state: String?
            let country: String?
        }
    }
}
