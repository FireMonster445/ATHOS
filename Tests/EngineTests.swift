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
