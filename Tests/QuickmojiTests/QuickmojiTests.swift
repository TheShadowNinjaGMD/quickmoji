import XCTest
@testable import Quickmoji
final class QuickmojiTests: XCTestCase {
  func testTriggerParse() {
    XCTAssertEqual(Trigger.parse("hi :rocket"), ":rocket")
    XCTAssertEqual(Trigger.parse("hi \\happy"), "\\happy")
    XCTAssertEqual(Trigger.parse(";cat"), ";cat")
    XCTAssertNil(Trigger.parse("meet at 10:30"))
    XCTAssertNil(Trigger.parse("https://example.com"))
    XCTAssertNil(Trigger.parse("a:bc"))
  }
  func testSearchRanking() {
    let items = [Item(text: "🧑‍🚀", name: "astronaut rocket person"), Item(text: "🚀", name: "rocket")]
    XCTAssertEqual(Catalog.search(items, "roc").first?.text, "🚀")
    XCTAssertEqual(Catalog.search(items, "astro").count, 1)
  }
  func testExactMatchUsesCodes() {
    XCTAssertNotNil(Catalog.exact("rocket"))
    XCTAssertNil(Catalog.exact("zzzznotanemoji"))
  }
}
