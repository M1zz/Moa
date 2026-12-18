import XCTest

/// 첫 화면(앨범 목록)을 접근성 점검(대비 · 누르는 자리 크기 · 큰 글씨 · 설명)으로 훑는다.
final class AccessibilityAuditTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        // 첫 실행 안내는 따로 본다 — 여기서는 바로 목록으로.
        app.launchArguments += ["-hasSeenOnboarding", "YES", "-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        app.launch()
        return app
    }

    func testEventListPassesAudit() throws {
        let app = launch()
        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 20))
        try app.performAccessibilityAudit()
    }
}
