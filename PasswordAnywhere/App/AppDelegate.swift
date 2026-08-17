import AppKit
import Foundation

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let appState = AppState()
    private var serviceProvider: PasswordServiceProvider?

    func applicationDidFinishLaunching(_ notification: Notification) {
        appState.start()

        let provider = PasswordServiceProvider(appState: appState)
        serviceProvider = provider
        NSApp.servicesProvider = provider

        // Ask Launch Services to refresh this bundle's declared NSServices.
        NSUpdateDynamicServices()
    }
}
