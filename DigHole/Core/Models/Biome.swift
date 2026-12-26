import Foundation
import SwiftUI

/// 지구 지름 목표 (12,742 km)
enum EarthConstants {
    static let targetDepthKm: Double = 12_742.0
    static let maxOfflineSeconds: TimeInterval = 12 * 3600 // 최대 12시간 오프라인 정산
}

/// 프레스티지(지구 관통 이후) 행성 원정 목록
enum PlanetType: Int, CaseIterable, Codable, Identifiable {
    case earth = 0
    case moon = 1
    case mars = 2
    case europa = 3
    case titan = 4

    var id: Int { rawValue }

    var koreanName: String {
        switch self {
        case .earth: return "지구"
        case .moon: return "달"
        case .mars: return "화성"
        case .europa: return "유로파"
        case .titan: return "타이탄"
        }
    }

    var subtitle: String {
        switch self {
        case .earth: return "철수착굴 본사 · 12,742 km"
        case .moon: return "제1 외계 원정 · 저중력 고경도 지각"
        case .mars: return "제2 외계 원정 · 붉은 산화철 맨틀"
        case .europa: return "제3 외계 원정 · 극저온 얼음 지하바다"
        case .titan: return "제4 외계 원정 · 메탄 코어 최심부"
        }
    }

    /// 행성별 암석 경도 배율
    var hardnessMultiplier: Double {
        pow(2.4, Double(rawValue))
    }

    /// 행성별 광물 가치 배율
    var rewardMultiplier: Double {
        pow(2.8, Double(rawValue))
    }

    var next: PlanetType {
        PlanetType(rawValue: min(rawValue + 1, PlanetType.allCases.count - 1)) ?? .titan
    }
}

/// 보스 정보 (각 주요 지층/마을 경계에 배치)
struct BiomeBoss: Identifiable, Hashable {
    let id: String
    let name: String
    let title: String
    let depthKm: Double
    let maxHP: Double
    let vibraniumReward: Int
    let goldReward: Double
    let accentRGB: (Double, Double, Double)

    static func == (lhs: BiomeBoss, rhs: BiomeBoss) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// 지하 지층 및 지하 마을 정의 (0 ~ 12,742 km)
struct Biome: Identifiable {
    let id: String
    let index: Int
    let name: String
    let subtitle: String
    let startDepthKm: Double
    let endDepthKm: Double
    let baseHardness: Double
    let baseTemperatureC: Double
    let hasVillage: Bool
    let villageDescription: String?
    let primaryRGB: (r: Double, g: Double, b: Double)
    let secondaryRGB: (r: Double, g: Double, b: Double)
    let accentRGB: (r: Double, g: Double, b: Double)
    let boss: BiomeBoss?

