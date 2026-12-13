import Foundation
import Testing
@testable import Monolith

struct AppMenuTests {
    @Test func appMenuContainsAllSixPolishedItemsWithDestructiveLogOut() {
        #expect(AppMenuItem.allCases == [.profile, .settings, .units, .privacy, .help, .logOut])
        #expect(!AppMenuItem.profile.isDestructive)
        #expect(!AppMenuItem.settings.isDestructive)
        #expect(!AppMenuItem.units.isDestructive)
        #expect(!AppMenuItem.privacy.isDestructive)
        #expect(!AppMenuItem.help.isDestructive)
        #expect(AppMenuItem.logOut.isDestructive)
    }
}
