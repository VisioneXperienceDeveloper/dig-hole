import Foundation
import SwiftUI

/// 지하 지층에서 채굴되는 15종 광물 정의 (원작 '땅파기: 지구를 뚫어라' 광물 체계 계승)
enum OreType: String, CaseIterable, Codable, Identifiable, Hashable {
    case coal
    case copper
    case silver
    case gold
    case platinum
    case diamond
    case tantalite
    case painite
    case blackOpal
    case obsidian
    case uranium238
    case plutonium
    case polonium
    case einsteinium
    case unobtainium

    var id: String { rawValue }

    var koreanName: String {
        switch self {
        case .coal: return "석탄"
        case .copper: return "구리"
        case .silver: return "은"
        case .gold: return "금"
        case .platinum: return "백금"
        case .diamond: return "다이아몬드"
        case .tantalite: return "탄탈석"
        case .painite: return "페이나이트"
        case .blackOpal: return "블랙오팔"
        case .obsidian: return "흑요석"
        case .uranium238: return "우라늄-238"
        case .plutonium: return "플루토늄"
        case .polonium: return "폴로늄"
        case .einsteinium: return "아인시타늄"
        case .unobtainium: return "언옵티늄"
        }
    }

    var shortSymbol: String {
        switch self {
        case .coal: return "C"
        case .copper: return "Cu"
        case .silver: return "Ag"
        case .gold: return "Au"
        case .platinum: return "Pt"
        case .diamond: return "Dm"
        case .tantalite: return "Ta"
        case .painite: return "Pn"
        case .blackOpal: return "Bo"
        case .obsidian: return "Ob"
        case .uranium238: return "U"
        case .plutonium: return "Pu"
        case .polonium: return "Po"
        case .einsteinium: return "Es"
        case .unobtainium: return "Uo"
        }
    }

    /// 광물이 등장하기 시작하는 최소 깊이 (km) — 원작 초반 구간(0~470km) 체감에 맞춤
    var minDepthKm: Double {
        switch self {
        case .coal: return 0
        case .copper: return 12
        case .silver: return 35
        case .gold: return 85
        case .platinum: return 220
        case .diamond: return 480
        case .tantalite: return 950
        case .painite: return 1_600
        case .blackOpal: return 2_500
        case .obsidian: return 3_800
        case .uranium238: return 5_200
        case .plutonium: return 6_800
        case .polonium: return 8_400
        case .einsteinium: return 10_000
        case .unobtainium: return 11_400
        }
    }

    /// 기준 판매가 (골드)
    var basePrice: Double {
        switch self {
        case .coal: return 8
        case .copper: return 22
        case .silver: return 65
        case .gold: return 190
        case .platinum: return 520
        case .diamond: return 1_450
        case .tantalite: return 3_800
        case .painite: return 9_800
        case .blackOpal: return 24_000
        case .obsidian: return 62_000
        case .uranium238: return 155_000
        case .plutonium: return 390_000
        case .polonium: return 950_000
        case .einsteinium: return 2_400_000
        case .unobtainium: return 6_500_000
        }
    }

    /// 도감 설명
    var lore: String {
        switch self {
        case .coal: return "철수착굴의 시작을 함께한 검은 연료. 어디서나 흔하지만 초반엔 소중하다."
        case .copper: return "전선과 드릴 배선에 필수적인 붉은 금속."
        case .silver: return "은은하게 빛나는 지각의 보물. 쿨러 열전도체로 애용된다."
        case .gold: return "언제나 옳은 황금. 중반 엔진 업그레이드의 핵심 재료."
        case .platinum: return "고온에도 녹지 않는 귀금속. 깊은 맨틀로 가는 관문."
        case .diamond: return "지상 최강의 경도! 다이아몬드 드릴 날의 주원료다."
        case .tantalite: return "해골 마을 인근에서 발견되는 희귀 내열 광물."
        case .painite: return "슬라임 동굴 깊은 곳에서 빛나는 붉은 보석."
        case .blackOpal: return "우주 성운을 품은 듯한 신비로운 무지개빛 광석."
        case .obsidian: return "마그마가 급냉되어 탄생한 칠흑의 유리 암석."
        case .uranium238: return "초강력 원자로 엔진의 연료가 되는 방사성 광물."
        case .plutonium: return "외핵의 압력이 빚어낸 초고밀도 에너지원."
        case .polonium: return "푸른 체렌코프 빛을 내뿜는 위험하지만 강력한 광물."
        case .einsteinium: return "지구 내핵의 극한 환경에서만 생성되는 초우라늄 원소."
        case .unobtainium: return "지구 최심부에 잠든 전설의 초전도 광물. 지구 관통의 열쇠!"
        }
    }

    /// RGB 튜플 (SpriteKit / SwiftUI 공용)
    var rgb: (r: Double, g: Double, b: Double) {
        switch self {
        case .coal: return (0.28, 0.30, 0.34)
        case .copper: return (0.85, 0.48, 0.28)
        case .silver: return (0.78, 0.84, 0.90)
        case .gold: return (1.00, 0.80, 0.18)
        case .platinum: return (0.86, 0.92, 0.98)
        case .diamond: return (0.35, 0.88, 1.00)
        case .tantalite: return (0.56, 0.48, 0.72)
        case .painite: return (0.94, 0.24, 0.36)
        case .blackOpal: return (0.32, 0.92, 0.76)
        case .obsidian: return (0.42, 0.22, 0.62)
        case .uranium238: return (0.48, 0.98, 0.26)
        case .plutonium: return (0.20, 0.95, 0.64)
        case .polonium: return (0.24, 0.66, 1.00)
        case .einsteinium: return (1.00, 0.44, 0.84)
        case .unobtainium: return (1.00, 0.90, 0.40)
        }
    }

    var color: Color {
        let c = rgb
        return Color(red: c.r, green: c.g, blue: c.b)
    }

    var tierIndex: Int {
        OreType.allCases.firstIndex(of: self) ?? 0
    }

    var nextTier: OreType? {
        let idx = tierIndex
        guard idx + 1 < OreType.allCases.count else { return nil }
        return OreType.allCases[idx + 1]
    }

    /// 특정 깊이에서 채굴 가능한 광물 목록과 가중치 반환
    static func availableOres(atDepthKm depth: Double) -> [(ore: OreType, weight: Double)] {
        let unlocked = allCases.filter { depth >= $0.minDepthKm }
        guard !unlocked.isEmpty else { return [(.coal, 1.0)] }
        return unlocked.enumerated().map { idx, ore in
            // 현재 깊이에 가까울수록(최신 광물일수록) 가중치 높게 배정
            let distanceFromTop = unlocked.count - 1 - idx
            let weight = max(0.18, pow(0.68, Double(distanceFromTop)))
            return (ore, weight)
        }
    }
}
