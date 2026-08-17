import AppKit
import XCTest
@testable import PasswordAnywhere

@MainActor
final class AppIntegrationTests: XCTestCase {
    func testDefaultGlobalShortcutsRegisterInTheAppHost() throws {
        let statuses = try XCTUnwrap(HotkeyManager.latestRegistrationStatuses)

        XCTAssertEqual(statuses.copy, 0)
        XCTAssertEqual(statuses.paste, 0)
    }

    func testAppBundleAdvertisesGenerateSecurePasswordService() throws {
        let services = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "NSServices") as? [[String: Any]])
        let service = try XCTUnwrap(services.first)
        let menuItem = try XCTUnwrap(service["NSMenuItem"] as? [String: String])

        XCTAssertEqual(service["NSMessage"] as? String, "generateSecurePassword")
        XCTAssertEqual(menuItem["default"], "Generate Secure Password")
        XCTAssertEqual(service["NSReturnTypes"] as? [String], ["public.utf8-plain-text"])
    }
}
