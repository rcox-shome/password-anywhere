# Password Anywhere

**Generate strong passwords from anywhere on your Mac — without leaving the app you're in.**

[![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-blue)](#requirements)
[![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange)](https://swift.org)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Dependencies](https://img.shields.io/badge/dependencies-none-lightgrey)](#requirements)

Password Anywhere is a tiny, native macOS menu-bar utility for creating secure passwords without breaking your flow. Press a shortcut, get a password on your clipboard — or have it typed straight into the field you're looking at.

Everything happens locally. There is no account, no sync, no network client, and generated passwords are never written to disk or logged.

---

## Contents

- [Why](#why)
- [Features](#features)
- [Install](#install)
- [Using it](#using-it)
- [Right-click menu (Services)](#right-click-menu-services)
- [Permissions](#permissions)
- [Security design](#security-design)
- [Project layout](#project-layout)
- [Development](#development)
- [Non-goals](#non-goals)
- [Contributing](#contributing)
- [License](#license)

---

## Why

Password managers are great at *storing* passwords. They're often clumsy when you just need a strong string right now — in a terminal, a config file, a signup form in an app that isn't a browser, or a support ticket.

Password Anywhere does one thing: it produces a cryptographically strong password and hands it to you, wherever you are, in about a second.

## Features

| | |
|---|---|
| **Strong by construction** | 8–128 characters from `SecRandomCopyBytes`, with at least one character from every enabled category |
| **Global shortcuts** | `⌃⌥P` to generate & copy, `⌃⌥⇧P` to generate & paste — both remappable |
| **Paste into the focused field** | Optional, and only after you grant macOS Accessibility permission |
| **System Services integration** | **Generate Secure Password** appears in the right-click **Services** menu of compatible text fields |
| **Presets** | Maximum Security, Website Friendly, Alphanumeric, or fully Custom |
| **Ambiguity control** | Optionally exclude `0 O 1 l I` for passwords you'll have to read aloud or retype |
| **Auto-clearing clipboard** | Wipe after 30s, 60s, 2min, or 5min — or never. Only clears if *your* generated value is still there |
| **Stays out of the way** | Menu-bar only, no Dock icon, optional launch at login |
| **No dependencies** | Pure Swift, SwiftUI, and AppKit against public Apple APIs |

## Install

There is no notarized release build yet, so build it yourself — it takes under a minute.

1. Clone the repository and open `PasswordAnywhere.xcodeproj` in Xcode.
2. Select the **PasswordAnywhere** scheme and the **My Mac** destination.
3. Press **Run** (`⌘R`).
4. Look for the key icon in your menu bar.

To keep it around, drag the built app into `/Applications` and enable **Launch at Login** from the menu.

> The Debug configuration uses ad-hoc local signing (`CODE_SIGN_IDENTITY = "-"`). Set your own team and signing identity before distributing an archive.

### Requirements

- macOS 14 or newer
- Xcode 16 or newer (verified with Xcode 26.6)

No third-party packages, no runtime dependencies.

## Using it

| Action | How |
|---|---|
| Generate & copy | `⌃⌥P`, or **Generate Password** in the menu |
| Generate & paste | `⌃⌥⇧P`, or **Generate & Paste** in the menu |
| Change length, categories, presets | **Password Settings…** in the menu |
| Wipe the clipboard now | **Clear Clipboard** in the menu |
| Rebind the shortcuts | **Password Settings…** → Shortcuts |

The menu shows the current length and preset at a glance, so you can confirm what you're about to generate without opening settings.

### Presets

| Preset | Character set |
|---|---|
| **Maximum Security** | Upper, lower, digits, and the full symbol set `!@#$%^&*()-_=+[]{};:,.?` |
| **Website Friendly** | Upper, lower, digits, and the conservative symbols `!@#$%*-_` |
| **Alphanumeric** | Upper, lower, and digits only — for systems that reject punctuation |
| **Custom** | Pick your own categories and symbol list |

Use Website Friendly or Alphanumeric only when a site actually rejects the default policy; the default is stronger.

## Right-click menu (Services)

macOS has no public API for injecting an item into every app's context menu. Password Anywhere uses the supported AppKit [Services mechanism](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/Articles/menu.html) instead, via [`NSApplication.servicesProvider`](https://developer.apple.com/documentation/appkit/nsapplication/servicesprovider).

1. Put the built app in `/Applications` and launch it once.
2. Open **System Settings › Keyboard › Keyboard Shortcuts › Services**.
3. Enable **Generate Secure Password** if macOS has it turned off.
4. In a compatible text field, right-click → **Services › Generate Secure Password**.

Services are responder- and data-type-aware, so the item appears only in apps and text controls that accept returned plain text. The global shortcuts and menu-bar actions work everywhere else.

## Permissions

**Copy-only generation needs no special permission.**

| Permission | Why | If you decline |
|---|---|---|
| Accessibility | Lets **Generate & Paste** send an ordinary `⌘V` to the focused field | The password is still copied — paste it yourself |
| Launch at Login | Registers the app via [`SMAppService.mainApp`](https://developer.apple.com/documentation/servicemanagement/smappservice/mainapp) | The app simply doesn't auto-start |

Password Anywhere does not install a key logger, read field contents, or attempt to bypass any macOS permission prompt.

## Security design

- `SecRandomCopyBytes` is the only entropy source.
- Rejection sampling maps random words to character indexes without modulo bias.
- A secure Fisher–Yates shuffle removes predictable category positions.
- Generated values live in memory only as long as the requested action and optional clipboard cleanup require.
- Generated values never enter `UserDefaults`, files, logs, notifications, analytics, or crash annotations. Only your *preferences* are persisted.
- Clipboard cleanup checks both the pasteboard change count and the current string before clearing, so it never destroys something you copied afterward.
- There is no network client; core functionality works fully offline.

The generator is deliberately isolated in [`PasswordAnywhere/PasswordGenerator`](PasswordAnywhere/PasswordGenerator) so it can be audited on its own. See [SECURITY.md](SECURITY.md) for the threat model, known limitations, and how to report a vulnerability privately.

## Project layout

```text
PasswordAnywhere/
├── Accessibility/       # Permission-gated Command-V
├── App/                 # App state, menu, hotkeys, login item
├── Clipboard/           # Copying and guarded cleanup
├── Models/              # Presets and shortcut settings
├── PasswordGenerator/   # Policy, CSPRNG, unbiased generation
├── Services/            # Native macOS Service provider
└── Settings/            # Persisted preferences and SwiftUI UI
PasswordAnywhereTests/   # Generator, clipboard, and settings tests
```

## Development

Build and test from the command line:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project PasswordAnywhere.xcodeproj \
  -scheme PasswordAnywhere \
  -destination 'platform=macOS' \
  build

DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project PasswordAnywhere.xcodeproj \
  -scheme PasswordAnywhere \
  -destination 'platform=macOS' \
  test
```

The test suite covers generator correctness (length, category representation, exclusions, invalid policies, repeated generation), clipboard cleanup and preservation, and settings persistence.

## Non-goals

Password Anywhere is **not** a password manager, vault, browser autofill engine, sync service, or replacement for iCloud Keychain. It generates a value and hands it back to your normal workflow. Storing it is your password manager's job.

## Contributing

Contributions are welcome — read [CONTRIBUTING.md](CONTRIBUTING.md) first. For anything security-sensitive, follow [SECURITY.md](SECURITY.md) instead of opening a public issue.

## License

[MIT](LICENSE)
