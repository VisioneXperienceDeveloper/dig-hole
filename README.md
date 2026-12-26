# 지구관통: 철수착굴 2026 (`DigHole`)

《땅파기: 지구를 뚫어라》의 수직 갱도 방치형 채굴 루프를 계승하고, **2026년 최신 네이티브 iOS(SwiftUI + SpriteKit + CoreHaptics + AVFoundation)** 환경에 맞춰 현대화한 모바일 게임입니다.

## 주요 특징

- **1층 = 1 km 암반 돌파 시스템**: 드릴 바로 아래에 실시간 체력바와 균열이 진행되는 암반 블록이 배치되어, 한 층씩 깨고 낙하하며 지하 12,742 km(지구 반대편)까지 뚫고 내려갑니다.
- **5대 장비 업그레이드 & 광부 배치**: 드릴·엔진·쿨러·파쇄검·적재시설(각 12티어) 및 10개 층별 광부 고용.
- **15종 광물 & 7개 지층/지하 마을**: 석탄~언옵티늄, 해골 마을·슬라임 동굴 마을·지구 내핵 유적 및 6대 수호 보스전.
- **외계인 특수 기술 5종**: 드릴파워 증폭기, 충격전달장치, 광석 변환기, 황금 상자 탐지기, 외계 타임머신.
- **2026 현대화 추가 기능**:
  - 액티브 탭 & **하이퍼 드릴 피버** (속도 3배 + 발열 동결 + `CoreHaptics` 촉각 피드백)
  - 실시간 광석 시세 변동, **스마트 광석 잠금**, **자동 판매 드론**
  - 지열 분출 / 희귀 광맥 러시 / 광물 호황 돌발 이벤트
  - 오프라인 방치 정산 리포트 (최대 12시간)
  - 12,742 km 관통 후 **행성 원정 프레스티지** (달 → 화성 → 유로파 → 타이탄)
- **제로 외부 의존성**: `@3x CoreGraphics` 프로시저럴 2D 아트워크 및 `AVAudioEngine` 프로시저럴 사운드 합성.

## 프로젝트 구조

```text
DigHole/
├── App/           # SwiftUI 진입점 (DigHoleApp)
├── Core/
│   ├── Models/    # Ore, Biome, Equipment, AlienTech, GameState
│   ├── Engine/    # GameEngine (10Hz 시뮬레이션 엔진)
│   └── Services/  # PersistenceManager, AudioHapticsManager, GameFormat
├── Scene/         # SpriteKit MineShaftScene, TextureAtlasFactory
└── UI/            # SwiftUI HUD, Sheets, Modals
DigHoleTests/      # XCTest 도메인 유닛 테스트 (8개)
DigHoleUITests/    # 전체 게임플레이 시연 XCUITest
```

## 빌드 및 실행

1. Xcode에서 프로젝트 열기:
   ```bash
   open DigHole.xcodeproj
   ```
2. `DigHole` 스킴과 iPhone 시뮬레이터(iOS 17.0+) 선택 후 `Cmd + R` 실행.
3. 유닛 테스트 실행:
   ```bash
   xcodebuild test -project DigHole.xcodeproj -scheme DigHole -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:DigHoleTests CODE_SIGNING_ALLOWED=NO
   ```

## 게임플레이 영상

실제 iPhone 17 시뮬레이터에서 녹화된 전체 게임플레이 영상은 [`gameplay_showcase.mp4`](./gameplay_showcase.mp4)에서 확인할 수 있습니다.
