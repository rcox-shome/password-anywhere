import AppKit
import SwiftUI

struct MenuBarView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var settings: SettingsStore

    init(appState: AppState) {
        self.appState = appState
        _settings = ObservedObject(wrappedValue: appState.settings)
    }

    var body: some View {
        Button("Generate Password") {
            appState.generateAndCopy()
        }

        Button("Generate & Paste") {
            appState.generateAndPaste()
        }

        Divider()

        Text(appState.feedbackMessage)
        Text("Length: \(settings.length) · \(settings.currentPreset.title)")
            .foregroundStyle(.secondary)

        SettingsLink {
            Text("Password Settings…")
        }

        Divider()

        Button("Clear Clipboard") {
            appState.clearClipboard()
        }

        Divider()

        Toggle(
            "Launch at Login",
            isOn: Binding(
                get: { appState.launchAtLoginEnabled },
                set: { appState.setLaunchAtLogin($0) }
            )
        )

        Button("About Password Anywhere") {
            NSApp.orderFrontStandardAboutPanel(options: [
                .applicationName: "Password Anywhere",
                .applicationVersion: Bundle.main.object(
                    forInfoDictionaryKey: "CFBundleShortVersionString"
                ) as? String ?? "1.0",
                .credits: NSAttributedString(
                    string: "Passwords never leave your Mac.\nOpen source under the MIT License."
                )
            ])
            NSApp.activate(ignoringOtherApps: true)
        }

        Button("Quit Password Anywhere") {
            NSApp.terminate(nil)
        }
    }
}
