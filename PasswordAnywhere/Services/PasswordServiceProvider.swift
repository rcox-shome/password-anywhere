import AppKit
import Foundation

@MainActor
final class PasswordServiceProvider: NSObject {
    private let appState: AppState

    init(appState: AppState) {
        self.appState = appState
        super.init()
    }

    @objc func generateSecurePassword(
        _ pasteboard: NSPasteboard,
        userData: String?,
        error: AutoreleasingUnsafeMutablePointer<NSString?>
    ) {
        do {
            try appState.generateForService(pasteboard: pasteboard)
        } catch let generationError {
            error.pointee = generationError.localizedDescription as NSString
        }
    }
}
