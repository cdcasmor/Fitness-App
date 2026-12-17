import HealthKit
import Testing
@testable import Monolith

@Suite("D-54 Activity photos")
struct ActivityPhotoTests {
    @Test func everyLibraryActivityGetsItsOwnFamily() {
        #expect(ActivityPhoto.forProtocolId("alt_row") == .row)
        #expect(ActivityPhoto.forProtocolId("alt_boxing") == .boxing)
        #expect(ActivityPhoto.forProtocolId("alt_hyrox") == .hyrox)
        #expect(ActivityPhoto.forProtocolId("alt_swim") == .swim)
        #expect(ActivityPhoto.forProtocolId("alt_cycle") == .cycle)
        #expect(ActivityPhoto.forProtocolId("alt_kettlebell") == .kettlebell)
        #expect(ActivityPhoto.forProtocolId("alt_calisthenics") == .bodyweight)
        #expect(ActivityPhoto.forProtocolId("quick_yoga") == .pilates)
        for item in AlternativesCatalog.items + QuickSessionCatalog.items {
            #expect(ActivityPhoto.forProtocolId(item.id) != nil, "\(item.id) has no photo family")
        }
    }

    @Test func watchActivityTypesMapToMatchingPhotos() {
        #expect(ActivityPhoto.forActivity(.rowing) == .row)
        #expect(ActivityPhoto.forActivity(.kickboxing) == .boxing)
        #expect(ActivityPhoto.forActivity(.yoga) == .pilates)
        #expect(ActivityPhoto.forActivity(.walking) == .run)
        #expect(ActivityPhoto.forActivity(.traditionalStrengthTraining) == .liftUpper)
        #expect(ActivityPhoto.forActivity(.golf) == .hiit)
    }

    @Test func sessionLabelsPickTheRightFamily() {
        #expect(ActivityPhoto.forSessionLabel("ROW 30") == .row)
        #expect(ActivityPhoto.forSessionLabel("Boxing Rounds") == .boxing)
        #expect(ActivityPhoto.forSessionLabel("LOWER A") == .liftLower)
        #expect(ActivityPhoto.forSessionLabel("PUSH") == .liftUpper)
        #expect(ActivityPhoto.allCases.count == 12)
    }
}
