import XCTest

@testable import Engine

final class EngineTests: XCTestCase {
  func fixture() throws -> Library {
    let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
      .deletingLastPathComponent().appendingPathComponent("App/Studio.json")
    return Library(sources: [
      Source(id: "studio", index: try Index.parse(Data(contentsOf: url)), digest: "bundle")
    ])
  }
  func testParsing() throws {
    let db = try fixture()
    XCTAssertEqual(db.catalog.count, 3)
    XCTAssertThrowsError(try Index.parse(Data("{}".utf8)))
    let deb = try Index.parse(Data("Package: test\nVersion: 1.0".utf8))
    XCTAssertEqual(deb.packages.first?.status, .incompatible)
  }
  func testValidation() throws {
    var p = try fixture().catalog[0].item
    p.version = "1.0"
    XCTAssertThrowsError(try p.validate())
    p.version = "1.0.1"
    p.initial = 11
    XCTAssertThrowsError(try p.validate())
  }
  func testTrust() throws {
    var db = try fixture()
    db.sources[0].digest = ""
    XCTAssertThrowsError(try db.applying([Operation(entry: db.catalog[0])]))
  }
  func testQueue() throws {
    var db = try fixture()
    let entries = db.catalog
    db = try db.applying(entries.map { Operation(entry: $0) })
    XCTAssertEqual(db.installed.count, 3)
    db.sources[0].index.packages[0].version = "1.1.0"
    db = try db.applying([
      Operation(entry: db.catalog[0]), Operation(entry: entries[1], remove: true),
    ])
    XCTAssertEqual(db.installed.count, 2)
    XCTAssertEqual(db.installed[entries[0].id]?.entry.item.version, "1.1.0")
  }
  func testDependencies() throws {
    var db = try fixture()
    db.sources[0].index.packages[0].dependencies = [db.catalog[1].id]
    XCTAssertThrowsError(try db.applying([Operation(entry: db.catalog[0])]))
    let ops = db.catalog.map { Operation(entry: $0) }
    let next = try db.applying(ops)
    XCTAssertThrowsError(try next.applying([Operation(entry: db.catalog[1], remove: true)]))
    db.sources[0].index.packages[1].dependencies = [db.catalog[0].id]
    XCTAssertThrowsError(try db.applying(db.catalog.map { Operation(entry: $0) }))
    XCTAssertTrue(db.installed.isEmpty)
  }
  func testPersistenceAndConsent() throws {
    var db = try fixture()
    let e = db.catalog[0]
    db = try db.applying([Operation(entry: e)])
    db.installed[e.id]?.enabled = true
    db.installed[e.id]?.value = 4
    db.prepare("new")
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: url) }
    try db.save(url)
    db = try Library.load(url)
    XCTAssertEqual(db.installed[e.id]?.enabled, false)
    XCTAssertEqual(db.installed[e.id]?.value, 4)
    try db.restore([e.id])
    XCTAssertEqual(db.installed[e.id]?.enabled, true)
    db.prepare("again")
    try db.restore([])
    XCTAssertEqual(db.installed[e.id]?.enabled, false)
  }
}

extension EngineTests {
  func testExampleAndUnknownComponent() throws {
    let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
      .deletingLastPathComponent().appendingPathComponent("Examples/index.json")
    var item = try Index.parse(Data(contentsOf: url)).packages[0]
    XCTAssertEqual(item.status, .experimental)
    item.component = "unsupported"
    XCTAssertEqual(item.status, .incompatible)
  }
  func testStaleQueue() throws {
    var db = try fixture()
    let op = Operation(entry: db.catalog[0])
    db.sources[0].index.packages[0].initial = 0
    XCTAssertThrowsError(try db.applying([op]))
  }
  func testInvalidSelectionIsAtomic() throws {
    var db = try fixture()
    db.sources[0].index.packages[0].dependencies = [db.catalog[1].id]
    db = try db.applying(db.catalog.map { Operation(entry: $0) })
    let ids = db.catalog.map(\.id)
    for id in ids { db.installed[id]?.enabled = true }
    db.prepare("new")
    XCTAssertThrowsError(try db.restore([ids[0]]))
    XCTAssertEqual(db.pendingRestore.count, 3)
    XCTAssertTrue(db.installed.values.allSatisfy { !$0.enabled })
    try db.restore(Set(ids))
    XCTAssertTrue(db.installed.values.allSatisfy(\.enabled))
  }
  #if canImport(CryptoKit)
    func testDigest() throws {
      let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("App/Studio.json")
      let bytes = try Data(contentsOf: url)
      XCTAssertThrowsError(try Source.verified(bytes, url: "test", pin: "wrong"))
      XCTAssertNoThrow(
        try Source.verified(
          bytes, url: "test",
          pin: "0ea13c39e9ca1d7a94eb427c05f5be6bd97fb2f7367bff69983d7838b2b25d80"))
    }
  #endif
}

extension EngineTests {
  func systemLibrary() throws -> Library {
    let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
      .deletingLastPathComponent().appendingPathComponent("App/System.json")
    let index = try Index.parse(Data(contentsOf: url))
    return Library(sources: [Source(id: "System", index: index, digest: "bundle")])
  }
  func testBlockedReferences() throws {
    let db = try systemLibrary()
    let blocked = db.catalog.filter { $0.item.isReference }
    XCTAssertEqual(blocked.count, 19)
    for entry in blocked {
      XCTAssertEqual(entry.item.status, .incompatible)
      XCTAssertThrowsError(try db.applying([Operation(entry: entry)]))
    }
  }
  func testIconScopeAndConsent() throws {
    var db = try systemLibrary()
    let icon = db.catalog[0]
    XCTAssertEqual(icon.item.status, .untested)
    var next = try db.applying([Operation(entry: icon)])
    next.installed[icon.id]?.enabled = true
    XCTAssertThrowsError(try next.check())
    db.sources[0].id = "https://example.org"
    XCTAssertThrowsError(try db.applying([Operation(entry: db.catalog[0])]))
  }
}