    var primaryColor: Color { Color(red: primaryRGB.r, green: primaryRGB.g, blue: primaryRGB.b) }
    var accentColor: Color { Color(red: accentRGB.r, green: accentRGB.g, blue: accentRGB.b) }
}

enum BiomeCatalog {
    static let all: [Biome] = [
        Biome(
            id: "topsoil",
            index: 0,
            name: "표토 & 지각",
            subtitle: "철수착굴의 시작점",
            startDepthKm: 0,
            endDepthKm: 500,
            baseHardness: 1.0,
            baseTemperatureC: 25,
            hasVillage: false,
            villageDescription: nil,
            primaryRGB: (0.36, 0.25, 0.18),
            secondaryRGB: (0.28, 0.19, 0.13),
            accentRGB: (0.56, 0.78, 0.36),
            boss: nil
        ),
        Biome(
            id: "fossil",
            index: 1,
            name: "고대 화석층",
            subtitle: "거대 공룡과 퇴적암 지대",
            startDepthKm: 500,
            endDepthKm: 1_500,
            baseHardness: 5.5,
            baseTemperatureC: 65,
            hasVillage: false,
            villageDescription: nil,
            primaryRGB: (0.38, 0.32, 0.26),
            secondaryRGB: (0.29, 0.24, 0.20),
            accentRGB: (0.86, 0.76, 0.56),
            boss: BiomeBoss(
                id: "boss_fossil",
                name: "고대 암석 거인",
                title: "화석층의 수문장",
                depthKm: 1_500,
                maxHP: 3_200,
                vibraniumReward: 10,
                goldReward: 85_000,
                accentRGB: (0.88, 0.74, 0.42)
            )
        ),
        Biome(
            id: "skeleton_village",
            index: 2,
            name: "해골 마을",
            subtitle: "등불이 켜진 지하 해골들의 도시",
            startDepthKm: 1_500,
            endDepthKm: 3_000,
            baseHardness: 28.0,
            baseTemperatureC: 140,
            hasVillage: true,
            villageDescription: "오래전 땅을 파다 정착한 해골 광부들의 지하 마을. 밤낮없이 등불이 빛난다.",
            primaryRGB: (0.22, 0.20, 0.28),
            secondaryRGB: (0.16, 0.14, 0.22),
            accentRGB: (0.64, 0.86, 0.96),
            boss: BiomeBoss(
                id: "boss_skeleton",
                name: "해골 군주",
                title: "해골 마을의 왕",
                depthKm: 3_000,
                maxHP: 22_000,
                vibraniumReward: 18,
                goldReward: 950_000,
                accentRGB: (0.62, 0.88, 1.0)
            )
        ),
        Biome(
            id: "slime_village",
            index: 3,
            name: "슬라임 동굴 마을",
            subtitle: "말랑말랑 발광 슬라임 서식지",
            startDepthKm: 3_000,
            endDepthKm: 5_000,
            baseHardness: 160.0,
            baseTemperatureC: 260,
            hasVillage: true,
            villageDescription: "형광 녹색 슬라임들이 광물을 먹고 사는 신비한 동굴 마을.",
            primaryRGB: (0.14, 0.26, 0.22),
            secondaryRGB: (0.10, 0.19, 0.16),
            accentRGB: (0.36, 0.96, 0.56),
            boss: BiomeBoss(
                id: "boss_slime",
                name: "킹 마그마 슬라임",
                title: "동굴의 지배자",
                depthKm: 5_000,
                maxHP: 125_000,
                vibraniumReward: 28,
                goldReward: 12_000_000,
                accentRGB: (0.38, 0.98, 0.56)
            )
        ),
        Biome(
            id: "crystal_mantle",
            index: 4,
            name: "수정 맨틀",
            subtitle: "초고압 보석 결정 지대",
            startDepthKm: 5_000,
            endDepthKm: 7_500,
            baseHardness: 950.0,
            baseTemperatureC: 480,
            hasVillage: false,
            villageDescription: nil,
            primaryRGB: (0.20, 0.16, 0.36),
            secondaryRGB: (0.14, 0.10, 0.28),
            accentRGB: (0.78, 0.42, 1.00),
            boss: BiomeBoss(
                id: "boss_crystal",
                name: "크리스탈 골렘",
                title: "맨틀의 보석 수호병",
                depthKm: 7_500,
                maxHP: 720_000,
                vibraniumReward: 45,
                goldReward: 140_000_000,
                accentRGB: (0.82, 0.48, 1.0)
            )
        ),
        Biome(
            id: "magma_outer_core",
            index: 5,
            name: "마그마 외핵",
            subtitle: "끓어오르는 액체 철과 용암 바다",
            startDepthKm: 7_500,
            endDepthKm: 10_000,
            baseHardness: 5_800.0,
            baseTemperatureC: 880,
            hasVillage: false,
            villageDescription: nil,
            primaryRGB: (0.34, 0.12, 0.10),
            secondaryRGB: (0.24, 0.08, 0.07),
            accentRGB: (1.00, 0.44, 0.16),
            boss: BiomeBoss(
                id: "boss_magma",
                name: "용암 드래곤",
                title: "외핵의 화염 군주",
                depthKm: 10_000,
                maxHP: 4_200_000,
                vibraniumReward: 70,
                goldReward: 1_800_000_000,
                accentRGB: (1.0, 0.42, 0.14)
            )
        ),
        Biome(
            id: "inner_core_citadel",
            index: 6,
            name: "지구 내핵 & 외계 유적",
            subtitle: "전설의 초고압 내핵 마을",
            startDepthKm: 10_000,
            endDepthKm: EarthConstants.targetDepthKm,
            baseHardness: 36_000.0,
            baseTemperatureC: 1_450,
            hasVillage: true,
            villageDescription: "지구 중심에 숨겨진 고대 외계 문명의 내핵 마을. 지구 관통까지 얼마 남지 않았다!",
            primaryRGB: (0.14, 0.18, 0.30),
            secondaryRGB: (0.09, 0.12, 0.22),
            accentRGB: (0.28, 0.94, 1.00),
            boss: BiomeBoss(
                id: "boss_core",
                name: "코어 가디언",
                title: "지구 내핵의 최종 수호자",
                depthKm: 12_500,
                maxHP: 26_000_000,
                vibraniumReward: 150,
                goldReward: 25_000_000_000,
                accentRGB: (0.30, 0.95, 1.0)
            )
        )
    ]

    static func biome(forDepthKm depth: Double) -> Biome {
        let clamped = max(0, min(depth, EarthConstants.targetDepthKm))
        return all.first(where: { clamped >= $0.startDepthKm && clamped < $0.endDepthKm }) ?? all.last!
    }

    static var allBosses: [BiomeBoss] {
        all.compactMap(\.boss)
    }
}
