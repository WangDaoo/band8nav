import Foundation

/// Decides when to notify the band. Every notification makes the band vibrate, so we only send
/// when a new step starts and when the distance crosses one of the thresholds.
struct AlertPlanner {
    var thresholds: [Int]
    var alertOnNewStep: Bool

    private var stepKey: String?
    private var lastMeters: Int?
    private var fired = Set<Int>()
    private var firedNow = false

    init(thresholds: [Int] = [500, 200, 50], alertOnNewStep: Bool = true) {
        self.thresholds = thresholds
        self.alertOnNewStep = alertOnNewStep
    }

    mutating func reset() {
        stepKey = nil
        lastMeters = nil
        fired.removeAll()
        firedNow = false
    }

    /// Returns true when this update should be sent to the band.
    mutating func onUpdate(key: String, meters: Int?) -> Bool {
        let previous = lastMeters
        var isNewStep = key != stepKey
        if let m = meters, let p = previous, m - p > 300 { isNewStep = true }
        lastMeters = meters

        if isNewStep {
            stepKey = key
            fired.removeAll()
            firedNow = false
            guard let m = meters else {
                firedNow = true
                return true
            }
            let inside = thresholds.filter { m <= $0 }
            fired.formUnion(inside)
            return alertOnNewStep || !inside.isEmpty
        }

        guard let m = meters else {
            if firedNow { return false }
            firedNow = true
            return true
        }
        let crossed = thresholds.filter { m <= $0 && !fired.contains($0) }
        if crossed.isEmpty { return false }
        fired.formUnion(thresholds.filter { m <= $0 })
        return true
    }
}
