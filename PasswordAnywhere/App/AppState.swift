import AppKit
import Combine
import Foundation

@MainActor
final class AppState: ObservableObject {
    let settings: SettingsStore

    @Published private(set) var feedbackMessage = "Ready"
    @Published private(set) var feedbackSymbol = "key.fill"
    @Published private(set) var hotkeyWarning: String?
    @Published private(set) var launchAtLoginEnabled: Bool
    @Published private(set) var launchAtLoginError: String?

    private let generator: PasswordGenerator
    private let clipboard: ClipboardManager
    private let pasteManager: PasteManager
    private let hotkeyManager: HotkeyManager
    private var feedbackTask: Task<Void, Never>?

    convenience init() {
        self.init(
            settings: SettingsStore(),
            generator: PasswordGenerator(),
            clipboard: ClipboardManager(),
            pasteManager: PasteManager(),
            hotkeyManager: HotkeyManager()
        )
    }

    init(
        settings: SettingsStore,
        generator: PasswordGenerator,
        clipboard: ClipboardManager,
        pasteManager: PasteManager,
        hotkeyManager: HotkeyManager
    ) {
        self.settings = settings
        self.generator = generator
        self.clipboard = clipboard
        self.pasteManager = pasteManager
        self.hotkeyManager = hotkeyManager
        launchAtLoginEnabled = LoginItemManager.isEnabled

        settings.onChange = { [weak self] in
            self?.settingsChanged()
        }
        hotkeyManager.onCopy = { [weak self] in
            self?.generateAndCopy()
        }
        hotkeyManager.onPaste = { [weak self] in
            self?.generateAndPaste()
        }
    }

    deinit {
        feedbackTask?.cancel()
    }

    func start() {
        refreshHotkeys()
        updateActivationPolicy()
    }

    func generateAndCopy() {
        do {
            let password = try generator.generate(policy: settings.policy)
            guard clipboard.copy(password, clearAfter: settings.clipboardCleanup.delay) else {
                showFeedback("Could not write to the clipboard", symbol: "exclamationmark.triangle.fill")
                return
            }
            showFeedback(copyConfirmation, symbol: "checkmark.circle.fill")
        } catch {
            showFeedback(error.localizedDescription, symbol: "exclamationmark.triangle.fill")
        }
    }

    func generateAndPaste() {
        do {
            let password = try generator.generate(policy: settings.policy)
            guard clipboard.copy(password, clearAfter: settings.clipboardCleanup.delay) else {
                showFeedback("Could not write to the clipboard", symbol: "exclamationmark.triangle.fill")
                return
            }

            do {
                try pasteManager.pasteAfterClipboardUpdate()
                showFeedback("Secure password pasted", symbol: "checkmark.circle.fill")
            } catch {
                // The generated value remains safely copied even if permission
                // was denied, so the user can paste it normally.
                showFeedback(error.localizedDescription, symbol: "exclamationmark.triangle.fill")
            }
        } catch {
            showFeedback(error.localizedDescription, symbol: "exclamationmark.triangle.fill")
        }
    }

    func generateForService(pasteboard: NSPasteboard) throws {
        let password = try generator.generate(policy: settings.policy)
        pasteboard.clearContents()
        pasteboard.setString(password, forType: .string)
        _ = clipboard.copy(password, clearAfter: settings.clipboardCleanup.delay)
        showFeedback(copyConfirmation, symbol: "checkmark.circle.fill")
    }

    func clearClipboard() {
        clipboard.clearClipboardExplicitly()
        showFeedback("Clipboard cleared", symbol: "checkmark.circle.fill")
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try LoginItemManager.setEnabled(enabled)
            launchAtLoginEnabled = LoginItemManager.isEnabled
            launchAtLoginError = nil
        } catch {
            launchAtLoginEnabled = LoginItemManager.isEnabled
            launchAtLoginError = error.localizedDescription
        }
    }

    func openAccessibilitySettings() {
        pasteManager.openAccessibilitySettings()
    }

    private var copyConfirmation: String {
        guard let delay = settings.clipboardCleanup.delay else {
            return "Secure password copied"
        }
        return "Copied · clears in \(format(delay: delay))"
    }

    private func settingsChanged() {
        objectWillChange.send()
        refreshHotkeys()
        updateActivationPolicy()
    }

    private func refreshHotkeys() {
        hotkeyWarning = hotkeyManager.register(
            copy: settings.copyShortcut,
            paste: settings.pasteShortcut
        )
    }

    private func updateActivationPolicy() {
        NSApp.setActivationPolicy(settings.showDockIcon ? .regular : .accessory)
    }

    private func showFeedback(_ message: String, symbol: String) {
        feedbackTask?.cancel()
        feedbackMessage = message
        feedbackSymbol = symbol

        feedbackTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: 3_000_000_000)
                guard !Task.isCancelled else { return }
                self?.feedbackMessage = "Ready"
                self?.feedbackSymbol = "key.fill"
            } catch {
                // A newer status superseded this one.
            }
        }
    }

    private func format(delay: TimeInterval) -> String {
        switch Int(delay) {
        case 60: return "60 seconds"
        case 120: return "2 minutes"
        case 300: return "5 minutes"
        default: return "\(Int(delay)) seconds"
        }
    }
}
