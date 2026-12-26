import Foundation
import Observation

/// 플로팅 토스트/알림 이벤트 (SpriteKit/SwiftUI 연출용)
struct FloatingPopup: Identifiable {
    let id = UUID()
    let text: String
    let isHighlight: Bool
    let createdAt: Date = Date()
}

/// 《지구관통: 철수착굴 2026》 핵심 시뮬레이션 엔진
@Observable
final class GameEngine {
    // 영구 상태
    private(set) var state: GameState

    // 실시간 동적 상태 (저장 불필요)
    private(set) var currentTemperatureC: Double = 25.0
    private(set) var isOverheated: Bool = false
    private(set) var overdriveCharge: Double = 0.0       // 0.0 ... 1.0
    private(set) var feverRemainingSeconds: Double = 0.0
    private(set) var currentDrillSpeedKmPerSec: Double = 0.0

    // 실시간 광석 시세 배율 (0.75 ~ 1.40)
    private(set) var marketMultipliers: [OreType: Double] = [:]
    private(set) var marketNextRefreshSeconds: Double = 30.0

    // 보물상자 & 보스 & 돌발 이벤트
    private(set) var activeChests: [ActiveChest] = []
    private(set) var activeBoss: BiomeBoss?
    private(set) var activeBossHP: Double = 0.0
    private(set) var activeEvent: ActiveEvent?

    // 모달 / 연출 트리거
    var pendingOfflineReport: OfflineReport?
    var showEarthBreakthroughModal: Bool = false
    private(set) var recentBannerMessage: String?
    private(set) var shockwavePulseCount: Int = 0
    private(set) var floorBreakCount: Int = 0

    // 내부 누적기
    private let persistence: PersistenceManager
    private let feedback: AudioHapticsManager
    private var tickTimer: Timer?
    private var oreFractionAccumulator: [OreType: Double] = [:]
    private var chestSpawnTimer: Double = 14.0
    private var eventSpawnTimer: Double = 45.0
    private var shockwaveTimer: Double = 15.0
    private var autoSaveTimer: Double = 0.0
    private var bannerClearTimer: Double = 0.0

    // MARK: - Init

    init(
        persistence: PersistenceManager = PersistenceManager(),
        feedback: AudioHapticsManager = .shared,
        startLoop: Bool = true
    ) {
        self.persistence = persistence
        self.feedback = feedback
        if let saved = persistence.load() {
            self.state = saved
        } else {
            self.state = GameState()
        }
        self.feedback.soundEnabled = state.soundEnabled
        self.feedback.hapticsEnabled = state.hapticsEnabled

        for ore in OreType.allCases {
            marketMultipliers[ore] = 1.0
        }
        refreshBossCheck()

        if startLoop {
            processOfflineProgressIfNeeded()
            startSimulationLoop()
        }
    }

    deinit {
        tickTimer?.invalidate()
    }

    // MARK: - Derived Stats

    var currentBiome: Biome {
        BiomeCatalog.biome(forDepthKm: state.depthKm)
    }

    var isFeverActive: Bool {
        feverRemainingSeconds > 0
    }

    var cargoCapacity: Int {
        Int(EquipmentCatalog.tier(for: .cargo, level: state.level(of: .cargo)).value)
    }

    var cargoFillRatio: Double {
        guard cargoCapacity > 0 else { return 0 }
        return min(1.0, Double(state.totalStoredOres) / Double(cargoCapacity))
    }

    var isCargoFull: Bool {
        state.totalStoredOres >= cargoCapacity
    }

    var coolerLimitC: Double {
        EquipmentCatalog.tier(for: .cooler, level: state.level(of: .cooler)).value
    }

    /// 코어 유물 영구 배율 (프레스티지 보상)
    var coreRelicMultiplier: Double {
        1.0 + Double(state.coreRelics) * 0.35
    }

    /// 외계인 드릴파워 증폭기 배율
    var alienDrillMultiplier: Double {
        1.0 + Double(state.alienLevel(of: .drillAmplifier)) * 0.45
    }

    /// 초당 총 굴착력 (DPS)
    var totalDrillPower: Double {
        let baseDrill = EquipmentCatalog.tier(for: .drill, level: state.level(of: .drill)).value
        let engineMult = EquipmentCatalog.tier(for: .engine, level: state.level(of: .engine)).value
        let feverMult = isFeverActive ? 3.0 : 1.0
        let heatPenalty = isOverheated ? 0.25 : 1.0
        return baseDrill * engineMult * alienDrillMultiplier * coreRelicMultiplier * feverMult * heatPenalty
    }

