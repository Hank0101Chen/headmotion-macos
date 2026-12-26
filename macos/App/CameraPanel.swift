import SwiftUI

struct CameraPanel: View {
    @Bindable var camera: GameCamera
    @Environment(\.scenePhase) private var phase

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(camera.targetName ?? "Mouse look paused",
                      systemImage: camera.targetName == nil ? "pause.circle" : "scope")
                    .font(.headline)
                Spacer()
                if camera.targetName != nil {
                    Button("Pause") { camera.pause() }
                } else if !camera.permission {
                    Button("Allow Accessibility…") { camera.requestPermission() }
                }
            }
            if let problem = GlobalShortcut.shared.mouseProblem ?? camera.message {
                Text(problem).foregroundStyle(.orange)
            } else {
                Text("Start tracking, face forward in the game and press ⌃⌥M to play or pause. Switching apps pauses control.")
                    .foregroundStyle(.secondary)
            }
            Picker("Camera", selection: $camera.settings.style) {
                ForEach(CameraStyle.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.pickerStyle(.segmented)
            Text(camera.settings.style.hint).font(.callout).foregroundStyle(.secondary)
            Grid(horizontalSpacing: 16, verticalSpacing: 8) {
                GridRow {
                    Text("Horizontal")
                    Slider(value: $camera.settings.horizontal, in: 1...60, step: 1)
                        .accessibilityLabel("Horizontal sensitivity")
                    Text("\(Int(camera.settings.horizontal))").monospacedDigit()
                    Toggle("Invert X", isOn: $camera.settings.flipX)
                }
                GridRow {
                    Text("Vertical")
                    Slider(value: $camera.settings.vertical, in: 1...60, step: 1)
                        .accessibilityLabel("Vertical sensitivity")
                    Text("\(Int(camera.settings.vertical))").monospacedDigit()
                    Toggle("Invert Y", isOn: $camera.settings.flipY)
                }
                GridRow {
                    Text("Dead zone")
                    Slider(value: $camera.settings.deadZone, in: 0...10, step: 0.5)
                        .accessibilityLabel("Dead zone in degrees")
                    Text("\(camera.settings.deadZone, specifier: "%.1f")°").monospacedDigit()
                    Button("Reset") { camera.settings = LookSettings() }
                }
            }
        }
        .padding()
        .background(.quaternary, in: .rect(cornerRadius: 12))
        .onAppear { camera.refreshPermission() }
        .onChange(of: phase) { if phase == .active { camera.refreshPermission() } }
    }
}
