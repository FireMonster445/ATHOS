import AppIntents
import SwiftUI
import UIKit

@MainActor struct IconBackend {
  static let choices = ["Chalk", "Orbit"]
  let current: String?
  let available: Bool
  init() {
    let app = UIApplication.shared
    current = app.alternateIconName
    let icons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any]
    let declared = icons?["CFBundleAlternateIcons"] as? [String: Any]
    available = app.supportsAlternateIcons && Self.choices.allSatisfy { declared?[$0] != nil }
  }
  var diagnostic: String {
    "Alternate icons: " + (available ? "available" : "unavailable") + " · Current: "
      + (current ?? "Default")
  }
  func apply(_ name: String?) async throws {
    guard available, name.map(Self.choices.contains) ?? true else {
      throw Problem("This build or device does not offer that icon.")
    }
    try await UIApplication.shared.setAlternateIconName(name)
    guard UIApplication.shared.alternateIconName == name else {
      throw Problem("iOS did not confirm the requested icon.")
    }
  }
}

struct IconSettings: View {
  @EnvironmentObject var s: Store
  var body: some View {
    LabeledContent("Current icon", value: s.icons.current ?? "Default")
    if s.icons.available {
      ForEach(IconBackend.choices, id: \.self) { name in
        Button("Use " + name) { Task { await s.setIcon(name) } }.disabled(
          s.changingIcon || s.icons.current == name)
      }
      Button("Restore default icon") { Task { await s.setIcon(nil) } }.disabled(
        s.changingIcon || s.icons.current == nil)
    } else {
      Text("Alternate icons are unavailable on this device or build.")
    }
    Text(
      "iOS remembers this choice across launches. Restore the default before removing this package."
    ).font(.footnote)
  }
}

enum Destination: String, AppEnum {
  case featured, sources, changes, installed, search
  static var typeDisplayRepresentation: TypeDisplayRepresentation = "ATHOS tab"
  static var caseDisplayRepresentations: [Destination: DisplayRepresentation] = [
    .featured: "Featured", .sources: "Sources", .changes: "Changes", .installed: "Installed",
    .search: "Search",
  ]
}
@MainActor final class TabRouter: ObservableObject {
  static let shared = TabRouter()
  @Published var selected: Destination = .featured
}
struct OpenAthosTab: AppIntent {
  static var title: LocalizedStringResource = "Open ATHOS Tab"
  static var openAppWhenRun: Bool = true
  @Parameter(title: "Tab") var tab: Destination
  @MainActor func perform() async throws -> some IntentResult {
    TabRouter.shared.selected = tab
    return .result()
  }
}
