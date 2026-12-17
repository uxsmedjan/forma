import SwiftUI

final class PreferencesModel: ObservableObject {
    @Published var allowed = false
    @Published var conflict = false
    @Published var dragging = UserPreferences.shared.dragSnapEnabled
    @Published var size = UserPreferences.shared.customWindowSize
    @Published var portrait = false
    @Published var ignored = UserPreferences.shared.ignoredApps
    @Published var recording: Command?
    @Published var issue = ""
    @Published var unavailable = Set<Command>()
    private var monitor: Any?
    var apply: () -> Void = {}
    var grant: () -> Void = {}

    func record(_ command: Command) {
        stopRecording()
        issue = ""
        recording = command
        Shortcuts.shared.stop()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, let key = self.recording else { return event }
            if event.keyCode == 53 { self.stopRecording(); return nil }
            guard let value = recordedKey(event) else {
                self.issue = tr("Include ⌘, ⌥ or ⌃.", "Använd ⌘, ⌥ eller ⌃.")
                return nil
            }
            self.change(key, to: value)
            return nil
        }
    }

    func change(_ command: Command, to value: ShortcutKey?) {
        let effective = value ?? command.action?.defaultHotkey
        if let s = effective, let name = HotkeyConflict.conflictDescription(
            modifiers: s.modifiers, keyCode: s.keyCode, excludingSnapAction: command.action,
            excludingCustomSize: command == .custom
        ) {
            let other = Command.all.first { ($0.action?.displayName ?? "Custom Size") == name }
            issue = tr("Already assigned to ", "Används redan för ") + (other?.title(portrait: portrait) ?? name)
            return
        }
        issue = ""
        command.assign(value)
        if recording != nil { stopRecording() } else { apply() }
        objectWillChange.send()
    }

    func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        guard recording != nil else { return }
        recording = nil
        issue = ""
        apply()
    }
}

struct PreferencesView: View {
    @ObservedObject var model: PreferencesModel
    @State private var page = 0
    @State private var width: String
    @State private var height: String

    init(model: PreferencesModel) {
        self.model = model
        _width = State(initialValue: String(Int(model.size.width)))
        _height = State(initialValue: String(Int(model.size.height)))
    }

