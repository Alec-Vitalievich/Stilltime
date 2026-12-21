import SwiftUI
import UniformTypeIdentifiers

private let blue = Color(red: 0.12, green: 0.42, blue: 0.94)
private let card = Color(nsColor: .controlBackgroundColor)
private let line = Color.primary.opacity(0.09)
private let subtle = Color.primary.opacity(0.045)

private extension View {
    func panel() -> some View {
        padding(20)
            .background(card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(line, lineWidth: 1))
            .shadow(color: .black.opacity(0.035), radius: 3, y: 2)
    }
}

private struct ActionStyle: ButtonStyle {
    var primary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 15).frame(height: 34)
            .background(primary ? blue : card, in: Capsule())
            .foregroundStyle(primary ? Color.white : Color.primary)
            .overlay(Capsule().stroke(line))
            .shadow(color: .black.opacity(0.055), radius: 2, y: 1)
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}

private struct Choice: View {
    let text: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(.system(size: 13, weight: .medium))
                .frame(maxWidth: .infinity).frame(height: 27)
                .background(selected ? card : .clear, in: RoundedRectangle(cornerRadius: 7))
                .shadow(color: .black.opacity(selected ? 0.09 : 0), radius: 2, y: 1)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct Pair: View {
    let first: String
    let second: String
    @Binding var useSecond: Bool
    var body: some View {
        HStack(spacing: 0) {
            Choice(text: first, selected: !useSecond) { useSecond = false }
            Choice(text: second, selected: useSecond) { useSecond = true }
        }.padding(3).background(Color.primary.opacity(0.075), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct ClockPanel: View {
    @Binding var style: Style
    let colors = [0xFFFFFF, 0x1A1C25, 0xFFE1B3, 0xFFB9C7, 0xCCB8FF, 0xA7DBFF, 0xA4EDD7]
    let names = ["White", "Ink", "Honey", "Rose", "Lilac", "Sky", "Mint"]
    let positions = ["Top left", "Top center", "Top right", "Center left", "Center", "Center right",
                     "Bottom left", "Bottom center", "Bottom right"]

    var custom: Binding<Color> {
        Binding(get: { Color(nsColor: Style.color(style.rgb)) }, set: { value in
            if let c = NSColor(value).usingColorSpace(.sRGB) {
                style.rgb = Int((c.redComponent * 255).rounded()) * 65536
                          + Int((c.greenComponent * 255).rounded()) * 256
                          + Int((c.blueComponent * 255).rounded())
            }
        })
    }

    var faces: some View {
        HStack(spacing: 8) {
            ForEach(Face.allCases, id: \.self) { face in
                let active = face == style.face
                Button { style.face = face } label: {
                    VStack(spacing: 4) {
                        Text("12").font(Font(face.font(25))).frame(height: 30)
                        Text(face.rawValue).font(.system(size: 11, weight: .medium))
                    }
                    .frame(maxWidth: .infinity).frame(height: 65)
                    .background(active ? blue.opacity(0.09) : subtle, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? blue : .clear, lineWidth: 1.5))
                    .foregroundStyle(active ? blue : Color.primary)
                }.buttonStyle(.plain).accessibilityLabel(face.rawValue).accessibilityAddTraits(active ? .isSelected : [])
            }
        }
    }

    var swatches: some View {
        HStack(spacing: 0) {
            ForEach(colors.indices, id: \.self) { index in
                let rgb = colors[index]
                Button { style.rgb = rgb } label: {
                    Circle().fill(Color(nsColor: Style.color(rgb))).frame(width: 23, height: 23)
                        .overlay(Circle().stroke(Color.black.opacity(0.13)))
                        .padding(3)
                        .overlay(Circle().stroke(style.rgb == rgb ? blue : .clear, lineWidth: 2))
                }.buttonStyle(.plain).help(names[index]).accessibilityLabel(names[index])
                .accessibilityAddTraits(style.rgb == rgb ? .isSelected : [])
                Spacer(minLength: 0)
            }
            ColorPicker("Custom color", selection: custom, supportsOpacity: false).labelsHidden()
                .frame(width: 32).help("Custom color")
        }
    }

    var locator: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("Position").fontWeight(.medium)
                Text(positions[style.position]).foregroundStyle(.secondary).font(.system(size: 12))
            }
            Spacer()
            VStack(spacing: 0) {
                ForEach(0..<3) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<3) { col in
                            let i = row * 3 + col
                            let active = style.position == i
                            Button { style.position = i } label: {
                                Circle().fill(active ? blue : Color.secondary.opacity(0.48))
                                    .frame(width: active ? 11 : 6, height: active ? 11 : 6)
                                    .frame(width: 37, height: 23).contentShape(Rectangle())
                            }.buttonStyle(.plain).help(positions[i]).accessibilityLabel(positions[i])
                            .accessibilityAddTraits(active ? .isSelected : [])
                        }
                    }
                }
            }.padding(4).background(subtle, in: RoundedRectangle(cornerRadius: 11))
             .overlay(RoundedRectangle(cornerRadius: 11).stroke(line))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label("Clock", systemImage: "clock").font(.system(size: 17, weight: .semibold))
                Spacer()
                Toggle("Show clock", isOn: $style.clock).labelsHidden()
            }
            VStack(alignment: .leading, spacing: 0) {
                Pair(first: "12-hour", second: "24-hour", useSecond: $style.military)
                Spacer()
                HStack { Text("Show seconds"); Spacer(); Toggle("Show seconds", isOn: $style.seconds).labelsHidden() }
                Spacer()
                HStack { Text("Show date"); Spacer(); Toggle("Show date", isOn: $style.date).labelsHidden() }
                Spacer()
                Divider()
                Spacer()
                Text("Typeface").fontWeight(.medium)
                faces.padding(.top, 10)
                Spacer()
                HStack(spacing: 12) {
                    Text("Size").fontWeight(.medium)
                    Spacer(minLength: 4)
                    Text("A").font(.system(size: 11)).foregroundStyle(.secondary)
                    Slider(value: $style.size, in: 0.10...0.34).frame(width: 145).accessibilityLabel("Clock size")
                    Text("A").font(.system(size: 20)).foregroundStyle(.secondary)
                }
                Spacer()
                Text("Color").fontWeight(.medium)
                swatches.padding(.top, 10)
                Spacer()
                Divider()
                Spacer()
                locator
            }.disabled(!style.clock).opacity(style.clock ? 1 : 0.4)
        }
        .toggleStyle(.switch).panel()
    }
}

