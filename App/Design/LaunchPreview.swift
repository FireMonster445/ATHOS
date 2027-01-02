import SwiftUI
import Darwin

// ATHOS start screen: the LaunchStudy design wired to the JINSB engine.
struct LaunchStudy: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var active = false
    @State private var logs = [String]()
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
                startScreen
            }
            Color.black.ignoresSafeArea().opacity(blackout ? 1 : 0).allowsHitTesting(blackout)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("AthosLogDidChange"))) { _ in reload() }
    }

    private var startScreen: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 24) {
                Label("ATHOS", systemImage: "mountain.2.fill")
                    .font(.largeTitle.bold()).tracking(2)
                VStack(spacing: 16) {
                    LabeledContent("Device", value: model)
                    Divider()
                    LabeledContent("iOS", value: UIDevice.current.systemVersion)
                    Divider()
                    LabeledContent("ATHOS", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")
                }
                .font(.system(.body, design: .monospaced))
                .padding(22)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 26))
                Spacer()
                Label(ready ? "Tweaks running in SpringBoard" : "JINSB injection engine",
                      systemImage: ready ? "checkmark.seal" : "bolt.horizontal.circle")
                    .font(.subheadline).foregroundStyle(.secondary)
                Button {
                    Task { await start() }
                } label: {
                    Label(injecting ? "Injecting…" : ready ? "Injected" : "Inject", systemImage: "power")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 58)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: Capsule())
                .scaleEffect(x: active && !reduced ? 0.32 : 1,
                             y: active && !reduced ? 0.8 : 1)
                .disabled(injecting)
            }
            .padding(24)
            .frame(maxWidth: 540)
            .blur(radius: active && !reduced ? 8 : 0)
            .opacity(active ? 0 : 1)
            .animation(.easeIn(duration: reduced ? 0.1 : 0.28), value: active)
            .accessibilityHidden(active)
            .allowsHitTesting(!active)

            Color.black.ignoresSafeArea()
                .scaleEffect(x: 1, y: active || reduced ? 1 : 0, anchor: .top)
                .opacity(active ? 1 : 0)
                .animation(.easeInOut(duration: reduced ? 0.15 : 0.42)
                    .delay(active && !reduced ? 0.15 : 0), value: active)
                .allowsHitTesting(false)

            if active {
                ScrollView {
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(logs.indices, id: \.self) { i in
                            Text(logs[i])
                                .foregroundStyle(i == 0 ? Color.mint : Color.white)
                                .transition(.opacity)
                        }
                    }
                    .font(.system(.footnote, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(24)
                }
                .defaultScrollAnchor(.bottom)
                .safeAreaInset(edge: .top, alignment: .trailing) {
                    Button("Close log", systemImage: "xmark.circle.fill") {
                        logs = []
                        active = false
                    }
                    .labelStyle(.iconOnly).font(.title2).tint(.gray).padding()
                }
                .safeAreaInset(edge: .bottom) {
                    if failed {
                        Button("Try again") { Task { await start() } }
                            .buttonStyle(.glass)
                            .padding(.bottom, 16)
                    }
                }
            }
        }
        .background(Color.indigo.opacity(0.08).ignoresSafeArea())
    }

    private func reload() {
        let text = athos_log_text().split(separator: "\n", omittingEmptySubsequences: true).suffix(400).map(String.init)
        if active && !reduced {
            withAnimation(.easeOut(duration: 0.16)) { logs = text }
        } else {
            logs = text
        }
        ready = athos_engine_ready()
    }

    @MainActor private func start() async {
        guard (!active || failed) && !injecting else { return }
        failed = false
        logs = []
        athos_log_clear()
        active = true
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
            try await Task.sleep(for: .milliseconds(500))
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

#Preview { LaunchStudy() }
