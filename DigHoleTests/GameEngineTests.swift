import XCTest
@testable import DigHole

final class GameEngineTests: XCTestCase {
    private var tempURL: URL!
    private var persistence: PersistenceManager!
    private var engine: GameEngine!

    override func setUp() {
        super.setUp()
        tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("dighole_test_\(UUID().uuidString).json")
        persistence = PersistenceManager(fileURL: tempURL)
        engine = GameEngine(persistence: persistence, startLoop: false)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempURL)
        engine = nil
        persistence = nil
        super.tearDown()
    }

    func testAutomaticDrillingAndMiningProgression() {
        let initialDepth = engine.state.depthKm
        for _ in 0..<50 {
            engine.tick(dt: 0.1) // 5 seconds
        }
        XCTAssertGreaterThan(engine.state.depthKm, initialDepth, "드릴이 자동으로 땅을 파 내려가야 합니다.")
        XCTAssertGreaterThan(engine.state.totalStoredOres, 0, "기본 광부가 광석을 채굴해야 합니다.")
        XCTAssertTrue(engine.state.discoveredOres.contains(.coal))
    }

    func testTapChargesOverdriveAndActivatesFever() {
        XCTAssertFalse(engine.isFeverActive)
        for _ in 0..<20 {
            engine.tapShaft()
        }
        XCTAssertEqual(engine.overdriveCharge, 1.0, accuracy: 0.001)
        let normalPower = engine.totalDrillPower
        XCTAssertTrue(engine.activateFever())
        XCTAssertTrue(engine.isFeverActive)
        XCTAssertGreaterThan(engine.totalDrillPower, normalPower * 2.5)
    }

    func testEquipmentUpgradeConsumesGoldAndOres() {
        // 석탄 및 골드 확보
        for _ in 0..<180 {
            engine.tick(dt: 0.1)
        }
        // 드릴 Lv.2 업그레이드 조건 충족 확인 (골드 120G + 석탄 12개)
        XCTAssertTrue(engine.canUpgradeEquipment(.drill))
        let oldPower = engine.totalDrillPower
        XCTAssertTrue(engine.upgradeEquipment(.drill))
        XCTAssertEqual(engine.state.level(of: .drill), 2)
        XCTAssertGreaterThan(engine.totalDrillPower, oldPower)
    }

    func testSmartOreLockProtectsUpgradeOresOnSellAll() {
        for _ in 0..<150 {
            engine.tick(dt: 0.1)
        }
        XCTAssertGreaterThan(engine.state.ores[.coal] ?? 0, 0)
        engine.applySmartOreLock()
        XCTAssertTrue(engine.state.lockedOres.contains(.coal))

        let coalBefore = engine.state.ores[.coal] ?? 0
        _ = engine.sellAllUnlockedOres()
        XCTAssertEqual(engine.state.ores[.coal], coalBefore, "잠긴 석탄은 일괄 판매되지 않아야 합니다.")

        engine.toggleOreLock(.coal)
        let earned = engine.sellAllUnlockedOres()
        XCTAssertGreaterThan(earned, 0)
        XCTAssertNil(engine.state.ores[.coal])
    }

    func testMarketPricesStayWithinExpectedBounds() {
        for _ in 0..<25 {
            engine.refreshMarketPrices()
            for ore in OreType.allCases {
                let mult = engine.marketMultipliers[ore] ?? 1.0
                XCTAssertGreaterThanOrEqual(mult, 0.75)
                XCTAssertLessThanOrEqual(mult, 1.40)
            }
        }
    }

    func testBossBarrierStopsDepthUntilDefeated() {
        // 첫 보스(고대 암석 거인)는 1,500 km
        _ = engine.simulateOffline(elapsedSeconds: 3600, applyToState: true)
        // 강제로 보스 직전까지 이동시키기 위해 여러 번 오프라인 가속
        var safety = 0
        while engine.activeBoss == nil && safety < 200 {
            _ = engine.simulateOffline(elapsedSeconds: 43_200, applyToState: true)
            engine.tick(dt: 0.1)
            safety += 1
        }
        XCTAssertNotNil(engine.activeBoss, "1,500km 지점에서 첫 보스가 출현해야 합니다.")
        let bossDepth = engine.state.depthKm
        engine.tick(dt: 0.1)
        XCTAssertEqual(engine.state.depthKm, bossDepth, accuracy: 0.01, "보스 격파 전에는 깊이가 전진하지 않아야 합니다.")

        // 탭 공격으로 보스 격파
        var taps = 0
        while engine.activeBoss != nil && taps < 500 {
            engine.tapShaft()
            taps += 1
        }
        XCTAssertNil(engine.activeBoss, "보스를 격파할 수 있어야 합니다.")
        XCTAssertFalse(engine.state.defeatedBossIDs.isEmpty)

        // 격파 후 다시 전진
        engine.tick(dt: 1.0)
        XCTAssertGreaterThan(engine.state.depthKm, bossDepth)
    }

    func testAlienTechTransmuterAndPersistenceRoundTrip() {
        // 초기 비브라늄 5개 → 광석 변환기 Lv.1 비용 5개
        XCTAssertTrue(engine.upgradeAlienTech(.oreTransmuter))
        XCTAssertEqual(engine.state.alienLevel(of: .oreTransmuter), 1)

        for _ in 0..<500 {
            engine.tick(dt: 0.1)
        }
        XCTAssertGreaterThanOrEqual(engine.state.ores[.coal] ?? 0, 18)
        XCTAssertTrue(engine.transmuteOre(from: .coal))
        XCTAssertGreaterThan(engine.state.ores[.copper] ?? 0, 0)

        engine.saveNow()
        let reloaded = GameEngine(persistence: persistence, startLoop: false)
        XCTAssertEqual(reloaded.state.alienLevel(of: .oreTransmuter), 1)
        XCTAssertEqual(reloaded.state.ores[.copper], engine.state.ores[.copper])
        XCTAssertEqual(reloaded.state.depthKm, engine.state.depthKm, accuracy: 0.001)
    }

    func testOfflineReportCapsAt12HoursAndPrestigeAdvancesPlanet() {
        let report = engine.simulateOffline(elapsedSeconds: 48 * 3600, applyToState: false)
        XCTAssertEqual(report.elapsedSeconds, EarthConstants.maxOfflineSeconds, accuracy: 0.1)
        XCTAssertGreaterThan(report.depthGainedKm, 0)

        let oldPlanet = engine.state.planet
        engine.startNextPlanetExpedition()
        XCTAssertEqual(engine.state.planet, oldPlanet.next)
        XCTAssertGreaterThan(engine.state.coreRelics, 0)
        XCTAssertEqual(engine.state.depthKm, 0)
        XCTAssertGreaterThan(engine.coreRelicMultiplier, 1.0)
    }
}
