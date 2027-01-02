import XCTest

/// 사진이 약속대로 다뤄지는지 본다. 돌리기 전에 시뮬레이터 사진 앱에 QA 가 만든 것을 `simctl addmedia` 로 넣는다:
/// 촬영일(EXIF) 2020-03-05 · 2020-03-06 그림, 2020-03-04 동영상. 지우는 시험은 이 그림만 지운다.
final class QAPhotoTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = QA.makeApp(); app.launch(); QA.passOnboarding(app)
    }

    private func item(_ prefix: String, _ day: String) -> XCUIElement {
        app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info' AND label BEGINSWITH %@ AND label CONTAINS %@", prefix, day)).firstMatch
    }

    private func openPicker() {
        app.buttons["사진 보내기"].firstMatch.tap()
        app.buttons["사진·동영상 고르기"].tap()
        QA.allowSystemAlerts(timeout: 2)
        XCTAssertTrue(app.images.matching(identifier: "PXGGridLayout-Info").firstMatch.waitForExistence(timeout: 10), "사진 고르기 화면이 뜨지 않는다")
        sleep(1)
    }

    /// 고르기 화면에서 항목이 눌릴 자리에 올 때까지 쓸어 찾는다. 맨 위에서 아래로 쓸면 고르기 창이 닫히므로
    /// 위로 쓸기를 먼저 하고, 창이 닫혔으면 더 찾지 않는다.
    private func reveal(_ e: XCUIElement) {
        let grid = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        for up in [true, false] {
            for _ in 0..<6 {
                if (e.exists && e.isHittable) || !grid.exists { return }
                up ? app.swipeUp(velocity: .slow) : app.swipeDown(velocity: .slow)
                usleep(700_000)
            }
        }
    }

    /// QA 가 넣은 항목을 찾아 고른다.
    private func pick(_ prefix: String, _ day: String) {
        let e = item(prefix, day)
        QA.shot(self, app, "picker-open")
        reveal(e)
        if !e.exists { QA.dump(self, app, "picker-missing") }
        XCTAssertTrue(e.exists, "QA 사진을 고르기 화면에서 찾지 못했다: \(day)")
        // 목록이 구르는 중에 누르면 멈추기만 하고 골라지지 않는다 — 골라져 '완료' 가 켜질 때까지 누른다
        let done = app.buttons["완료"].firstMatch
        for _ in 0..<4 where !done.isEnabled {
            sleep(1)
            if e.frame.midY > app.frame.height - 150 { app.swipeUp(velocity: .slow); sleep(1) } // 아래 도구 막대에 가린 자리
            e.tap(); sleep(1)
        }
        XCTAssertTrue(done.isEnabled, "고르기 화면에서 사진이 골라지지 않는다: \(day)")
    }

    private func sendAndClose(_ n: Int) {
        app.buttons["완료"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["\(n)/\(n) 보냄"].waitForExistence(timeout: 90), "\(n)개를 다 보내지 못했다")
        app.navigationBars.buttons["닫기"].tap()
    }

    /// 크게 보기에서 사진 삭제를 누르고, 시스템이 물으면 허락한다. (QA 가 넣은 시험용 사진에만 쓴다)
    private func deleteOpenPhoto() {
        XCTAssertTrue(app.buttons["trash"].waitForExistence(timeout: 5)); app.buttons["trash"].tap()
        let del = QA.springboard.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Delete", "삭제"])).firstMatch
        if del.waitForExistence(timeout: 5) { QA.shot(self, app, "delete-alert"); del.tap() }
        sleep(3)
        if app.navigationBars.buttons["닫기"].exists { app.navigationBars.buttons["닫기"].tap() }
    }

    private func sent(by member: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", member + " 님이 보낸")).firstMatch
    }

    /// 2020년에 찍은 사진을 보내면 앨범에도 오늘이 아니라 찍은 날짜로 놓인다.
    func testTakenDateKept() {
        let name = QA.uniqueName("QA날짜")
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "날짜이"))
        QA.albumRow(app, name).tap()
        openPicker(); pick("사진", "2020년 3월 05일"); sendAndClose(1)
        XCTAssertTrue(sent(by: "날짜이").waitForExistence(timeout: 20))
        XCTAssertTrue(sent(by: "날짜이").label.contains("2020년 3월 5일"), "찍은 날짜가 아닌 날짜로 놓였다: \(sent(by: "날짜이").label)")
        app.navigationBars.buttons["뒤로"].tap(); QA.deleteAlbum(app, name)
    }

    /// 내가 보낸 사진을 앨범에서 지워도 사진 앱의 원본은 남아 있어야 한다.
    func testOriginalSurvivesAlbumDelete() {
        let name = QA.uniqueName("QA원본")
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "원본이"))
        QA.albumRow(app, name).tap()
        openPicker(); pick("사진", "2020년 3월 05일"); sendAndClose(1)
        XCTAssertTrue(sent(by: "원본이").waitForExistence(timeout: 20))
        sent(by: "원본이").tap(); deleteOpenPhoto()
        XCTAssertFalse(sent(by: "원본이").waitForExistence(timeout: 3), "지운 사진이 앨범에 남아 있다")
        openPicker()
        let e = item("사진", "2020년 3월 05일")
        reveal(e)
        XCTAssertTrue(app.images.matching(identifier: "PXGGridLayout-Info").firstMatch.exists, "찾는 동안 고르기 화면이 닫혔다(시험 문제)")
        QA.shot(self, app, "picker-after-delete")
        XCTAssertTrue(e.exists, "앨범에서 사진을 지웠더니 사진 앱의 원본까지 사라졌다")
    }

    /// 하나뿐인 사진을 지우면 목록의 사진 수도 0개가 된다. 다시 켜도 같다.
    func testCountDropsAfterPhotoDelete() {
        continueAfterFailure = true
        let name = QA.uniqueName("QA개수")
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "개수이"))
        QA.albumRow(app, name).tap()
        openPicker(); pick("사진", "2020년 3월 06일"); sendAndClose(1)
        XCTAssertTrue(sent(by: "개수이").waitForExistence(timeout: 20))
        sent(by: "개수이").tap(); deleteOpenPhoto()
        XCTAssertFalse(sent(by: "개수이").waitForExistence(timeout: 3), "지운 사진이 앨범에 남아 있다")
        QA.dump(self, app, "count-album")
        app.navigationBars.buttons["뒤로"].tap(); sleep(2)
        QA.dump(self, app, "count-list")
        XCTAssertTrue(QA.albumRow(app, name).label.contains("사진 0개"), "사진을 지웠는데 목록은 아직: \(QA.albumRow(app, name).label)")
        QA.relaunch(app); sleep(2)
        XCTAssertTrue(QA.albumRow(app, name).label.contains("사진 0개"), "다시 켜도 목록은 아직: \(QA.albumRow(app, name).label)")
    }

    /// 동영상도 보낼 수 있고, 다시 켜도 앨범에 남는다.
    func testVideoSends() {
        let name = QA.uniqueName("QA영상")
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "영상이"))
        QA.albumRow(app, name).tap()
        openPicker(); pick("비디오", "2020년 3월 04일"); sendAndClose(1)
        let clip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '영상이 님이 보낸'")).firstMatch
        XCTAssertTrue(clip.waitForExistence(timeout: 20), "보낸 동영상이 앨범에 나오지 않는다")
        clip.tap(); sleep(2); QA.dump(self, app, "video-viewer")
        QA.relaunch(app); QA.albumRow(app, name).tap()
        XCTAssertTrue(clip.waitForExistence(timeout: 15), "다시 켠 뒤 동영상이 사라졌다")
        app.navigationBars.buttons["뒤로"].tap(); QA.deleteAlbum(app, name)
    }

    /// 여러 장을 한 번에 보내고, '사진 앱에 앨범 따로 만들기' 를 켜 두면 사진 앱에 같은 이름의 앨범이 생긴다.
    func testSeveralPhotosAndMatchingAlbumInPhotos() {
        let name = QA.uniqueName("QA묶음")
        // 앱이 마지막 선택을 기억하므로 스위치를 직접 켠다
        app.buttons["plus"].exists ? app.buttons["plus"].tap() : app.buttons["앨범 만들기"].firstMatch.tap()
        let sw = app.switches.element(boundBy: 0)
        XCTAssertTrue(sw.waitForExistence(timeout: 5))
        if (sw.value as? String) == "0" { sw.switches.firstMatch.exists ? sw.switches.firstMatch.tap() : sw.tap() }
        XCTAssertEqual(sw.value as? String, "1")
        app.navigationBars.buttons["취소"].tap(); sleep(1)
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "묶음이", photosSwitchOff: false))
        QA.albumRow(app, name).tap()
        openPicker()
        let all = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info' AND label BEGINSWITH '사진,'")).allElementsBoundByIndex.filter { $0.isHittable }
        XCTAssertGreaterThanOrEqual(all.count, 2)
        all[0].tap(); all[1].tap()
        sendAndClose(2)
        XCTAssertTrue(app.staticTexts["받은 사진 2개"].waitForExistence(timeout: 20), "두 장을 보냈는데 받은 사진 2개로 나오지 않는다")
        let photos = XCUIApplication(bundleIdentifier: "com.apple.mobileslideshow")
        photos.launchArguments += ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
        photos.launch(); sleep(3)
        QA.dump(self, photos, "photos-app-0")
        let hit = photos.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        for i in 1...6 where !hit.exists {
            let go = photos.buttons.matching(NSPredicate(format: "label IN %@", ["계속", "Continue", "나중에", "Not Now", "모음", "Collections", "앨범", "Albums"])).firstMatch
            if i <= 3, go.exists, go.isHittable { go.tap() } else { photos.swipeUp() }
            sleep(1)
        }
        QA.dump(self, photos, "photos-app-end")
        XCTAssertTrue(hit.exists, "사진 앱에 앨범 이름과 같은 앨범이 보이지 않는다")
    }
}
