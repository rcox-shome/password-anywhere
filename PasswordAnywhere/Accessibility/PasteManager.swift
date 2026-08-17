import AppKit
import ApplicationServices
import Foundation

enum PasteError: LocalizedError {
    case accessibilityPermissionRequired
    case eventCreationFailed

    var errorDescription: String? {
        switch self {
        case .accessibilityPermissionRequired:
            return "Copied. Enable Accessibility permission to paste automatically."
        case .eventCreationFailed:
            return "Copied, but macOS could not create the paste event."
        }
    }
}

@MainActor
final class PasteManager {
    var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    func requestPermissionIfNeeded() -> Bool {
        guard !isTrusted else { return true }

        let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [promptKey: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    func pasteAfterClipboardUpdate() throws {
        guard requestPermissionIfNeeded() else {
            throw PasteError.accessibilityPermissionRequired
        }

        guard let source = CGEventSource(stateID: .combinedSessionState),
              let keyDown = CGEvent(
                keyboardEventSource: source,
                virtualKey: 9, // ANSI V
                keyDown: true
              ),
              let keyUp = CGEvent(
                keyboardEventSource: source,
                virtualKey: 9,
                keyDown: false
              ) else {
            throw PasteError.eventCreationFailed
        }

        keyDown.flags = .maskCommand
        keyUp.flags = .maskCommand

        // Give the menu-bar menu time to close before targeting the previously
        // focused control. No keystrokes or focused-field contents are read.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            keyDown.post(tap: .cghidEventTap)
            keyUp.post(tap: .cghidEventTap)
        }
    }

    func openAccessibilitySettings() {
        guard let url = URL(
            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        ) else { return }
        NSWorkspace.shared.open(url)
    }
}
