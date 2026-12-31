import XCTest

/// 앱을 새로 깐 상태에서 첫 안내부터 본다. 돌리기 전에 앱을 지워야 한다(`simctl uninstall`).
final class QAFirstRunTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// 첫 안내가 뜨고, 끝까지 넘기면 빈 첫 화면이 나오고, 다시 켜면 안내가 또 뜨지 않는다.
    func testFirstRunOnboardingThenEmptyHome() {
        run(lang: "ko", locale: "ko_KR", createLabel: "앨범 만들기", next: "다음", expectHangul: true)
    }

    /// 영어도 같다. 빈 첫 화면에서 Create Album 을 누르면 만들기 화면이 뜬다.
    func testFirstRunOnboardingEnglish() {
        run(lang: "en-US", locale: "en_US", createLabel: "Create Album", next: "Next", expectHangul: false)
    }

    private func run(lang: String, locale: String, createLabel: String, next: String, expectHangul: Bool) {
        let app = QA.makeApp(lang: lang, locale: locale)
        app.launch()
        sleep(2)
        QA.dump(self, app, "\(lang)-onboarding-0")
        XCTAssertTrue(app.buttons[next].firstMatch.waitForExistence(timeout: 10), "새로 깐 앱에 첫 안내가 뜨지 않는다")
        var hangul: [String] = []
        for i in 1..<9 {
            if !expectHangul { hangul += QA.visibleTexts(app).filter(QA.hasHangul) }
            let b = app.buttons.matching(NSPredicate(format: "label IN %@", ["다음", "Next", "시작하기", "Get Started", "Start"])).firstMatch
            guard b.waitForExistence(timeout: 2) else { break }
            b.tap(); sleep(1)
            QA.dump(self, app, "\(lang)-onboarding-\(i)")
        }
        let create = app.buttons[createLabel].firstMatch
        XCTAssertTrue(create.waitForExistence(timeout: 8), "안내를 끝내도 빈 첫 화면이 나오지 않는다")
        app.terminate(); app.launch()
        XCTAssertTrue(create.waitForExistence(timeout: 10), "다시 켜면 첫 화면이 바로 나오지 않는다")
        XCTAssertFalse(app.buttons[next].exists, "끝낸 첫 안내가 다시 뜬다")
        create.tap()
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 5), "\(createLabel) 을 눌러도 만들기 화면이 뜨지 않는다")
        XCTAssertEqual(hangul, [], "영어 첫 안내에 한글이 보인다")
    }

    /// 첫 안내를 끝내지 않고 앱을 끄면 다음에 켤 때 안내가 다시 뜨는지 기록한다(버그인지 설계인지 못 가려 단언하지 않는다 — 보고서 '의심').
    func testUnfinishedOnboardingComesBack() {
        let app = QA.makeApp(); app.launch()
        XCTAssertTrue(app.buttons["다음"].firstMatch.waitForExistence(timeout: 10), "새로 깐 앱에 첫 안내가 뜨지 않는다")
        sleep(1); app.terminate(); app.launch()
        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10) || app.buttons["다음"].exists)
        let back = app.buttons["다음"].firstMatch.waitForExistence(timeout: 5)
        QA.shot(self, app, "unfinished-onboarding-second-launch")
        print("=== ONBOARDING_BACK \(back) ===")
    }
}
