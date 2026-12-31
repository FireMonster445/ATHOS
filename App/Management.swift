import SwiftUI

struct Installed: View {
  @EnvironmentObject var s: Store
  var config = false
  @State var springboard = false
  var body: some View {
    let list = s.db.installed.values.map(\.entry).sorted { $0.id < $1.id }
    List {
      if !config {
        Button("SpringBoard tweaks") { springboard = true }
        NavigationLink("Customization settings") { Installed(config: true) }
      }
      ForEach(list, id: \.key) { e in
        NavigationLink {
          Detail(e: e)
        } label: {
          VStack(alignment: .leading) {
            Tile(e: e)
            if let newer = s.update(e) {
              Text("Update to " + newer.item.version).font(.caption.bold())
            }
          }
        }
      }
      if list.isEmpty {
        ContentUnavailableView(
          "No presets installed", systemImage: "shippingbox",
          description: Text("Find one in Featured and review the queue."))
      }
    }.navigationTitle(config ? "Customizations" : "Installed")
      .fullScreenCover(isPresented: $springboard) { SpringBoardSheet() }
  }
}
struct Detail: View {
  @EnvironmentObject var s: Store
  let e: Entry
  var body: some View {
    let p = e.item
    List {
      Section {
        Tile(e: e)
        if let old = s.db.installed[e.id], old.entry.source == e.source {
          LabeledContent("Installed", value: old.entry.item.version)
          if let upgrade = s.update(old.entry) {
            Button("Queue update to " + upgrade.item.version) {
              s.enqueue(Operation(entry: upgrade))
            }
          }
          Button("Queue removal", role: .destructive) {
            s.enqueue(Operation(entry: old.entry, remove: true))
          }
        } else if p.isReference {
          Text("Reference only · No supported port or preview.")
          Link(
            "View JINSB source",
            destination: URL(
              string: "https://github.com/34306/jinsb/tree/7da18b57674285bae8eab8b77dc8bf51237888ea"
            )!)
        } else if p.isIcon && !s.icons.available {
          Text("iOS does not offer these alternate icons in this build.")
        } else if s.db.allowed(e) && s.db.installed[e.id] == nil {
          Button("Install") { s.enqueue(Operation(entry: e)) }
        } else {
          Text(
            "Unavailable. Requires a valid pinned ATHOS source, supported preset and unique identifier."
          ).font(.footnote)
        }
      }
      if let old = s.db.installed[e.id], old.entry.source == e.source {
        Section("Customization settings") {
          if old.entry.item.isIcon {
            IconSettings()
          } else {
            Toggle(
              "Enabled",
              isOn: Binding(
                get: { old.enabled }, set: { v in s.change { $0.installed[e.id]?.enabled = v } }))
            Stepper(
              "\(p.component.capitalized) · \(old.value)",
              value: Binding(get: { old.value }, set: { v in set(v, old) }), in: 0...10)
            if let previous = old.previous {
              Button("Restore previous value") { set(previous, old) }
            }
            Button("Reset to default") { set(old.entry.item.initial, old) }
          }
          if !s.failure.isEmpty { Text(s.failure).foregroundStyle(.red) }
        }
      }
      Section("About") {
        Text(p.summary)
        LabeledContent("Source", value: e.source)
        LabeledContent("License", value: p.license)
        LabeledContent("Devices", value: p.status == .incompatible ? "Unsupported" : "iPhone")
        LabeledContent(
          "iOS", value: p.status == .incompatible ? "Unsupported" : "\(p.minimumOS)+ · unverified")
        LabeledContent(
          "Dependencies",
          value: p.debDependencies
            ?? (p.dependencies.isEmpty ? "None" : p.dependencies.joined(separator: ", ")))
      }
      ForEach(p.screenshots, id: \.self) { url in
        AsyncImage(url: URL(string: url)) { image in
          image.resizable().scaledToFit()
        } placeholder: {
          ProgressView()
        }
      }
      Section(p.isReference ? "Source review" : "Changes · " + p.date) { Text(p.changes) }
    }.navigationTitle(p.name).navigationBarTitleDisplayMode(.inline)
  }
  func set(_ v: Int, _ old: Install) {
    s.change {
      $0.installed[e.id]?.previous = old.value
      $0.installed[e.id]?.value = v
    }
  }
}
struct QueueView: View {
  @EnvironmentObject var s: Store
  @Environment(\.dismiss) var dismiss
  @State var started = false
  var body: some View {
    NavigationStack {
      List {
        ForEach(s.queue) { op in
          VStack(alignment: .leading) {
            Text(
              (op.remove ? "Remove " : s.db.installed[op.id] == nil ? "Install " : "Update ")
                + op.entry.item.name + " " + op.entry.item.version
            ).bold()
            Text(op.entry.source).font(.caption)
            if !op.remove {
              Text(
                op.entry.item.status.rawValue + " · Requires "
                  + (op.entry.item.dependencies.isEmpty
                    ? "no dependencies" : op.entry.item.dependencies.joined(separator: ", "))
              ).font(.footnote)
            }
          }
        }.onDelete { s.queue.remove(atOffsets: $0) }.deleteDisabled(s.busy)
        if started {
          ProgressView(value: s.progress)
          ForEach(Array(s.logs.suffix(8).enumerated()), id: \.offset) { _, line in
            Text(line).font(.caption.monospaced())
          }
          if !s.failure.isEmpty { Text(s.failure).foregroundStyle(.red) }
        }
        if !s.queue.isEmpty {
          Button("Confirm changes") {
            started = true
            Task { await s.execute() }
          }.disabled(s.busy)
          Button("Clear queue", role: .destructive) {
            s.queue = []
            dismiss()
          }.disabled(s.busy)
        }
      }.navigationTitle("Review queue").toolbar {
        Button(s.queue.isEmpty ? "Done" : "Cancel") { dismiss() }.disabled(s.busy)
      }
    }.interactiveDismissDisabled(s.busy)
  }
}
struct Restore: View {
  @EnvironmentObject var s: Store
  @State var selected = Set<String>()
  var body: some View {
    NavigationStack {
      List {
        Text(
          "The environment changed. Previously active presets are off. Select those to restore, including required dependencies."
        )
        ForEach(s.db.pendingRestore, id: \.self) { id in
          if let p = s.db.installed[id]?.entry.item {
            Toggle(
              p.name + " · " + p.status.rawValue,
              isOn: Binding(
                get: { selected.contains(id) },
                set: { v in if v { selected.insert(id) } else { selected.remove(id) } }))
          }
        }
        if !s.failure.isEmpty { Text(s.failure).foregroundStyle(.red) }
        Button("Restore selected") { s.change { try $0.restore(selected) } }.disabled(
          selected.isEmpty)
        Button("Skip") { s.change { try $0.restore([]) } }
      }.navigationTitle("Restore presets")
    }
  }
}
struct Settings: View {
  @EnvironmentObject var s: Store
  @Environment(\.dismiss) var dismiss
  @AppStorage("appearance") var appearance = 0
  @AppStorage("motion") var motion = true
  @AppStorage("haptic") var haptic = true
  @AppStorage("detail") var detail = false
  @AppStorage("showAll") var showAll = false
  @AppStorage("auto") var auto = false
  @AppStorage("history") var history = ""
  @State var springboard = false
  var body: some View {
    NavigationStack {
      Form {
        Section("Appearance") {
          Picker("Appearance", selection: $appearance) {
            Text("System").tag(0)
            Text("Light").tag(1)
            Text("Dark").tag(2)
          }
          Toggle("Haptics", isOn: $haptic)
          Toggle("Animations", isOn: $motion)
        }
        if s.ready {
          Section("Customizations") {
            NavigationLink("Package settings") { Installed(config: true) }
            Button("SpringBoard tweaks") { springboard = true }
            LabeledContent(
              "Enabled app presets", value: String(s.db.installed.values.filter(\.enabled).count))
            Text("Always ask before restoring after an environment change.").font(.footnote)
          }
          Section("Repositories") {
            NavigationLink("Manage sources") { Sources() }
            Toggle("Refresh on launch", isOn: $auto)
            Toggle("Show incompatible", isOn: $showAll)
            Button("Clear network cache and searches") {
              URLCache.shared.removeAllCachedResponses()
              history = ""
            }
          }
        }
        Section("Diagnostics") {
          Toggle("Detailed console", isOn: $detail)
          LabeledContent("Device", value: s.device)
          LabeledContent("iOS", value: UIDevice.current.systemVersion)
          LabeledContent("Environment", value: s.ready ? "Manager ready" : "Setup required")
          Text(s.icons.diagnostic)
          Text("SpringBoard tweaks: Log, Tweaks, Apps and Sources.")
          Text(
            "In Shortcuts, add Open ATHOS Tab and choose a tab. On supported iPhones assign that shortcut in Settings → Action Button. ATHOS cannot remap hardware presses."
          )
          LogTools()
        }
        Section("About") {
          LabeledContent("ATHOS", value: s.version)
          Text("ATHOS contributors · MIT")
          Text("Home Screen icons, Shortcuts and app-only presets.")
          Link("GitHub", destination: URL(string: "https://github.com/FireMonster445/ATHOS")!)
          Link(
            "Report an issue",
            destination: URL(string: "https://github.com/FireMonster445/ATHOS/issues")!)
        }
      }.navigationTitle("Settings").toolbar { Button("Done") { dismiss() } }
        .fullScreenCover(isPresented: $springboard) { SpringBoardSheet() }
    }
  }
}
