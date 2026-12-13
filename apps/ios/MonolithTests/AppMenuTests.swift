import Foundation
import Testing
@testable import Monolith

struct AppMenuTests {
    @Test func appMenuContainsRequiredItemsWithSignOutDisabled() {
        #expect(AppMenuItem.allCases == [.settings, .profile, .help, .signOut])
        #expect(AppMenuItem.settings.isEnabled)
        #expect(AppMenuItem.profile.isEnabled)
        #expect(AppMenuItem.help.isEnabled)
        #expect(!AppMenuItem.signOut.isEnabled)
    }
}
