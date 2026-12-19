import Foundation

enum SettingsKey {
    static let thresholds = "thresholds"
    static let newStep = "alertNewStep"
    static let arrows = "arrows"
    static let eta = "eta"
    static let sound = "sound"
    static let vehicle = "vehicle"
}

enum AppSettings {
    static let thresholdChoices = [1000, 500, 300, 200, 100, 50]
    static let defaultThresholds = "500,200,50"

    static var thresholds: [Int] {
        get {
            (UserDefaults.standard.string(forKey: SettingsKey.thresholds) ?? defaultThresholds)
                .split(separator: ",").compactMap { Int($0) }.sorted(by: >)
        }
        set {
            UserDefaults.standard.set(newValue.sorted(by: >).map(String.init).joined(separator: ","),
                                      forKey: SettingsKey.thresholds)
        }
    }

    static func bool(_ key: String, default value: Bool) -> Bool {
        UserDefaults.standard.object(forKey: key) as? Bool ?? value
    }

    static var alertOnNewStep: Bool { bool(SettingsKey.newStep, default: true) }
    static var showArrows: Bool { bool(SettingsKey.arrows, default: true) }
    static var showEta: Bool { bool(SettingsKey.eta, default: false) }
    static var sound: Bool { bool(SettingsKey.sound, default: false) }
}
