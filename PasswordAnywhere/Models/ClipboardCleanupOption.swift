import Foundation

enum ClipboardCleanupOption: Int, CaseIterable, Identifiable, Codable {
    case never = 0
    case thirtySeconds = 30
    case oneMinute = 60
    case twoMinutes = 120
    case fiveMinutes = 300

    var id: Int { rawValue }

    var delay: TimeInterval? {
        self == .never ? nil : TimeInterval(rawValue)
    }

    var title: String {
        switch self {
        case .never: return "Never"
        case .thirtySeconds: return "30 seconds"
        case .oneMinute: return "60 seconds"
        case .twoMinutes: return "2 minutes"
        case .fiveMinutes: return "5 minutes"
        }
    }
}
