import SwiftUI

struct ContentView: View {
    let tracker: TrackerModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ConnectionHeaderView(tracker: tracker)
                HStack {
                    Picker("Output", selection: Binding(get: { tracker.output }, set: { tracker.selectOutput($0) })) {
                        Text("Mouse Look").tag(TrackerModel.Output.mouse)
                        Text("OpenTrack UDP").tag(TrackerModel.Output.udp)
                    }
                    .pickerStyle(.segmented)
                    .disabled(tracker.isRunning)
                    .help("Stop tracking to change outputs.")
                    Spacer(minLength: 32)
                    ShortcutPicker()
                }
                if tracker.output == .mouse {
                    CameraPanel(camera: tracker.camera)
                } else {
                    OutputStatusView(basePort: tracker.udpPort, packetsPerSecond: tracker.packetsPerSecond)
                }
                OrientationReadoutView(tracker: tracker)
                TelemetryGraphView(history: tracker.history)
                DisclosureGroup("Device details") {
                    DeviceInspectorView(
                        gyroscope: tracker.gyroscope,
                        accelerometer: tracker.accelerometer,
                        diagnosticsText: tracker.diagnosticsText
                    )
                }
            }
            .padding(20)
        }
    }
}
