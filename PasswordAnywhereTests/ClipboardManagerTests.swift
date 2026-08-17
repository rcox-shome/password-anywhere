import XCTest
@testable import PasswordAnywhere

@MainActor
final class ClipboardManagerTests: XCTestCase {
    func testPasswordCopiesAndTimeoutClearsIt() async throws {
        let pasteboard = TestPasteboard()
        let manager = ClipboardManager(pasteboard: pasteboard)

        XCTAssertTrue(manager.copy("temporary-secret", clearAfter: 0.02))
        XCTAssertEqual(pasteboard.currentString, "temporary-secret")

        try await Task.sleep(nanoseconds: 80_000_000)

        XCTAssertNil(pasteboard.currentString)
    }

    func testTimeoutDoesNotEraseNewerClipboardContent() async throws {
        let pasteboard = TestPasteboard()
        let manager = ClipboardManager(pasteboard: pasteboard)

        XCTAssertTrue(manager.copy("generated-secret", clearAfter: 0.02))
        pasteboard.replaceAsAnotherApplication(with: "something the user copied")

        try await Task.sleep(nanoseconds: 80_000_000)

        XCTAssertEqual(pasteboard.currentString, "something the user copied")
    }

    func testManualTrackedClearAlsoPreservesNewerClipboardContent() {
        let pasteboard = TestPasteboard()
        let manager = ClipboardManager(pasteboard: pasteboard)

        XCTAssertTrue(manager.copy("generated-secret", clearAfter: 60))
        pasteboard.replaceAsAnotherApplication(with: "newer content")

        XCTAssertFalse(manager.clearGeneratedPasswordIfStillCurrent())
        XCTAssertEqual(pasteboard.currentString, "newer content")
    }
}

@MainActor
private final class TestPasteboard: PasteboardAccess {
    private(set) var changeCount = 0
    private(set) var currentString: String?

    func clearContentsForPasswordAnywhere() {
        currentString = nil
        changeCount += 1
    }

    func writeStringForPasswordAnywhere(_ value: String) -> Bool {
        currentString = value
        changeCount += 1
        return true
    }

    func replaceAsAnotherApplication(with value: String) {
        currentString = value
        changeCount += 1
    }
}
