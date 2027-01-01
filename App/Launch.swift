import SwiftUI
import Darwin

@main
struct Athos: App {
    var body: some Scene {
        WindowGroup { Launch().tint(.primary) }
    }
}

struct Field: Decodable, Identifiable {
    let key, title, kind, initial: String
    let options: [String]
    var id: String { key }
}

typealias Schema = [String: [Field]]

struct Launch: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var logs = [String]()
    @State private var expanded = false
    @State private var detailed = false
    @State private var failed = false
    @State private var blackout = false
    @State private var loaded: Schema?
    private var model: String {
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) {
            String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    var body: some View {
        ZStack {
            if let loaded {
                Library(schema: loaded)
            } else {
                ScrollView {
                    VStack(spacing: 24) {
                        Text("ATHOS").tracking(9).font(.system(size: 53, weight: .black))
                            .minimumScaleFactor(0.5).lineLimit(1).padding(.vertical, 56)
                        VStack(spacing: 16) {
                            LabeledContent("Device", value: model)
                            LabeledContent("iOS", value: UIDevice.current.systemVersion)
                            LabeledContent("ATHOS", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")
                            Divider()
                            Label("Local settings only", systemImage: "lock")
                            Text("Inject loads preferences and checks icon support. System injection is unavailable.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }.padding(24).background(.quaternary.opacity(0.45), in: .rect(cornerRadius: 28))
                        VStack(spacing: 12) {
                            if expanded {
                                Toggle("Detailed logs", isOn: $detailed)
                                Text(detailed ? logs.joined(separator: "\n") : logs.last ?? "Starting…")
                                    .font(.system(.footnote, design: .monospaced))
                                    .frame(maxWidth: .infinity, minHeight: 65, alignment: .leading)
                                if failed { Button("Try again") { Task { await start() } } }
                            } else {
                                Button { Task { await start() } } label: {
                                    Text("Inject").font(.title2.bold()).frame(maxWidth: .infinity, minHeight: 68)
                                        .contentShape(Rectangle())
                                }.buttonStyle(.plain)
                            }
                        }.padding(expanded ? 22 : 0)
                            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 34))
                            .sensoryFeedback(.impact, trigger: expanded)
                    }.padding(26).frame(maxWidth: 560).frame(maxWidth: .infinity)
                }
            }
            Color.black.ignoresSafeArea().opacity(blackout ? 1 : 0).allowsHitTesting(blackout)
        }
    }

    @MainActor private func start() async {
        guard !expanded || failed else { return }
        failed = false
        logs = []
        withAnimation(reduced ? nil : .spring(duration: 0.48)) { expanded = true }
        do {
            let url = try requireSettings()
            logs.append("Located Settings.json")
            try await Task.sleep(for: .milliseconds(350))
            let schema = try JSONDecoder().decode(Schema.self, from: Data(contentsOf: url))
            guard Set(schema.keys) == Set(features.map(\.name)) else { throw Problem("Incomplete settings catalog") }
            logs.append("Loaded \(schema.count) preference groups")
            try await Task.sleep(for: .milliseconds(350))
            logs.append(IconBackend().diagnostic)
            try await Task.sleep(for: .milliseconds(450))
            logs.append("Local settings ready")
            try await Task.sleep(for: .milliseconds(detailed ? 2500 : 650))
            withAnimation(.easeIn(duration: 0.25)) { blackout = true }
            try await Task.sleep(for: .milliseconds(300))
            loaded = schema
            withAnimation(.easeOut(duration: 0.35)) { blackout = false }
        } catch {
            blackout = false
            logs.append(error.localizedDescription)
            failed = true
        }
    }

    private func requireSettings() throws -> URL {
        guard let url = Bundle.main.url(forResource: "Settings", withExtension: "json")
        else { throw Problem("Settings.json missing") }
        return url
    }
}
