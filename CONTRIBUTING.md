# Contributing to Password Anywhere

Thanks for helping keep password generation fast, native, and trustworthy.

## Before you start

- Keep Version 1 focused. Password vaults, history, sync, accounts, browser autofill, and cloud services are out of scope.
- Prefer Swift, SwiftUI, AppKit, and public Apple APIs.
- Avoid third-party dependencies unless the benefit clearly outweighs the audit and maintenance cost.
- Do not log, persist, display in notifications, or transmit generated passwords.
- Do not weaken or bypass macOS permission systems.

For a security vulnerability, follow [SECURITY.md](SECURITY.md) instead of opening a public issue.

## Development setup

1. Install the current stable Xcode.
2. Open `PasswordAnywhere.xcodeproj`.
3. Build the **PasswordAnywhere** scheme for **My Mac**.
4. Run all tests with **Product › Test** before submitting a change.

Command-line test:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project PasswordAnywhere.xcodeproj \
  -scheme PasswordAnywhere \
  -destination 'platform=macOS' \
  test
```

## Pull requests

A good pull request:

- explains the user-visible behavior and security impact
- stays small enough to audit
- adds or updates tests for behavior changes
- includes manual verification steps for menu-bar, Services, clipboard, or Accessibility behavior
- uses only public, documented macOS APIs
- updates README or security notes when permissions or limitations change

Generator changes must test requested length, enabled-category representation, exclusion behavior, invalid policies, and repeated generation. Clipboard changes must test both cleanup and preservation of newer user content.

## Style

- Favor plain, direct Swift over unnecessary abstraction.
- Keep security-sensitive code isolated and commented where the reasoning is not obvious.
- Treat errors as user-visible states without including the generated value.
- Persist preferences only, never generated output.
