import CoreLocation
import Foundation

/// Where the user is along a route. Pure geometry, no state, so it can be unit-tested.
struct RouteTracker {
    struct Position {
        /// Distance from the route start, measured along the route (m).
        let along: Double
        /// Distance between the fix and the route line (m).
        let offset: Double
        /// Index of the shape segment the fix was snapped to.
        let segment: Int
    }

    struct Upcoming {
        let step: RouteStep
        let stepIndex: Int
        /// Distance along the route to the maneuver point (m).
        let meters: Double
    }

    let route: Route
    /// cumulative[i] = distance from the start to shape[i] along the route.
    let cumulative: [Double]

    init(route: Route) {
        self.route = route
        var cum = [0.0]
        cum.reserveCapacity(route.shape.count)
        for i in 1..<route.shape.count {
            cum.append(cum[i - 1] + Geo.distance(route.shape[i - 1], route.shape[i]))
        }
        cumulative = cum
    }

    var totalLength: Double { cumulative.last ?? 0 }

    /// Snap a fix onto the route. Searches near `hint` first (cheap), then the whole shape if that fails.
    func locate(_ point: CLLocationCoordinate2D, hint: Int? = nil) -> Position {
        let segments = route.shape.count - 1
        if let hint {
            let lo = max(0, hint - 5)
            let hi = min(segments, hint + 400)
            let near = best(point, in: lo..<hi)
            if near.offset < 60 { return near }
        }
        return best(point, in: 0..<segments)
    }

    private func best(_ p: CLLocationCoordinate2D, in range: Range<Int>) -> Position {
        var result = Position(along: 0, offset: .infinity, segment: 0)
        for i in range {
            let (offset, t) = Geo.project(p, onto: route.shape[i], route.shape[i + 1])
            if offset < result.offset {
                let along = cumulative[i] + t * (cumulative[i + 1] - cumulative[i])
                result = Position(along: along, offset: offset, segment: i)
            }
        }
        return result
    }

    /// The next maneuver worth announcing after `along`.
    func upcoming(after along: Double) -> Upcoming? {
        for (i, step) in route.steps.enumerated() where step.announced {
            let at = cumulative[step.shapeIndex]
            if at > along + 3 {
                return Upcoming(step: step, stepIndex: i, meters: at - along)
            }
        }
        return nil
    }
}

enum Geo {
    static let earthRadius = 6_371_000.0

    static func distance(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let dLat = (b.latitude - a.latitude) * .pi / 180
        let dLon = (b.longitude - a.longitude) * .pi / 180
        let lat1 = a.latitude * .pi / 180
        let lat2 = b.latitude * .pi / 180
        let h = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * earthRadius * asin(min(1, sqrt(h)))
    }

    /// Distance from p to segment a-b, and the position t (0...1) of the closest point on the segment.
    /// Uses a local flat projection around p, which is accurate enough for street-sized segments.
    static func project(_ p: CLLocationCoordinate2D, onto a: CLLocationCoordinate2D,
                        _ b: CLLocationCoordinate2D) -> (Double, Double) {
        let k = .pi / 180 * earthRadius
        let c = cos(p.latitude * .pi / 180)
        let ax = (a.longitude - p.longitude) * k * c, ay = (a.latitude - p.latitude) * k
        let bx = (b.longitude - p.longitude) * k * c, by = (b.latitude - p.latitude) * k
        let dx = bx - ax, dy = by - ay
        let len2 = dx * dx + dy * dy
        var t = len2 > 0 ? -(ax * dx + ay * dy) / len2 : 0
        t = min(1, max(0, t))
        let x = ax + t * dx, y = ay + t * dy
        return ((x * x + y * y).squareRoot(), t)
    }

    /// Point at `meters` along the route (used by the drive simulator).
    static func point(along meters: Double, shape: [CLLocationCoordinate2D],
                      cumulative: [Double]) -> (CLLocationCoordinate2D, Double) {
        guard meters > 0 else { return (shape[0], bearing(shape[0], shape[min(1, shape.count - 1)])) }
        for i in 1..<shape.count where cumulative[i] >= meters {
            let segLen = cumulative[i] - cumulative[i - 1]
            let t = segLen > 0 ? (meters - cumulative[i - 1]) / segLen : 0
            let a = shape[i - 1], b = shape[i]
            let p = CLLocationCoordinate2D(latitude: a.latitude + (b.latitude - a.latitude) * t,
                                           longitude: a.longitude + (b.longitude - a.longitude) * t)
            return (p, bearing(a, b))
        }
        let n = shape.count
        return (shape[n - 1], bearing(shape[max(0, n - 2)], shape[n - 1]))
    }

    static func bearing(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let lat1 = a.latitude * .pi / 180, lat2 = b.latitude * .pi / 180
        let dLon = (b.longitude - a.longitude) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let deg = atan2(y, x) * 180 / .pi
        return deg < 0 ? deg + 360 : deg
    }
}