    /// 보스 및 약점 공격력
    var bladePower: Double {
        let base = EquipmentCatalog.tier(for: .blade, level: state.level(of: .blade)).value
        return base * coreRelicMultiplier * (isFeverActive ? 2.0 : 1.0)
    }

    /// 전체 광부 초당 채굴량
    var totalOresPerSecond: Double {
        let base = state.minerSlots.reduce(0.0) { $0 + $1.oresPerSecond }
        let rushMult = (activeEvent?.kind == .meteorVeinRush) ? 2.5 : 1.0
        return base * rushMult * coreRelicMultiplier
    }

    var progressRatio: Double {
        min(1.0, state.depthKm / EarthConstants.targetDepthKm)
    }

    /// 현재 굴착 중인 층 번호 (1층 = 0~1 km, 2층 = 1~2 km ...)
    var currentFloorNumber: Int {
        min(Int(EarthConstants.targetDepthKm), Int(floor(state.depthKm)) + 1)
    }

    /// 현재 1 km 암반 층의 굴착 진행률 (0.0 ... 1.0)
    var currentFloorProgress: Double {
        if state.depthKm >= EarthConstants.targetDepthKm { return 1.0 }
        return state.depthKm - floor(state.depthKm)
    }

    /// 현재 1 km 암반 층의 남은 체력 비율 (1.0 -> 0.0)
    var currentFloorRemainingRatio: Double {
        max(0.0, 1.0 - currentFloorProgress)
    }

    /// 현재 1 km 암반 층의 최대 체력 (표시용)
    var currentFloorMaxHP: Double {
        effectiveHardness(atDepthKm: floor(state.depthKm)) * 100.0
    }

    var currentFloorRemainingHP: Double {
        currentFloorMaxHP * currentFloorRemainingRatio
    }

    // MARK: - Loop Control