    private var validSize: CustomWindowSize? {
        guard let w = Int(width), let h = Int(height), (320...32768).contains(w), (240...32768).contains(h) else { return nil }
        return CustomWindowSize(width: CGFloat(w), height: CGFloat(h))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 58, height: 58)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rutform").font(.title2.bold())
                    Text(tr("Place windows on any display.", "Placera fönster på alla skärmar."))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            Picker("", selection: $page) {
                Text(tr("Layout", "Layout")).tag(0)
                Text(tr("Shortcuts", "Kortkommandon")).tag(1)
                Text(tr("Excluded apps", "Undantag")).tag(2)
            }.labelsHidden().pickerStyle(.segmented)
                .accessibilityLabel(tr("Category", "Kategori")).onChange(of: page) { model.stopRecording() }
            Group {
                if page == 0 { layout }
                else if page == 1 { shortcuts }
                else { exclusions }
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            HStack {
                if model.recording != nil {
                    Button(tr("Cancel recording", "Avbryt inspelning")) { model.stopRecording() }
                }
                Spacer()
                Button(tr("Done", "Klar")) { NSApp.keyWindow?.close() }.keyboardShortcut(.defaultAction)
            }
        }.padding(22).frame(width: 502, height: 516)
    }

    private var layout: some View {
        VStack(alignment: .leading, spacing: 14) {
            if model.conflict {
                Label(tr("Quit Nudge Local to enable Rutform.", "Avsluta Nudge Local för att aktivera Rutform."),
                      systemImage: "pause.circle")
            }
            if !model.allowed {
                Button(tr("Allow window control in Accessibility…", "Tillåt fönsterstyrning i Hjälpmedel…"), action: model.grant)
            }
            Toggle(tr("Snap windows when dragged to the edge", "Placera fönster när jag drar dem till kanten"),
                   isOn: Binding(get: { model.dragging }, set: {
                       model.dragging = $0
                       UserPreferences.shared.dragSnapEnabled = $0
                       model.apply()
                   })).toggleStyle(.switch)
            Divider()
            Text(tr("Custom size", "Egen storlek")).font(.headline)
            HStack {
                TextField(tr("Width", "Bredd"), text: $width).frame(width: 86)
                Text("×").foregroundStyle(.secondary)
                TextField(tr("Height", "Höjd"), text: $height).frame(width: 86)
                Text(tr("points", "punkter")).foregroundStyle(.secondary)
                Spacer()
                Button(tr("Save size", "Spara storlek")) {
                    if let size = validSize {
                        model.size = size
                        UserPreferences.shared.customWindowSize = size
                    }
                }.disabled(validSize == nil || validSize == model.size)
            }
            if validSize == nil {
                Text(tr("Enter 320–32768 × 240–32768 points.", "Ange 320–32768 × 240–32768 punkter."))
                    .foregroundStyle(.red)
            } else {
                Text(tr("Choose Custom size from the menu to center the window.",
                        "Välj Egen storlek i menyn för att centrera fönstret.")).foregroundStyle(.secondary)
            }
            Divider()
            Text(tr("Thirds follow the screen", "Tredjedelar följer skärmen")).font(.headline)
            HStack(spacing: 18) {
                ForEach([false,true], id: \.self) { portrait in
                    HStack(spacing: 4) {
                        ForEach([SnapAction.leftThird, .centerThird, .rightThird], id: \.self) { action in
                            if let image = Command.snap(action).image(portrait: portrait) {
                                Image(nsImage: image).accessibilityHidden(true)
                            }
                        }
                        Text(portrait ? tr("Portrait", "Stående") : tr("Landscape", "Liggande"))
                    }
                }
            }
            Text(tr("On a portrait display, hold Shift and drag to either side to place a window in one of six cells.",
                    "På en stående skärm kan du hålla ned Skift och dra till en sidokant för att välja en av sex rutor."))
                .foregroundStyle(.secondary)
        }.padding(4)
    }

    private var shortcuts: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(model.issue.isEmpty ? tr("Choose a shortcut to change it. Esc cancels.", "Välj ett kortkommando för att ändra det. Esc avbryter.") : model.issue)
                .foregroundStyle(model.issue.isEmpty ? Color.secondary : Color.red)
            List(Command.all, id: \.self) { item in
                HStack {
                    if let image = item.image(portrait: model.portrait) { Image(nsImage: image) }
                    Text(item.title(portrait: model.portrait))
                    Spacer()
                    if model.unavailable.contains(item) {
                        Image(systemName: "exclamationmark.triangle").help(tr("In use by another app", "Används av en annan app"))
                    }
                    Button(model.recording == item ? tr("Press keys…", "Tryck…") : item.description) {
                        model.record(item)
                    }.buttonStyle(.bordered).frame(width: 105)
                    Button { model.change(item, to: nil) } label: { Image(systemName: "arrow.counterclockwise") }
                        .buttonStyle(.borderless).disabled(item.override == nil)
                        .accessibilityLabel(tr("Reset shortcut", "Återställ kortkommando"))
                }.padding(.vertical, 3)
            }.listStyle(.inset)
        }
    }

    private var exclusions: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(tr("Rutform leaves these apps alone.", "Rutform låter de här apparna vara.")).foregroundStyle(.secondary)
            if model.ignored.isEmpty {
                ContentUnavailableView(tr("No exclusions", "Inga undantag"), systemImage: "app.dashed",
                    description: Text(tr("Exclude the front app in the menu bar.", "Undanta den aktiva appen i menyraden.")))
            } else {
                List(model.ignored, id: \.self) { id in
                    HStack {
                        Text(verbatim: id).lineLimit(1)
                        Spacer()
                        Button(tr("Remove", "Ta bort")) {
                            UserPreferences.shared.removeIgnoredApp(id)
                            model.ignored = UserPreferences.shared.ignoredApps
                        }.buttonStyle(.bordered)
                    }
                }.listStyle(.inset)
            }
        }
    }
}
