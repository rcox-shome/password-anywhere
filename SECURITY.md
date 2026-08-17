# Security Policy

Security is the defining requirement of Password Anywhere.

## Reporting a vulnerability

Please do not disclose a suspected vulnerability in a public issue.

Use the repository's private vulnerability-reporting or security-advisory feature when available. If the repository does not expose a private channel, contact a maintainer privately and ask for a secure reporting address without including exploit details in the first message.

Include:

- affected version or commit
- macOS and hardware version
- concise reproduction steps
- expected and observed behavior
- security impact
- a suggested fix, if you have one

Maintainers should acknowledge a complete report promptly, validate it privately, prepare a fix and regression test, and coordinate disclosure with the reporter.

## Current security boundaries

Password Anywhere:

- creates passwords with `SecRandomCopyBytes`
- uses rejection sampling rather than biased modulo mapping
- never writes generated passwords to disk or `UserDefaults`
- never intentionally logs or transmits generated passwords
- keeps no password history
- does not read keystrokes or focused-field contents
- checks that its generated value is still current before clipboard cleanup
- requires the normal macOS Accessibility approval before posting Command-V

Generation preferences are intentionally persisted. A generated value is held temporarily in process memory when needed to protect newer clipboard contents from cleanup.

## Threat model and limitations

Password Anywhere does not protect a generated value from software that already has permission to read the system clipboard, inspect this process's memory, capture the screen, or control the Mac. Clipboard contents may also participate in Apple platform clipboard-sharing features configured by the user. Use the shortest practical cleanup interval and follow the security guidance of the destination password manager or website.

The project does not claim that every website accepts every generated symbol. Use Website Friendly or Alphanumeric only when a site rejects the default policy.

Accessibility permission is powerful. Review the source and distribute signed, reproducible builds. The app uses that permission only to post Command-V after an explicit Generate & Paste action.

## Release checklist

Before a release:

1. Run the full unit test suite.
2. Run Xcode's static analyzer.
3. Search for logging, persistence, and network APIs introduced by the change.
4. Confirm generated values never appear in UI notifications or errors.
5. Verify clipboard replacement races manually.
6. Verify copy-only behavior with Accessibility permission removed.
7. Review new entitlements and `Info.plist` permission declarations.
8. Sign and notarize the release using the maintainer's Apple Developer identity.
