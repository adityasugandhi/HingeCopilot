import Foundation
import Carbon
import AppKit

class HotkeyMonitor: ObservableObject {
    static let shared = HotkeyMonitor()

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    @Published var isEnabled: Bool = false

    // Callback closure to execute when hotkey is pressed
    var onHotkeyPressed: (() async -> Void)?

    private init() {}

    // MARK: - Start Monitoring

    func startMonitoring(onHotkeyPressed: @escaping () async -> Void) {
        self.onHotkeyPressed = onHotkeyPressed

        // Check for accessibility permissions
        if !PermissionsManager.shared.hasAccessibilityPermission() {
            Logger.shared.log("Accessibility permission required for hotkey monitoring", emoji: "⚠️")
            return
        }

        let eventMask = (1 << CGEventType.keyDown.rawValue)

        guard let eventTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
                return HotkeyMonitor.handleEvent(proxy: proxy, type: type, event: event, refcon: refcon)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            Logger.shared.log("Failed to create event tap for hotkey monitoring", emoji: "❌")
            return
        }

        self.eventTap = eventTap

        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: eventTap, enable: true)

        isEnabled = true
        Logger.shared.log("Hotkey monitoring started (⌥⌘H)", emoji: "🎹")
    }

    // MARK: - Stop Monitoring

    func stopMonitoring() {
        if let eventTap = eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
            self.eventTap = nil
            self.runLoopSource = nil
        }

        isEnabled = false
        Logger.shared.log("Hotkey monitoring stopped", emoji: "🛑")
    }

    // MARK: - Event Handler

    private static func handleEvent(
        proxy: CGEventTapProxy,
        type: CGEventType,
        event: CGEvent,
        refcon: UnsafeMutableRawPointer?
    ) -> Unmanaged<CGEvent>? {
        guard let refcon = refcon else {
            return Unmanaged.passRetained(event)
        }

        let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(refcon).takeUnretainedValue()

        // Check if it's Option+Command+H
        if type == .keyDown {
            let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
            let flags = event.flags

            // H key code is 4
            // Check for Option (NSEvent.ModifierFlags.option) and Command (NSEvent.ModifierFlags.command)
            let hasOption = flags.contains(.maskAlternate)
            let hasCommand = flags.contains(.maskCommand)

            if keyCode == 4 && hasOption && hasCommand {
                Logger.shared.log("Hotkey detected: ⌥⌘H", emoji: "🔥")

                // Execute the callback asynchronously
                if let callback = monitor.onHotkeyPressed {
                    Task { @MainActor in
                        await callback()
                    }
                }

                // Consume the event (don't pass it on)
                return nil
            }
        }

        // Pass through other events
        return Unmanaged.passRetained(event)
    }

    deinit {
        stopMonitoring()
    }
}

// MARK: - Alternative Hotkey Implementation (Using Carbon)

class CarbonHotkeyMonitor {
    static let shared = CarbonHotkeyMonitor()

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    var onHotkeyPressed: (() async -> Void)?

    private init() {}

    func register(onHotkeyPressed: @escaping () async -> Void) {
        self.onHotkeyPressed = onHotkeyPressed

        let signature: FourCharCode = 0x68636F70 // 'hcop' in hex
        var hotKeyID = EventHotKeyID(signature: signature, id: 1)
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))

        let callback: EventHandlerUPP = { (nextHandler, theEvent, userData) -> OSStatus in
            Logger.shared.log("Carbon hotkey pressed", emoji: "🔥")

            if let userData = userData {
                let monitor = Unmanaged<CarbonHotkeyMonitor>.fromOpaque(userData).takeUnretainedValue()
                if let callback = monitor.onHotkeyPressed {
                    Task { @MainActor in
                        await callback()
                    }
                }
            }

            return noErr
        }

        var handler: EventHandlerRef?
        InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &handler
        )
        self.eventHandler = handler

        // Register Escape key (keycode 53) - no modifiers needed for emergency stop
        let status = RegisterEventHotKey(
            UInt32(kVK_Escape),
            0, // No modifiers - just Escape key
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if status == noErr {
            Logger.shared.log("Emergency stop hotkey registered (Escape ⎋)", emoji: "✅")
        } else {
            Logger.shared.log("Failed to register emergency stop hotkey", emoji: "❌")
        }
    }

    func unregister() {
        if let hotKeyRef = hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }

        if let eventHandler = eventHandler {
            RemoveEventHandler(eventHandler)
            self.eventHandler = nil
        }

        Logger.shared.log("Carbon hotkey unregistered", emoji: "🛑")
    }

    deinit {
        unregister()
    }
}
