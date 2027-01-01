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

struct Problem: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}
