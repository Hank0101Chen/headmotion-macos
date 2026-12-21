import SwiftUI
import UniformTypeIdentifiers

struct ETS2Panel: View {
    @State private var showSetup = false

    var body: some View {
        HStack(spacing: 16) {
            Label("Euro Truck Simulator 2", systemImage: "truck.box").font(.headline)
            Spacer()
            ShortcutPicker().fixedSize(horizontal: false, vertical: true)
            Button("Game setup…") { showSetup = true }
        }
        .sheet(isPresented: $showSetup) { GameSetup() }
    }
}

private struct GameSetup: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("gamePath") private var game = ""
    @AppStorage("controlsPath") private var controls = ""
    @State private var busy = false
    @State private var result = ""
    @State private var confirmRemoval = false

    private static let support = FileManager.default.homeDirectoryForCurrentUser
        .appending(path: "Library/Application Support")
    private static let profiles = support.appending(path: "Euro Truck Simulator 2")

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Euro Truck Simulator 2").font(.title2.bold())
            Text("Quit ETS2 first. Setup installs the bundled plugin in the game and updates four TrackIR bindings. A backup is kept beside your profile.")
            GroupBox {
                pathRow("Game app", path: game, empty: "Choose Euro Truck Simulator 2.app", app: true)
                Divider()
                pathRow("Profile", path: controls, empty: "Choose one profile’s controls_osx.sii", app: false)
            }
            if !result.isEmpty {
                ScrollView {
                    Text(result).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                }.frame(height: 86)
            }
            HStack {
                Button("Remove plugin…", role: .destructive) { confirmRemoval = true }
                    .disabled(!ready)
                Spacer()
                if busy { ProgressView().controlSize(.small) }
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Install / Update") { run(remove: false) }
                    .buttonStyle(.borderedProminent).disabled(!ready)
            }
        }
        .padding(24).frame(width: 600)
        .disabled(busy).interactiveDismissDisabled(busy)
        .onAppear { discover() }
        .alert("Remove the ETS2 plugin?", isPresented: $confirmRemoval) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) { run(remove: true) }
        } message: {
            Text("This removes the game-wide plugin and resets the selected profile’s four TrackIR bindings to their defaults. Your backup is kept.")
        }
    }

    private var ready: Bool {
        !game.isEmpty && !controls.isEmpty && URL(filePath: controls).lastPathComponent == "controls_osx.sii"
    }

    private func pathRow(_ title: String, path: String, empty: String, app: Bool) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title).bold()
                Text(path.isEmpty ? empty : path).font(.callout).foregroundStyle(.secondary)
                    .lineLimit(2).truncationMode(.middle).help(path)
            }
            Spacer()
            Button("Choose…") {
                let panel = NSOpenPanel()
                panel.canChooseDirectories = false
                panel.directoryURL = app ? Self.support.appending(path: "Steam/steamapps/common") : Self.profiles
                if app { panel.allowedContentTypes = [.applicationBundle] }
                guard panel.runModal() == .OK, let url = panel.url else { return }
                if app { game = url.path }
                else if url.lastPathComponent == "controls_osx.sii" { controls = url.path }
                else { result = "Select the controls_osx.sii file inside your ETS2 profile."; return }
                result = ""
            }
        }.padding(6)
    }

    private func discover() {
        let fm = FileManager.default
        if game.isEmpty || !fm.fileExists(atPath: game) {
            let steam = Self.support.appending(path: "Steam")
            var libraries = [steam]
            if let vdf = try? String(contentsOf: steam.appending(path: "steamapps/libraryfolders.vdf"),
                                     encoding: .utf8) {
                for line in vdf.split(whereSeparator: { $0.isNewline }) {
                    let fields = line.components(separatedBy: "\"")
                    guard fields.count >= 4, fields[1] == "path", fields[3].hasPrefix("/") else { continue }
                    libraries.append(URL(filePath: fields[3]))
                }
            }
            for library in libraries {
                let app = library.appending(path: "steamapps/common/Euro Truck Simulator 2/Euro Truck Simulator 2.app")
                if fm.isExecutableFile(atPath: app.appending(path: "Contents/MacOS/eurotrucks2").path) {
                    game = app.path
                    break
                }
            }
        }
        guard controls.isEmpty else { return }
        var paths: [String] = []
        for root in ["profiles", "steam_profiles"] {
            let directory = Self.profiles.appending(path: root)
            let folders = try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            for folder in folders ?? [] {
                let file = folder.appending(path: "controls_osx.sii")
                if fm.fileExists(atPath: file.path) { paths.append(file.path) }
            }
        }
        if paths.count == 1 { controls = paths[0] }
    }

    private func run(remove: Bool) {
        let gamePath = game, profile = controls
        busy = true
        result = ""
        Task {
            result = await Task.detached {
                Self.install(game: gamePath, profile: profile, remove: remove)
            }.value
            busy = false
        }
    }

    nonisolated private static func install(game: String, profile: String, remove: Bool) -> String {
        guard let root = Bundle.main.resourceURL?.appending(path: "ETS2") else {
            return "Missing app resources. Reinstall Sony Head Tracker ETS2."
        }
        let process = Process()
        process.executableURL = URL(filePath: "/bin/bash")
        process.arguments = [root.appending(path: "script/install_ets2_plugin.sh").path,
                             "--skip-build", "--build-dir", root.appending(path: "bin").path,
                             "--game-app", game, "--controls", profile] + (remove ? ["--uninstall"] : [])
        let output = Pipe()
        process.standardOutput = output
        process.standardError = output
        do {
            try process.run()
            let data = output.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            if process.terminationStatus == 0 {
                return remove ? "Plugin removed. Profile backup retained."
                    : "Plugin installed. Start tracking here, then launch ETS2 with this profile."
            }
            return "Setup failed. " + String(decoding: data, as: UTF8.self)
        } catch { return error.localizedDescription }
    }
}
