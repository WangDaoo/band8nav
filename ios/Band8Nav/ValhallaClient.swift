import CoreLocation
import Foundation

enum Vehicle: String, CaseIterable, Identifiable {
    case motorcycle, auto, bicycle, pedestrian
    var id: String { rawValue }
    var label: String { L("vehicle.\(rawValue)") }
    var symbol: String {
        switch self {
        case .motorcycle: return "scooter"
        case .auto: return "car.fill"
        case .bicycle: return "bicycle"
        case .pedestrian: return "figure.walk"
        }
    }
}

struct RouteStep {
    let maneuver: Maneuver
    let type: Int
    let instruction: String
    let street: String
    /// Index into Route.shape where this maneuver happens.
    let shapeIndex: Int
    var announced: Bool { Maneuver.isAnnounced(type) }
}

struct Route {
    let shape: [CLLocationCoordinate2D]
    let steps: [RouteStep]
    /// Total length in meters and duration in seconds, as returned by the server.
    let length: Double
    let duration: Double
}

enum RoutingError: LocalizedError {
    case http(Int, String)
    case noRoute

    var errorDescription: String? {
        switch self {
        case let .http(code, message): return L("error.http", code, message)
        case .noRoute: return L("error.noRoute")
        }
    }
}

/// Routing through the public Valhalla server run by FOSSGIS (OpenStreetMap data).
/// Fair use: one request per route / reroute, no bulk requests.
struct ValhallaClient {
    static let endpoint = URL(string: "https://valhalla1.openstreetmap.de/route")!

    func route(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D,
               vehicle: Vehicle, heading: Double? = nil) async throws -> Route {
        var start: [String: Any] = ["lat": from.latitude, "lon": from.longitude]
        if let heading, heading >= 0 {
            start["heading"] = Int(heading)
            start["heading_tolerance"] = 60
        }
        let language = Locale.preferredLanguages.first?.hasPrefix("vi") == true ? "vi-VN" : "en-US"
        let body: [String: Any] = [
            "locations": [start, ["lat": to.latitude, "lon": to.longitude]],
            "costing": vehicle.rawValue,
            "directions_options": ["units": "kilometers", "language": language],
        ]
        var request = URLRequest(url: Self.endpoint, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Band8Nav-iOS (open source)", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else {
            let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error ?? ""
            throw RoutingError.http(status, message)
        }
        return try Self.parse(data)
    }

    static func parse(_ data: Data) throws -> Route {
        let decoded = try JSONDecoder().decode(Response.self, from: data)
        guard let leg = decoded.trip.legs.first else { throw RoutingError.noRoute }
        let shape = Polyline.decode(leg.shape, precision: 1e6)
        guard shape.count >= 2 else { throw RoutingError.noRoute }
        let steps = leg.maneuvers.map { m in
            RouteStep(
                maneuver: Maneuver.fromValhalla(m.type),
                type: m.type,
                instruction: m.instruction,
                street: m.street_names?.first ?? "",
                shapeIndex: min(max(0, m.begin_shape_index), shape.count - 1)
            )
        }
        return Route(shape: shape, steps: steps,
                     length: decoded.trip.summary.length * 1000,
                     duration: decoded.trip.summary.time)
    }

    private struct ErrorBody: Decodable { let error: String? }

    private struct Response: Decodable {
        let trip: Trip
        struct Trip: Decodable {
            let legs: [Leg]
            let summary: Summary
        }
        struct Summary: Decodable {
            let length: Double
            let time: Double
        }
        struct Leg: Decodable {
            let shape: String
            let maneuvers: [Man]
        }
        struct Man: Decodable {
            let type: Int
            let instruction: String
            let street_names: [String]?
            let begin_shape_index: Int
        }
    }
}

enum Polyline {
    /// Google encoded polyline algorithm; Valhalla uses precision 1e6.
    static func decode(_ encoded: String, precision: Double) -> [CLLocationCoordinate2D] {
        var coords: [CLLocationCoordinate2D] = []
        let bytes = Array(encoded.utf8)
        var index = 0
        var lat = 0
        var lon = 0

        func next() -> Int? {
            var result = 0
            var shift = 0
            while index < bytes.count {
                let b = Int(bytes[index]) - 63
                index += 1
                result |= (b & 0x1F) << shift
                shift += 5
                if b < 0x20 {
                    return (result & 1) != 0 ? ~(result >> 1) : (result >> 1)
                }
            }
            return nil
        }

        while index < bytes.count {
            guard let dLat = next(), let dLon = next() else { break }
            lat += dLat
            lon += dLon
            coords.append(CLLocationCoordinate2D(latitude: Double(lat) / precision,
                                                 longitude: Double(lon) / precision))
        }
        return coords
    }
}
