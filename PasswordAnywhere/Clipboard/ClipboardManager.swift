import AppKit
import Foundation

@MainActor
protocol PasteboardAccess: AnyObject {
    var changeCount: Int { get }
    var currentString: String? { get }

    func clearContentsForPasswordAnywhere()
    @discardableResult
    func writeStringForPasswordAnywhere(_ value: String) -> Bool
}

extension NSPasteboard: PasteboardAccess {
    var currentString: String? {
        string(forType: .string)
    }

    func clearContentsForPasswordAnywhere() {
        clearContents()
    }

    @discardableResult
    func writeStringForPasswordAnywhere(_ value: String) -> Bool {
        setString(value, forType: .string)
    }
}

@MainActor
final class ClipboardManager {
    private let pasteboard: PasteboardAccess
    private var cleanupTask: Task<Void, Never>?
    private var generatedValue: String?
    private var generatedChangeCount: Int?

    init(pasteboard: PasteboardAccess = NSPasteboard.general) {
        self.pasteboard = pasteboard
    }

    deinit {
        cleanupTask?.cancel()
    }

    @discardableResult
    func copy(_ password: String, clearAfter delay: TimeInterval?) -> Bool {
        cancelPendingCleanup()

        pasteboard.clearContentsForPasswordAnywhere()
        guard pasteboard.writeStringForPasswordAnywhere(password) else {
            return false
        }

        guard let delay, delay > 0 else {
            return true
        }

        // Retain the value only in memory and only until cleanup is resolved.
        generatedValue = password
        generatedChangeCount = pasteboard.changeCount

        cleanupTask = Task { [weak self] in
            do {
                let nanoseconds = UInt64(delay * 1_000_000_000)
                try await Task.sleep(nanoseconds: nanoseconds)
                guard !Task.isCancelled else { return }
                self?.clearGeneratedPasswordIfStillCurrent()
            } catch {
                // Cancellation is expected when a newer password is generated.
            }
        }

        return true
    }

    /// Clears only the generated value tracked by this instance. If any other
    /// process has replaced the clipboard, that newer content is preserved.
    @discardableResult
    func clearGeneratedPasswordIfStillCurrent() -> Bool {
        guard let generatedValue,
              let generatedChangeCount,
              pasteboard.changeCount == generatedChangeCount,
              pasteboard.currentString == generatedValue else {
            stopTrackingGeneratedValue()
            return false
        }

        pasteboard.clearContentsForPasswordAnywhere()
        stopTrackingGeneratedValue()
        return true
    }

    func clearClipboardExplicitly() {
        cancelPendingCleanup()
        pasteboard.clearContentsForPasswordAnywhere()
    }

    private func cancelPendingCleanup() {
        cleanupTask?.cancel()
        cleanupTask = nil
        generatedValue = nil
        generatedChangeCount = nil
    }

    private func stopTrackingGeneratedValue() {
        cleanupTask = nil
        generatedValue = nil
        generatedChangeCount = nil
    }
}
