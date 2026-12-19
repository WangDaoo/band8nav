import Foundation

enum Fmt {
    /// 37 -> "40 m", 236 -> "250 m", 1234 -> "1,2 km" (decimal separator follows the locale).
    static func distance(_ meters: Double) -> String {
        let m = max(0, meters)
        if m < 1000 {
            let step: Double = m < 100 ? 10 : 50
            return "\(Int((m / step).rounded() * step)) m"
        }
        let f = NumberFormatter()
        f.minimumFractionDigits = 1
        f.maximumFractionDigits = 1
        let km = f.string(from: NSNumber(value: m / 1000)) ?? String(format: "%.1f", m / 1000)
        return "\(km) km"
    }

    static func duration(_ seconds: Double) -> String {
        let minutes = max(1, Int((seconds / 60).rounded()))
        if minutes < 60 { return L("fmt.minutes", minutes) }
        return L("fmt.hours", minutes / 60, minutes % 60)
    }

    static func clock(_ date: Date) -> String {
        let f = DateFormatter()
        f.timeStyle = .short
        f.dateStyle = .none
        return f.string(from: date)
    }
}
