import Foundation

/// 지하 갱도 층별 광부 슬롯 (100m~1500m 단위 주요 층마다 고용)
struct MinerSlot: Codable, Identifiable, Equatable {
    let index: Int          // 0...9
    let unlockDepthKm: Double
    var level: Int          // 0이면 미고용, 1 이상이면 고용됨

    var id: Int { index }

    var name: String {
        let titles = [
            "신입 광부 철수", "곡괭이 베테랑", "미니드릴 기사", "해골 협력 광부",
            "슬라임 채집가", "수정 채굴팀", "내열 방호 광부", "방사능 특수팀",
            "내핵 로봇 드론", "외계 광자 채굴단"
        ]
        return titles[min(index, titles.count - 1)]
    }

    /// 초당 광석 채굴량
    var oresPerSecond: Double {
        guard level > 0 else { return 0 }
        return (1.2 + Double(index) * 0.9) * Double(level) * pow(1.22, Double(level - 1))
    }

    /// 다음 레벨 업그레이드(또는 고용) 골드 비용 (전 구간 1.5~6분 투자 회수 커브)
    var nextUpgradeCost: Double {
        let base = 45.0 * pow(6.2, Double(index))
        return floor(base * pow(1.85, Double(level)))
    }
}

/// 영구 저장되는 게임 상태 (Codable)
struct GameState: Codable, Equatable {
    var depthKm: Double = 0.0
    var maxDepthReachedKm: Double = 0.0
    var gold: Double = 150.0
    var vibranium: Int = 5

    var ores: [OreType: Int] = [:]
    var lockedOres: Set<OreType> = []

    var equipmentLevels: [EquipmentKind: Int] = [
        .drill: 1,
        .engine: 1,
        .cooler: 1,
        .blade: 1,
        .cargo: 1
    ]

    var minerSlots: [MinerSlot] = GameState.defaultMinerSlots()
    var alienTechLevels: [AlienTechKind: Int] = [
        .drillAmplifier: 0,
        .shockwaveTransmitter: 0,
        .oreTransmuter: 0,
        .goldenChestDetector: 0,
        .timeMachine: 0
    ]

    var defeatedBossIDs: Set<String> = []
    var discoveredOres: Set<OreType> = [.coal]
    var discoveredBiomeIDs: Set<String> = ["topsoil"]
    var claimedMilestoneIDs: Set<String> = []

    // 현대화 편의/메타 기능
    var autoSellDroneUnlocked: Bool = false
    var autoSellDroneEnabled: Bool = false

    // 프레스티지 (행성 원정)
    var planet: PlanetType = .earth
    var coreRelics: Int = 0
    var totalBreakthroughs: Int = 0

    // 통계
    var totalTaps: Int = 0
    var totalChestsOpened: Int = 0
    var totalGoldEarned: Double = 0
    var lastSavedAt: Date = Date()

    // 설정
    var soundEnabled: Bool = true
    var hapticsEnabled: Bool = true

    static func defaultMinerSlots() -> [MinerSlot] {
        let depths: [Double] = [0, 10, 30, 80, 200, 500, 1_200, 2_800, 5_500, 9_000]
        return depths.enumerated().map { idx, d in
            MinerSlot(index: idx, unlockDepthKm: d, level: idx == 0 ? 1 : 0)
        }
    }

    var totalStoredOres: Int {
        ores.values.reduce(0, +)
    }

    func level(of kind: EquipmentKind) -> Int {
        equipmentLevels[kind] ?? 1
    }

    func alienLevel(of kind: AlienTechKind) -> Int {
        alienTechLevels[kind] ?? 0
    }
}

/// 오프라인 방치 정산 리포트 모델
struct OfflineReport: Identifiable {
    let id = UUID()
    let elapsedSeconds: TimeInterval
    let depthGainedKm: Double
    let oresGained: [OreType: Int]
    let goldAutoSold: Double
    let bonusChests: Int
}

/// 마일스톤 업적 정의
struct Milestone: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let vibraniumReward: Int
    let isAchieved: (GameState) -> Bool

    static let all: [Milestone] = [
        Milestone(id: "depth_100", title: "첫 발걸음", subtitle: "지하 100 km 돌파", vibraniumReward: 5) { $0.maxDepthReachedKm >= 100 },
        Milestone(id: "depth_1500", title: "해골 마을 도착", subtitle: "지하 1,500 km 돌파", vibraniumReward: 10) { $0.maxDepthReachedKm >= 1_500 },
        Milestone(id: "depth_3000", title: "슬라임 동굴 탐험", subtitle: "지하 3,000 km 돌파", vibraniumReward: 15) { $0.maxDepthReachedKm >= 3_000 },
        Milestone(id: "depth_7500", title: "외핵 진입", subtitle: "지하 7,500 km 돌파", vibraniumReward: 25) { $0.maxDepthReachedKm >= 7_500 },
        Milestone(id: "depth_12742", title: "지구 반대편 관통!", subtitle: "12,742 km 지구 관통 달성", vibraniumReward: 50) { $0.maxDepthReachedKm >= EarthConstants.targetDepthKm },
        Milestone(id: "chests_10", title: "보물 사냥꾼", subtitle: "보물상자 10개 개봉", vibraniumReward: 10) { $0.totalChestsOpened >= 10 },
        Milestone(id: "ores_8", title: "광물 수집가", subtitle: "광물 8종 이상 발견", vibraniumReward: 12) { $0.discoveredOres.count >= 8 },
        Milestone(id: "taps_100", title: "열정의 착굴가", subtitle: "드릴/약점 100회 터치", vibraniumReward: 8) { $0.totalTaps >= 100 }
    ]
}
