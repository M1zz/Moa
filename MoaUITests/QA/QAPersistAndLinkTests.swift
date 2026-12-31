import XCTest

/// 고친 것 · 고른 것이 강제 종료 뒤에도 남는지, 초대 링크로 참여하는 길이 막다르지 않은지 본다. (한국어 고정)
final class QAPersistAndLinkTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = QA.makeApp(); app.launch(); QA.passOnboarding(app)
    }

    private func openCard(_ name: String) {
        QA.albumRow(app, name).tap()
        app.buttons["초대 카드 보내기"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["초대 카드"].waitForExistence(timeout: 5))
    }

    /// 초대 카드의 배경과 한마디는 앱을 껐다 켜도 그 앨범에 남는다.
    func testInviteCardChoicesPersist() {
        let name = QA.uniqueName("QA카드")
        XCTAssertTrue(QA.createAlbum(app, name: name))
        openCard(name)
        app.buttons["노을"].tap()
        let box = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        for _ in 0..<3 where !box.isHittable { app.swipeUp() }
        box.tap(); box.typeText("QA message 77")
        sleep(1); QA.dump(self, app, "card-typed")
        app.navigationBars["초대 카드"].buttons["닫기"].tap(); sleep(1)
        QA.relaunch(app); openCard(name)
        QA.dump(self, app, "card-after-relaunch")
        XCTAssertTrue(app.buttons["노을"].isSelected, "고른 카드 배경이 다시 켠 뒤 남아 있지 않다")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'QA message 77' OR value CONTAINS 'QA message 77'")).firstMatch.exists, "적은 한마디가 다시 켠 뒤 남아 있지 않다")
    }

    /// 멤버들에게 보일 이름과 '사진 앱에 앨범 따로 만들기' 선택은 다음에 만들 때도 그대로다.
    func testNameAndSwitchRemembered() {
        let name = QA.uniqueName("QA기억")
        XCTAssertTrue(QA.createAlbum(app, name: name, member: "기억이"))
        QA.relaunch(app)
        app.buttons["plus"].tap()
        let member = app.textFields.element(boundBy: 1)
        XCTAssertTrue(member.waitForExistence(timeout: 5))
        XCTAssertEqual(member.value as? String, "기억이", "내 이름이 기억되지 않는다")
        XCTAssertEqual(app.switches.element(boundBy: 0).value as? String, "0", "끈 스위치가 다시 켜져 있다")
    }

    /// 초대 링크를 복사해 참여 화면에 붙여넣으면 무엇인가 일어나야 하고(참여 또는 안내), 돌아올 수 있어야 한다.
    func testInviteLinkCopyAndPaste() {
        let name = QA.uniqueName("QA링크")
        XCTAssertTrue(QA.createAlbum(app, name: name))
        openCard(name)
        let link = app.buttons.matching(NSPredicate(format: "label CONTAINS '링크'")).firstMatch
        for _ in 0..<3 where !(link.exists && link.isHittable) { app.swipeUp() }
        link.tap()
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 10), "링크 보내기를 눌러도 공유 창이 뜨지 않는다")
        QA.dump(self, app, "link-share")
        let copy = app.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", ["복사", "복사하기", "Copy"])).firstMatch
        XCTAssertTrue(copy.waitForExistence(timeout: 5), "공유 창에 복사가 없다")
        copy.tap(); sleep(2)
        QA.relaunch(app)
        app.buttons["qrcode.viewfinder"].tap(); QA.allowSystemAlerts(timeout: 2)
        let paste = app.buttons["붙여넣기"]
        XCTAssertTrue(paste.waitForExistence(timeout: 5))
        QA.shot(self, app, "join-before-paste")
        XCTAssertTrue(paste.isEnabled, "링크를 복사했는데 붙여넣기를 누를 수 없다")
        paste.tap(); QA.allowSystemAlerts(timeout: 2); sleep(4)
        QA.dump(self, app, "join-after-paste")
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5), "초대 링크를 붙여넣어도 그 앨범이 열리지 않는다")
    }
}
