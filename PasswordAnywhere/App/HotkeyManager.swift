import Carbon.HIToolbox
import Foundation

private let passwordAnywhereHotKeySignature: OSType = 0x50574159 // "PWAY"

private func passwordAnywhereHotKeyHandler(
    _ nextHandler: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let event, let userData else {
        return OSStatus(eventNotHandledErr)
    }

    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )

    guard status == noErr else {
        return status
    }

    let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
    DispatchQueue.main.async {
        manager.handle(identifier: hotKeyID.id)
    }
    return noErr
}

@MainActor
final class HotkeyManager {
    struct RegistrationStatuses: Equatable {
        let copy: OSStatus
        let paste: OSStatus
    }

    private(set) static var latestRegistrationStatuses: RegistrationStatuses?

    var onCopy: (() -> Void)?
    var onPaste: (() -> Void)?

    private var eventHandler: EventHandlerRef?
    private var copyHotKey: EventHotKeyRef?
    private var pasteHotKey: EventHotKeyRef?

    func register(
        copy: ShortcutConfiguration,
        paste: ShortcutConfiguration
    ) -> String? {
        installHandlerIfNeeded()
        unregisterHotKeys()

        let copyStatus = RegisterEventHotKey(
            copy.key.keyCode,
            copy.modifiers.carbonFlags,
            EventHotKeyID(signature: passwordAnywhereHotKeySignature, id: 1),
            GetApplicationEventTarget(),
            0,
            &copyHotKey
        )

        let pasteStatus = RegisterEventHotKey(
            paste.key.keyCode,
            paste.modifiers.carbonFlags,
            EventHotKeyID(signature: passwordAnywhereHotKeySignature, id: 2),
            GetApplicationEventTarget(),
            0,
            &pasteHotKey
        )

        Self.latestRegistrationStatuses = RegistrationStatuses(
            copy: copyStatus,
            paste: pasteStatus
        )

        var failures: [String] = []
        if copyStatus != noErr {
            failures.append("Copy shortcut \(copy.displayString) is unavailable")
        }
        if pasteStatus != noErr {
            failures.append("Paste shortcut \(paste.displayString) is unavailable")
        }
        return failures.isEmpty ? nil : failures.joined(separator: ". ") + "."
    }

    fileprivate func handle(identifier: UInt32) {
        switch identifier {
        case 1: onCopy?()
        case 2: onPaste?()
        default: break
        }
    }

    private func installHandlerIfNeeded() {
        guard eventHandler == nil else { return }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            passwordAnywhereHotKeyHandler,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )
    }

    private func unregisterHotKeys() {
        if let copyHotKey {
            UnregisterEventHotKey(copyHotKey)
            self.copyHotKey = nil
        }
        if let pasteHotKey {
            UnregisterEventHotKey(pasteHotKey)
            self.pasteHotKey = nil
        }
    }
}

private extension ShortcutModifiers {
    var carbonFlags: UInt32 {
        var flags: UInt32 = 0
        if contains(.control) { flags |= UInt32(controlKey) }
        if contains(.option) { flags |= UInt32(optionKey) }
        if contains(.shift) { flags |= UInt32(shiftKey) }
        if contains(.command) { flags |= UInt32(cmdKey) }
        return flags
    }
}
