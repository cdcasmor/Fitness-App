import Testing
@testable import Monolith

struct AppInfoTests {
    @Test func formatsVersionAndBuild() {
        #expect(AppInfo.label(version: "0.1.0", build: "7") == "v0.1.0 (7)")
    }

    @Test func fallsBackWhenMissing() {
        #expect(AppInfo.label(version: nil, build: nil) == "v0 (0)")
    }
}
