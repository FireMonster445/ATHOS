import SwiftUI
import Darwin

// Keeps SpringBoard safe when ATHOS goes away: hooks point into this process, so they are taken out first
// (the same ending as JINSB's AppDelegate).
final class AthosLifecycle: NSObject, UIApplicationDelegate {
    private var term: DispatchSourceSignal?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .global(qos: .userInitiated))
        source.setEventHandler { athos_engine_remove_hooks(); exit(0) }
        source.resume()
        term = source
        athos_engine_prepare()
        return true
    }

    func applicationWillTerminate(_ application: UIApplication) {
        athos_engine_remove_hooks()
    }
}

@main
struct Athos: App {
    // Demo build: the design study is the start screen and the engine is left disconnected.
    var body: some Scene {
        WindowGroup { LaunchStudy().tint(.primary) }
    }
}

struct Field: Codable, Identifiable {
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
    @State private var injecting = false
    @State private var ready = athos_engine_ready()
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
                            Label(ready ? "Tweaks running in SpringBoard" : "JINSB injection engine", systemImage: ready ? "checkmark.seal" : "bolt.horizontal.circle")
                            Text(ready ? "The selected tweaks are live in SpringBoard. Keep ATHOS open in the background until a respring." : "Inject takes kernel read/write through the Neural Engine, then installs the selected tweaks in SpringBoard.")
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
                                    Text(injecting ? "Injecting…" : ready ? "Injected" : "Inject").font(.title2.bold()).frame(maxWidth: .infinity, minHeight: 68)
                                        .contentShape(Rectangle())
                                }.buttonStyle(.plain).disabled(injecting)
                            }
                        }.padding(expanded ? 22 : 0)
                            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 34))
                            .sensoryFeedback(.impact, trigger: expanded)
                    }.padding(26).frame(maxWidth: 560).frame(maxWidth: .infinity)
                }
            }
            Color.black.ignoresSafeArea().opacity(blackout ? 1 : 0).allowsHitTesting(blackout)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("AthosLogDidChange"))) { _ in reload() }
    }

    private func reload() {
        logs = athos_log_text().split(separator: "\n", omittingEmptySubsequences: true).suffix(400).map(String.init)
        ready = athos_engine_ready()
    }

    @MainActor private func start() async {
        guard (!expanded || failed) && !injecting else { return }
        failed = false
        logs = []
        athos_log_clear()
        withAnimation(reduced ? nil : .spring(duration: 0.48)) { expanded = true }
        do {
            let url = try requireSettings()
            athos_log("Located Settings.json")
            let schema = try JSONDecoder().decode(Schema.self, from: Data(contentsOf: url))
            guard Set(schema.keys) == Set(features.map(\.name)) else { throw Problem("Incomplete settings catalog") }
            athos_log("Loaded \(schema.count) preference groups")
            athos_log(IconBackend().diagnostic)
            reload()
            try await Task.sleep(for: .milliseconds(300))
            injecting = true
            let ok: Bool = await withCheckedContinuation { continuation in
                athos_engine_inject { ok in continuation.resume(returning: ok) }
            }
            injecting = false
            ready = ok
            reload()
            guard ok else { failed = true; return }
            try await Task.sleep(for: .milliseconds(detailed ? 1500 : 500))
            withAnimation(.easeIn(duration: 0.25)) { blackout = true }
            try await Task.sleep(for: .milliseconds(300))
            loaded = schema
            withAnimation(.easeOut(duration: 0.35)) { blackout = false }
        } catch {
            injecting = false
            blackout = false
            athos_log(error.localizedDescription)
            reload()
            failed = true
        }
    }

    private func requireSettings() throws -> URL {
        guard let url = Bundle.main.url(forResource: "Settings", withExtension: "json")
        else { throw Problem("Settings.json missing") }
        return url
    }
}
