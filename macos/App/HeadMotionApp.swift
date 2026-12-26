import SwiftUI

@main
struct HeadMotionApp: App {
    @State private var tracker = TrackerModel()

    var body: some Scene {
        Window("HeadMotion", id: "tracker") {
            ContentView(tracker: tracker)
                .frame(minWidth: 760, minHeight: 560)
                .onAppear { GlobalShortcut.shared.attach(to: tracker) }
        }
        .defaultSize(width: 830, height: 760)
        .commands {
            CommandMenu("Tracking") {
                Button("Recenter") { tracker.recenter() }
                    .keyboardShortcut("r", modifiers: .command)
                    .disabled(!tracker.isRunning)
            }
        }
        MenuBarExtra("HeadMotion", systemImage: tracker.isRunning ? "headphones.circle.fill" : "headphones") {
            TrackingMenu(tracker: tracker)
        }
        Settings {
            SettingsView(tracker: tracker)
                .frame(width: 480, height: 440)
        }
    }
}

private struct TrackingMenu: View {
    @Environment(\.openWindow) private var openWindow
    let tracker: TrackerModel

    var body: some View {
        Button("Show HeadMotion") {
            openWindow(id: "tracker")
            NSApp.activate(ignoringOtherApps: true)
        }
        Button(tracker.isRunning ? "Stop tracking" : "Start tracking") {
            if tracker.isRunning { tracker.stop() } else { tracker.start() }
        }
        if let name = tracker.camera.targetName {
            Button("Pause mouse look · " + name) { tracker.camera.pause() }
        }
        Button("Recenter") { tracker.recenter() }.disabled(!tracker.isRunning)
        ShortcutPicker()
        Divider()
        SettingsLink()
        Button("Quit HeadMotion") {
            tracker.stop()
            NSApp.terminate(nil)
        }
    }
}

struct ShortcutPicker: View {
    private let shortcut = GlobalShortcut.shared

    var body: some View {
        Picker("Global recenter", selection: Binding(get: { shortcut.selected }, set: { shortcut.select($0) })) {
            ForEach(GlobalShortcut.labels.indices, id: \.self) { index in
                Text(GlobalShortcut.labels[index]).tag(index)
            }
        }
        if let problem = shortcut.problem {
            Text(problem).foregroundStyle(.orange).font(.caption)
        }
    }
}
