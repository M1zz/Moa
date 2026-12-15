import XCTest

/// QA 테스트 공용 도구. 앱 소스를 보지 않고 화면만으로 움직인다.
enum QA {
    static let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    static func makeApp(lang: String = "ko", locale: String = "ko_KR") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(\(lang))", "-AppleLocale", locale]
        return app
    }

    /// 시스템 권한 창(사진·로컬 네트워크·알림 등)이 있으면 허용한다.
    static func allowSystemAlerts(timeout: TimeInterval = 2) {
        let ids = ["kTCCServicePhotos-allow-button"]
        let labels = ["Allow Full Access", "전체 접근 허용", "Allow", "허용", "OK", "확인", "Allow While Using App"]
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            for id in ids where springboard.buttons[id].exists { springboard.buttons[id].firstMatch.tap(); return }
            if springboard.alerts.count > 0 {
                for l in labels where springboard.alerts.buttons[l].exists { springboard.alerts.buttons[l].firstMatch.tap(); return }
            }
            usleep(300_000)
        } while Date() < deadline
    }

    /// 온보딩이 보이면 끝까지 넘긴다. 언어 무관하게 화면 아래 큰 버튼을 누른다.
    static func passOnboarding(_ app: XCUIApplication) {
        for _ in 0..<8 {
            let skip = app.buttons.matching(NSPredicate(format: "label IN %@", ["다음", "Next", "시작하기", "Get Started", "Start"])).firstMatch
            if skip.waitForExistence(timeout: 1.5) { skip.tap(); usleep(600_000) } else { break }
        }
    }

    static func shot(_ tc: XCTestCase, _ app: XCUIApplication, _ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; tc.add(a)
    }

    static func dump(_ tc: XCTestCase, _ app: XCUIApplication, _ tag: String) {
        print("=== DUMP \(tag) ===\n" + app.debugDescription + "\n=== END \(tag) ===")
        shot(tc, app, tag)
    }
}

extension QA {
    /// 한국어 화면 기준 앨범 만들기. 사진 앱 앨범 스위치는 꺼서 사용자 사진 앱을 건드리지 않는다.
    @discardableResult
    static func createAlbum(_ app: XCUIApplication, name: String, member: String? = nil,
                            createButton: String = "만들기", photosSwitchOff: Bool = true) -> Bool {
        let plus = app.buttons["plus"]
        if plus.waitForExistence(timeout: 3) { plus.tap() } else { app.buttons.element(matching: NSPredicate(format: "label IN %@", ["앨범 만들기", "Create Album", "New Album"])).firstMatch.tap() }
        let field = app.textFields.element(boundBy: 0)
        guard field.waitForExistence(timeout: 5) else { return false }
        field.tap(); field.typeText(name)
        if let member {
            let m = app.textFields.element(boundBy: 1)
            m.tap()
            if let v = m.value as? String, !v.isEmpty, v != m.placeholderValue {
                m.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count))
            }
            m.typeText(member)
        }
        if photosSwitchOff {
            let sw = app.switches.element(boundBy: 0)
            if sw.exists, (sw.value as? String) == "1" { sw.switches.firstMatch.exists ? sw.switches.firstMatch.tap() : sw.tap() }
        }
        app.navigationBars.buttons[createButton].tap()
        allowSystemAlerts(timeout: 4)
        return albumRow(app, name).waitForExistence(timeout: 30)
    }

    static func albumRow(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + ",")).firstMatch
    }

    /// 목록에서 밀어서 지운다. 확인 창이 뜨면 지우기 쪽을 누른다.
    static func deleteAlbum(_ app: XCUIApplication, _ name: String) {
        let row = albumRow(app, name)
        guard row.waitForExistence(timeout: 3) else { return }
        row.swipeLeft()
        let del = app.buttons.matching(NSPredicate(format: "label IN %@", ["삭제", "Delete"])).firstMatch
        if del.waitForExistence(timeout: 3) { del.tap() }
        let confirm = app.descendants(matching: .any).matching(NSPredicate(format: "(elementType == %d) AND (label CONTAINS '삭제' OR label CONTAINS 'Delete' OR label CONTAINS '나가기' OR label CONTAINS 'Leave')", XCUIElement.ElementType.button.rawValue))
        sleep(1)
        // 확인 창(alert / action sheet)의 버튼
        for container in [app.alerts, app.sheets] where container.count > 0 {
            let b = container.buttons.matching(NSPredicate(format: "label CONTAINS '삭제' OR label CONTAINS 'Delete' OR label CONTAINS '나가기' OR label CONTAINS 'Leave'")).firstMatch
            if b.exists { b.tap(); return }
        }
        _ = confirm
    }

    static func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launch()
        passOnboarding(app)
    }

    static func uniqueName(_ prefix: String) -> String {
        prefix + String(Int(Date().timeIntervalSince1970) % 100000)
    }

    static func hasHangul(_ s: String) -> Bool {
        s.unicodeScalars.contains { (0xAC00...0xD7A3).contains($0.value) || (0x1100...0x11FF).contains($0.value) || (0x3130...0x318F).contains($0.value) }
    }

    /// some.key_name 같은 번역 키가 그대로 보이는지
    static func looksLikeKey(_ s: String) -> Bool {
        s.range(of: #"^[a-z][a-zA-Z0-9]*([._][a-zA-Z0-9]+){1,}$"#, options: .regularExpression) != nil && !s.contains(" ")
    }

    /// 화면에 보이는 모든 글(정적 글 · 버튼 · 칸 이름)
    static func visibleTexts(_ app: XCUIApplication) -> [String] {
        var out: [String] = []
        for q in [app.staticTexts, app.buttons, app.textFields, app.switches, app.navigationBars.staticTexts] {
            for e in q.allElementsBoundByIndex where e.exists {
                let l = e.label
                if !l.isEmpty { out.append(l) }
            }
        }
        return out
    }
}
