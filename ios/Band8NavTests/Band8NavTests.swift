import CoreLocation
import XCTest
@testable import Band8Nav

final class ProbeTests: XCTestCase {
    func testEverySampleHasAName() {
        XCTAssertEqual(ProbeSample.all.count, 8)
        for sample in ProbeSample.all {
            XCTAssertNotEqual(L("probe.\(sample.id)"), "probe.\(sample.id)")
            XCTAssertFalse(sample.body.isEmpty)
        }
    }
}

final class RoutingTests: XCTestCase {
    private func fixture() throws -> Route {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "valhalla_hanoi", withExtension: "json"))
        return try ValhallaClient.parse(Data(contentsOf: url))
    }

    func testPolylineDecode() {
        // Example from the Google polyline docs, precision 1e5.
        let pts = Polyline.decode("_p~iF~ps|U_ulLnnqC_mqNvxq`@", precision: 1e5)
        XCTAssertEqual(pts.count, 3)
        XCTAssertEqual(pts[0].latitude, 38.5, accuracy: 1e-6)
        XCTAssertEqual(pts[0].longitude, -120.2, accuracy: 1e-6)
        XCTAssertEqual(pts[2].latitude, 43.252, accuracy: 1e-6)
        XCTAssertEqual(pts[2].longitude, -126.453, accuracy: 1e-6)
    }

    func testParseValhallaResponse() throws {
        let route = try fixture()
        XCTAssertEqual(route.shape.count, 201)
        XCTAssertEqual(route.shape[0].latitude, 21.028504, accuracy: 1e-7)
        XCTAssertEqual(route.steps.count, 16)
        XCTAssertEqual(route.length, 3563, accuracy: 1)
        XCTAssertEqual(route.duration, 779.662, accuracy: 0.01)

        XCTAssertFalse(route.steps[0].announced) // "Head west"
        XCTAssertEqual(route.steps[1].maneuver, .right)
        XCTAssertEqual(route.steps[1].street, "Phố Đinh Tiên Hoàng")
        XCTAssertEqual(route.steps[1].shapeIndex, 2)
        XCTAssertEqual(route.steps[4].maneuver, .left)
        XCTAssertEqual(route.steps.last?.maneuver, .finish)
    }

    func testTrackerUpcomingStep() throws {
        let tracker = RouteTracker(route: try fixture())
        XCTAssertEqual(tracker.totalLength, 3559, accuracy: 5)

        let first = try XCTUnwrap(tracker.upcoming(after: 0))
        XCTAssertEqual(first.stepIndex, 1)
        XCTAssertEqual(first.meters, 10, accuracy: 2)

        let later = try XCTUnwrap(tracker.upcoming(after: 300))
        XCTAssertEqual(later.stepIndex, 3) // right onto Phố Lê Thái Tổ at ~570 m
        XCTAssertEqual(later.meters, 270, accuracy: 3)

        let last = try XCTUnwrap(tracker.upcoming(after: 3540))
        XCTAssertEqual(last.step.maneuver, .finish)
        XCTAssertNil(tracker.upcoming(after: 3600))
    }

    func testTrackerLocate() throws {
        let route = try fixture()
        let tracker = RouteTracker(route: route)

        let on = tracker.locate(route.shape[46])
        XCTAssertLessThan(on.offset, 1)
        XCTAssertEqual(on.along, tracker.cumulative[46], accuracy: 1)

        // Same point with the hint of a nearby segment gives the same answer.
        let hinted = tracker.locate(route.shape[46], hint: 40)
        XCTAssertEqual(hinted.along, on.along, accuracy: 1)

        // ~110 m north of the route.
        let p = route.shape[60]
        let off = tracker.locate(CLLocationCoordinate2D(latitude: p.latitude + 0.001, longitude: p.longitude))
        XCTAssertGreaterThan(off.offset, 50)
    }

    func testSimulatorPointAlongRoute() throws {
        let tracker = RouteTracker(route: try fixture())
        let (p, _) = Geo.point(along: tracker.cumulative[88], shape: tracker.route.shape,
                               cumulative: tracker.cumulative)
        XCTAssertLessThan(Geo.distance(p, tracker.route.shape[88]), 1)
    }

    func testValhallaManeuverMapping() {
        XCTAssertEqual(Maneuver.fromValhalla(10), .right)
        XCTAssertEqual(Maneuver.fromValhalla(15), .left)
        XCTAssertEqual(Maneuver.fromValhalla(9), .slightRight)
        XCTAssertEqual(Maneuver.fromValhalla(13), .uturn)
        XCTAssertEqual(Maneuver.fromValhalla(26), .roundabout)
        XCTAssertEqual(Maneuver.fromValhalla(5), .finish)
        XCTAssertFalse(Maneuver.isAnnounced(1))
        XCTAssertFalse(Maneuver.isAnnounced(8))
        XCTAssertTrue(Maneuver.isAnnounced(10))
    }

    func testDistanceFormatting() {
        XCTAssertEqual(Fmt.distance(37), "40 m")
        XCTAssertEqual(Fmt.distance(236), "250 m")
        XCTAssertEqual(Fmt.distance(-5), "0 m")
    }
}

final class AlertPlannerTests: XCTestCase {
    func testNewStepAlertsOnce() {
        var p = AlertPlanner()
        XCTAssertTrue(p.onUpdate(key: "a", meters: 800))
        XCTAssertFalse(p.onUpdate(key: "a", meters: 700))
        XCTAssertFalse(p.onUpdate(key: "a", meters: 600))
    }

    func testThresholdsFireOnceEach() {
        var p = AlertPlanner()
        _ = p.onUpdate(key: "a", meters: 800)
        XCTAssertTrue(p.onUpdate(key: "a", meters: 480))
        XCTAssertFalse(p.onUpdate(key: "a", meters: 450))
        XCTAssertTrue(p.onUpdate(key: "a", meters: 190))
        XCTAssertTrue(p.onUpdate(key: "a", meters: 40))
        XCTAssertFalse(p.onUpdate(key: "a", meters: 10))
    }

    func testSkippedThresholdsDoNotFireLater() {
        var p = AlertPlanner()
        _ = p.onUpdate(key: "a", meters: 800)
        XCTAssertTrue(p.onUpdate(key: "a", meters: 150)) // jumped past 500 and 200
        XCTAssertFalse(p.onUpdate(key: "a", meters: 120))
        XCTAssertTrue(p.onUpdate(key: "a", meters: 45))
    }

    func testNewStepInsideThresholdWithoutNewStepAlert() {
        var p = AlertPlanner(thresholds: [500, 200, 50], alertOnNewStep: false)
        XCTAssertFalse(p.onUpdate(key: "a", meters: 900))
        XCTAssertTrue(p.onUpdate(key: "b", meters: 150))
        XCTAssertFalse(p.onUpdate(key: "b", meters: 140))
    }

    func testDistanceJumpCountsAsNewStep() {
        var p = AlertPlanner()
        _ = p.onUpdate(key: "a", meters: 100)
        XCTAssertTrue(p.onUpdate(key: "a", meters: 900))
    }
}
