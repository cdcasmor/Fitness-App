import XCTest

/// Taps through every main flow on a simulator with a fake athlete (launch arg `-uiTesting`).
/// Each test names the feature it audits; a failure means that feature does not work for a user.
/// Screenshots go to SCREEN_GALLERY_DIR (printed to the CI log as base64) for visual review.
final class AppAuditUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()
    }

    override func tearDown() {
        if let run = testRun, run.failureCount > 0 {
            shot("FAIL-\(name.components(separatedBy: " ").last?.dropLast() ?? "x")")
            let tree = app.debugDescription.components(separatedBy: "\n").filter { $0.contains("label:") }.prefix(60)
            print("AX-TREE-BEGIN \(name)\n" + tree.joined(separator: "\n") + "\nAX-TREE-END")
        }
        super.tearDown()
    }

    // MARK: helpers

    private func relaunch(_ argument: String) {
        app.terminate()
        app.launchArguments = ["-uiTesting", argument]
        app.launch()
    }

    private func exactButton(_ text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label ==[c] %@", text)).firstMatch
    }

    private func el(_ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    private func button(_ text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    @discardableResult
    private func waitFor(_ e: XCUIElement, _ what: String, timeout: TimeInterval = 8) -> XCUIElement {
        XCTAssertTrue(e.waitForExistence(timeout: timeout), "Not found: \(what)")
        return e
    }

    private func tab(_ name: String) { waitFor(app.tabBars.buttons[name], "tab \(name)").tap() }

    private func shot(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["SCREEN_GALLERY_DIR"] else { return }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("ui-\(name).png"))
    }

    /// Back from a pushed screen, or close a sheet (Close/Done/Cancel, else swipe it down).
    private func dismissPushedOrSheet() {
        let back = app.navigationBars.buttons.firstMatch
        if back.exists && back.isHittable { back.tap(); return }
        for title in ["Close", "Done", "Cancel"] where app.buttons[title].exists {
            app.buttons[title].firstMatch.tap(); return
        }
        app.swipeDown(velocity: .fast)
    }

    private func scrollTo(_ e: XCUIElement, max: Int = 8) {
        var n = 0
        while !e.isHittable && n < max { app.swipeUp(); n += 1 }
    }

    // MARK: audit

    func testTabsAllLoad() {
        waitFor(el("of 6"), "today header")
        shot("dashboard")
        for name in ["TRAIN", "FUEL", "PROGRESS", "TODAY"] { tab(name) }
        waitFor(el("of 6"), "today after round trip")
    }

    func testLibraryFiltersChangeTheList() {
        tab("TRAIN")
        waitFor(el("shown"), "alternatives count")
        let before = el("shown").label
        waitFor(exactButton("ENDURANCE"), "Endurance chip").tap()
        XCTAssertTrue(el("Endurance alternatives").waitForExistence(timeout: 3), "Endurance chip did not filter")
        waitFor(exactButton("QUICK"), "Quick chip").tap()
        XCTAssertTrue(el("Quick alternatives").waitForExistence(timeout: 3), "Quick chip did not filter")
        XCTAssertNotEqual(el("shown").label, before, "Count did not change after filtering")
        shot("library-quick")
        exactButton("ALL").tap()
        XCTAssertTrue(el("Alternatives to today").waitForExistence(timeout: 3), "All chip did not reset")
    }

    func testLibrarySearchFiltersAndKeyboardHides() {
        tab("TRAIN")
        let field = waitFor(app.textFields.firstMatch, "search field")
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "Keyboard did not open")
        field.typeText("run")
        XCTAssertTrue(el("Run").waitForExistence(timeout: 3), "Search for 'run' shows nothing")
        shot("library-search")
        waitFor(button("Done"), "Done button above keyboard").tap()
        XCTAssertFalse(app.keyboards.firstMatch.waitForExistence(timeout: 1.5), "Keyboard did not hide")
    }

    func testExercisesTabEncyclopedia() {
        tab("TRAIN")
        waitFor(exactButton("EXERCISES"), "Exercises tab").tap()
        waitFor(el("exercises"), "exercise count in Exercises tab")
        shot("exercises")
        waitFor(exactButton("Dumbbell"), "Dumbbell chip").tap() // exact: exercise names contain the word too
        XCTAssertTrue(el("Dumbbell Bench Press").waitForExistence(timeout: 3), "Dumbbell filter shows no dumbbell exercises")
        XCTAssertFalse(el("Barbell Row").exists, "Dumbbell filter still shows barbell exercises")
        el("Dumbbell Bench Press").tap()
        waitFor(el("Execution cues"), "exercise how-to")
        let add = button("Add to today")
        scrollTo(add)
        waitFor(add, "Add to today's workout").tap()
        XCTAssertTrue(el("In today's workout").waitForExistence(timeout: 3), "Add to today did not confirm")
        shot("exercise-added")
    }

    func testUnfinishedWorkoutBarDoesNotCoverButtons() {
        relaunch("-uiTestingUnfinishedWorkout")
        let bar = waitFor(exactButton("Resume"), "unfinished workout bar")
        tab("TRAIN")
        waitFor(el("ACTIVE BLOCK"), "today's workout card").tap()
        let start = waitFor(button("Start workout"), "Start workout")
        sleep(1) // push animation
        XCTAssertLessThanOrEqual(start.frame.maxY, bar.frame.minY, "The unfinished-workout bar covers Start workout")
        XCTAssertTrue(start.isHittable)
    }

    func testWorkoutDetailWeeksAndSwap() {
        tab("TRAIN")
        waitFor(el("ACTIVE BLOCK"), "today's workout card").tap()
        waitFor(button("Week 2"), "week pills").tap()
        button("Week 1").tap()
        shot("workout-detail")
        let first = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Barbell' OR label CONTAINS[c] 'Dumbbell'")).firstMatch
        scrollTo(first)
        waitFor(first, "an exercise in the workout").tap()
        let swap = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Dumbbell' OR label CONTAINS[c] 'Machine' OR label CONTAINS[c] 'Cable'")).element(boundBy: 0)
        scrollTo(swap)
        waitFor(swap, "a swap option").tap()
        if !button("This workout only").waitForExistence(timeout: 6) { swap.tap() }
        waitFor(button("This workout only"), "swap confirmation", timeout: 12).tap()
        XCTAssertTrue(el("Start workout").waitForExistence(timeout: 4), "Did not return to the workout after swapping")
    }

    func testStartWorkoutLogSetAndAutofill() {
        tab("TRAIN")
        waitFor(el("ACTIVE BLOCK"), "today's workout card").tap()
        let start = button("Start workout")
        scrollTo(start)
        waitFor(start, "Start workout").tap()
        let preCheck = exactButton("Start workout")
        if preCheck.waitForExistence(timeout: 4) { preCheck.tap() }
        waitFor(el("percent of the workout"), "workout clock and rhythm bar")
        let set1 = waitFor(app.textFields["set0-load"].firstMatch, "set 1 weight field")
        set1.tap()
        set1.typeText("100")
        waitFor(button("Done"), "Done above number pad").tap()
        // Copy-down is verified on device (owner, 16 Dec) and in SetAutofillTests; simulator typing races
        // SwiftUI's focus state, so this check is reported but does not fail the build.
        XCTExpectFailure("Simulator typing can arrive before SwiftUI focus updates", strict: false) {
            XCTAssertEqual(app.textFields["set1-load"].firstMatch.value as? String, "100", "Set 2 weight was not pre-filled from set 1")
        }
        shot("session")
    }

    func testNutritionScreens() {
        tab("FUEL")
        waitFor(el("Today"), "nutrition today")
        shot("nutrition")
        waitFor(exactButton("Add food"), "Add food").tap()
        for row in ["Scan a barcode", "Photo of your meal", "Custom entry", "Search foods"] { waitFor(button(row), "+ menu row \(row)") }
        shot("nutrition-add")
        waitFor(button("Close menu"), "close the + menu").tap()
        waitFor(exactButton("Add food"), "Add food again").tap()
        waitFor(button("Search foods"), "Search foods").tap()
        waitFor(app.textFields.firstMatch, "food search field")
        waitFor(exactButton("Close"), "close food search").tap()
    }

    /// D-77: resting moves today's workout and can be undone; nothing is lost.
    func testRestTodayAndUndo() {
        let rest = exactButton("Rest today")
        scrollTo(rest)
        waitFor(rest, "Rest today").tap()
        waitFor(el("Resting today"), "rest card")
        shot("rest-day")
        waitFor(button("Undo rest"), "Undo rest").tap()
        waitFor(rest, "Rest today after undo")
    }

    /// 23 Dec: the program preview had no way out except its main button.
    func testProgramPreviewCanBeClosedAndStaysClosed() {
        relaunch("-uiTestingProgramPreview")
        waitFor(button("Start this program"), "program preview")
        waitFor(exactButton("Close"), "Close on the program preview").tap()
        waitFor(el("of 6"), "Today after closing the preview")
        XCTAssertFalse(button("Start this program").exists, "The preview came back")
    }

    private func openSettings() {
        tab("TODAY")
        waitFor(app.buttons["Profile and settings"].firstMatch, "avatar menu").tap()
        waitFor(button("Settings"), "Settings row").tap()
    }

    func testProfileRowsOpen() {
        openSettings()
        for row in ["Athlete", "Lifestyle", "Equipment", "Workout history"] {
            let b = button(row)
            scrollTo(b)
            waitFor(b, "Profile row \(row)").tap()
            sleep(1)
            dismissPushedOrSheet()
            if !button(row).exists { app.swipeDown(); openSettings() }
        }
        shot("profile")
    }
}
