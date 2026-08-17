import Foundation

struct ShortcutModifiers: OptionSet, Codable, Equatable, Sendable {
    let rawValue: UInt32

    static let control = Self(rawValue: 1 << 0)
    static let option = Self(rawValue: 1 << 1)
    static let shift = Self(rawValue: 1 << 2)
    static let command = Self(rawValue: 1 << 3)
}

enum ShortcutKey: String, CaseIterable, Identifiable, Codable, Sendable {
    case a = "A", b = "B", c = "C", d = "D", e = "E", f = "F"
    case g = "G", h = "H", i = "I", j = "J", k = "K", l = "L"
    case m = "M", n = "N", o = "O", p = "P", q = "Q", r = "R"
    case s = "S", t = "T", u = "U", v = "V", w = "W", x = "X"
    case y = "Y", z = "Z"

    var id: String { rawValue }

    /// Hardware-independent virtual key codes used by RegisterEventHotKey.
    var keyCode: UInt32 {
        switch self {
        case .a: return 0
        case .b: return 11
        case .c: return 8
        case .d: return 2
        case .e: return 14
        case .f: return 3
        case .g: return 5
        case .h: return 4
        case .i: return 34
        case .j: return 38
        case .k: return 40
        case .l: return 37
        case .m: return 46
        case .n: return 45
        case .o: return 31
        case .p: return 35
        case .q: return 12
        case .r: return 15
        case .s: return 1
        case .t: return 17
        case .u: return 32
        case .v: return 9
        case .w: return 13
        case .x: return 7
        case .y: return 16
        case .z: return 6
        }
    }
}

struct ShortcutConfiguration: Codable, Equatable, Sendable {
    var key: ShortcutKey
    var modifiers: ShortcutModifiers

    static let copyDefault = Self(key: .p, modifiers: [.control, .option])
    static let pasteDefault = Self(key: .p, modifiers: [.control, .option, .shift])

    var displayString: String {
        var result = ""
        if modifiers.contains(.control) { result += "⌃" }
        if modifiers.contains(.option) { result += "⌥" }
        if modifiers.contains(.shift) { result += "⇧" }
        if modifiers.contains(.command) { result += "⌘" }
        return result + key.rawValue
    }
}
