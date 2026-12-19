import Foundation

/// Next maneuver. Arrows use only basic symbols (U+2190..U+2199) that the Smart Band 8 font can show.
enum Maneuver: String {
    case unknown, straight, left, right, slightLeft, slightRight, sharpLeft, sharpRight
    case uturn, keepLeft, keepRight, merge, roundabout, finish

    var arrow: String {
        switch self {
        case .unknown: return ""
        case .straight, .merge: return "↑"
        case .left: return "←"
        case .right: return "→"
        case .slightLeft, .keepLeft: return "↖"
        case .slightRight, .keepRight: return "↗"
        case .sharpLeft: return "↙"
        case .sharpRight: return "↘"
        case .uturn: return "↓"
        case .roundabout: return "○"
        case .finish: return "●"
        }
    }

    var label: String {
        self == .unknown ? "" : L("m.\(rawValue)")
    }

    /// Valhalla maneuver type -> Maneuver. See https://valhalla.github.io/valhalla/api/turn-by-turn/api-reference/
    static func fromValhalla(_ type: Int) -> Maneuver {
        switch type {
        case 1, 2, 3, 7, 8, 17, 22, 27, 28, 29: return .straight
        case 4, 5, 6: return .finish
        case 9: return .slightRight
        case 10: return .right
        case 11: return .sharpRight
        case 12, 13: return .uturn
        case 14: return .sharpLeft
        case 15: return .left
        case 16: return .slightLeft
        case 18, 20, 23: return .keepRight
        case 19, 21, 24: return .keepLeft
        case 25, 37, 38: return .merge
        case 26: return .roundabout
        default: return .unknown
        }
    }

    /// Steps worth a vibration. Start, "continue / road name changes" and roundabout exits are skipped.
    static func isAnnounced(_ type: Int) -> Bool {
        ![0, 1, 2, 3, 7, 8, 27].contains(type)
    }
}
