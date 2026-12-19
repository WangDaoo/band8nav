import Foundation
import UserNotifications

/// What we send to the band: the next maneuver and the distance to it.
struct NavInfo: Equatable {
    let maneuver: Maneuver
    /// Distance to the maneuver (m); nil when unknown.
    let meters: Double?
    /// Street name, or the full instruction when there is no street name.
    let text: String
    let remainingMeters: Double
    let eta: Date?
    /// Identifies the step, so the alert planner knows when a new step starts.
    let stepKey: String
}

/// Posts short local notifications. Mi Fitness forwards them to the band (ANCS), and every one
/// of them makes the band vibrate, so we replace the previous one instead of stacking them.
final class Notifier {
    private let center = UNUserNotificationCenter.current()
    private var lastId: String?
    private var seq = 0

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func title(_ info: NavInfo) -> String {
        var parts: [String] = []
        let label = info.maneuver.label
        if !label.isEmpty {
            parts.append(AppSettings.showArrows && !info.maneuver.arrow.isEmpty
                         ? "\(info.maneuver.arrow) \(label)" : label)
        }
        if let m = info.meters, info.maneuver != .finish || m > 30 {
            parts.append(Fmt.distance(m))
        }
        return parts.isEmpty ? info.text : parts.joined(separator: " · ")
    }

    static func body(_ info: NavInfo) -> String {
        var lines = [info.text]
        if AppSettings.showEta, let eta = info.eta {
            lines.append(L("notif.eta", Fmt.distance(info.remainingMeters), Fmt.clock(eta)))
        }
        return lines.filter { !$0.isEmpty }.joined(separator: "\n")
    }

    func post(_ info: NavInfo) {
        post(title: Self.title(info), body: Self.body(info))
    }

    func post(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.threadIdentifier = "band8nav"
        if AppSettings.sound { content.sound = .default }

        seq += 1
        let id = "nav-\(seq)"
        if let lastId {
            center.removeDeliveredNotifications(withIdentifiers: [lastId])
        }
        lastId = id
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil))
    }

    func clear() {
        if let lastId {
            center.removeDeliveredNotifications(withIdentifiers: [lastId])
        }
        lastId = nil
    }
}
