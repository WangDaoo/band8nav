import CoreLocation
import Foundation

/// Runs the navigation: GPS, routing, progress along the route and alerts to the band.
@MainActor
final class NavigationEngine: NSObject, ObservableObject {
    enum Phase { case idle, preview, navigating, arrived }

    @Published private(set) var location: CLLocation?
    @Published private(set) var authorization: CLAuthorizationStatus = .notDetermined
    @Published var destination: CLLocationCoordinate2D?
    @Published var destinationName = ""
    @Published var vehicle: Vehicle {
        didSet { UserDefaults.standard.set(vehicle.rawValue, forKey: SettingsKey.vehicle) }
    }
    @Published private(set) var route: Route?
    @Published private(set) var routeVersion = 0
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var current: NavInfo?
    @Published private(set) var remainingMeters: Double = 0
    @Published private(set) var remainingSeconds: Double = 0
    @Published private(set) var isSimulating = false

    private let manager = CLLocationManager()
    private let client = ValhallaClient()
    let notifier = Notifier()
    private var planner = AlertPlanner()
    private var tracker: RouteTracker?
    private var segmentHint: Int?
    private var offRouteCount = 0
    private var lastReroute = Date.distantPast
    private var simTimer: Timer?
    private var simAlong = 0.0

    override init() {
        vehicle = Vehicle(rawValue: UserDefaults.standard.string(forKey: SettingsKey.vehicle) ?? "") ?? .motorcycle
        super.init()
        authorization = manager.authorizationStatus
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
        manager.pausesLocationUpdatesAutomatically = false
    }

    // MARK: - Location

    func requestLocation() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.startUpdatingLocation()
        }
    }

    private func handle(_ fix: CLLocation, simulated: Bool = false) {
        if isSimulating && !simulated {
            return
        }
        location = fix
        guard phase == .navigating, let tracker else { return }

        let pos = tracker.locate(fix.coordinate, hint: segmentHint)
        let limit = 40 + min(max(fix.horizontalAccuracy, 0), 40)
        if pos.offset > limit {
            offRouteCount += 1
            if offRouteCount >= 3 && Date().timeIntervalSince(lastReroute) > 20 {
                reroute(from: fix)
            }
            return
        }
        offRouteCount = 0
        segmentHint = pos.segment

        let remaining = max(0, tracker.totalLength - pos.along)
        remainingMeters = remaining
        if let route, route.length > 0 {
            remainingSeconds = route.duration * remaining / tracker.totalLength
        }
        let eta = Date().addingTimeInterval(remainingSeconds)

        if remaining < 25 {
            arrive()
            return
        }
        guard let next = tracker.upcoming(after: pos.along) else {
            arrive()
            return
        }

        let useInstruction = next.step.street.isEmpty || next.step.maneuver == .roundabout
        let text = useInstruction ? next.step.instruction : next.step.street
        let info = NavInfo(maneuver: next.step.maneuver, meters: next.meters, text: text,
                           remainingMeters: remaining, eta: eta,
                           stepKey: "\(routeVersion)|\(next.stepIndex)")
        current = info
        if planner.onUpdate(key: info.stepKey, meters: Int(next.meters)) {
            notifier.post(info)
        }
    }

    // MARK: - Routing

    func setDestination(_ coordinate: CLLocationCoordinate2D, name: String) {
        if phase == .navigating { stop() }
        destination = coordinate
        destinationName = name
        Task { await planRoute() }
    }

    func planRoute() async {
        guard let destination else { return }
        guard let from = location else {
            errorMessage = L("error.noLocation")
            requestLocation()
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let r = try await client.route(from: from.coordinate, to: destination, vehicle: vehicle,
                                           heading: from.course >= 0 ? from.course : nil)
            apply(r)
            if phase != .navigating { phase = .preview }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func apply(_ r: Route) {
        route = r
        tracker = RouteTracker(route: r)
        routeVersion += 1
        segmentHint = nil
        offRouteCount = 0
        remainingMeters = r.length
        remainingSeconds = r.duration
    }

    private func reroute(from fix: CLLocation) {
        guard !isLoading, let destination else { return }
        lastReroute = Date()
        isLoading = true
        notifier.post(title: L("notif.reroute"), body: "")
        Task {
            defer { isLoading = false }
            do {
                let r = try await client.route(from: fix.coordinate, to: destination, vehicle: vehicle,
                                               heading: fix.course >= 0 ? fix.course : nil)
                guard phase == .navigating else { return }
                apply(r)
                planner.reset()
                if let last = location { handle(last, simulated: isSimulating) }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Session

    func start() {
        guard route != nil else { return }
        planner = AlertPlanner(thresholds: AppSettings.thresholds, alertOnNewStep: AppSettings.alertOnNewStep)
        phase = .navigating
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.activityType = vehicle == .pedestrian ? .fitness : .otherNavigation
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
        Task { _ = await notifier.requestAuthorization() }
        if let location { handle(location) }
    }

    func stop() {
        stopSimulation()
        phase = route == nil ? .idle : .preview
        current = nil
        planner.reset()
        notifier.clear()
        manager.allowsBackgroundLocationUpdates = false
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func clear() {
        stop()
        route = nil
        tracker = nil
        destination = nil
        destinationName = ""
        phase = .idle
        errorMessage = nil
    }

    private func arrive() {
        guard phase == .navigating else { return }
        stopSimulation()
        phase = .arrived
        current = nil
        notifier.post(title: "\(AppSettings.showArrows ? "● " : "")\(L("m.finish"))", body: destinationName)
        manager.allowsBackgroundLocationUpdates = false
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    // MARK: - Simulator (test the band without driving)

    func toggleSimulation() {
        isSimulating ? stopSimulation() : startSimulation()
    }

    private func startSimulation() {
        guard phase == .navigating, let tracker else { return }
        isSimulating = true
        simAlong = segmentHint.map { tracker.cumulative[$0] } ?? 0
        let speed = vehicle == .pedestrian ? 5.0 : (vehicle == .bicycle ? 8.0 : 14.0) // m/s
        simTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let tracker = self.tracker else { return }
                self.simAlong += speed
                let (p, course) = Geo.point(along: self.simAlong, shape: tracker.route.shape,
                                            cumulative: tracker.cumulative)
                let fix = CLLocation(coordinate: p, altitude: 0, horizontalAccuracy: 5, verticalAccuracy: 5,
                                     course: course, speed: speed, timestamp: Date())
                self.handle(fix, simulated: true)
            }
        }
    }

    private func stopSimulation() {
        simTimer?.invalidate()
        simTimer = nil
        isSimulating = false
    }
}

extension NavigationEngine: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorization = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                self.manager.startUpdatingLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last, last.horizontalAccuracy >= 0 else { return }
        Task { @MainActor in self.handle(last) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