struct Editor: View {
    @State var scene: Scene
    @State var installed: Bool
    @State private var saving = false
    @State private var loading = false
    @State private var hovered = false
    @State private var message: Notice?
    @State private var saved = false

    enum Notice: String, Identifiable {
        case instructions, installed, error
        var id: String { rawValue }
    }
    @State private var errorText = ""

    func choosePhoto() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.prompt = "Choose Image"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.begin { result in
            if result == .OK, let url = panel.url { load(url) }
        }
    }

    func load(_ url: URL) {
        guard !loading && !saving else { return }
        loading = true
        Task { @MainActor in
            defer { loading = false }
            do {
                let image = try await Task.detached { try Scene.readImage(url) }.value
                scene = Scene(style: scene.style, photo: image)
                scene.style.name = url.lastPathComponent
                saved = false
            } catch {
                errorText = "Choose a readable image such as a JPEG, PNG or HEIC file."
                message = .error
            }
        }
    }

    func install() {
        saving = true
        let snapshot = scene
        Task { @MainActor in
            defer { saving = false }
            do {
                try await Task.detached { try Installer.install(snapshot) }.value
                saved = true
                if !installed { message = .installed }
                installed = true
            } catch {
                errorText = error.localizedDescription
                message = .error
            }
        }
    }

    var header: some View {
        HStack(spacing: 10) {
            Text("Stilltime").font(.system(size: 21, weight: .bold, design: .rounded))
            Spacer()
            if saved {
                Label("Saved", systemImage: "checkmark.circle.fill").foregroundStyle(.secondary).padding(.trailing, 5)
            }
            Button { message = .instructions } label: {
                Image(systemName: "questionmark.circle").font(.system(size: 18)).foregroundStyle(.secondary)
            }.buttonStyle(.plain).help("How to use Stilltime").padding(.trailing, 5)
            Button { FullScreen.shared.show(scene) } label: {
                Label("Preview", systemImage: "arrow.up.left.and.arrow.down.right")
            }.buttonStyle(ActionStyle()).keyboardShortcut("p").help("Show full screen. Move the pointer or press any key to exit.")
            Button(action: install) {
                Text(saving ? "Saving…" : (installed ? "Save Changes" : "Install Screen Saver"))
            }.buttonStyle(ActionStyle(primary: true)).keyboardShortcut("s")
        }.padding(.leading, 66).frame(height: 60)
    }

    var backdrop: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(decorative: scene.photo, scale: 1).resizable().scaledToFill()
                    .frame(width: 62, height: 44).clipShape(RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Background").font(.system(size: 16, weight: .semibold))
                    Text(scene.style.name).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: choosePhoto) {
                    Label("Choose Image…", systemImage: "photo")
                }.buttonStyle(ActionStyle()).keyboardShortcut("o")
            }
            Spacer()
            Divider()
            Spacer()
            HStack(spacing: 12) {
                Text("Scale").fontWeight(.medium)
                Pair(first: "Fit", second: "Fill", useSecond: $scene.style.fill).frame(width: 145)
                Spacer()
                Text("Dim").fontWeight(.medium)
                Slider(value: $scene.style.dim, in: 0...0.9, step: 0.01).frame(width: 148).accessibilityLabel("Dim image")
                Text(scene.style.dim.formatted(.percent.precision(.fractionLength(0))))
                    .monospacedDigit().foregroundStyle(.secondary).frame(width: 37, alignment: .trailing)
            }
        }.panel()
    }

    var body: some View {
        VStack(spacing: 6) {
            header
            HStack(spacing: 18) {
                VStack(spacing: 16) {
                    LiveView(scene: scene)
                        .frame(width: 624, height: 390)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(hovered ? blue : line, lineWidth: hovered ? 4 : 1))
                        .overlay { if loading { ProgressView().padding().background(.regularMaterial, in: Circle()) } }
                        .dropDestination(for: URL.self) { files, _ in
                            guard let url = files.first, url.isFileURL else { return false }
                            load(url)
                            return true
                        } isTargeted: { hovered = $0 }
                        .help("Drop an image here or use Choose Image")
                    backdrop
                }.frame(width: 624)
                ClockPanel(style: $scene.style).frame(width: 316)
            }.frame(height: 562)
        }
        .font(.system(size: 14)).tint(blue)
        .padding(.horizontal, 20).padding(.bottom, 20)
        .background(Color(nsColor: .windowBackgroundColor))
        .disabled(saving || loading)
        .onChange(of: scene.style) { saved = false }
        .alert(item: $message) { notice in
            if notice == .error {
                return Alert(title: Text("Something went wrong"), message: Text(errorText))
            }
            let guide = "Choose an image or drop one on the preview. Install the saver, then select Stilltime in System Settings. Use Save Changes after edits."
            let path = if #available(macOS 26, *) { "Wallpaper → Screen Saver → Custom → Other" } else { "Screen Saver → Other" }
            let steps = "In System Settings, go to \(path) and select Stilltime. Set the idle time under Lock Screen. You can then quit Stilltime."
            return Alert(title: Text(notice == .installed ? "Stilltime is installed" : "Using Stilltime"),
                         message: Text((notice == .instructions ? guide + "\n\n" : "") + steps),
                         primaryButton: .default(Text("Open System Settings")) {
                            let pane = if #available(macOS 26, *) { "Wallpaper-Settings.extension" } else { "ScreenSaver-Settings.extension" }
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple." + pane)!)
                         }, secondaryButton: .cancel(Text("Done")))
        }
    }
}
