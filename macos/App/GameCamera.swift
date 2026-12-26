import AppKit
import ApplicationServices
import Observation

@Observable @MainActor
final class GameCamera {
    private(set) var targetName: String?
    private(set) var permission = AXIsProcessTrusted()
    private(set) var message: String?
    @ObservationIgnored private var look = MouseLook()
    @ObservationIgnored private var watchdog: Task<Void, Never>?
    @ObservationIgnored private var latestTime = -Double.infinity
    private static let settingsKey = "mouseLook.settings"
    var settings: LookSettings {
        didSet {
            pause()
            if let data = try? JSONEncoder().encode(settings) {
                UserDefaults.standard.set(data, forKey: Self.settingsKey)
            }
        }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.settingsKey),
           let stored = try? JSONDecoder().decode(LookSettings.self, from: data), stored.valid {
            settings = stored
        } else { settings = LookSettings() }
    }

    func refreshPermission() {
        permission = AXIsProcessTrusted()
        if !permission { pause() }
    }

    func requestPermission() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        permission = AXIsProcessTrustedWithOptions(options)
        if !permission, let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func pause(_ reason: String? = nil) {
        watchdog?.cancel()
        watchdog = nil
        targetName = nil
        look.pause()
        message = reason
    }

    func toggle() {
        if targetName != nil { pause(); return }
        refreshPermission()
        guard permission else { message = "Allow Accessibility in HeadMotion first."; return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - latestTime < MouseLook.timeout else {
            message = "Wait for live angles, then press ⌃⌥M in the game."
            return
        }
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.activationPolicy == .regular, app.processIdentifier != getpid(),
              app.bundleIdentifier != "com.apple.finder" else {
            message = "Switch to the game before pressing ⌃⌥M."
            return
        }
        message = nil
        targetName = app.localizedName ?? "Game"
        look.arm(pid: app.processIdentifier, now: now)
        watchdog = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
                guard let self, self.validate() else { return }
            }
        }
    }

    private func validate() -> Bool {
        let trusted = AXIsProcessTrusted()
        if permission != trusted { permission = trusted }
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        if look.validate(frontPID: pid, now: ProcessInfo.processInfo.systemUptime, allowed: permission) { return true }
        pause()
        return false
    }

    func recenter(at time: Double) {
        if let pid = look.target {
            look.arm(pid: pid, now: time)
        }
    }

    func update(yaw: Double, pitch: Double, reset: UInt8, time: Double) {
        guard time > latestTime else { return }
        latestTime = time
        guard targetName != nil, validate() else { return }
        guard ProcessInfo.processInfo.systemUptime - time < 0.1 else { pause(); return }
        guard let delta = look.sample(yaw: yaw, pitch: pitch, reset: reset, at: time, settings: settings) else {
            if look.target == nil { pause() }
            return
        }
        guard let origin = CGEvent(source: nil)?.location,
              let event = delta.event(at: origin,
                  leftDown: CGEventSource.buttonState(.combinedSessionState, button: .left),
                  rightDown: CGEventSource.buttonState(.combinedSessionState, button: .right)) else {
            pause("Could not create a mouse event.")
            return
        }
        event.post(tap: .cghidEventTap)
    }
}
