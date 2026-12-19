import MapKit
import SwiftUI

/// MKMapView wrapper: user location, route line, destination pin, long-press to pick a destination.
struct MapView: UIViewRepresentable {
    let route: Route?
    let routeVersion: Int
    let destination: CLLocationCoordinate2D?
    @Binding var follow: Bool
    let onLongPress: (CLLocationCoordinate2D) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsUserLocation = true
        map.showsCompass = true
        map.pointOfInterestFilter = .excludingAll
        map.userTrackingMode = .follow
        let press = UILongPressGestureRecognizer(target: context.coordinator,
                                                 action: #selector(Coordinator.longPress(_:)))
        map.addGestureRecognizer(press)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        let c = context.coordinator
        c.parent = self

        if c.routeVersion != routeVersion {
            c.routeVersion = routeVersion
            map.removeOverlays(map.overlays)
            if let route {
                let line = MKPolyline(coordinates: route.shape, count: route.shape.count)
                map.addOverlay(line)
                if !follow {
                    map.setVisibleMapRect(line.boundingMapRect,
                                          edgePadding: UIEdgeInsets(top: 120, left: 40, bottom: 280, right: 40),
                                          animated: true)
                }
            }
        }

        let pins = map.annotations.filter { !($0 is MKUserLocation) }
        if let destination {
            if pins.first.map({ $0.coordinate.latitude != destination.latitude
                || $0.coordinate.longitude != destination.longitude }) ?? true {
                map.removeAnnotations(pins)
                let pin = MKPointAnnotation()
                pin.coordinate = destination
                map.addAnnotation(pin)
            }
        } else if !pins.isEmpty {
            map.removeAnnotations(pins)
        }

        if follow != c.follow {
            c.follow = follow
            map.setUserTrackingMode(follow ? .followWithHeading : .none, animated: true)
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: MapView
        var routeVersion = -1
        var follow = false

        init(_ parent: MapView) { self.parent = parent }

        @objc func longPress(_ g: UILongPressGestureRecognizer) {
            guard g.state == .began, let map = g.view as? MKMapView else { return }
            parent.onLongPress(map.convert(g.location(in: map), toCoordinateFrom: map))
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            let r = MKPolylineRenderer(overlay: overlay)
            r.strokeColor = UIColor(red: 1, green: 0.43, blue: 0, alpha: 0.9)
            r.lineWidth = 6
            r.lineJoin = .round
            r.lineCap = .round
            return r
        }

        func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) {
            // The user panned the map: stop following so the "recenter" button works again.
            if mode == .none && follow {
                follow = false
                DispatchQueue.main.async { self.parent.follow = false }
            }
        }
    }
}
