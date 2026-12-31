import SwiftUI
import UIKit

@main struct AthosApp: App {
  @StateObject private var store = Store()
  @AppStorage("appearance") var appearance = 0
  let termination: DispatchSourceSignal
  init() {
    // Hooks point at this app: remove them before the process ends, or SpringBoard faults on the next hooked call.
    signal(SIGTERM, SIG_IGN)
    let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .global())
    source.setEventHandler {
      athos_remove_hooks()
      exit(0)
    }
    source.resume()
    termination = source
    NotificationCenter.default.addObserver(
      forName: UIApplication.willTerminateNotification, object: nil, queue: .main
    ) { _ in athos_remove_hooks() }
  }
  var body: some Scene {
    WindowGroup {
      Root().environmentObject(store)
        .preferredColorScheme(appearance == 0 ? nil : appearance == 1 ? .light : .dark)
        .tint(.primary)
    }
  }
}
struct Root: View {
  @EnvironmentObject var s: Store
  @Environment(\.scenePhase) var phase
  @State var black = false
  @State var settings = false
  @State var queue = false
  @AppStorage("motion") var motion = true
  @AppStorage("auto") var auto = false
  @Environment(\.accessibilityReduceMotion) var reduce
  var body: some View {
    ZStack {
      Color.black.ignoresSafeArea()
      Group {
        if s.ready {
          Manager().safeAreaInset(edge: .bottom) {
            if !s.queue.isEmpty {
              Button("Review queue · \(s.queue.count)") { queue = true }.buttonStyle(
                .glassProminent
              ).tint(.primary).padding(.bottom, 54)
            }
          }.task { if auto { await s.refreshAll() } }
        } else {
          Activation(settings: $settings)
        }
      }.opacity(black ? 0 : 1)
    }
    .transaction { if reduce || !motion { $0.disablesAnimations = true } }
    .onChange(of: phase) { _, value in if value == .active { s.icons = IconBackend() } }
    .onChange(of: s.success) { _, done in
      if done {
        withAnimation(.easeIn(duration: 0.22)) {
          black = true
        } completion: {
          s.ready = true
          withAnimation(.easeOut(duration: 0.32)) { black = false }
        }
      }
    }
    .sheet(isPresented: $settings) { Settings() }
    .sheet(isPresented: $queue) { QueueView() }
    .sheet(isPresented: .constant(s.ready && !black && !s.db.pendingRestore.isEmpty)) {
      Restore().interactiveDismissDisabled()
    }
    .alert(
      "ATHOS",
      isPresented: Binding(
        get: { !s.failure.isEmpty && !queue && s.ready }, set: { if !$0 { s.failure = "" } })
    ) {
      Button("OK") { s.failure = "" }
    } message: {
      Text(s.failure)
    }
  }
}
struct Mark: View {
  var body: some View {
    Canvas { c, size in
      let a = size.width / 318
      c.scaleBy(x: a, y: a)
      var p = Path()
      for line: [CGPoint] in [
        [.init(x: 5, y: 70), .init(x: 31, y: 6), .init(x: 57, y: 70)],
        [.init(x: 58, y: 8), .init(x: 110, y: 8)],
        [.init(x: 84, y: 8), .init(x: 84, y: 70)],
        [.init(x: 128, y: 5), .init(x: 128, y: 70)],
        [.init(x: 128, y: 37), .init(x: 169, y: 37)],
        [.init(x: 169, y: 5), .init(x: 169, y: 70)],
      ] { p.addLines(line) }
      p.addEllipse(in: CGRect(x: 190, y: 8, width: 54, height: 58))
      p.move(to: CGPoint(x: 310, y: 15))
      p.addCurve(
        to: CGPoint(x: 286, y: 37), control1: CGPoint(x: 272, y: -10),
        control2: CGPoint(x: 244, y: 32))
      p.addCurve(
        to: CGPoint(x: 261, y: 59), control1: CGPoint(x: 328, y: 42),
        control2: CGPoint(x: 302, y: 84))
      c.stroke(p, with: .foreground, lineWidth: 8)
    }.aspectRatio(318.0 / 76, contentMode: .fit).accessibilityLabel("ATHOS")
  }
}
struct Activation: View {
  @EnvironmentObject var s: Store
  @Binding var settings: Bool
  @State var expanded = false
  @State var pressed = false
  @Namespace var glass
  @AppStorage("detail") var detail = false
  @AppStorage("haptic") var haptic = true
  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 24) {
          Mark().frame(maxWidth: expanded ? 160 : 280).padding(.top, expanded ? 8 : 78)
          Text("VERSION " + s.version).font(.caption2.monospaced()).tracking(2)
          if !expanded {
            VStack(spacing: 14) {
              LabeledContent("Device", value: s.device)
              LabeledContent("iOS", value: UIDevice.current.systemVersion)
              LabeledContent(
                "Compatibility", value: s.icons.available ? "Alternate icons" : "Limited")
              LabeledContent("Environment", value: "Setup required")
            }.font(.subheadline).padding(.vertical, 32)
          }
          GlassEffectContainer {
            VStack(spacing: 12) {
              if expanded {
                HStack {
                  if s.success {
                    Image(systemName: "checkmark.circle.fill")
                  } else if s.busy {
                    ProgressView()
                  }
                  Text("Initialization").bold()
                  Spacer()
                  Button(detail ? "Simple" : "Details") { detail.toggle() }
                }
                ScrollViewReader { proxy in
                  ScrollView {
                    VStack(alignment: .leading, spacing: 9) {
                      ForEach(Array((detail ? s.logs : s.steps).enumerated()), id: \.offset) {
                        i, line in Text(line).frame(maxWidth: .infinity, alignment: .leading).id(i)
                      }
                    }.font(detail ? .caption.monospaced() : .subheadline)
                  }.onChange(of: s.logs.count) { _, _ in
                    proxy.scrollTo((detail ? s.logs : s.steps).count - 1, anchor: .bottom)
                  }
                }
                if !s.failure.isEmpty {
                  Text(s.failure).foregroundStyle(.red)
                  Button("Retry") { Task { await s.start() } }
                }
                LogTools()
              } else {
                Button {
                  guard !pressed else { return }
                  withAnimation(.easeOut(duration: 0.08)) {
                    pressed = true
                  } completion: {
                    withAnimation(.spring(duration: 0.48, bounce: 0.16)) {
                      pressed = false
                      expanded = true
                    } completion: {
                      Task { await s.start() }
                    }
                  }
                } label: {
                  Text("Inject").font(.title3.bold()).frame(
                    maxWidth: .infinity, maxHeight: .infinity
                  ).contentShape(Rectangle())
                }
              }
            }.padding(expanded ? 20 : 0).frame(maxWidth: expanded ? .infinity : 224).frame(
              height: expanded ? 340 : 64
            )
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: expanded ? 26 : 32))
            .glassEffectID("console", in: glass)
            .matchedGeometryEffect(id: "surface", in: glass).scaleEffect(pressed ? 0.94 : 1)
          }
          Text("Checks packages and iOS capabilities.\nSpringBoard tweaks: Installed → SpringBoard tweaks.")
            .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.padding(24)
      }.toolbar { Button("Settings", systemImage: "gearshape") { settings = true } }
    }.sensoryFeedback(.impact(weight: .light), trigger: pressed) { _, v in v && haptic }
      .sensoryFeedback(.success, trigger: s.success) { _, v in v && haptic }
  }
}
struct LogTools: View {
  @EnvironmentObject var s: Store
  var body: some View {
    HStack {
      Button("Copy logs") { UIPasteboard.general.string = s.logs.joined(separator: "\n") }
      Spacer()
      ShareLink("Export logs", item: s.logs.joined(separator: "\n"))
    }.font(.footnote)
  }
}
#Preview { Root().environmentObject(Store()) }
