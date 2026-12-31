import Foundation

#if canImport(CryptoKit)
  import CryptoKit
#endif

enum Status: String {
  case compatible = "Compatible"
  case experimental = "Experimental"
  case untested = "Untested"
  case incompatible = "Incompatible"
}
struct Problem: LocalizedError {
  let reason: String
  init(_ text: String) { reason = text }
  var errorDescription: String? { reason }
}
struct Item: Codable, Identifiable, Equatable {
  var id, name, developer, version, summary, category, icon, license, date, changes,
    component: String
  var dependencies: [String]
  var initial: Int
  var screenshots: [String] = []
  var minimumOS: Int = 26
  var debDependencies: String?
  var isIcon: Bool { component == "alternateIcon" && id == "app.athos.icon" }
  var isReference: Bool { component == "unsupported" }
  var scope: String {
    if isIcon { return "Home Screen · ATHOS icon" }
    if status == .incompatible { return "Unavailable" }
    return "ATHOS interface only"
  }
  var status: Status {
    if isIcon && minimumOS == 26 { return .untested }
    guard ["spacing", "type", "corners"].contains(component), minimumOS <= 26 else {
      return .incompatible
    }
    return .experimental
  }
  func validate() throws {
    guard id.range(of: "^[a-z0-9][a-z0-9.-]{1,95}$", options: .regularExpression) != nil,
      version.range(
        of: "^(0|[1-9][0-9]{0,5})([.](0|[1-9][0-9]{0,5})){2}$", options: .regularExpression) != nil,
      [name, developer, summary, category, license, changes, icon].allSatisfy({
        !$0.isEmpty && $0.count <= 2048
      }),
      (0...10).contains(initial), dependencies.count <= 16, minimumOS >= 26,
      screenshots.count <= 6, screenshots.allSatisfy({ $0.hasPrefix("https://") }),
      (try? Date.ISO8601FormatStyle().year().month().day().parse(date)) != nil
    else { throw Problem("Invalid manifest for " + id) }
  }
  func newer(than old: Item) -> Bool {
    version.compare(old.version, options: .numeric) == .orderedDescending
  }
}
struct Index: Codable {
  var name, summary: String
  var packages: [Item]
  static func parse(_ data: Data) throws -> Index {
    guard data.count <= 2_000_000, let text = String(data: data, encoding: .utf8) else {
      throw Problem("Expected UTF-8 metadata under 2 MB.")
    }
    if text.trimmingCharacters(in: .whitespacesAndNewlines).first == "{" {
      let index = try JSONDecoder().decode(Index.self, from: data)
      guard !index.name.isEmpty, index.packages.count <= 500,
        Set(index.packages.map(\.id)).count == index.packages.count
      else { throw Problem("Invalid repository or duplicate IDs") }
      try index.packages.forEach { try $0.validate() }
      return index
    }
    var items = [String: Item]()
    for stanza in text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n\n")
    {
      var fields = [String: String]()
      for line in stanza.split(separator: "\n") where !line.hasPrefix(" ") {
        let pair = line.split(separator: ":", maxSplits: 1)
        if pair.count == 2 {
          fields[String(pair[0])] = pair[1].trimmingCharacters(in: .whitespaces)
        }
      }
      guard let id = fields["Package"], let version = fields["Version"] else { continue }
      items[id] = Item(
        id: id, name: fields["Name"] ?? id,
        developer: fields["Author"] ?? fields["Maintainer"] ?? "Unknown", version: version,
        summary: fields["Description"] ?? "", category: fields["Section"] ?? "Other",
        icon: "shippingbox", license: fields["License"] ?? "Unknown", date: "",
        changes: "Unavailable", component: "deb", dependencies: [], initial: 0,
        debDependencies: fields["Depends"])
    }
    guard !items.isEmpty else { throw Problem("Expected ATHOS JSON or plain Packages index") }
    return Index(name: "Debian Packages", summary: "Metadata only", packages: Array(items.values))
  }
}
struct Source: Codable, Identifiable {
  var id: String
  var index: Index
  var error: String?
  var digest: String = ""
  var bundled: Bool { id == "Studio" || id == "System" }
  static func verified(_ bytes: Data, url: String, pin: String) throws -> Source {
    #if canImport(CryptoKit)
      let hash = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
      guard pin.isEmpty || hash == pin.lowercased() else {
        throw Problem("SHA-256 mismatch. Verify with the publisher.")
      }
      return Source(id: url, index: try Index.parse(bytes), digest: pin.isEmpty ? "" : hash)
    #else
      throw Problem("CryptoKit required")
    #endif
  }
}
struct Entry: Identifiable, Equatable, Codable {
  var source: String
  var item: Item
  var id: String { item.id }
}
struct Install: Codable {
  var entry: Entry
  var enabled = false
  var value: Int
  var previous: Int?
}
struct Operation: Identifiable, Equatable {
  var entry: Entry
  var remove: Bool = false
  var id: String { entry.id }
}
struct Library: Codable {
  var sources = [Source]()
  var installed = [String: Install]()
  var pendingRestore = [String]()
  var environment = ""
  var catalog: [Entry] {
    sources.flatMap { s in s.index.packages.map { Entry(source: s.id, item: $0) } }
  }
  func allowed(_ e: Entry) -> Bool {
    (!e.item.isIcon || e.source == "System")
      && e.item.status != .incompatible
      && sources.contains {
        $0.id == e.source && $0.error == nil && !$0.digest.isEmpty
          && $0.index.packages.contains(e.item)
      }
  }
  func applying(_ queue: [Operation]) throws -> Library {
    var next = self
    for op in queue {
      let e = op.entry
      if op.remove {
        next.installed.removeValue(forKey: e.id)
        continue
      }
      try e.item.validate()
      guard allowed(e) else {
        throw Problem("Unsupported, stale or unverified package: " + e.item.name)
      }
      var install = installed[e.id] ?? Install(entry: e, value: e.item.initial)
      if let old = installed[e.id] {
        guard old.entry.source == e.source, old.entry.item.component == e.item.component,
          e.item.newer(than: old.entry.item)
        else { throw Problem("Source conflict or invalid upgrade") }
      }
      install.entry = e
      next.installed[e.id] = install
    }
    try next.check()
    return next
  }
  func check() throws {
    var seen = Set<String>()
    var path = Set<String>()
    func visit(_ id: String) throws {
      if seen.contains(id) { return }
      guard let p = installed[id], p.entry.id == id, p.entry.item.status != .incompatible,
        (0...10).contains(p.value)
      else { throw Problem("Missing or unsupported package: " + id) }
      if p.entry.item.isIcon && (p.entry.source != "System" || p.enabled) {
        throw Problem("Icon changes must be confirmed by iOS.")
      }
      try p.entry.item.validate()
      guard path.count < 64, path.insert(id).inserted else {
        throw Problem("Circular or excessively deep dependency: " + id)
      }
      for dep in p.entry.item.dependencies {
        try visit(dep)
        if p.enabled && installed[dep]?.enabled != true {
          throw Problem("Enable dependency " + dep + " first")
        }
      }
      path.remove(id)
      seen.insert(id)
    }
    for id in installed.keys { try visit(id) }
    let active = installed.values.filter(\.enabled).map { $0.entry.item.component }
    guard Set(active).count == active.count else {
      throw Problem("Disable the other preset for this component first.")
    }
  }
  mutating func prepare(_ stamp: String) {
    if environment != stamp {
      pendingRestore = Array(Set(pendingRestore + installed.filter { $0.value.enabled }.map(\.key)))
        .sorted()
      for id in pendingRestore { installed[id]?.enabled = false }
      environment = stamp
    }
  }
  mutating func restore(_ selection: Set<String>) throws {
    var next = self
    for id in pendingRestore where selection.contains(id) { next.installed[id]?.enabled = true }
    next.pendingRestore = []
    try next.check()
    self = next
  }
  func save(_ url: URL) throws {
    try check()
    try JSONEncoder().encode(self).write(to: url, options: .atomic)
  }
  static func load(_ url: URL) throws -> Library {
    guard FileManager.default.fileExists(atPath: url.path) else { return Library() }
    let result = try JSONDecoder().decode(Library.self, from: Data(contentsOf: url))
    try result.check()
    return result
  }
}
