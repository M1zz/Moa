import XCTest

/// 설정 안쪽 화면을 언어마다 하나씩 열어 글과 돌아오는 길을 본다. 문구 대신 줄의 자리로 찾는다.
final class QASettingsScreensTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    private func walk(lang: String, locale: String, rows: [String], hangulOK: Bool) {
        let app = QA.makeApp(lang: lang, locale: locale); app.launch(); QA.passOnboarding(app)
        var problems: [String] = []
        for (i, row) in rows.enumerated() {
            if !app.navigationBars[hangulOK ? "설정" : "Settings"].exists { app.navigationBars.buttons.firstMatch.tap(); sleep(1) }
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
            for _ in 0..<2 where !(b.exists && b.isHittable) { app.swipeUp(); usleep(400_000) }
            guard b.exists else { problems.append("설정에 '\(row)' 줄이 없다"); continue }
            b.tap(); sleep(2)
            QA.shot(self, app, "\(lang)-set\(i)")
            print("=== SET \(lang) \(row) ===")
            for t in QA.visibleTexts(app) {
                if t.hasPrefix("QA") { continue } // 뒤에 깔린 목록의, 시험이 만든 앨범 이름
                print("  · \(t)")
                if !hangulOK && QA.hasHangul(t) { problems.append("[\(row)] 한글이 보임: \(t)") }
                if QA.looksLikeKey(t) { problems.append("[\(row)] 번역 키가 보임: \(t)") }
            }
            app.terminate(); app.launch()
        }
        XCTAssertEqual(problems, [], "[\(lang)] 설정 안쪽 화면 문제")
    }

    func testKorean() { walk(lang: "ko", locale: "ko_KR", rows: ["앱 소개", "앞으로 만들 기능", "피드백 보내기", "Siri와 단축어", "함께 쓰", "내 데이터", "백업 및 복원", "개발자 응원하기"], hangulOK: true) }
    func testEnglishUS() { walk(lang: "en-US", locale: "en_US", rows: ["About SendMe", "Coming Features", "Send Feedback", "Siri & Shortcuts", "Apps that work together", "Where My Data Lives", "Backup & Restore", "Support the Developer"], hangulOK: false) }

    private func openSettings(_ app: XCUIApplication, _ row: String) {
        app.navigationBars.buttons["설정"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["설정"].waitForExistence(timeout: 5))
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
        for _ in 0..<2 where !(b.exists && b.isHittable) { app.swipeUp(); usleep(400_000) }
        b.tap(); sleep(1)
    }

    private func flip(_ sw: XCUIElement) { sw.switches.firstMatch.exists ? sw.switches.firstMatch.tap() : sw.tap(); sleep(1) }

    /// '앱을 더 좋게 만들 데이터 보내기' 를 끄면 다시 켠 뒤에도 꺼져 있다.
    func testDataSwitchPersists() {
        continueAfterFailure = false
        let app = QA.makeApp(); app.launch(); QA.passOnboarding(app)
        openSettings(app, "내 데이터")
        let sw = app.switches["앱을 더 좋게 만들 데이터 보내기"].firstMatch
        XCTAssertTrue(sw.waitForExistence(timeout: 5))
        let before = sw.value as? String
        flip(sw)
        let after = sw.value as? String
        XCTAssertNotEqual(before, after, "스위치를 눌러도 바뀌지 않는다")
        QA.relaunch(app); openSettings(app, "내 데이터")
        XCTAssertEqual(sw.value as? String, after, "바꾼 스위치가 다시 켠 뒤 돌아갔다")
        flip(sw)
    }

    /// 새 디자인을 미리 켜면 첫 화면이 그대로 쓸 수 있게 뜨고, 다시 켜도 켜져 있으며, 끄면 돌아온다.
    func testNewDesignPreviewTurnsOnAndOff() {
        continueAfterFailure = false
        let app = QA.makeApp(); app.launch(); QA.passOnboarding(app)
        let name = QA.uniqueName("QA디자인")
        XCTAssertTrue(QA.createAlbum(app, name: name))
        QA.shot(self, app, "design-old-home")
        openSettings(app, "앞으로 만들 기능")
        let sw = app.switches.firstMatch
        XCTAssertTrue(sw.waitForExistence(timeout: 5)); XCTAssertEqual(sw.value as? String, "0")
        flip(sw); XCTAssertEqual(sw.value as? String, "1", "미리 써 보기를 켤 수 없다")
        QA.relaunch(app); sleep(1)
        QA.dump(self, app, "design-new-home")
        let label = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        XCTAssertTrue(label.exists, "새 디자인을 켜면 만든 앨범이 첫 화면에 없다")
        label.tap(); sleep(2)
        QA.dump(self, app, "design-new-album")
        XCTAssertTrue(app.buttons["사진 보내기"].firstMatch.exists, "새 디자인의 앨범 화면에 사진 보내기가 없다")
        QA.relaunch(app); openSettings(app, "앞으로 만들 기능")
        XCTAssertEqual(sw.value as? String, "1", "켠 새 디자인이 다시 켠 뒤 꺼져 있다")
        flip(sw); QA.relaunch(app)
        XCTAssertTrue(QA.albumRow(app, name).waitForExistence(timeout: 5), "새 디자인을 끄니 원래 목록으로 돌아오지 않는다")
        QA.deleteAlbum(app, name)
    }

    /// 백업한 뒤 앨범을 지우고 그 백업으로 복원하면 앨범이 돌아온다.
    func testBackupRestoresDeletedAlbum() {
        continueAfterFailure = false
        let app = QA.makeApp(); app.launch(); QA.passOnboarding(app)
        let name = QA.uniqueName("QA백업")
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "백업이"))
        openSettings(app, "백업 및 복원")
        app.buttons["지금 백업"].firstMatch.tap(); sleep(2)
        QA.dump(self, app, "backup-made")
        QA.relaunch(app); QA.deleteAlbum(app, name); sleep(1)
        XCTAssertFalse(QA.albumRow(app, name).exists)
        openSettings(app, "백업 및 복원")
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS '직접 백업 · '"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5), "백업 목록이 비어 있다")
        rows.firstMatch.tap(); sleep(1)
        QA.dump(self, app, "restore-ask")
        let ok = app.buttons.matching(NSPredicate(format: "label IN %@", ["복원", "복원하기", "되돌리기", "이 백업으로 복원"])).firstMatch
        XCTAssertTrue(ok.waitForExistence(timeout: 3), "백업을 눌러도 복원을 고를 수 없다")
        ok.tap(); sleep(3)
        QA.dump(self, app, "restore-done")
        QA.relaunch(app)
        XCTAssertTrue(QA.albumRow(app, name).waitForExistence(timeout: 10), "백업으로 복원했는데 지운 앨범이 돌아오지 않는다")
    }
}
