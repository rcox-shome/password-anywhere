import Combine
import Foundation

enum PasswordCharacterClass {
    case uppercase
    case lowercase
    case numbers
    case symbols
}

@MainActor
final class SettingsStore: ObservableObject {
    @Published private(set) var length: Int
    @Published private(set) var includeUppercase: Bool
    @Published private(set) var includeLowercase: Bool
    @Published private(set) var includeNumbers: Bool
    @Published private(set) var includeSymbols: Bool
    @Published private(set) var excludeAmbiguousCharacters: Bool
    @Published private(set) var customSymbols: String
    @Published private(set) var clipboardCleanup: ClipboardCleanupOption
    @Published private(set) var copyShortcut: ShortcutConfiguration
    @Published private(set) var pasteShortcut: ShortcutConfiguration
    @Published private(set) var showDockIcon: Bool

    var onChange: (() -> Void)?

    private let defaults: UserDefaults

    private enum Key {
        static let length = "generator.length"
        static let uppercase = "generator.uppercase"
        static let lowercase = "generator.lowercase"
        static let numbers = "generator.numbers"
        static let symbols = "generator.symbols"
        static let excludeAmbiguous = "generator.excludeAmbiguous"
        static let customSymbols = "generator.customSymbols"
        static let clipboardCleanup = "clipboard.cleanupSeconds"
        static let copyShortcut = "shortcut.copy"
        static let pasteShortcut = "shortcut.paste"
        static let showDockIcon = "system.showDockIcon"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let storedLength = defaults.object(forKey: Key.length) as? Int
        length = Self.validLength(storedLength ?? PasswordPolicy.defaultLength)
        includeUppercase = defaults.optionalBool(forKey: Key.uppercase) ?? true
        includeLowercase = defaults.optionalBool(forKey: Key.lowercase) ?? true
        includeNumbers = defaults.optionalBool(forKey: Key.numbers) ?? true
        includeSymbols = defaults.optionalBool(forKey: Key.symbols) ?? true
        excludeAmbiguousCharacters = defaults.optionalBool(forKey: Key.excludeAmbiguous) ?? false
        customSymbols = defaults.string(forKey: Key.customSymbols) ?? PasswordPolicy.defaultSymbols

        let cleanupRaw = defaults.object(forKey: Key.clipboardCleanup) as? Int
        clipboardCleanup = ClipboardCleanupOption(rawValue: cleanupRaw ?? 60) ?? .oneMinute
        copyShortcut = Self.decodeShortcut(
            defaults.data(forKey: Key.copyShortcut),
            fallback: .copyDefault
        )
        pasteShortcut = Self.decodeShortcut(
            defaults.data(forKey: Key.pasteShortcut),
            fallback: .pasteDefault
        )
        showDockIcon = defaults.optionalBool(forKey: Key.showDockIcon) ?? false

        // Normalize any invalid value left by an older build before it is used.
        persistAll()
    }

    var policy: PasswordPolicy {
        PasswordPolicy(
            length: length,
            includeUppercase: includeUppercase,
            includeLowercase: includeLowercase,
            includeNumbers: includeNumbers,
            includeSymbols: includeSymbols,
            excludeAmbiguousCharacters: excludeAmbiguousCharacters,
            customSymbols: customSymbols
        )
    }

    var currentPreset: PasswordPreset {
        if includeUppercase, includeLowercase, includeNumbers, includeSymbols,
           !excludeAmbiguousCharacters,
           customSymbols == PasswordPolicy.defaultSymbols {
            return .maximumSecurity
        }

        if includeUppercase, includeLowercase, includeNumbers, includeSymbols,
           !excludeAmbiguousCharacters,
           customSymbols == PasswordPolicy.websiteFriendlySymbols {
            return .websiteFriendly
        }

        if includeUppercase, includeLowercase, includeNumbers, !includeSymbols,
           !excludeAmbiguousCharacters {
            return .alphanumeric
        }

        return .custom
    }

    func setLength(_ newValue: Int) {
        length = Self.validLength(newValue)
        changed()
    }

