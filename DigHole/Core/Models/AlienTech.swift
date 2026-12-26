import Foundation

/// 외계인 특수 시스템 5종 (비브라늄으로 해금/강화)
enum AlienTechKind: String, CaseIterable, Codable, Identifiable {
    case drillAmplifier       // 드릴파워 증폭기
    case shockwaveTransmitter // 충격전달장치
    case oreTransmuter        // 광석 변환기
    case goldenChestDetector  // 황금 보물상자 탐지기
    case timeMachine          // 타임머신

    var id: String { rawValue }

    var koreanName: String {
        switch self {
        case .drillAmplifier: return "드릴파워 증폭기"
        case .shockwaveTransmitter: return "충격전달장치"
        case .oreTransmuter: return "광석 변환기"
        case .goldenChestDetector: return "황금 상자 탐지기"
        case .timeMachine: return "외계 타임머신"
        }
    }

    var description: String {
        switch self {
        case .drillAmplifier: return "모든 드릴 굴착력을 레벨당 +45% 영구 증폭합니다."
        case .shockwaveTransmitter: return "15초마다 지진 충격파를 발사해 대량 깊이를 돌파하고 보스에게 피해를 줍니다."
        case .oreTransmuter: return "하위 광석을 상위 광석이나 비브라늄으로 변환할 수 있습니다."
        case .goldenChestDetector: return "지하 보물상자 및 황금 상자 출현 확률과 보상을 크게 높입니다."
        case .timeMachine: return "비브라늄을 소모해 시간을 왜곡하여 즉시 대량의 채굴과 광석을 얻습니다."
        }
    }

    var systemIcon: String {
        switch self {
        case .drillAmplifier: return "sparkles"
        case .shockwaveTransmitter: return "waveform.path.ecg"
        case .oreTransmuter: return "arrow.triangle.2.circlepath.circle.fill"
        case .goldenChestDetector: return "dot.radiowaves.left.and.right"
        case .timeMachine: return "clock.arrow.circlepath"
        }
    }

    var maxLevel: Int {
        switch self {
        case .oreTransmuter: return 5
        case .timeMachine: return 5
        default: return 10
        }
    }

    func upgradeCostVibranium(nextLevel: Int) -> Int {
        let base: Int
        switch self {
        case .drillAmplifier: base = 6
        case .shockwaveTransmitter: base = 8
        case .oreTransmuter: base = 5
        case .goldenChestDetector: base = 7
        case .timeMachine: base = 10
        }
        return base * nextLevel + (nextLevel - 1) * 3
    }
}

/// 보물 상자 종류
enum ChestKind: String, Codable, CaseIterable {
    case normal
    case mineral
    case golden

    var koreanName: String {
        switch self {
        case .normal: return "일반 보물상자"
        case .mineral: return "광물 보물상자"
        case .golden: return "황금 보물상자"
        }
    }
}

struct ActiveChest: Identifiable, Equatable {
    let id: UUID
    let kind: ChestKind
    let depthKm: Double
    let side: Int // -1 left, 1 right
}

/// 돌발 이벤트 종류 (현대화 기능)
enum GeothermalEventKind: String, CaseIterable {
    case geyserOverheat  // 지열 분출 (탭으로 냉각 시 보너스)
    case meteorVeinRush  // 희귀 광맥 러시 (30초간 광물 2.5배)
    case goldFever       // 황금 시세 폭등 (30초간 판매가 +50%)

    var title: String {
        switch self {
        case .geyserOverheat: return "지열 분출 경보!"
        case .meteorVeinRush: return "희귀 광맥 러시!"
        case .goldFever: return "지상 광물 호황!"
        }
    }

    var subtitle: String {
        switch self {
        case .geyserOverheat: return "탭하여 증기를 배출하고 비브라늄 보너스를 받으세요!"
        case .meteorVeinRush: return "30초간 모든 광부 채굴량 2.5배!"
        case .goldFever: return "30초간 모든 광석 판매가 +50%!"
        }
    }
}

struct ActiveEvent: Identifiable {
    let id = UUID()
    let kind: GeothermalEventKind
    var remainingSeconds: Double
    var tapsRequired: Int
    var currentTaps: Int
}
