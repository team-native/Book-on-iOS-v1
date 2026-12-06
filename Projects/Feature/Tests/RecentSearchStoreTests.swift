import XCTest
@testable import Feature

@MainActor
final class RecentSearchStoreTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "RecentSearchStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testAddPutsNewestKeywordFirst() {
        let store = RecentSearchStore(defaults: defaults)
        store.add("스위프트")
        store.add("해리포터")

        XCTAssertEqual(store.keywords, ["해리포터", "스위프트"])
    }

    func testAddTrimsAndIgnoresBlankKeyword() {
        let store = RecentSearchStore(defaults: defaults)
        store.add("  자바  ")
        store.add("   ")

        XCTAssertEqual(store.keywords, ["자바"])
    }

    func testDuplicateKeywordMovesToTopWithoutRepeating() {
        let store = RecentSearchStore(defaults: defaults)
        store.add("Swift")
        store.add("Kotlin")
        store.add("swift")

        XCTAssertEqual(store.keywords, ["swift", "Kotlin"])
    }

    func testKeepsOnlyMaxCountKeywords() {
        let store = RecentSearchStore(defaults: defaults, maxCount: 3)
        ["a", "b", "c", "d"].forEach(store.add)

        XCTAssertEqual(store.keywords, ["d", "c", "b"])
    }

    func testRemoveDeletesSingleKeyword() {
        let store = RecentSearchStore(defaults: defaults)
        store.add("a")
        store.add("b")
        store.remove("a")

        XCTAssertEqual(store.keywords, ["b"])
    }

    func testRemoveAllClearsKeywordsAndStorage() {
        let store = RecentSearchStore(defaults: defaults)
        store.add("a")
        store.removeAll()

        XCTAssertTrue(store.keywords.isEmpty)
        XCTAssertNil(defaults.stringArray(forKey: RecentSearchStore.defaultStorageKey))
    }

    func testKeywordsPersistAcrossInstances() {
        RecentSearchStore(defaults: defaults).add("도서관")

        XCTAssertEqual(RecentSearchStore(defaults: defaults).keywords, ["도서관"])
    }
}
