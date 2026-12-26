import Carbon
import Observation

@MainActor @Observable
final class GlobalShortcut {
    static let labels = ["⌃⌥R", "⌃⇧R", "⌘⇧R", "⌃⌥C", "Off"]
    private(set) var selected = 4
    private(set) var problem: String?
    private var mouseKey: EventHotKeyRef?
    private(set) var mouseProblem: String?

    func enableMouseToggle(_ enabled: Bool) {
        if let mouseKey { UnregisterEventHotKey(mouseKey) }
        mouseKey = nil
        mouseProblem = nil
        guard enabled else { return }
        let id = EventHotKeyID(signature: 0x53454352, id: 2)
        if handler == nil || RegisterEventHotKey(UInt32(kVK_ANSI_M), UInt32(controlKey | optionKey),
                id, GetApplicationEventTarget(), 0, &mouseKey) != noErr {
            mouseProblem = "⌃⌥M is unavailable. Free the shortcut and restart tracking."
        }
    }

    private var key: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private weak var tracker: TrackerModel?

    // One registration for the application lifetime, independent of its windows.
    static let shared = GlobalShortcut()

    func attach(to tracker: TrackerModel) {
        self.tracker = tracker
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        let result = InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var id = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                    EventParamType(typeEventHotKeyID), nil,
                                    MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr,
                  id.signature == 0x53454352, (id.id == 1 || id.id == 2) else { return OSStatus(eventNotHandledErr) }
            let action = id.id
            Task { @MainActor in
                if action == 1 { GlobalShortcut.shared.tracker?.recenter() }
                else { GlobalShortcut.shared.tracker?.toggleMouse() }
            }
            return noErr
        }, 1, &spec, nil, &handler)
        guard result == noErr else {
            problem = "Global shortcut unavailable. Use Recenter in the menu bar."
            return
        }
        let saved = UserDefaults.standard.object(forKey: "shortcut") as? Int
            ?? UserDefaults.standard.persistentDomain(forName: "io.github.Hank0101Chen.SonyHeadTrackerETS2")?["shortcut"] as? Int
            ?? UserDefaults.standard.persistentDomain(forName: "io.github.sony-head-tracker.ets2-companion")?["shortcut"] as? Int
            ?? 0
        select(Self.labels.indices.contains(saved) ? saved : 0)
    }

    func select(_ index: Int) {
        guard handler != nil, Self.labels.indices.contains(index) else { return }
        if let key { UnregisterEventHotKey(key) }
        key = nil
        selected = 4
        problem = nil
        if index != 4 {
            let keys = [kVK_ANSI_R, kVK_ANSI_R, kVK_ANSI_R, kVK_ANSI_C]
            let modifiers = [controlKey | optionKey, controlKey | shiftKey,
                             cmdKey | shiftKey, controlKey | optionKey]
            let id = EventHotKeyID(signature: 0x53454352, id: 1)
            guard RegisterEventHotKey(UInt32(keys[index]), UInt32(modifiers[index]), id,
                                      GetApplicationEventTarget(), 0, &key) == noErr else {
                problem = "Shortcut in use. Close the old tracker or choose another shortcut."
                return
            }
        }
        selected = index
        UserDefaults.standard.set(index, forKey: "shortcut")
    }
}
