import AppKit
import Carbon.HIToolbox

// MARK: - HotKey
// Uses Carbon RegisterEventHotKey — no external dependencies, works on Big Sur.

final class HotKey {
    static let shared = HotKey()
    private init() {}

    var onPress: (() -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?

    // kVK_ANSI_V = 9, cmdKey = 256, shiftKey = 512
    func register(keyCode: UInt32 = 9,
                  modifiers: UInt32 = UInt32(cmdKey | shiftKey)) {
        unregister()

        // 1. Register the hot key
        var hkID = EventHotKeyID()
        hkID.signature = OSType(0x50424152) // 'PBAR'
        hkID.id = 1
        RegisterEventHotKey(keyCode, modifiers, hkID,
                            GetApplicationEventTarget(), 0, &hotKeyRef)

        // 2. Install handler
        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind:  UInt32(kEventHotKeyPressed)
        )

        // Use a C-compatible callback (no captures of self — use the singleton)
        let callback: EventHandlerUPP = { _, inEvent, _ -> OSStatus in
            var pressedID = EventHotKeyID()
            GetEventParameter(
                inEvent,
                EventParamName(kEventParamDirectObject),   // UInt32
                EventParamType(typeEventHotKeyID),         // UInt32
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &pressedID
            )
            if pressedID.id == 1 {
                DispatchQueue.main.async { HotKey.shared.onPress?() }
            }
            return noErr
        }

        InstallEventHandler(GetApplicationEventTarget(),
                            callback, 1, &spec, nil, &handlerRef)
    }

    func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        if let ref = handlerRef {
            RemoveEventHandler(ref)
            handlerRef = nil
        }
    }
}
