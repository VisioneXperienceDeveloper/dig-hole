import Foundation

/// 5대 핵심 장비 종류 (원작 드릴/엔진/쿨러/검/적재시설)
enum EquipmentKind: String, CaseIterable, Codable, Identifiable {
    case drill
    case engine
    case cooler
    case blade
    case cargo

    var id: String { rawValue }

    var koreanName: String {
        switch self {
        case .drill: return "드릴"
        case .engine: return "엔진"
        case .cooler: return "쿨러"
        case .blade: return "파쇄검"
        case .cargo: return "적재시설"
        }
    }

    var systemIcon: String {
        switch self {
        case .drill: return "arrow.down.to.line.circle.fill"
        case .engine: return "bolt.circle.fill"
        case .cooler: return "snowflake.circle.fill"
        case .blade: return "flame.circle.fill"
        case .cargo: return "shippingbox.circle.fill"
        }
    }

    var statLabel: String {
        switch self {
        case .drill: return "기본 굴착력"
        case .engine: return "속도 배율"
        case .cooler: return "냉각 한계"
        case .blade: return "보스/약점 공격력"
        case .cargo: return "최대 적재량"
        }
    }
}

struct EquipmentRequirement: Hashable {
    let gold: Double
    let ores: [OreType: Int]
}

struct EquipmentTier {
    let level: Int
    let name: String
    let value: Double
    let cost: EquipmentRequirement
}

enum EquipmentCatalog {
    static let maxLevel = 12

    static func tier(for kind: EquipmentKind, level: Int) -> EquipmentTier {
        let clamped = max(1, min(level, maxLevel))
        let idx = clamped - 1

        let names: [String]
        let value: Double
        switch kind {
        case .drill:
            names = [
                "모종삽 드릴", "강철 드릴", "합금 트윈 드릴", "텅스텐 드릴",
                "다이아몬드 드릴", "초음파 드릴", "레이저 드릴", "플라즈마 드릴",
                "원자로 드릴", "양자 드릴", "안티매터 드릴", "지구관통 슈퍼드릴"
            ]
            value = 12.0 * pow(2.65, Double(idx))
        case .engine:
            names = [
                "수동 크랭크", "경운기 엔진", "V6 디젤 엔진", "터보 제트 엔진",
                "핵융합 미니 엔진", "플라즈마 터빈", "중력자 엔진", "하이퍼 드라이브",
                "우라늄 코어 엔진", "반물질 터빈", "싱귤래리티 엔진", "오메가 무한 엔진"
            ]
            value = 1.0 + Double(idx) * 0.55 + pow(1.22, Double(idx)) - 1.0
        case .cooler:
            names = [
                "손부채", "선풍기 쿨러", "수냉식 라디에이터", "액체질소 쿨러",
                "극저온 헬륨 쿨러", "초전도 열교환기", "열역학 흡수기", "절대영도 코어",
                "시공간 방열기", "엔트로피 역전기", "크라이오 돔", "영구빙하 쿨러"
            ]
            value = 60.0 * pow(1.42, Double(idx))
        case .blade:
            names = [
                "녹슨 곡괭이", "강철 대검", "화염 파쇄검", "다이아 블레이드",
                "고주파 커터", "플라즈마 세이버", "광자 대검", "블랙홀 엣지",
                "핵분열 파괴검", "차원 절단검", "은하수 파쇄검", "엑스칼리버 드릴검"
            ]
            value = 25.0 * pow(2.75, Double(idx))
        case .cargo:
            names = [
                "철수의 배낭", "손수레", "광산 트롤리", "컨테이너 화물실",
                "초대형 사일로", "자동 압축 창고", "아공간 화물칸", "나노 분자 창고",
                "중력 압축 카고", "하이퍼 카고", "휴즈 카고", "무한 차원 적재함"
            ]
            value = floor(80.0 * pow(1.95, Double(idx)))
        }

        return EquipmentTier(
            level: clamped,
            name: names[idx],
            value: value,
            cost: upgradeCost(for: kind, toLevel: clamped)
        )
    }

    static func upgradeCost(for kind: EquipmentKind, toLevel level: Int) -> EquipmentRequirement {
        if level <= 1 {
            return EquipmentRequirement(gold: 0, ores: [:])
        }
        let step = Double(level - 1)
        let kindFactor: Double = {
            switch kind {
            case .drill: return 1.0
            case .engine: return 1.15
            case .cooler: return 0.90
            case .blade: return 0.95
            case .cargo: return 0.80
            }
        }()
        let gold = floor(120.0 * kindFactor * pow(5.1, step - 1))

        // 15종 전체 광물이 Lv.2~Lv.12 제작에 고루 활용되도록 매핑 (최후반 플루토늄~언옵티늄 포함)
        let recipeMap: [Int: (OreType, OreType?)] = [
            2: (.coal, nil),
            3: (.copper, nil),
            4: (.silver, .coal),
            5: (.gold, .copper),
            6: (.platinum, .silver),
            7: (.diamond, .gold),
            8: (.tantalite, .platinum),
            9: (.painite, .blackOpal),
            10: (.obsidian, .uranium238),
            11: (.plutonium, .polonium),
            12: (.unobtainium, .einsteinium)
        ]

        var ores: [OreType: Int] = [:]
        if let pair = recipeMap[level] {
            ores[pair.0] = Int(12 * pow(1.52, Double(level - 2)))
            if let secondary = pair.1 {
                ores[secondary] = Int(16 * pow(1.42, Double(level - 3)))
            }
        }

        return EquipmentRequirement(gold: gold, ores: ores)
    }
}