    func startSimulationLoop() {
        tickTimer?.invalidate()
        tickTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.tick(dt: 0.1)
        }
    }

    func stopSimulationLoop() {
        tickTimer?.invalidate()
        tickTimer = nil
    }

    /// 핵심 시뮬레이션 틱 (유닛 테스트에서 직접 호출 가능)
    func tick(dt: Double) {
        guard dt > 0 else { return }

        // 1. 배너 타이머
        if bannerClearTimer > 0 {
            bannerClearTimer -= dt
            if bannerClearTimer <= 0 {
                recentBannerMessage = nil
            }
        }

        // 2. 피버 타임 감소
        if feverRemainingSeconds > 0 {
            feverRemainingSeconds = max(0, feverRemainingSeconds - dt)
        }

        // 3. 지열 온도 및 과열 계산
        updateThermalPhysics(dt: dt)

        // 4. 드릴 굴착 또는 보스전 처리
        if let boss = activeBoss {
            currentDrillSpeedKmPerSec = 0
            // 파쇄검 자동 공격 (초당 0.6회)
            let autoDamage = bladePower * 0.6 * dt
            damageActiveBoss(autoDamage, fromTap: false)
            _ = boss
        } else if state.depthKm < EarthConstants.targetDepthKm {
            let hardness = effectiveHardness(atDepthKm: state.depthKm)
            // 원작 초반 템포: Lv.1 모종삽 드릴 기준 약 120 m/s (0.12 km/s)로 시작해 업그레이드 시 체감 속도 급상승
            let speedKmPerSec = (totalDrillPower / max(1.0, hardness)) * 0.01
            currentDrillSpeedKmPerSec = speedKmPerSec
            advanceDepth(by: speedKmPerSec * dt)
        } else {
            currentDrillSpeedKmPerSec = 0
        }

        // 5. 외계인 충격전달장치
        let shockLevel = state.alienLevel(of: .shockwaveTransmitter)
        if shockLevel > 0 {
            shockwaveTimer -= dt
            if shockwaveTimer <= 0 {
                shockwaveTimer = 15.0
                triggerShockwave(level: shockLevel)
            }
        }

        // 6. 광부 자동 채굴 및 스마트 드론 자동 판매
        updateMiners(dt: dt)

        // 7. 보물상자 스폰
        chestSpawnTimer -= dt
        if chestSpawnTimer <= 0 {
            let detectorLevel = state.alienLevel(of: .goldenChestDetector)
            chestSpawnTimer = max(8.0, 22.0 - Double(detectorLevel) * 1.2)
            spawnChestIfRoom()
        }

        // 8. 돌발 이벤트 처리
        updateGeothermalEvent(dt: dt)

        // 9. 실시간 광석 시세 갱신
        marketNextRefreshSeconds -= dt
        if marketNextRefreshSeconds <= 0 {
            marketNextRefreshSeconds = 30.0
            refreshMarketPrices()
        }

        // 10. 주기적 자동 저장
        autoSaveTimer += dt
        if autoSaveTimer >= 10.0 {
            autoSaveTimer = 0
            saveNow()
        }
    }

    // MARK: - Thermal & Drilling

    private func updateThermalPhysics(dt: Double) {
        let biome = currentBiome
        let depthFraction = state.depthKm / EarthConstants.targetDepthKm
        let geyserBonus = (activeEvent?.kind == .geyserOverheat) ? 120.0 : 0.0
        let targetAmbient = biome.baseTemperatureC + depthFraction * 220.0 + geyserBonus

        if isFeverActive {
            // 피버 중에는 냉각 동결
            currentTemperatureC = max(25.0, currentTemperatureC - 90.0 * dt)
            isOverheated = false
            return
        }

        let coolingRate = coolerLimitC
        if targetAmbient > coolingRate {
            let excess = targetAmbient - coolingRate
            currentTemperatureC = min(coolingRate * 1.35, currentTemperatureC + (28.0 + excess * 0.18) * dt)
            if currentTemperatureC >= coolingRate {
                isOverheated = true
            }
        } else {
            // 쿨러 용량이 충분하면 안정적으로 유지
            let equilibrium = min(targetAmbient * 0.72, coolingRate * 0.78)
            currentTemperatureC += (equilibrium - currentTemperatureC) * min(1.0, dt * 2.2)
            if currentTemperatureC < coolingRate * 0.75 {
                isOverheated = false
            }
        }
    }

    private func advanceDepth(by deltaKm: Double) {
        guard deltaKm > 0 else { return }
        let oldDepth = state.depthKm
        var newDepth = min(EarthConstants.targetDepthKm, oldDepth + deltaKm)

        // 다음 미처치 보스 깊이에서 멈춤
        if let blockingBoss = nextBlockingBoss(between: oldDepth, and: newDepth) {
            newDepth = blockingBoss.depthKm
            activeBoss = blockingBoss
            activeBossHP = blockingBoss.maxHP * state.planet.hardnessMultiplier
            postBanner("⚠️ \(blockingBoss.name) 출현! 파쇄검과 터치로 돌파하세요!")
        }

        let oldFloor = Int(floor(oldDepth))
        let newFloor = Int(floor(newDepth))
        if newFloor > oldFloor {
            floorBreakCount += (newFloor - oldFloor)
        }

        state.depthKm = newDepth
        if newDepth > state.maxDepthReachedKm {
            state.maxDepthReachedKm = newDepth
        }

        let biome = currentBiome
        if !state.discoveredBiomeIDs.contains(biome.id) {
            state.discoveredBiomeIDs.insert(biome.id)
            postBanner("🗺️ 새로운 지층 발견: \(biome.name)!")
        }

        // 지구 반대편 돌파!
        if oldDepth < EarthConstants.targetDepthKm && newDepth >= EarthConstants.targetDepthKm {
            showEarthBreakthroughModal = true
            postBanner("🌍 \(state.planet.koreanName) 반대편 12,742 km 관통 달성!")
            feedback.playChestOpen(isGolden: true)
        }
    }

    private func nextBlockingBoss(between oldDepth: Double, and newDepth: Double) -> BiomeBoss? {
        for boss in BiomeCatalog.allBosses {
            if !state.defeatedBossIDs.contains(boss.id) && oldDepth < boss.depthKm && newDepth >= boss.depthKm {
                return boss
            }
        }
        return nil
    }

    private func refreshBossCheck() {
        for boss in BiomeCatalog.allBosses {
            if !state.defeatedBossIDs.contains(boss.id) && abs(state.depthKm - boss.depthKm) < 0.01 {
                activeBoss = boss
                activeBossHP = boss.maxHP * state.planet.hardnessMultiplier
                break
            }
        }
    }

    /// 현재 깊이에서의 실효 암석 경도 (지층 내에서도 깊어질수록 점진적 상승)
    private func effectiveHardness(atDepthKm depth: Double) -> Double {
        let biome = BiomeCatalog.biome(forDepthKm: depth)
        let span = max(1.0, biome.endDepthKm - biome.startDepthKm)
        let localProgress = min(1.0, max(0.0, (depth - biome.startDepthKm) / span))
        return biome.baseHardness * (1.0 + localProgress * 1.8) * state.planet.hardnessMultiplier
    }

    private func triggerShockwave(level: Int) {
        shockwavePulseCount += 1
        if activeBoss != nil {
            damageActiveBoss(bladePower * Double(level) * 3.5, fromTap: false)
        } else {
            let hardness = effectiveHardness(atDepthKm: state.depthKm)
            let jumpKm = (totalDrillPower * Double(level) * 0.08) / max(1.0, hardness)
            advanceDepth(by: jumpKm)
        }
        postBanner("⚡ 충격전달장치 발동! 지층 강제 돌파!")
    }

    // MARK: - Player Active Interactions

    /// 드릴/암석/보스 탭
    func tapShaft() {
        state.totalTaps += 1

        // 지열 분출 이벤트 진행 중이면 탭으로 냉각
        if var ev = activeEvent, ev.kind == .geyserOverheat {
            ev.currentTaps += 1
            if ev.currentTaps >= ev.tapsRequired {
                activeEvent = nil
                currentTemperatureC = max(25.0, currentTemperatureC * 0.4)
                isOverheated = false
                state.vibranium += 3
                postBanner("❄️ 지열 분출 진압 완료! 비브라늄 +3 획득!")
                feedback.playChestOpen(isGolden: true)
            } else {
                activeEvent = ev
                feedback.playRockTap(isFever: false)
            }
            return
        }

        // 보스전 중이면 파쇄검 크리티컬 공격
        if activeBoss != nil {
            damageActiveBoss(bladePower * 1.35, fromTap: true)
            return
        }

        // 일반 채굴: 오버드라이브 충전 + 즉시 소량 굴착 & 냉각
        if !isFeverActive {
            overdriveCharge = min(1.0, overdriveCharge + 0.065)
        }
        if isOverheated {
            currentTemperatureC = max(25.0, currentTemperatureC - coolerLimitC * 0.12)
            if currentTemperatureC < coolerLimitC * 0.8 {
                isOverheated = false
            }
        }
        let hardness = effectiveHardness(atDepthKm: state.depthKm)
        let tapDepth = (totalDrillPower * 0.006) / max(1.0, hardness)
        advanceDepth(by: tapDepth)
        feedback.playRockTap(isFever: isFeverActive)
    }

    /// 오버드라이브 하이퍼 피버 발동
    @discardableResult
    func activateFever() -> Bool {
        guard overdriveCharge >= 1.0 && !isFeverActive else { return false }
        overdriveCharge = 0.0
        feverRemainingSeconds = 12.0
        isOverheated = false
        feedback.playFeverActivate()
        postBanner("🔥 하이퍼 드릴 피버! 12초간 채굴 3배 & 발열 동결!")
        return true
    }

    private func damageActiveBoss(_ damage: Double, fromTap: Bool) {
        guard let boss = activeBoss else { return }
        activeBossHP = max(0, activeBossHP - damage)
        if activeBossHP <= 0 {
            state.defeatedBossIDs.insert(boss.id)
            let goldReward = boss.goldReward * state.planet.rewardMultiplier
            state.gold += goldReward
            state.totalGoldEarned += goldReward
            state.vibranium += boss.vibraniumReward
            activeBoss = nil
            activeBossHP = 0
            postBanner("🏆 \(boss.name) 격파! +\(GameFormat.number(goldReward))G, 비브라늄 +\(boss.vibraniumReward)")
            feedback.playBossHit(defeated: true)
            saveNow()
        } else if fromTap {
            feedback.playBossHit(defeated: false)
        }
    }

    // MARK: - Miners, Cargo & Market

    private func updateMiners(dt: Double) {
        let rate = totalOresPerSecond
        guard rate > 0 else { return }

        if isCargoFull {
            if state.autoSellDroneUnlocked && state.autoSellDroneEnabled {
                _ = sellAllUnlockedOres(silent: true)
            }
            if isCargoFull { return }
        }

        let available = OreType.availableOres(atDepthKm: state.depthKm)
        let totalWeight = available.reduce(0.0) { $0 + $1.weight }
        guard totalWeight > 0 else { return }

        var remainingSpace = max(0, cargoCapacity - state.totalStoredOres)
        for entry in available {
            let share = (entry.weight / totalWeight) * rate * dt
            let acc = (oreFractionAccumulator[entry.ore] ?? 0) + share
            let whole = Int(acc)
            oreFractionAccumulator[entry.ore] = acc - Double(whole)

            if whole > 0 && remainingSpace > 0 {
                let toAdd = min(whole, remainingSpace)
                state.ores[entry.ore, default: 0] += toAdd
                state.discoveredOres.insert(entry.ore)
                remainingSpace -= toAdd
            }
        }

        // 자동 판매 드론이 켜져 있고 95% 이상 차면 자동 정산
        if state.autoSellDroneUnlocked && state.autoSellDroneEnabled && cargoFillRatio >= 0.95 {
            _ = sellAllUnlockedOres(silent: true)
        }
    }

    func currentPrice(for ore: OreType) -> Double {
        let mult = marketMultipliers[ore] ?? 1.0
        let eventMult = (activeEvent?.kind == .goldFever) ? 1.5 : 1.0
        return ore.basePrice * mult * eventMult * state.planet.rewardMultiplier
    }

    func refreshMarketPrices() {
        for ore in OreType.allCases {
            let current = marketMultipliers[ore] ?? 1.0
            let drift = (1.0 - current) * 0.25
            let delta = Double.random(in: -0.18...0.22) + drift
            marketMultipliers[ore] = min(1.40, max(0.75, current + delta))
        }
    }

    func toggleOreLock(_ ore: OreType) {
        if state.lockedOres.contains(ore) {
            state.lockedOres.remove(ore)
        } else {
            state.lockedOres.insert(ore)
        }
    }

    /// 다음 장비 업그레이드에 필요한 광물 자동 잠금 (스마트 잠금)
    func applySmartOreLock() {
        var needed: Set<OreType> = []
        for kind in EquipmentKind.allCases {
            let nextLvl = state.level(of: kind) + 1
            guard nextLvl <= EquipmentCatalog.maxLevel else { continue }
            let req = EquipmentCatalog.upgradeCost(for: kind, toLevel: nextLvl)
            for ore in req.ores.keys {
                needed.insert(ore)
            }
        }
        state.lockedOres = needed
        postBanner("🔒 스마트 잠금 완료: 업그레이드 필요 광석 \(needed.count)종 보호됨")
    }

    @discardableResult
    func sellOre(_ ore: OreType, amount: Int? = nil) -> Double {
        let owned = state.ores[ore] ?? 0
        let qty = min(owned, amount ?? owned)
        guard qty > 0 else { return 0 }
        let earned = floor(currentPrice(for: ore) * Double(qty))
        state.ores[ore] = owned - qty
        if state.ores[ore] == 0 {
            state.ores.removeValue(forKey: ore)
        }
        state.gold += earned
        state.totalGoldEarned += earned
        feedback.playCoinSell()
        return earned
    }

    @discardableResult
    func sellAllUnlockedOres(silent: Bool = false) -> Double {
        var totalEarned: Double = 0
        for ore in OreType.allCases {
            guard !state.lockedOres.contains(ore) else { continue }
            let owned = state.ores[ore] ?? 0
            guard owned > 0 else { continue }
            let earned = floor(currentPrice(for: ore) * Double(owned))
            state.ores.removeValue(forKey: ore)
            totalEarned += earned
        }
        if totalEarned > 0 {
            state.gold += totalEarned
            state.totalGoldEarned += totalEarned
            if !silent {
                feedback.playCoinSell()
                postBanner("💰 광석 판매 완료: +\(GameFormat.number(totalEarned)) G")
            }
        }
        return totalEarned
    }

    // MARK: - Upgrades & Miners

    func canUpgradeEquipment(_ kind: EquipmentKind) -> Bool {
        let nextLevel = state.level(of: kind) + 1
        guard nextLevel <= EquipmentCatalog.maxLevel else { return false }
        let req = EquipmentCatalog.upgradeCost(for: kind, toLevel: nextLevel)
        guard state.gold >= req.gold else { return false }
        for (ore, count) in req.ores {
            if (state.ores[ore] ?? 0) < count { return false }
        }
        return true
    }

    @discardableResult
    func upgradeEquipment(_ kind: EquipmentKind) -> Bool {
        guard canUpgradeEquipment(kind) else { return false }
        let nextLevel = state.level(of: kind) + 1
        let req = EquipmentCatalog.upgradeCost(for: kind, toLevel: nextLevel)
        state.gold -= req.gold
        for (ore, count) in req.ores {
            let remaining = (state.ores[ore] ?? 0) - count
            if remaining <= 0 {
                state.ores.removeValue(forKey: ore)
            } else {
                state.ores[ore] = remaining
            }
        }
        state.equipmentLevels[kind] = nextLevel
        feedback.playUpgrade()
        let tier = EquipmentCatalog.tier(for: kind, level: nextLevel)
        postBanner("⬆️ \(kind.koreanName) 강화 성공: \(tier.name)!")
        saveNow()
        return true
    }

    func canUpgradeMiner(index: Int) -> Bool {
        guard index >= 0 && index < state.minerSlots.count else { return false }
        let slot = state.minerSlots[index]
        guard state.depthKm >= slot.unlockDepthKm else { return false }
        return state.gold >= slot.nextUpgradeCost
    }

    @discardableResult
    func upgradeMiner(index: Int) -> Bool {
        guard canUpgradeMiner(index: index) else { return false }
        let cost = state.minerSlots[index].nextUpgradeCost
        state.gold -= cost
        state.minerSlots[index].level += 1
        feedback.playUpgrade()
        let slot = state.minerSlots[index]
        postBanner("⛏️ \(slot.name) Lv.\(slot.level) 배치!")
        saveNow()
        return true
    }

    /// 자동 판매 드론 해금 (골드 2,500G)
    @discardableResult
    func unlockAutoSellDrone() -> Bool {
        let cost: Double = 2_500
        guard !state.autoSellDroneUnlocked && state.gold >= cost else { return false }
        state.gold -= cost
        state.autoSellDroneUnlocked = true
        state.autoSellDroneEnabled = true
        feedback.playUpgrade()
        postBanner("🤖 자동 판매 드론 가동! 잠금 외 광석을 자동 판매합니다.")
        saveNow()
        return true
    }

    func toggleAutoSellDrone() {
        guard state.autoSellDroneUnlocked else { return }
        state.autoSellDroneEnabled.toggle()
    }

    // MARK: - Chests & Geothermal Events

    private func spawnChestIfRoom() {
        guard activeChests.count < 3 && state.depthKm >= 4 else { return }
        let detectorLevel = state.alienLevel(of: .goldenChestDetector)
        let goldenChance = state.depthKm >= 20 ? min(0.55, 0.14 + Double(detectorLevel) * 0.045) : 0.0
        let roll = Double.random(in: 0...1)
        let kind: ChestKind
        if roll < goldenChance {
            kind = .golden
        } else if roll < goldenChance + 0.35 {
            kind = .mineral
        } else {
            kind = .normal
        }
        let upperOffset = max(2.0, min(80.0, state.depthKm))
        let chestDepth = max(2.0, state.depthKm - Double.random(in: 1.0...upperOffset))
        let chest = ActiveChest(
            id: UUID(),
            kind: kind,
            depthKm: chestDepth,
            side: Bool.random() ? -1 : 1
        )
        activeChests.append(chest)
    }

    func openChest(id: UUID) {
        guard let idx = activeChests.firstIndex(where: { $0.id == id }) else { return }
        let chest = activeChests.remove(at: idx)
        state.totalChestsOpened += 1
        let detectorBonus = 1.0 + Double(state.alienLevel(of: .goldenChestDetector)) * 0.25

        switch chest.kind {
        case .normal:
            let gold = floor(max(120, state.depthKm * 18.0) * detectorBonus * state.planet.rewardMultiplier)
            state.gold += gold
            state.totalGoldEarned += gold
            postBanner("📦 일반 상자 개봉! +\(GameFormat.number(gold)) G")
            feedback.playChestOpen(isGolden: false)
        case .mineral:
            let available = OreType.availableOres(atDepthKm: state.depthKm)
            let chosen = available.last?.ore ?? .coal
            let qty = Int(max(10, 18 * detectorBonus))
            let space = max(0, cargoCapacity - state.totalStoredOres)
            let added = min(qty, space)
            if added > 0 {
                state.ores[chosen, default: 0] += added
                state.discoveredOres.insert(chosen)
            }
            postBanner("💎 광물 상자 개봉! \(chosen.koreanName) +\(added)개")
            feedback.playChestOpen(isGolden: false)
        case .golden:
            let vib = Int(round(Double(Int.random(in: 3...6)) * detectorBonus))
            let gold = floor(max(400, state.depthKm * 45.0) * detectorBonus * state.planet.rewardMultiplier)
            state.vibranium += vib
            state.gold += gold
            state.totalGoldEarned += gold
            postBanner("👑 황금 보물상자! 비브라늄 +\(vib), +\(GameFormat.number(gold)) G")
            feedback.playChestOpen(isGolden: true)
        }
        saveNow()
    }

    private func updateGeothermalEvent(dt: Double) {
        if var ev = activeEvent {
            ev.remainingSeconds -= dt
            if ev.remainingSeconds <= 0 {
                activeEvent = nil
            } else {
                activeEvent = ev
            }
            return
        }

        guard state.depthKm >= 80 && activeBoss == nil else { return }
        eventSpawnTimer -= dt
        if eventSpawnTimer <= 0 {
            eventSpawnTimer = Double.random(in: 55...85)
            let kind = GeothermalEventKind.allCases.randomElement() ?? .meteorVeinRush
            activeEvent = ActiveEvent(
                kind: kind,
                remainingSeconds: kind == .geyserOverheat ? 18.0 : 30.0,
                tapsRequired: 10,
                currentTaps: 0
            )
            postBanner("🌟 돌발 이벤트: \(kind.title)")
        }
    }

    // MARK: - Alien Tech (Transmuter & Time Machine)

    func canUpgradeAlienTech(_ kind: AlienTechKind) -> Bool {
        let next = state.alienLevel(of: kind) + 1
        guard next <= kind.maxLevel else { return false }
        return state.vibranium >= kind.upgradeCostVibranium(nextLevel: next)
    }

    @discardableResult
    func upgradeAlienTech(_ kind: AlienTechKind) -> Bool {
        guard canUpgradeAlienTech(kind) else { return false }
        let next = state.alienLevel(of: kind) + 1
        let cost = kind.upgradeCostVibranium(nextLevel: next)
        state.vibranium -= cost
        state.alienTechLevels[kind] = next
        feedback.playUpgrade()
        postBanner("👽 \(kind.koreanName) Lv.\(next) 연구 완료!")
        saveNow()
        return true
    }

    /// 광석 변환기: 하위 광석 18개 → 상위 광석 10개 (변환기 레벨에 따라 효율 상승)
    @discardableResult
    func transmuteOre(from source: OreType) -> Bool {
        let level = state.alienLevel(of: .oreTransmuter)
        guard level > 0, let target = source.nextTier else { return false }
        let costQty = max(10, 20 - level * 2)
        guard (state.ores[source] ?? 0) >= costQty else { return false }

        state.ores[source] = (state.ores[source] ?? 0) - costQty
        if state.ores[source] == 0 { state.ores.removeValue(forKey: source) }

        let yieldQty = 8 + level * 2
        state.ores[target, default: 0] += yieldQty
        state.discoveredOres.insert(target)
        feedback.playUpgrade()
        postBanner("⚗️ 광석 변환: \(source.koreanName) → \(target.koreanName) +\(yieldQty)")
        saveNow()
        return true
    }

    /// 외계 타임머신: 비브라늄 5개 소모 → 즉시 30분(+레벨당 15분) 채굴 가속
    @discardableResult
    func activateTimeMachine() -> Bool {
        let level = state.alienLevel(of: .timeMachine)
        guard level > 0 && state.vibranium >= 5 else { return false }
        state.vibranium -= 5
        let seconds = TimeInterval(1800 + (level - 1) * 900)
        let report = simulateOffline(elapsedSeconds: seconds, applyToState: true)
        feedback.playFeverActivate()
        postBanner("⏱️ 타임머신 가동! \(GameFormat.duration(seconds)) 가속 (+\(GameFormat.depth(report.depthGainedKm)))")
        saveNow()
        return true
    }

    // MARK: - Milestones, Offline & Prestige

    @discardableResult
    func claimMilestone(_ milestone: Milestone) -> Bool {
        guard !state.claimedMilestoneIDs.contains(milestone.id) && milestone.isAchieved(state) else {
            return false
        }
        state.claimedMilestoneIDs.insert(milestone.id)
        state.vibranium += milestone.vibraniumReward
        feedback.playChestOpen(isGolden: true)
        postBanner("🏅 업적 달성: \(milestone.title) (비브라늄 +\(milestone.vibraniumReward))")
        saveNow()
        return true
    }

    func processOfflineProgressIfNeeded(now: Date = Date()) {
        let elapsed = now.timeIntervalSince(state.lastSavedAt)
        guard elapsed >= 60 else { return }
        let capped = min(elapsed, EarthConstants.maxOfflineSeconds)
        let report = simulateOffline(elapsedSeconds: capped, applyToState: true)
        if report.depthGainedKm > 0.1 || !report.oresGained.isEmpty || report.goldAutoSold > 0 {
            pendingOfflineReport = report
        }
    }

    @discardableResult
    func simulateOffline(elapsedSeconds: TimeInterval, applyToState: Bool) -> OfflineReport {
        let clamped = min(max(0, elapsedSeconds), EarthConstants.maxOfflineSeconds)
        let hardness = effectiveHardness(atDepthKm: state.depthKm)
        let estSpeed = (totalDrillPower / max(1.0, hardness)) * 0.007 // 오프라인 70% 효율
        var depthGain = estSpeed * clamped

        // 보스 직전까지만 전진
        if let boss = nextBlockingBoss(between: state.depthKm, and: state.depthKm + depthGain) {
            depthGain = max(0, boss.depthKm - state.depthKm)
        }
        depthGain = min(depthGain, max(0, EarthConstants.targetDepthKm - state.depthKm))

        let oresCount = Int(totalOresPerSecond * clamped * 0.65)
        let available = OreType.availableOres(atDepthKm: state.depthKm + depthGain * 0.5)
        let topOre = available.last?.ore ?? .coal
        var gainedOres: [OreType: Int] = [:]
        var autoSoldGold: Double = 0

        if oresCount > 0 {
            if state.autoSellDroneUnlocked && state.autoSellDroneEnabled && !state.lockedOres.contains(topOre) {
                autoSoldGold = floor(currentPrice(for: topOre) * Double(oresCount))
            } else {
                let space = max(0, cargoCapacity - state.totalStoredOres)
                let added = min(oresCount, space)
                if added > 0 {
                    gainedOres[topOre] = added
                }
            }
        }

        let bonusChests = Int(clamped / 1800) // 30분당 보너스 상자 1개

        if applyToState {
            advanceDepth(by: depthGain)
            for (ore, qty) in gainedOres {
                state.ores[ore, default: 0] += qty
                state.discoveredOres.insert(ore)
            }
            if autoSoldGold > 0 {
                state.gold += autoSoldGold
                state.totalGoldEarned += autoSoldGold
            }
            if bonusChests > 0 {
                state.vibranium += bonusChests * 2
            }
            state.lastSavedAt = Date()
        }

        return OfflineReport(
            elapsedSeconds: clamped,
            depthGainedKm: depthGain,
            oresGained: gainedOres,
            goldAutoSold: autoSoldGold,
            bonusChests: bonusChests
        )
    }

    /// 지구(행성) 관통 프레스티지 → 코어 유물 획득 & 다음 행성 원정 시작
    func startNextPlanetExpedition() {
        let earnedRelics = 5 + state.planet.rawValue * 4
        state.coreRelics += earnedRelics
        state.totalBreakthroughs += 1
        state.planet = state.planet.next

        // 깊이, 골드, 광물, 일반 장비, 광부, 보스 초기화 (비브라늄, 외계인 기술, 코어 유물, 드론, 도감 영구 유지!)
        state.depthKm = 0
        state.gold = 350 * coreRelicMultiplier
        state.ores = [:]
        state.equipmentLevels = [
            .drill: 1,
            .engine: 1,
            .cooler: 1,
            .blade: 1,
            .cargo: 1
        ]
        state.minerSlots = GameState.defaultMinerSlots()
        state.defeatedBossIDs = []
        activeBoss = nil
        activeBossHP = 0
        activeChests = []
        showEarthBreakthroughModal = false
        currentTemperatureC = 25.0
        isOverheated = false

        postBanner("🚀 \(state.planet.koreanName) 원정 시작! 코어 유물 +\(earnedRelics) 획득!")
        feedback.playFeverActivate()
        saveNow()
    }

    // MARK: - Settings & Persistence

    func setSoundEnabled(_ enabled: Bool) {
        state.soundEnabled = enabled
        feedback.soundEnabled = enabled
        saveNow()
    }

    func setHapticsEnabled(_ enabled: Bool) {
        state.hapticsEnabled = enabled
        feedback.hapticsEnabled = enabled
        saveNow()
    }

    func saveNow() {
        persistence.save(state)
    }

    func resetAllProgress() {
        persistence.deleteSave()
        state = GameState()
        activeBoss = nil
        activeBossHP = 0
        activeChests = []
        activeEvent = nil
        currentTemperatureC = 25.0
        isOverheated = false
        overdriveCharge = 0
        feverRemainingSeconds = 0
        showEarthBreakthroughModal = false
        pendingOfflineReport = nil
        postBanner("🔄 철수착굴 데이터가 초기화되었습니다.")
    }

    private func postBanner(_ message: String) {
        recentBannerMessage = message
        bannerClearTimer = 3.6
    }
}
