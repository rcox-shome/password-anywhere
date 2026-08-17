import SwiftUI

struct SettingsView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var settings: SettingsStore

    init(appState: AppState) {
        self.appState = appState
        _settings = ObservedObject(wrappedValue: appState.settings)
    }

    var body: some View {
        TabView {
            generatorSettings
                .tabItem { Label("Generator", systemImage: "key.horizontal") }

            clipboardSettings
                .tabItem { Label("Clipboard", systemImage: "clipboard") }

            shortcutSettings
                .tabItem { Label("Shortcuts", systemImage: "keyboard") }

            systemSettings
                .tabItem { Label("System", systemImage: "gearshape") }

            privacySettings
                .tabItem { Label("Privacy", systemImage: "hand.raised") }
        }
        .padding(20)
        .frame(width: 580, height: 460)
    }

    private var generatorSettings: some View {
        Form {
            Picker(
                "Preset",
                selection: Binding(
                    get: { settings.currentPreset },
                    set: { settings.applyPreset($0) }
                )
            ) {
                ForEach(PasswordPreset.allCases) { preset in
                    Text(preset.title).tag(preset)
                }
            }

            LabeledContent("Length") {
                Stepper(
                    value: Binding(
                        get: { settings.length },
                        set: { settings.setLength($0) }
                    ),
                    in: PasswordPolicy.minimumLength...PasswordPolicy.maximumLength
                ) {
                    Text("\(settings.length) characters")
                        .monospacedDigit()
                }
            }

            Section("Character Sets") {
                characterToggle("Uppercase A–Z", class: .uppercase, value: settings.includeUppercase)
                characterToggle("Lowercase a–z", class: .lowercase, value: settings.includeLowercase)
                characterToggle("Numbers 0–9", class: .numbers, value: settings.includeNumbers)
                characterToggle("Symbols", class: .symbols, value: settings.includeSymbols)

                TextField(
                    "Allowed symbols",
                    text: Binding(
                        get: { settings.customSymbols },
                        set: { settings.setCustomSymbols($0) }
                    )
                )
                .font(.system(.body, design: .monospaced))
                .disabled(!settings.includeSymbols)

                if settings.includeSymbols && settings.customSymbols.isEmpty {
                    Label("Enter at least one symbol or turn Symbols off.", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                        .font(.caption)
                }

                Toggle(
                    "Exclude ambiguous characters (0 O 1 l I)",
                    isOn: Binding(
                        get: { settings.excludeAmbiguousCharacters },
                        set: { settings.setExcludeAmbiguousCharacters($0) }
                    )
                )
            }

            Text("Every password contains at least one character from each enabled set.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
    }

    private var clipboardSettings: some View {
        Form {
            Picker(
                "Automatically clear generated passwords",
                selection: Binding(
                    get: { settings.clipboardCleanup },
                    set: { settings.setClipboardCleanup($0) }
                )
            ) {
                ForEach(ClipboardCleanupOption.allCases) { option in
                    Text(option.title).tag(option)
                }
            }

            Label(
                "Password Anywhere clears the clipboard only if its generated password is still there. Anything you copy afterward is preserved.",
                systemImage: "checkmark.shield"
            )
            .font(.callout)
            .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
    }

    private var shortcutSettings: some View {
        Form {
            ShortcutEditor(
                title: "Generate and copy",
                shortcut: settings.copyShortcut,
                update: settings.setCopyShortcut
            )

            ShortcutEditor(
                title: "Generate and paste",
                shortcut: settings.pasteShortcut,
                update: settings.setPasteShortcut
            )

            if settings.copyShortcut == settings.pasteShortcut {
                Label("The two actions need different shortcuts.", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }

            if let warning = appState.hotkeyWarning {
                Label(warning, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }

            Text("At least one modifier is required. A shortcut already owned by macOS or another app cannot be registered.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
    }

    private var systemSettings: some View {
        Form {
            Toggle(
                "Launch at Login",
                isOn: Binding(
                    get: { appState.launchAtLoginEnabled },
                    set: { appState.setLaunchAtLogin($0) }
                )
            )

            if let error = appState.launchAtLoginError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Toggle(
                "Show Dock icon",
                isOn: Binding(
                    get: { settings.showDockIcon },
                    set: { settings.setShowDockIcon($0) }
                )
            )

            Section("Generate & Paste") {
                Text("Accessibility permission lets Password Anywhere send Command-V to the focused field. It does not read or store keystrokes.")
                    .foregroundStyle(.secondary)

                Button("Open Accessibility Settings") {
                    appState.openAccessibilitySettings()
                }
            }

            Section("Contextual Action") {
                Text("The Generate Secure Password Service appears in apps that accept text Services. Enable it under System Settings › Keyboard › Keyboard Shortcuts › Services if macOS has it disabled.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var privacySettings: some View {
        VStack(spacing: 18) {
            Image(systemName: "hand.raised.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.blue)

            Text("Passwords never leave your Mac.")
                .font(.title2.weight(.semibold))

            Text("Password Anywhere contains no account system, tracking, password history, cloud backend, or network-dependent password generation.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 420)

            Text("Only your generation, clipboard, shortcut, and system preferences are saved.")
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func characterToggle(
        _ title: String,
        class characterClass: PasswordCharacterClass,
        value: Bool
    ) -> some View {
        Toggle(
            title,
            isOn: Binding(
                get: { value },
                set: { settings.setCharacterClass(characterClass, enabled: $0) }
            )
        )
    }
}

private struct ShortcutEditor: View {
    let title: String
    let shortcut: ShortcutConfiguration
    let update: (ShortcutConfiguration) -> Void

    var body: some View {
        Section(title) {
            HStack {
                modifierToggle("⌃ Control", modifier: .control)
                modifierToggle("⌥ Option", modifier: .option)
                modifierToggle("⇧ Shift", modifier: .shift)
                modifierToggle("⌘ Command", modifier: .command)

                Spacer()

                Picker(
                    "Key",
                    selection: Binding(
                        get: { shortcut.key },
                        set: { key in
                            var updated = shortcut
                            updated.key = key
                            update(updated)
                        }
                    )
                ) {
                    ForEach(ShortcutKey.allCases) { key in
                        Text(key.rawValue).tag(key)
                    }
                }
                .labelsHidden()
                .frame(width: 70)
            }

            Text(shortcut.displayString)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private func modifierToggle(
        _ title: String,
        modifier: ShortcutModifiers
    ) -> some View {
        Toggle(
            title,
            isOn: Binding(
                get: { shortcut.modifiers.contains(modifier) },
                set: { enabled in
                    var updated = shortcut
                    if enabled {
                        updated.modifiers.insert(modifier)
                    } else {
                        updated.modifiers.remove(modifier)
                    }
                    update(updated)
                }
            )
        )
        .toggleStyle(.checkbox)
    }
}