    func setCharacterClass(_ characterClass: PasswordCharacterClass, enabled: Bool) {
        if !enabled, enabledCharacterClassCount == 1 {
            return
        }

        switch characterClass {
        case .uppercase: includeUppercase = enabled
        case .lowercase: includeLowercase = enabled
        case .numbers: includeNumbers = enabled
        case .symbols: includeSymbols = enabled
        }
        changed()
    }

    func setExcludeAmbiguousCharacters(_ enabled: Bool) {
        excludeAmbiguousCharacters = enabled
        changed()
    }

    func setCustomSymbols(_ symbols: String) {
        customSymbols = String(PasswordPolicy.sanitizedSymbols(symbols))
        changed()
    }

    func setClipboardCleanup(_ option: ClipboardCleanupOption) {
        clipboardCleanup = option
        changed()
    }

    func setCopyShortcut(_ shortcut: ShortcutConfiguration) {
        guard !shortcut.modifiers.isEmpty else { return }
        copyShortcut = shortcut
        changed()
    }

    func setPasteShortcut(_ shortcut: ShortcutConfiguration) {
        guard !shortcut.modifiers.isEmpty else { return }
        pasteShortcut = shortcut
        changed()
    }

    func setShowDockIcon(_ enabled: Bool) {
        showDockIcon = enabled
        changed()
    }

    func applyPreset(_ preset: PasswordPreset) {
        switch preset {
        case .maximumSecurity:
            includeUppercase = true
            includeLowercase = true
            includeNumbers = true
            includeSymbols = true
            excludeAmbiguousCharacters = false
            customSymbols = PasswordPolicy.defaultSymbols
        case .websiteFriendly:
            includeUppercase = true
            includeLowercase = true
            includeNumbers = true
            includeSymbols = true
            excludeAmbiguousCharacters = false
            customSymbols = PasswordPolicy.websiteFriendlySymbols
        case .alphanumeric:
            includeUppercase = true
            includeLowercase = true
            includeNumbers = true
            includeSymbols = false
            excludeAmbiguousCharacters = false
        case .custom:
            return
        }
        changed()
    }

    private var enabledCharacterClassCount: Int {
        [includeUppercase, includeLowercase, includeNumbers, includeSymbols]
            .filter { $0 }
            .count
    }

    private func changed() {
        persistAll()
        onChange?()
    }

    private func persistAll() {
        defaults.set(length, forKey: Key.length)
        defaults.set(includeUppercase, forKey: Key.uppercase)
        defaults.set(includeLowercase, forKey: Key.lowercase)
        defaults.set(includeNumbers, forKey: Key.numbers)
        defaults.set(includeSymbols, forKey: Key.symbols)
        defaults.set(excludeAmbiguousCharacters, forKey: Key.excludeAmbiguous)
        defaults.set(customSymbols, forKey: Key.customSymbols)
        defaults.set(clipboardCleanup.rawValue, forKey: Key.clipboardCleanup)
        defaults.set(Self.encodeShortcut(copyShortcut), forKey: Key.copyShortcut)
        defaults.set(Self.encodeShortcut(pasteShortcut), forKey: Key.pasteShortcut)
        defaults.set(showDockIcon, forKey: Key.showDockIcon)
    }

    private static func validLength(_ length: Int) -> Int {
        min(max(length, PasswordPolicy.minimumLength), PasswordPolicy.maximumLength)
    }

    private static func encodeShortcut(_ shortcut: ShortcutConfiguration) -> Data? {
        try? JSONEncoder().encode(shortcut)
    }

    private static func decodeShortcut(
        _ data: Data?,
        fallback: ShortcutConfiguration
    ) -> ShortcutConfiguration {
        guard let data,
              let shortcut = try? JSONDecoder().decode(ShortcutConfiguration.self, from: data),
              !shortcut.modifiers.isEmpty else {
            return fallback
        }
        return shortcut
    }
}

private extension UserDefaults {
    func optionalBool(forKey key: String) -> Bool? {
        guard object(forKey: key) != nil else { return nil }
        return bool(forKey: key)
    }
}
