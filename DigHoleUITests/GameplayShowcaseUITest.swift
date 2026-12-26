import XCTest

final class GameplayShowcaseUITest: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    func testRecordFullGameplayShowcase() throws {
        let app = XCUIApplication()
        app.launch()

        // 1. 초기 지상 기지 & 자동 드릴 굴착 감상 (2.5초)
        sleep(2)

        // 2. 중앙 갱도/드릴 연타 → 스파크 + 오버드라이브 100% 충전
        let centerCoord = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.52))
        for _ in 0..<17 {
            centerCoord.tap()
            usleep(120_000)
        }
        usleep(400_000)

        // 3. 하이퍼 드릴 피버 발동!
        let feverBtn = app.buttons["feverButton"]
        if feverBtn.waitForExistence(timeout: 2) {
            feverBtn.tap()
        }
        sleep(3)

        // 4. 지상 기지 보기 → 다시 드릴 추적 복귀
        let surfaceBtn = app.buttons["quickNav_지상"]
        if surfaceBtn.exists {
            surfaceBtn.tap()
            sleep(2)
        }
        let drillBtn = app.buttons["quickNav_드릴"]
        if drillBtn.exists {
            drillBtn.tap()
            sleep(1)
        }

        // 5. 장비 제작소 시트 열기 & 강화
        let upgradesTab = app.buttons["tab_upgrades"]
        if upgradesTab.exists {
            upgradesTab.tap()
            sleep(2)
            let upgradeButtons = app.buttons.matching(identifier: "강화")
            if upgradeButtons.count > 0 && upgradeButtons.element(boundBy: 0).isEnabled {
                upgradeButtons.element(boundBy: 0).tap()
                sleep(1)
            }
            tapClose(in: app)
        }

        // 6. 광부 고용 & 배치 시트
        let minersTab = app.buttons["tab_miners"]
        if minersTab.exists {
            minersTab.tap()
            sleep(2)
            let hireBtn = app.buttons.matching(NSPredicate(format: "label CONTAINS '강화' OR label CONTAINS '고용'")).firstMatch
            if hireBtn.exists && hireBtn.isEnabled {
                hireBtn.tap()
                sleep(1)
            }
            tapClose(in: app)
        }

        // 7. 광석 판매소 시트 (실시간 시세 + 스마트 잠금 + 일괄 판매)
        let marketTab = app.buttons["tab_market"]
        if marketTab.exists {
            marketTab.tap()
            sleep(2)
            let smartLock = app.buttons["스마트 잠금"]
            if smartLock.exists {
                smartLock.tap()
                sleep(1)
            }
            let sellAll = app.buttons["잠금 제외 광석 일괄 판매"]
            if sellAll.exists {
                sellAll.tap()
                sleep(1)
            }
            tapClose(in: app)
        }

        // 8. 외계인 연구소 시트 (비브라늄으로 광석 변환기 해금)
        let alienTab = app.buttons["tab_alienLab"]
        if alienTab.exists {
            alienTab.tap()
            sleep(2)
            let buy5 = app.buttons.matching(NSPredicate(format: "label CONTAINS '5'")).firstMatch
            if buy5.exists && buy5.isEnabled {
                buy5.tap()
                sleep(2)
            }
            tapClose(in: app)
        }

        // 9. 도감 시트 (광물 / 지층·마을 / 업적 보상)
        let codexTab = app.buttons["tab_codex"]
        if codexTab.exists {
            codexTab.tap()
            sleep(1)
            let biomesSeg = app.buttons.matching(NSPredicate(format: "label CONTAINS '지층'")).firstMatch
            if biomesSeg.exists {
                biomesSeg.tap()
                sleep(1)
            }
            let milestoneSeg = app.buttons["업적 보상"]
            if milestoneSeg.exists {
                milestoneSeg.tap()
                sleep(1)
            }
            tapClose(in: app)
        }

        // 10. 마지막 드릴 굴착 마무리 (3초)
        for _ in 0..<5 {
            centerCoord.tap()
            usleep(180_000)
        }
        sleep(2)
    }

    private func tapClose(in app: XCUIApplication) {
        let close = app.buttons["닫기"]
        if close.waitForExistence(timeout: 2) {
            close.tap()
            usleep(500_000)
        }
    }
}
