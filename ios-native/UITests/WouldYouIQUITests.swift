import XCTest

final class WouldYouIQUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testOnboardingFlowCompletes() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITEST_ONBOARDING"]
        app.launch()

        let nameField = app.textFields["onboarding_name_field"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText("Milan")

        app.buttons["onboarding_continue_name"].tap()

        for id in ["exercise", "study", "startup", "read"] {
            let btn = app.buttons["priority_option_\(id)"]
            XCTAssertTrue(btn.waitForExistence(timeout: 3))
            btn.tap()
        }

        app.buttons["onboarding_start_tournament"].tap()

        for _ in 0..<3 {
            let optionA = app.buttons["tournament_option_a"]
            XCTAssertTrue(optionA.waitForExistence(timeout: 3))
            optionA.tap()
        }

        let finish = app.buttons["onboarding_finish"]
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        finish.tap()

        XCTAssertTrue(app.buttons["arena_btn_yes"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testCoreTabsAndCaptureScreenshots() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITEST_SAMPLE_DATA"]
        app.launch()

        XCTAssertTrue(app.buttons["arena_btn_yes"].waitForExistence(timeout: 5))
        attachScreenshot(named: "01_arena", app: app)

        // Commit one pairwise choice
        app.buttons["arena_btn_yes"].tap()

        // Navigate to Tasks tab
        app.tabBars.buttons["Tasks"].tap()
        XCTAssertTrue(app.buttons["tasks_subtab_elo"].waitForExistence(timeout: 4))
        attachScreenshot(named: "02_tasks", app: app)

        // Navigate to ELO subtab
        app.buttons["tasks_subtab_elo"].tap()
        XCTAssertTrue(app.buttons["elo_rank_now_btn"].waitForExistence(timeout: 4))
        attachScreenshot(named: "03_elo", app: app)

        // Navigate to For You tab
        app.tabBars.buttons["For You"].tap()
        XCTAssertTrue(app.buttons["foryou_start_focus"].waitForExistence(timeout: 4))
        attachScreenshot(named: "04_for_you", app: app)

        // Open Focus Runner sheet
        app.buttons["foryou_start_focus"].tap()
        XCTAssertTrue(app.buttons["runner_complete_task"].waitForExistence(timeout: 4))
        attachScreenshot(named: "05_focus_runner", app: app)
        app.buttons["runner_close"].tap()

        // Navigate to Budget tab
        app.tabBars.buttons["Budget"].tap()
        XCTAssertTrue(app.buttons["budget_rank_btn"].waitForExistence(timeout: 4))
        attachScreenshot(named: "06_budget", app: app)

        // Navigate to Settings tab
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["settings_delete_all"].waitForExistence(timeout: 4))
    }

    @MainActor
    private func attachScreenshot(named name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
