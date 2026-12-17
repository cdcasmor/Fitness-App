import XCTest
@testable import Monolith

final class AlternativeGroupsTests: XCTestCase {
    func testEveryAlternativeLandsInExactlyOneSectionInFixedOrder() {
        let sections = AlternativeGroups.sections(AlternativesCatalog.items)
        XCTAssertEqual(sections.map(\.title), AlternativeGroups.order)
        XCTAssertEqual(sections.flatMap(\.items).count, AlternativesCatalog.items.count)
        XCTAssertTrue(sections[0].items.contains { $0.id == "alt_boxing" })
        XCTAssertTrue(sections[1].items.contains { $0.id == "alt_swim" })
    }

    func testEmptySectionsAreDropped() {
        let onlyRuns = AlternativesCatalog.items.filter { $0.id.hasPrefix("alt_run") }
        XCTAssertEqual(AlternativeGroups.sections(onlyRuns).map(\.title), ["Cardio"])
    }

    func testHeroPickIsStableAndBundled() {
        for item in AlternativesCatalog.items {
            let a = AlternativeGroups.heroAsset(forId: item.id)
            XCTAssertEqual(a, AlternativeGroups.heroAsset(forId: item.id))
            // D-54: activities with their own bundled photo use it; the rest fall back to a generic hero.
            let isActivityPhoto = ActivityPhoto(rawValue: a)?.isBundled == true
            XCTAssertTrue(isActivityPhoto || MediaAssets.allHeroNames.contains(a), "\(item.id) → \(a)")
        }
    }

    func testIntensityLabels() {
        let byId = Dictionary(uniqueKeysWithValues: AlternativesCatalog.items.map { ($0.id, $0) })
        XCTAssertEqual(AlternativeGroups.intensity(for: byId["alt_run_easy"]!), "Low")
        XCTAssertEqual(AlternativeGroups.intensity(for: byId["alt_boxing"]!), "High")
    }
}
