import SwiftUI

struct Feature: Identifiable {
    let category, name, symbol, summary: String
    var id: String { name }
    init(_ category: String, _ name: String, _ symbol: String, _ summary: String) {
        self.category = category
        self.name = name
        self.symbol = symbol
        self.summary = summary
    }
}

let features = [
    Feature("Home Screen", "Atria", "square.grid.2x2", "Icon labels and welcome text"),
    Feature("Home Screen", "Cylinder", "cube", "Page transitions"),
    Feature("Home Screen", "Dock5", "dock.rectangle", "Five dock icons on iPhone Duo"),
    Feature("Home Screen", "DuoMirror", "hand.tap", "Left-handed layout on iPhone Duo"),
    Feature("Status bar", "2nd", "clock", "Date and time typography"),
    Feature("Status bar", "NetHUD", "arrow.up.arrow.down", "Live network speed"),
    Feature("Appearance", "Themes", "square.stack", "Home Screen icon sets"),
    Feature("Appearance", "Fonts", "textformat", "System lettering and scale"),
    Feature("Input", "KeyboardStyle", "keyboard", "Keyboard color and background"),
    Feature("Input", "ClipLog", "clipboard", "Clipboard history"),
    Feature("Input", "RealActionButton", "button.programmable", "Single and double press actions")
]

struct Library: View {
    let schema: Schema
    @AppStorage("catalog.jinsb.enabled") private var enabled = true
    @State private var installed: Schema

    init(schema: Schema) {
        self.schema = schema
        _installed = State(initialValue: LocalLibrary.load(schema))
    }

    private enum Page { case tweaks, sources, settings, store }
    @State private var page: Page = .tweaks
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        TabView(selection: $page) {
            Tab("Tweaks", systemImage: "slider.horizontal.3", value: Page.tweaks) {
                Tweaks(schema: $installed) { page = .store }.environment(\.horizontalSizeClass, sizeClass)
            }
            Tab("Sources", systemImage: "square.stack.3d.up", value: Page.sources) {
                NavigationStack {
                    List {
                        Section("Built-in catalog") {
                            Toggle("JINSB · \(schema.count) tweaks", isOn: $enabled)
                            Link("JINSB by 34306", destination: URL(string: "https://github.com/34306/jinsb")!)
                        }
                        Text("Enabled sources appear in Store. Turning off a source keeps your saved settings in Tweaks.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }.navigationTitle("Sources")
                }.environment(\.horizontalSizeClass, sizeClass)
            }
            Tab("Settings", systemImage: "gearshape", value: Page.settings) {
                AppSettings().environment(\.horizontalSizeClass, sizeClass)
            }
            Tab("Store", systemImage: "bag", value: Page.store) {
                Storefront(catalog: enabled ? schema : [:], installed: $installed) {
                    page = .sources
                }.environment(\.horizontalSizeClass, sizeClass)
            }
        }
        // Keep the bar at the bottom on iPad while preserving each page's layout.
        .environment(\.horizontalSizeClass, .compact)
        .sensoryFeedback(.selection, trigger: page)
    }
}

private struct AppSettings: View {
    @State private var icons = IconBackend()
    @State private var busy = false
    @State private var message = ""
    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        Form {
                            Section("Current · " + (icons.current ?? "Default")) {
                                ForEach(["Default"] + IconBackend.choices, id: \.self) { name in
                                    Button(name == "Default" ? "Restore default" : name) {
                                        busy = true
                                        Task {
                                            defer { busy = false }
                                            do {
                                                try await icons.apply(name == "Default" ? nil : name)
                                                message = ""
                                            } catch { message = error.localizedDescription }
                                            icons = IconBackend()
                                        }
                                    }.disabled(busy || name == (icons.current ?? "Default"))
                                }
                            }
                            if !message.isEmpty { Text(message) }
                        }.navigationTitle("ATHOS icon")
                    } label: {
                        LabeledContent("ATHOS icon", value: icons.available ? icons.current ?? "Default" : "Unavailable")
                    }.disabled(!icons.available)
                }
                Section("About") {
                    LabeledContent("ATHOS", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")
                    Link("Release notes", destination: URL(string: "https://github.com/FireMonster445/ATHOS/releases")!)
                }
            }.navigationTitle("Settings")
        }
    }
}

