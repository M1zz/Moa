import XCTest

/// 설정의 버튼을 하나씩 눌러 반응 · 막다른 화면을 보고, ko / en-US 로 주요 화면을 돌며 번역 구멍을 찾는다.
final class QAButtonsAndLocaleTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    /// 설정 안에서 들어가는 화면들: 열리고, 돌아올 수 있어야 한다. (바깥 링크 · 리뷰 · 결제 확정은 누르지 않는다)
    func testSettingsRowsOpenAndReturn() {
        let app = QA.makeApp(); app.launch(); QA.passOnboarding(app)
        for row in ["앱 소개", "앞으로 만들 기능", "피드백 보내기", "Siri와 단축어", "백업 및 복원", "개발자 응원하기"] {
            // 매번 첫 화면에서 설정을 새로 연다
            app.terminate(); app.launch(); QA.passOnboarding(app)
            app.navigationBars.buttons["설정"].firstMatch.tap()
            XCTAssertTrue(app.navigationBars["설정"].waitForExistence(timeout: 5), "설정이 열리지 않는다")
            let b = app.collectionViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
            XCTAssertTrue(b.waitForExistence(timeout: 3), "설정에 '\(row)' 줄이 없다")
            guard b.exists else { continue }
            b.tap(); sleep(2)
            QA.dump(self, app, "settings-\(row)")
            XCTAssertEqual(app.state, .runningForeground, "설정 '\(row)' 을 누르자 앱이 꺼졌다")
            XCTAssertFalse(app.navigationBars["설정"].exists && b.isHittable, "설정 '\(row)' 을 눌러도 아무 화면도 뜨지 않는다")
            var back = false
            for _ in 0..<4 {
                if app.navigationBars["설정"].exists && b.isHittable { back = true; break }
                let close = app.buttons.matching(NSPredicate(format: "label IN %@ OR identifier == 'BackButton'", ["닫기", "뒤로", "완료", "건너뛰기", "Close", "Done", "취소"])).firstMatch
                if close.exists && close.isHittable { close.tap() } else { app.swipeDown(velocity: .fast) }
                sleep(1)
            }
            if app.navigationBars["설정"].exists && b.isHittable { back = true }
            XCTAssertTrue(back, "설정 '\(row)' 에서 설정으로 돌아올 길이 없다")
        }
    }

    /// 피드백 보내기를 누르면 피드백을 쓸 화면이 떠야 한다.
    func testFeedbackOpensComposer() {
        let app = QA.makeApp(); app.launch(); QA.passOnboarding(app)
        app.navigationBars.buttons["설정"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["설정"].waitForExistence(timeout: 5))
        app.collectionViews.buttons["피드백 보내기"].tap()
        sleep(6)
        QA.dump(self, app, "feedback-after-tap")
        let stillHome = app.buttons["plus"].exists && app.buttons["plus"].isHittable && !app.navigationBars["설정"].exists
        XCTAssertFalse(stillHome, "피드백 보내기를 누르면 설정이 닫히고 첫 화면으로 돌아간다(피드백 화면이 안 뜬다)")
    }

    func checkLocale(lang: String, locale: String, expectHangul: Bool) {
        let app = QA.makeApp(lang: lang, locale: locale)
        app.launch(); QA.passOnboarding(app)
        let userData: Set<String> = []
        var problems: [String] = []
        func scan(_ screen: String) {
            sleep(1)
            QA.shot(self, app, "\(lang)-\(screen)")
            print("=== LOC \(lang) \(screen) ===")
            for t in QA.visibleTexts(app) {
                print("  · \(t)")
                if userData.contains(where: { t.contains($0) }) { continue }
                if t.hasPrefix("QA") { continue } // 테스트가 만든 앨범 이름
                if !expectHangul && QA.hasHangul(t) { problems.append("[\(screen)] 한글이 보임: \(t)") }
                if !expectHangul, t.range(of: #"(^|[^0-9])1 (members|photos|videos|items)"#, options: .regularExpression) != nil { problems.append("[\(screen)] 단수인데 복수형: \(t)") }
                if QA.looksLikeKey(t) { problems.append("[\(screen)] 번역 키가 그대로 보임: \(t)") }
            }
        }
        scan("home")
        // 만들기 시트
        // 빈 첫 화면에는 '앨범 만들기' 와 '초대받은 앨범에 참여' 가 나란히 있다 — 만들기를 이름으로 짚는다
        let plus = app.buttons["plus"]
        if plus.exists && plus.isHittable { plus.tap() } else { app.buttons.matching(NSPredicate(format: "label IN %@", ["앨범 만들기", "Create Album"])).firstMatch.tap() }
        sleep(1); scan("create")
        let f = app.textFields.element(boundBy: 0); f.tap(); f.typeText("QA\(lang)")
        let m = app.textFields.element(boundBy: 1); m.tap()
        if let v = m.value as? String, !v.isEmpty, v != m.placeholderValue { m.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count)) }
        m.typeText("Tester")
        let sw = app.switches.element(boundBy: 0); if (sw.value as? String) == "1" { sw.switches.firstMatch.exists ? sw.switches.firstMatch.tap() : sw.tap() }
        app.navigationBars.buttons.element(boundBy: app.navigationBars.buttons.count - 1).tap()
        QA.allowSystemAlerts(timeout: 3)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "QA\(lang),")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 30), "[\(lang)] 앨범을 만들지 못했다")
        scan("home-list")
        row.tap(); sleep(2); scan("album")
        // 초대 카드
        let invite = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'invite' OR label CONTAINS '초대'")).firstMatch
        if invite.exists { invite.tap(); sleep(2); scan("invite-card"); app.swipeUp(); scan("invite-card-2")
            let c = app.navigationBars.buttons.firstMatch; c.tap(); sleep(1) }
        // 사진 보내기 시트
        let send = app.buttons.element(matching: NSPredicate(format: "identifier == '' AND (label == '사진 보내기' OR label CONTAINS[c] 'send photos')")).firstMatch
        if send.exists { send.tap(); sleep(2); scan("send"); app.navigationBars.buttons.firstMatch.tap(); sleep(1) }
        app.navigationBars.buttons["BackButton"].exists ? app.navigationBars.buttons["BackButton"].tap() : app.navigationBars.buttons.firstMatch.tap()
        sleep(1)
        // 참여
        app.buttons["qrcode.viewfinder"].tap(); QA.allowSystemAlerts(timeout: 2); sleep(1); scan("join")
        app.navigationBars.buttons.firstMatch.tap(); sleep(1)
        // 설정
        app.navigationBars.buttons.firstMatch.tap(); sleep(1); scan("settings")
        // 설정 첫 줄들 몇 개
        let cells = app.collectionViews.firstMatch.buttons
        for i in [0, 1, 4, 5] where i < cells.count {
            let b = cells.element(boundBy: i)
            guard b.exists, b.isHittable else { continue }
            let label = b.label
            if label.isEmpty { continue }
            b.tap(); sleep(2); scan("settings-\(i)")
            for _ in 0..<3 where !app.navigationBars.element(boundBy: 0).buttons["BackButton"].exists || app.collectionViews.count == 0 {
                let close = app.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label IN %@", ["Close", "Done", "Skip", "닫기", "완료", "건너뛰기"])).firstMatch
                if close.exists && close.isHittable { close.tap() } else { app.swipeDown(velocity: .fast) }
                sleep(1)
                if app.navigationBars.staticTexts.count > 0 && cells.count > 3 { break }
            }
        }
        // 정리
        app.terminate(); app.launch(); QA.passOnboarding(app)
        QA.deleteAlbum(app, "QA\(lang)")
        for p in problems { print("LOCPROBLEM \(p)") }
        XCTAssertTrue(problems.isEmpty, "[\(lang)] 번역 문제 \(problems.count)건:\n" + problems.joined(separator: "\n"))
    }

    func testLocaleKorean() { checkLocale(lang: "ko", locale: "ko_KR", expectHangul: true) }
    func testLocaleEnglishUS() { checkLocale(lang: "en-US", locale: "en_US", expectHangul: false) }

    /// 영어에서 사진 한 장은 1 photo 로 나온다(1 photos 가 아니라). 새로 깐 앱이면 사진 권한 창의 글도 남긴다.
    func testEnglishSinglePhoto() {
        continueAfterFailure = false
        let app = QA.makeApp(lang: "en-US", locale: "en_US"); app.launch(); QA.passOnboarding(app)
        let name = QA.uniqueName("QAone")
        let plus = app.buttons["plus"]
        if plus.exists && plus.isHittable { plus.tap() } else { app.buttons["Create Album"].firstMatch.tap() }
        let field = app.textFields.element(boundBy: 0)
        XCTAssertTrue(field.waitForExistence(timeout: 5)); field.tap(); field.typeText(name)
        app.navigationBars.buttons["Create"].tap()
        if QA.springboard.alerts.firstMatch.waitForExistence(timeout: 4) {
            sleep(1) // 창이 다 뜬 뒤에 찍는다
            QA.shot(self, app, "en-US-photo-permission"); QA.allowSystemAlerts(timeout: 3)
        }
        XCTAssertTrue(QA.albumRow(app, name).waitForExistence(timeout: 30))
        QA.albumRow(app, name).tap(); QA.allowSystemAlerts(timeout: 3)
        QA.shot(self, app, "en-US-album-empty")
        app.buttons["Send Photos"].firstMatch.tap()
        app.buttons["Choose Photos and Videos"].tap(); QA.allowSystemAlerts(timeout: 2)
        let one = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info' AND label BEGINSWITH 'Photo'")).firstMatch
        XCTAssertTrue(one.waitForExistence(timeout: 10)); sleep(1); one.tap()
        app.buttons.matching(NSPredicate(format: "label IN %@", ["Done", "Add"])).firstMatch.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '1/1'")).firstMatch.waitForExistence(timeout: 90), "사진 한 장을 다 보내지 못했다")
        QA.shot(self, app, "en-US-sent")
        app.navigationBars.buttons["Close"].tap(); sleep(2)
        let album = QA.visibleTexts(app); print("=== ONE album \(album)"); QA.shot(self, app, "en-US-album-one")
        app.navigationBars.buttons["Back"].tap(); sleep(1)
        let row = QA.albumRow(app, name).label; print("=== ONE row \(row)"); QA.shot(self, app, "en-US-home-one")
        XCTAssertTrue(row.range(of: #"\b1 photo\b"#, options: .regularExpression) != nil, "사진 한 장인데: \(row)")
        XCTAssertFalse(album.contains { $0.range(of: #"\b1 photos\b"#, options: .regularExpression) != nil }, "앨범 화면에 1 photos: \(album)")
    }

    /// 사진 권한을 거부한 사람에게는 왜 앨범을 못 만드는지, 어디서 켜는지 알려 준다.
    /// 돌리기 전에 `simctl privacy <기기> revoke photos com.leeo.moa`.
    func testDeniedPhotosIsExplained() {
        continueAfterFailure = false
        let app = QA.makeApp(); app.launch(); QA.passOnboarding(app)
        let plus = app.buttons["plus"]
        if plus.exists && plus.isHittable { plus.tap() } else { app.buttons["앨범 만들기"].firstMatch.tap() }
        let field = app.textFields.element(boundBy: 0)
        XCTAssertTrue(field.waitForExistence(timeout: 5)); field.tap(); field.typeText("QA거부")
        app.navigationBars.buttons["만들기"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '사진 접근 권한이 필요해요'")).firstMatch.waitForExistence(timeout: 8), "권한이 없는데 아무 안내가 없다")
        app.navigationBars.buttons["취소"].tap()
        XCTAssertTrue(app.buttons["설정"].waitForExistence(timeout: 5))
    }
}
