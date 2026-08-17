import XCTest
@testable import PasswordAnywhere

@MainActor
final class SettingsStoreTests: XCTestCase {
    func testPreferencesPersistWithoutGeneratedValues() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let first = SettingsStore(defaults: defaults)
        first.setLength(42)
        first.setClipboardCleanup(.fiveMinutes)
        first.setExcludeAmbiguousCharacters(true)
        first.setCustomSymbols("!@#ABC123")

        let second = SettingsStore(defaults: defaults)

        XCTAssertEqual(second.length, 42)
        XCTAssertEqual(second.clipboardCleanup, .fiveMinutes)
        XCTAssertTrue(second.excludeAmbiguousCharacters)
        XCTAssertEqual(second.customSymbols, "!@#")
        XCTAssertFalse(defaults.dictionaryRepresentation().values.contains { value in
            (value as? String) == "a-generated-password"
        })
    }

    func testInvalidLengthsAreClampedBeforeSaving() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = SettingsStore(defaults: defaults)
        settings.setLength(2)
        XCTAssertEqual(settings.length, PasswordPolicy.minimumLength)

        let reloaded = SettingsStore(defaults: defaults)
        XCTAssertEqual(reloaded.length, PasswordPolicy.minimumLength)

        settings.setLength(999)
        XCTAssertEqual(settings.length, PasswordPolicy.maximumLength)
    }

    func testLastCharacterClassCannotBeDisabled() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = SettingsStore(defaults: defaults)
        settings.setCharacterClass(.uppercase, enabled: false)
        settings.setCharacterClass(.numbers, enabled: false)
        settings.setCharacterClass(.symbols, enabled: false)
        settings.setCharacterClass(.lowercase, enabled: false)

        XCTAssertTrue(settings.includeLowercase)
    }

    private func makeDefaults() -> (UserDefaults, String) {
        let suiteName = "PasswordAnywhereTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }
}
