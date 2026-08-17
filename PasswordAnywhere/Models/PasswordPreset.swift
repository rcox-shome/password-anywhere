import Foundation

enum PasswordPreset: String, CaseIterable, Identifiable {
    case maximumSecurity
    case websiteFriendly
    case alphanumeric
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .maximumSecurity: return "Maximum Security"
        case .websiteFriendly: return "Website Friendly"
        case .alphanumeric: return "Alphanumeric"
        case .custom: return "Custom"
        }
    }
}
