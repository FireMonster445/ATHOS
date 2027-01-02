import SwiftUI

// Standalone design study. All data is local to this preview.
struct LaunchStudy: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var active = false
    @State private var count = 0

    private let lines = [
        "ATHOS   /   PREVIEW", "",
        "01   Appearance", "     System theme", "     Rounded controls", "",
        "02   Library", "     3 sample collections", "     12 sample items", "",
        "03   Layout", "     Compact width", "     Dynamic type", "",
        "     Preview complete"
    ]

    var body: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 24) {
                Label("ATHOS", systemImage: "mountain.2.fill")
                    .font(.largeTitle.bold()).tracking(2)
                VStack(spacing: 16) {
                    LabeledContent("Device", value: "iPhone")
                    Divider()
                    LabeledContent("iOS", value: "26.0")
                    Divider()
                    LabeledContent("ATHOS", value: "Preview")
                }
                .font(.system(.body, design: .monospaced))
                .padding(22)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 26))
                Spacer()
                Label("Interface preview", systemImage: "eye")
                    .font(.subheadline).foregroundStyle(.secondary)
                Button {
                    active = true
                } label: {
                    Label("Inject", systemImage: "power")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 58)
                        .foregroundStyle(Color(uiColor: .systemBackground))
                        .background(Color.primary, in: Capsule())
                }
                .buttonStyle(.plain)
                .scaleEffect(x: active && !reduced ? 0.32 : 1,
                             y: active && !reduced ? 0.8 : 1)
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
                        ForEach(0..<count, id: \.self) { i in
                            Text(lines[i])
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
                    Button("Close preview", systemImage: "xmark.circle.fill") {
                        count = 0
                        active = false
                    }
                    .labelStyle(.iconOnly).font(.title2).tint(.gray).padding()
                }
                .task {
                    do {
                        try await Task.sleep(for: .milliseconds(reduced ? 150 : 570))
                        if reduced { count = lines.count; return }
                        for n in 1...lines.count {
                            try Task.checkCancellation()
                            withAnimation(.easeOut(duration: 0.16)) { count = n }
                            try await Task.sleep(for: .milliseconds(145))
                        }
                    } catch { return }
                }
            }
        }
        .background(Color.indigo.opacity(0.08).ignoresSafeArea())
    }
}

#Preview { LaunchStudy() }