private struct Tweaks: View {
    @Binding var schema: Schema
    let browse: () -> Void
    var body: some View {
        NavigationStack {
            List {
                if schema.isEmpty {
                    ContentUnavailableView {
                        Label("No saved tweaks", systemImage: "slider.horizontal.3")
                    } description: {
                        Text("Get settings from Store to customize them here.")
                    } actions: {
                        Button("Browse Store", action: browse).buttonStyle(.glass)
                    }.listRowBackground(Color.clear)
                } else {
                    Text("Preferences are saved locally. System activation is unavailable.")
                        .font(.footnote).foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }
                ForEach(categories(in: schema), id: \.self) { category in
                    Section(category) {
                        ForEach(features.filter { $0.category == category && schema[$0.name] != nil }) { feature in
                            NavigationLink {
                                Preferences(feature: feature, fields: schema[feature.name] ?? [])
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: feature.symbol).font(.title3)
                                        .foregroundStyle(Color(uiColor: .systemBackground))
                                        .frame(width: 44, height: 44)
                                        .background(Color.primary, in: .rect(cornerRadius: 13))
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(feature.name).font(.headline)
                                        Text(feature.summary).font(.subheadline).foregroundStyle(.secondary)
                                        Text("System activation unavailable").font(.caption.monospaced()).foregroundStyle(.secondary)
                                    }
                                }.padding(.vertical, 6)
                            }
                            .swipeActions {
                                Button("Remove", role: .destructive) {
                                    LocalLibrary.remove(feature.name)
                                    schema.removeValue(forKey: feature.name)
                                }
                            }
                        }
                    }
                }
            }.navigationTitle("Tweaks")
        }
    }
}

struct Preferences: View {
    let feature: Feature
    let fields: [Field]
    @State private var revision = 0
    @State private var confirm = false
    private func key(_ field: Field) -> String { "pref.\(feature.name).\(field.key)" }

    var body: some View {
        Form {
            Section {
                Text(feature.summary).font(.headline)
                Label("Unavailable · Requires system access", systemImage: "lock")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            if !fields.isEmpty {
                Section("Local preferences") {
                    ForEach(fields) { field in
                        Editor(field: field, key: key(field))
                    }
                }.id(revision)
                Button("Restore local defaults") { confirm = true }
                    .confirmationDialog("Reset \(feature.name) preferences?", isPresented: $confirm) {
                        Button("Reset", role: .destructive) {
                            for field in fields { UserDefaults.standard.removeObject(forKey: key(field)) }
                            revision += 1
                        }
                    }
            }
        }.navigationTitle(feature.name)
    }
}

struct Editor: View {
    let field: Field
    @AppStorage private var text: String
    @AppStorage private var flag: Bool
    @AppStorage private var number: Double
    init(field: Field, key: String) {
        self.field = field
        _text = AppStorage(wrappedValue: field.initial, field.kind == "SW" || field.kind == "SL" ? "unused.text" : key)
        _flag = AppStorage(wrappedValue: field.initial == "YES", field.kind == "SW" ? key : "unused.flag")
        _number = AppStorage(wrappedValue: Double(field.initial) ?? 0, field.kind == "SL" ? key : "unused.number")
    }

    var body: some View {
        switch field.kind {
        case "SW": Toggle(field.title, isOn: $flag)
        case "SL":
            let bounds = field.options.compactMap { Double($0) }
            if bounds.count == 3 {
                VStack {
                    LabeledContent(field.title, value: number.formatted())
                    Slider(value: $number, in: bounds[0]...bounds[1], step: bounds[2])
                        .accessibilityLabel(field.title)
                }
            }
        default:
            if field.options.isEmpty {
                VStack(alignment: .leading) {
                    Text(field.title).font(.caption).foregroundStyle(.secondary)
                    TextField(field.title, text: $text).autocorrectionDisabled().textInputAutocapitalization(.never)
                }
            } else {
                Picker(field.title, selection: $text) {
                    ForEach(field.options, id: \.self) { Text($0).tag($0) }
                }.pickerStyle(.navigationLink)
            }
        }
    }
}
