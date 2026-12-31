import SwiftUI
import UIKit

@MainActor final class Store: ObservableObject {
  @Published var icons = IconBackend()
  @Published var changingIcon = false
  @Published var db = Library()
  @Published var queue = [Operation]()
  @Published var ready = false
  @Published var busy = false
  @Published var success = false
  @Published var failure = ""
  @Published var logs = [String]()
  @Published var steps = [String]()
  @Published var progress = 0.0
  let file = URL.applicationSupportDirectory.appending(path: "library.json")
  let stamp =
    "2-" + UIDevice.current.systemVersion + "-"
    + (Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "dev")
  let version =
    Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Development"
  var device: String {
    var info = utsname()
    uname(&info)
    return withUnsafeBytes(of: &info.machine) {
      String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self)
    }
  }
  init() {
    if let saved = try? Library.load(file), saved.environment == stamp,
      saved.sources.first?.id == "System"
    {
      db = saved
      ready = true
    }
  }
  func log(_ text: String) {
    logs.append(Date.now.formatted(date: .omitted, time: .standard) + "  " + text)
  }
  func stage(_ text: String) async {
    steps.append(text)
    log(text)
    await Task.yield()
  }
  func start() async {
    guard !busy else { return }
    busy = true
    steps = []
    failure = ""
    defer { busy = false }
    do {
      await stage("Checking compatibility…")
      log(device + " · " + stamp)
      guard ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26 else {
        throw Problem("Requires iOS 26 or later")
      }
      await stage("Preparing local storage…")
      athos_engine_prepare()
      try FileManager.default.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      var next = try Library.load(file)
      await stage("Checking built-in presets…")
      guard let url = Bundle.main.url(forResource: "Studio", withExtension: "json") else {
        throw Problem("Missing built-in catalog. Reinstall ATHOS.")
      }
      let studio = try Source.verified(
        Data(contentsOf: url), url: "Studio",
        pin: "0ea13c39e9ca1d7a94eb427c05f5be6bd97fb2f7367bff69983d7838b2b25d80")
      guard let systemURL = Bundle.main.url(forResource: "System", withExtension: "json") else {
        throw Problem("Missing integration catalog. Reinstall ATHOS.")
      }
      let system = try Source.verified(
        Data(contentsOf: systemURL), url: "System",
        pin: "2c7021a6448feb35143c428018548dc1c2653facba577d0a367cda72d8b324f3")
      await stage("Checking Home Screen icon support…")
      icons = IconBackend()
      log(icons.diagnostic)
      next.sources.removeAll { $0.bundled }
      next.sources.insert(studio, at: 0)
      next.sources.insert(system, at: 0)
      await stage("Checking installed packages…")
      try next.check()
      next.prepare(stamp)
      try next.save(file)
      db = next
      log("\(next.installed.count) installed · SHA-256 verified")
      await stage(
        "Ready · \(next.installed.count) installed · \(icons.available ? "Icon choices available" : "Icon changes unavailable")"
      )
      success = true
    } catch { fail(error) }
  }
  func fail(_ error: Error) {
    failure = error.localizedDescription
    log(failure)
  }
  @discardableResult func change(_ update: (inout Library) throws -> Void) -> Bool {
    do {
      var next = db
      try update(&next)
      try next.save(file)
      db = next
      return true
    } catch {
      fail(error)
      return false
    }
  }
  func setIcon(_ name: String?) async {
    guard !changingIcon, db.installed["app.athos.icon"]?.entry.item.isIcon == true else { return }
    changingIcon = true
    defer {
      changingIcon = false
      icons = IconBackend()
    }
    do {
      try await icons.apply(name)
      log("iOS confirmed icon: " + (name ?? "Default"))
    } catch { fail(error) }
  }
  func enqueue(_ op: Operation) {
    queue.removeAll { $0.id == op.id }
    queue.append(op)
  }
  func execute() async {
    guard !busy else { return }
    busy = true
    progress = 0
    failure = ""
    defer { busy = false }
    let plan = queue
    if plan.contains(where: { $0.remove && db.installed[$0.id]?.entry.item.isIcon == true })
      && (changingIcon || UIApplication.shared.alternateIconName != nil)
    {
      fail(Problem("Restore the default ATHOS icon in Installed before removing Monogram."))
      return
    }
    for (i, op) in plan.enumerated() {
      log("Staging " + op.entry.item.name)
      progress = Double(i + 1) / Double(plan.count + 1)
      await Task.yield()
    }
    if change({ $0 = try $0.applying(plan) }) {
      queue = []
      progress = 1
      log("Changes saved. New presets start disabled.")
    }
  }
  nonisolated static func fetch(_ id: String, pin: String) async throws -> Source {
    guard let url = URL(string: id), url.scheme == "https", url.host != nil, url.user == nil,
      url.password == nil
    else { throw Problem("Use an HTTPS index URL without credentials.") }
    let (stream, response) = try await URLSession.shared.bytes(from: url)
    guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.scheme == "https"
    else { throw Problem("Could not retrieve index. Check the URL.") }
    var data = Data()
    for try await byte in stream {
      guard data.count < 2_000_000 else { throw Problem("Index exceeds 2 MB") }
      data.append(byte)
    }
    return try Source.verified(data, url: id, pin: pin)
  }
  func refresh(_ id: String, pin: String, adding: Bool = false) async {
    do {
      let source = try await Self.fetch(id, pin: pin)
      if !adding && !db.sources.contains(where: { $0.id == id && $0.digest == pin }) { return }
      if change({
        $0.sources.removeAll { $0.id == id }
        $0.sources.append(source)
      }) {
        log("Loaded " + source.index.name)
      }
    } catch {
      if let i = db.sources.firstIndex(where: { $0.id == id }) {
        change { $0.sources[i].error = error.localizedDescription }
      }
      fail(error)
    }
  }
  func refreshAll() async {
    for source in db.sources where !source.bundled {
      await refresh(source.id, pin: source.digest)
    }
  }
  func value(_ component: String) -> CGFloat {
    CGFloat(
      db.installed.values.first { $0.enabled && $0.entry.item.component == component }?.value ?? 5)
  }
  func update(_ e: Entry) -> Entry? {
    db.catalog.first {
      $0.id == e.id && $0.source == e.source && $0.item.newer(than: e.item) && db.allowed($0)
    }
  }
}
