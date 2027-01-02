import XCTest

/// 스토어가 약속한 핵심 기능을 첫 화면부터 결과가 보일 때까지 따라간다. (한국어 고정)
final class QACoreTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = QA.makeApp()
        app.launch()
        QA.passOnboarding(app)
    }

    override func tearDown() {
        if let app, testRun?.hasSucceeded == false { QA.dump(self, app, "failure-\(name)") }
    }

    /// 앨범을 만들면 목록에 나오고, 앱을 강제로 껐다 켜도 남는다. 멤버 이름도 남는다.
    func testCreateAlbumPersistsAfterRelaunch() {
        let name = QA.uniqueName("QA만들기")
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "만든이"), "만든 앨범이 목록에 나오지 않는다")
        XCTAssertTrue(QA.albumRow(app, name).label.contains("멤버 1명"), "새 앨범 멤버 수가 1명이 아니다: \(QA.albumRow(app, name).label)")
        QA.relaunch(app)
        XCTAssertTrue(QA.albumRow(app, name).waitForExistence(timeout: 10), "다시 켠 뒤 앨범이 사라졌다")
        QA.albumRow(app, name).tap()
        XCTAssertTrue(app.staticTexts["만든이"].waitForExistence(timeout: 5), "다시 켠 뒤 앨범 멤버 목록에 내 이름이 없다")
        app.navigationBars.buttons["뒤로"].tap()
        QA.deleteAlbum(app, name)
    }

    /// 빈 이름으로는 만들 수 없다.
    func testCreateButtonDisabledWithoutName() {
        let plus = app.buttons["plus"].exists ? app.buttons["plus"] : app.buttons["앨범 만들기"].firstMatch
        plus.tap()
        let create = app.navigationBars.buttons["만들기"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        XCTAssertFalse(create.isEnabled, "이름이 비었는데 만들기를 누를 수 있다")
        app.navigationBars.buttons["취소"].tap()
        XCTAssertFalse(create.waitForExistence(timeout: 2), "취소를 눌러도 시트가 닫히지 않는다")
    }

    /// 앨범을 지우면 목록에서 빠지고, 다시 켜도 돌아오지 않는다.
    func testDeleteAlbumPersistsAfterRelaunch() {
        let name = QA.uniqueName("QA지우기")
        XCTAssertTrue(QA.createAlbum(app, name: name))
        QA.deleteAlbum(app, name)
        QA.shot(self, app, "after-delete")
        XCTAssertFalse(QA.albumRow(app, name).waitForExistence(timeout: 3), "지운 앨범이 목록에 남아 있다")
        QA.relaunch(app)
        sleep(3)
        XCTAssertFalse(QA.albumRow(app, name).exists, "지운 앨범이 다시 켠 뒤 돌아왔다")
    }

    /// 앨범 화면에서 사진을 고르면 앨범에 쌓이고, 껐다 켜도 남는다.
    func testSendPhotoAppearsInAlbumAndPersists() {
        let name = QA.uniqueName("QA보내기")
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "보낸이"))
        QA.albumRow(app, name).tap()
        app.buttons["사진 보내기"].firstMatch.tap()
        app.buttons["사진·동영상 고르기"].tap()
        QA.allowSystemAlerts(timeout: 2)
        let still = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info' AND label BEGINSWITH '사진,'")).firstMatch
        XCTAssertTrue(still.waitForExistence(timeout: 10), "사진 고르기 화면이 뜨지 않는다")
        still.tap()
        app.buttons["완료"].firstMatch.tap()
        let done = app.staticTexts["1/1 보냄"]
        XCTAssertTrue(done.waitForExistence(timeout: 90), "사진 한 장을 다 보내지 못했다")
        app.navigationBars.buttons["닫기"].tap()
        let photo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '보낸이 님이 보낸'")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20), "보낸 사진이 앨범 화면에 나오지 않는다")
        XCTAssertTrue(app.staticTexts["받은 사진 1개"].exists, "받은 사진 수가 1개로 나오지 않는다")

        QA.relaunch(app)
        XCTAssertTrue(QA.albumRow(app, name).waitForExistence(timeout: 10))
        XCTAssertTrue(QA.albumRow(app, name).label.contains("사진 1개"), "다시 켠 뒤 목록의 사진 수가 1개가 아니다: \(QA.albumRow(app, name).label)")
        QA.albumRow(app, name).tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH '보낸이 님이 보낸'")).firstMatch.waitForExistence(timeout: 15), "다시 켠 뒤 앨범에서 사진이 사라졌다")

        // 사진을 눌러 크게 본다
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH '보낸이 님이 보낸'")).firstMatch.tap()
        sleep(2)
        QA.dump(self, app, "photo-viewer")
        XCTAssertFalse(app.buttons["사진 보내기"].isHittable, "사진을 눌러도 크게 보는 화면이 뜨지 않는다")
    }

    /// 초대 카드 보내기 → 카드 꾸미기 화면 → 배경 고르기 → 보내기를 누르면 공유 창이 뜬다(실제로 보내지는 않는다).
    func testInviteCardOpensShareSheet() {
        let name = QA.uniqueName("QA초대")
        XCTAssertTrue(QA.createAlbum(app, name: name))
        QA.albumRow(app, name).tap()
        XCTAssertTrue(app.images["사진 보내기 QR 코드"].waitForExistence(timeout: 10), "앨범 화면에 QR이 없다")
        app.buttons["초대 카드 보내기"].firstMatch.tap()
        let cardBar = app.navigationBars["초대 카드"]
        XCTAssertTrue(cardBar.waitForExistence(timeout: 5), "초대 카드 화면이 뜨지 않는다")
        let card = app.images.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(card.exists, "초대 카드에 앨범 이름이 들어가 있지 않다")
        app.buttons["풍선"].tap()
        XCTAssertTrue(app.buttons["풍선"].isSelected, "배경을 눌러도 선택되지 않는다")
        let send = app.buttons.matching(NSPredicate(format: "label == '초대 카드 보내기'")).element(boundBy: app.buttons.matching(NSPredicate(format: "label == '초대 카드 보내기'")).count - 1)
        for _ in 0..<3 where !send.isHittable { app.swipeUp() }
        send.tap()
        let share = app.otherElements["ActivityListView"]
        let appeared = share.waitForExistence(timeout: 10)
        QA.dump(self, app, "invite-share")
        XCTAssertTrue(appeared, "카드 보내기를 눌러도 공유 창이 뜨지 않는다")
        // 공유 창이 떠 있어도 뒤에 가린 단추가 '있다' 고 나오므로, 눌리는 자리에 있는지로 본다
        let cardClose = cardBar.buttons["닫기"]
        for _ in 0..<4 where !cardClose.isHittable {
            let close = app.buttons.matching(NSPredicate(format: "label IN %@", ["닫기", "Close"])).allElementsBoundByIndex.first { $0.isHittable }
            if let close { close.tap() } else {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
            }
            sleep(2)
        }
        XCTAssertTrue(cardClose.isHittable, "공유 창을 닫아도 초대 카드로 돌아오지 못했다")
        cardClose.tap(); sleep(1)
        QA.shot(self, app, "invite-back")
        XCTAssertTrue(app.navigationBars.buttons["뒤로"].isHittable, "초대 카드를 닫고 앨범 화면으로 돌아오지 못했다")
        app.navigationBars.buttons["뒤로"].tap()
        QA.deleteAlbum(app, name)
    }

    /// 받은 사진을 지우면 앨범에서 빠지고, 껐다 켜도 돌아오지 않는다.
    func testDeletePhotoPersistsAfterRelaunch() {
        let name = QA.uniqueName("QA사진지우기")
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "지움이"))
        QA.albumRow(app, name).tap()
        app.buttons["사진 보내기"].firstMatch.tap()
        app.buttons["사진·동영상 고르기"].tap()
        let still = app.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info' AND label BEGINSWITH '사진,'")).firstMatch
        XCTAssertTrue(still.waitForExistence(timeout: 10))
        still.tap()
        app.buttons["완료"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["1/1 보냄"].waitForExistence(timeout: 90))
        app.navigationBars.buttons["닫기"].tap()
        let photo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '지움이 님이 보낸'")).firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 20))
        photo.tap()
        let trash = app.buttons["trash"]
        XCTAssertTrue(trash.waitForExistence(timeout: 5), "크게 보기 화면에 사진 삭제가 없다")
        trash.tap()
        sleep(1)
        QA.dump(self, app, "photo-delete-confirm")
        // 사진 앱(iCloud 전체) 삭제를 묻는 시스템 창이 뜬다. 사용자 사진을 지우지 않도록 '허용 안 함'만 누르고,
        // 앱이 그 뒤에도 앨범을 망가뜨리지 않는지만 본다. 이 창 자체는 보고서의 '의심' 항목이다.
        if QA.springboard.alerts.count > 0 {
            QA.dump(self, QA.springboard, "photo-delete-system-alert")
            let deny = QA.springboard.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Don’t Allow", "허용 안 함"])).firstMatch
            XCTAssertTrue(deny.exists)
            deny.tap()
            sleep(2)
            if app.navigationBars.buttons["닫기"].exists { app.navigationBars.buttons["닫기"].tap() }
            XCTAssertTrue(photo.waitForExistence(timeout: 5), "삭제를 허용하지 않았는데 앨범에서 사진이 사라졌다")
            QA.relaunch(app)
            QA.albumRow(app, name).tap()
            XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH '지움이 님이 보낸'")).firstMatch.waitForExistence(timeout: 10), "삭제를 허용하지 않았는데 다시 켠 뒤 사진이 사라졌다")
            app.navigationBars.buttons["뒤로"].tap()
            QA.deleteAlbum(app, name)
            return
        }
        let confirm = app.buttons.matching(NSPredicate(format: "label CONTAINS '삭제' AND identifier != 'trash'")).firstMatch
        if confirm.waitForExistence(timeout: 2) { confirm.tap() }
        sleep(2)
        if app.navigationBars.buttons["닫기"].exists && !app.buttons["사진 보내기"].isHittable { app.navigationBars.buttons["닫기"].tap() }
        XCTAssertFalse(photo.waitForExistence(timeout: 3), "지운 사진이 앨범에 남아 있다")
        QA.relaunch(app)
        QA.albumRow(app, name).tap()
        sleep(3)
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH '지움이 님이 보낸'")).firstMatch.exists, "지운 사진이 다시 켠 뒤 돌아왔다")
        app.navigationBars.buttons["뒤로"].tap()
        QA.deleteAlbum(app, name)
    }

    /// 앨범 참여: QR 스캐너 화면이 뜨고 닫을 수 있다.
    func testJoinScreenOpensAndCloses() {
        app.buttons["qrcode.viewfinder"].exists ? app.buttons["qrcode.viewfinder"].tap() : app.buttons["초대받은 앨범에 참여"].tap()
        QA.allowSystemAlerts(timeout: 3)
        XCTAssertTrue(app.navigationBars["앨범 참여"].waitForExistence(timeout: 5), "앨범 참여 화면이 뜨지 않는다")
        // 시뮬레이터에는 카메라가 없어 스캐너 자리에 안내 글이 나온다 — 실물 스캔은 사람이 본다
        #if targetEnvironment(simulator)
        XCTAssertTrue(app.staticTexts["이 기기에서는 QR을 찍을 수 없어요"].exists || app.otherElements["QR 스캐너"].exists, "스캐너도 안내 글도 없다: \(QA.visibleTexts(app))")
        #else
        XCTAssertTrue(app.otherElements["QR 스캐너"].exists, "QR 스캐너가 없다")
        #endif
        XCTAssertTrue(app.buttons["붙여넣기"].exists, "링크 붙여넣기 버튼이 없다")
        app.navigationBars["앨범 참여"].buttons["닫기"].tap()
        XCTAssertFalse(app.navigationBars["앨범 참여"].waitForExistence(timeout: 2), "닫기를 눌러도 앨범 참여 화면이 남아 있다")
    }
}
