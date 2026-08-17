# Password Anywhere

**A native macOS menu-bar utility that generates cryptographically secure passwords from anywhere — and never lets one touch disk.**

[![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-blue)](#build-and-run)
[![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange)](https://swift.org)
[![Tests](https://img.shields.io/badge/tests-15%20passing-brightgreen)](#testing)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Dependencies](https://img.shields.io/badge/dependencies-none-lightgrey)](#build-and-run)

Press `⌃⌥P` and a strong password is on your clipboard. Press `⌃⌥⇧P` and it's typed into the field you're looking at. It's about 1,800 lines of Swift, SwiftUI, and AppKit with no third-party packages — small enough to read end to end, which is the point for a tool that handles secrets.

## What it does

- Generates 8–128 character passwords, guaranteeing at least one character from every enabled category
- Global shortcuts for generate-and-copy and generate-and-paste, both remappable
- Registers **Generate Secure Password** with the macOS Services system, so it appears in the right-click menu of compatible text fields
- Presets for Maximum Security, Website Friendly, and Alphanumeric, plus a fully custom policy
- Optionally excludes ambiguous characters (`0 O 1 l I`)
- Auto-clears the clipboard after 30s / 60s / 2min / 5min — or never
- Menu-bar only, no Dock icon, optional launch at login

## Notes on the implementation

The interesting problems in this project weren't UI. They were the three places where an obvious implementation is quietly wrong.

### Uniform random without modulo bias

The naive `randomValue % poolSize` skews toward low indexes whenever the pool doesn't divide evenly into the RNG's range — a real, if modest, reduction in password entropy. [`SecureRandom.uniformIndex`](PasswordAnywhere/PasswordGenerator/SecureRandom.swift) uses rejection sampling instead: it computes an acceptance limit at `UInt32.max - (UInt32.max % bound)` and redraws whenever a value lands in the incomplete tail.

`SecRandomCopyBytes` is the only entropy source, and there is deliberately no fallback path to `Int.random(in:)` — a CSPRNG failure surfaces as a thrown error rather than silently degrading to a predictable source.

### Guaranteed categories without predictable positions

"At least one uppercase, one digit, one symbol" is usually implemented by placing one of each up front and filling the remainder — which pins those characters to known positions and hands an attacker structure. [`PasswordGenerator`](PasswordAnywhere/PasswordGenerator/PasswordGenerator.swift) does the same placement, then runs a Fisher–Yates shuffle over the result using the same unbiased index source, so the guarantee holds without leaking layout.

### Clipboard cleanup that can't destroy your data

A timer that blindly wipes the clipboard 60 seconds later will happily delete something you copied at second 59. [`ClipboardManager`](PasswordAnywhere/Clipboard/ClipboardManager.swift) records both the pasteboard's `changeCount` and the exact generated string, and clears only if *both* still match at cleanup time. Anything else means the user moved on, and the newer content is preserved.

Cleanup runs as a structured-concurrency `Task` that's cancelled when a newer password is generated, and the whole class is `@MainActor`-isolated. Pasteboard access sits behind a `PasteboardAccess` protocol, which is what makes the two adversarial tests below possible without touching the real system clipboard.

### Working with macOS, not around it

Two platform constraints shaped the design:

- **There is no public API to inject an item into every app's context menu.** Rather than reach for an Accessibility-based hack, the app registers a proper [AppKit Service](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/SysServices/Articles/menu.html) via `NSApplication.servicesProvider`. The tradeoff is honest: Services are responder- and type-aware, so the item appears only where a text control actually accepts returned plain text.
- **Global hotkeys still belong to Carbon.** [`HotkeyManager`](PasswordAnywhere/App/HotkeyManager.swift) uses `RegisterEventHotKey` — the sanctioned API for system-wide shortcuts that work without Accessibility permission — bridging the C event callback back to Swift through `Unmanaged`. Hardware-independent virtual key codes keep bindings correct across keyboard layouts.

Accessibility permission is requested *only* for generate-and-paste, and used only to post an ordinary `⌘V`. Decline it and the password is still copied.

### What never gets persisted

Generated values never enter `UserDefaults`, files, logs, notifications, analytics, or crash annotations. Only preferences are stored. A generated value is held in process memory solely for the duration of the pending clipboard cleanup, and there is no network client anywhere in the app.

[SECURITY.md](SECURITY.md) documents the threat model, including what this design explicitly does *not* protect against.

## Architecture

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

The generator is isolated from everything else — no AppKit, no UI, no I/O — so the security-critical path can be audited and tested on its own.

## Testing

15 tests, covering the failure modes rather than the happy path:

| Area | What's asserted |
|---|---|
| Generator | Requested length and every enabled group represented; disabled groups never appear; ambiguous characters excluded; repeated generation differs |
| Generator (invalid input) | Out-of-range lengths, no enabled groups, and an empty custom symbol set all fail gracefully instead of producing a weak password |
| Clipboard | Timeout clears the password — but does **not** erase newer clipboard content, and neither does an explicit tracked clear |
| Settings | Preferences persist without generated values; invalid lengths are clamped; the last character class can't be disabled |
| Integration | Default shortcuts register in the app host; the bundle actually advertises the Service |

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project PasswordAnywhere.xcodeproj \
  -scheme PasswordAnywhere \
  -destination 'platform=macOS' \
  test
```

## Build and run

Requires macOS 14+ and Xcode 16+ (verified with Xcode 26.6). No package resolution step — there are no dependencies.

1. Open `PasswordAnywhere.xcodeproj`
2. Select the **PasswordAnywhere** scheme and **My Mac**
3. Press `⌘R` and look for the key icon in the menu bar

The Debug configuration uses ad-hoc local signing, so it builds and runs without an Apple Developer account. To keep it around, drag the built app into `/Applications` and enable **Launch at Login** from the menu.

For the Services integration specifically, the app must live in `/Applications` and be launched once, then enable **Generate Secure Password** under **System Settings › Keyboard › Keyboard Shortcuts › Services**.

### Controls

| Action | How |
|---|---|
| Generate & copy | `⌃⌥P`, or **Generate Password** in the menu |
| Generate & paste | `⌃⌥⇧P`, or **Generate & Paste** in the menu |
| Wipe the clipboard now | **Clear Clipboard** in the menu |
| Length, categories, presets, shortcuts | **Password Settings…** in the menu |

The menu shows the current length and preset inline, so you can confirm what you're about to generate without opening settings.

## Scope

Deliberately not a password manager, vault, browser autofill engine, or sync service. It generates a value and hands it back to your normal workflow; storing it is your password manager's job. Holding that line is what keeps the codebase small enough to audit.

## License

[MIT](LICENSE) — see [CONTRIBUTING.md](CONTRIBUTING.md) if you'd like to submit a change.
