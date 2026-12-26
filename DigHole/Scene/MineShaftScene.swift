import SpriteKit
import UIKit

/// 《지구관통: 철수착굴 2026》 수직 갱도 메인 SpriteKit Scene
/// 원작 《땅파기: 지구를 뚫어라》의 시그니처 2열 비대칭 단면도 완벽 재현:
/// - 좌측 72%: 가로로 펼쳐진 1 km 단위 갱도 층(나무 기둥, 천장 전등, 여러 명의 망치 광부 + 광물 획득 말풍선)
/// - 우측 28%: 거대 3단 조립형 드릴(회전 쿨러 팬 + 엔진 블록 + 드릴 날)이 내려가는 수직 갱도
/// - 최하단 미개척 지층: 화면 가로 전체를 채우는 단단한 미개척 암반
final class MineShaftScene: SKScene {
    weak var engine: GameEngine?

    // 레이아웃 상수 (1행 = 1층 = 1 km)
    private let rowHeight: CGFloat = 92.0
    private var sceneWidth: CGFloat { max(size.width, 390) }
    private var galleryWidth: CGFloat { sceneWidth * 0.72 }
    private var shaftWidth: CGFloat { sceneWidth * 0.28 }
    private var galleryLeftX: CGFloat { -sceneWidth / 2.0 }
    private var shaftCenterX: CGFloat { sceneWidth / 2.0 - shaftWidth / 2.0 }

    // 카메라 & 스크롤 상태
    private let cameraNode = SKCameraNode()
    var isFollowingDrill: Bool = true
    private var lastTouchY: CGFloat?
    private var totalDragDistance: CGFloat = 0

    // 월드 노드 계층
    private let worldLayer = SKNode()
    private let strataContainer = SKNode()
    private let chestContainer = SKNode()
    private let effectContainer = SKNode()

    private var rowNodes: [Int: SKNode] = [:]
    private var rowExcavatedState: [Int: Bool] = [:]
    private var rowMinerCountState: [Int: Int] = [:]
    private var chestNodes: [UUID: SKSpriteNode] = [:]

    // 3단 조립형 거대 드릴 (쿨러 팬 + 엔진 + 드릴 날)
    private let drillContainer = SKNode()
    private let drillAura = SKShapeNode(circleOfRadius: 56)
    private let coolerHousingSprite = SKSpriteNode()
    private let coolerBladesSprite = SKSpriteNode()
    private let engineSprite = SKSpriteNode()
    private let drillBitSprite = SKSpriteNode()

    // 현재 층 암반 진행 바 (우측 드릴 바로 아래)
    private let floorProgressContainer = SKNode()
    private let floorProgressBg = SKShapeNode()
    private let floorProgressFill = SKShapeNode()
    private let floorProgressLabel = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")

    private let bossBarrierNode = SKNode()

    private var lastCoolerTier = -1
    private var lastEngineTier = -1
    private var lastDrillTier = -1
    private var lastShockwaveCount = 0
    private var lastFloorBreakCount = 0
    private var drillDropOffsetY: CGFloat = 0
    private var minerAnimAccumulator: TimeInterval = 0
    private var minerAnimFrame = 0
    private var oreBubbleAccumulator: TimeInterval = 0
    private var sparkAccumulator: TimeInterval = 0

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        backgroundColor = .black
        anchorPoint = CGPoint(x: 0.5, y: 0.5)

        if camera == nil {
            addChild(worldLayer)
            worldLayer.addChild(strataContainer)
            worldLayer.addChild(chestContainer)
            worldLayer.addChild(bossBarrierNode)
            worldLayer.addChild(drillContainer)
            worldLayer.addChild(floorProgressContainer)
            worldLayer.addChild(effectContainer)

            setupSurface()
            setupModularDrill()
            setupFloorProgressBar()
            setupCamera()
        }
    }

    private func setupCamera() {
        cameraNode.position = CGPoint(x: 0, y: -30)
        addChild(cameraNode)
        camera = cameraNode
    }

    private func setupSurface() {
        // 밝은 파란 하늘
        let sky = SKSpriteNode(color: UIColor(red: 0.14, green: 0.62, blue: 0.96, alpha: 1), size: CGSize(width: 900, height: 520))
        sky.position = CGPoint(x: 0, y: 260)
        sky.zPosition = -20
        worldLayer.addChild(sky)

        // 빛나는 태양 (원작 상단 중앙!)
        let sun = SKShapeNode(circleOfRadius: 34)
        sun.fillColor = UIColor(red: 1.0, green: 0.92, blue: 0.36, alpha: 1)
        sun.strokeColor = UIColor(red: 1.0, green: 0.74, blue: 0.14, alpha: 1)
        sun.lineWidth = 5
        sun.position = CGPoint(x: -10, y: 200)
        sun.zPosition = -16
        worldLayer.addChild(sun)

        // 구름 3개
        for (idx, pos) in [CGPoint(x: -120, y: 175), CGPoint(x: 105, y: 165), CGPoint(x: -40, y: 255)].enumerated() {
            let cloud = SKShapeNode(rectOf: CGSize(width: 92 + idx * 12, height: 28), cornerRadius: 14)
            cloud.fillColor = .white
            cloud.strokeColor = .clear
            cloud.position = pos
            cloud.zPosition = -15
            worldLayer.addChild(cloud)
        }

        // 노란 크레인 + 빨간 화물 컨테이너 + 철수착굴 HQ
        let hq = SKSpriteNode(texture: TextureAtlasFactory.shared.surfaceSceneArtwork())
        hq.size = CGSize(width: sceneWidth, height: 220)
        hq.position = CGPoint(x: 0, y: 110)
        hq.zPosition = -5
        worldLayer.addChild(hq)
    }

    private func setupModularDrill() {
        drillAura.fillColor = .clear
        drillAura.strokeColor = .clear
        drillAura.zPosition = 4
        drillContainer.addChild(drillAura)

        // 상단: 쿨러 하우징 + 회전 팬 날개
        coolerHousingSprite.size = CGSize(width: 58, height: 58)
        coolerHousingSprite.position = CGPoint(x: 0, y: 82)
        coolerHousingSprite.zPosition = 6
        drillContainer.addChild(coolerHousingSprite)

        coolerBladesSprite.texture = TextureAtlasFactory.shared.coolerFanBladesTexture()
        coolerBladesSprite.size = CGSize(width: 40, height: 40)
        coolerBladesSprite.position = CGPoint(x: 0, y: 82)
        coolerBladesSprite.zPosition = 7
        drillContainer.addChild(coolerBladesSprite)

        // 중단: 엔진 블록
        engineSprite.size = CGSize(width: 56, height: 60)
        engineSprite.position = CGPoint(x: 0, y: 24)
        engineSprite.zPosition = 6
        drillContainer.addChild(engineSprite)

        // 하단: 드릴 비트
        drillBitSprite.size = CGSize(width: 50, height: 50)
        drillBitSprite.position = CGPoint(x: 0, y: -26)
        drillBitSprite.zPosition = 6
        drillContainer.addChild(drillBitSprite)

        drillContainer.zPosition = 12
    }

    private func setupFloorProgressBar() {
        let barW: CGFloat = 88
        floorProgressBg.path = CGPath(roundedRect: CGRect(x: -barW / 2, y: -5, width: barW, height: 10), cornerWidth: 4, cornerHeight: 4, transform: nil)
        floorProgressBg.fillColor = UIColor.black.withAlphaComponent(0.75)
        floorProgressBg.strokeColor = UIColor.white.withAlphaComponent(0.35)
        floorProgressBg.lineWidth = 1
        floorProgressContainer.addChild(floorProgressBg)

        floorProgressFill.strokeColor = .clear
        floorProgressContainer.addChild(floorProgressFill)

        floorProgressLabel.fontSize = 10
        floorProgressLabel.fontColor = .white
        floorProgressLabel.verticalAlignmentMode = .center
        floorProgressLabel.position = CGPoint(x: 0, y: -15)
        floorProgressContainer.addChild(floorProgressLabel)

        floorProgressContainer.zPosition = 14
    }

    // MARK: - Camera Navigation

    func snapToDrill() {
        isFollowingDrill = true
    }

    func snapToSurface() {
        isFollowingDrill = false
        let action = SKAction.move(to: CGPoint(x: 0, y: 40), duration: 0.35)
        action.timingMode = .easeOut
        cameraNode.run(action)
    }

    func scrollByFloors(_ deltaFloors: Int) {
        guard let engine else { return }
        isFollowingDrill = false
        let minCamY = -CGFloat(floor(engine.state.depthKm) + 2) * rowHeight
        let maxCamY: CGFloat = 60
        let targetY = min(maxCamY, max(minCamY, cameraNode.position.y - CGFloat(deltaFloors) * rowHeight))
        let action = SKAction.moveTo(y: targetY, duration: 0.25)
        action.timingMode = .easeOut
        cameraNode.run(action)
    }

    // MARK: - Frame Update (60fps)

    override func update(_ currentTime: TimeInterval) {
        guard let engine else { return }

        let currentFloorIdx = Int(floor(engine.state.depthKm)) // 0 = 1층, 1 = 2층...
        // 드릴 끝(bit)이 현재 층의 바닥 암반을 파고드는 위치
        let floorBottomY = -CGFloat(currentFloorIdx + 1) * rowHeight + 18
        let drillBaseY = floorBottomY + 46

        // 3단 드릴 텍스처 티어 동기화
        let cTier = engine.state.level(of: .cooler)
        let eTier = engine.state.level(of: .engine)
        let dTier = engine.state.level(of: .drill)
        if cTier != lastCoolerTier {
            lastCoolerTier = cTier
            coolerHousingSprite.texture = TextureAtlasFactory.shared.coolerHousingTexture(tier: cTier)
        }
        if eTier != lastEngineTier {
            lastEngineTier = eTier
            engineSprite.texture = TextureAtlasFactory.shared.engineBlockTexture(tier: eTier)
        }
        if dTier != lastDrillTier {
            lastDrillTier = dTier
            drillBitSprite.texture = TextureAtlasFactory.shared.drillBitTexture(tier: dTier)
        }

        // 층 돌파 시 파쇄 폭발 + 드릴 1층 낙하 애니메이션!
        if engine.floorBreakCount != lastFloorBreakCount {
            let gained = engine.floorBreakCount - lastFloorBreakCount
            lastFloorBreakCount = engine.floorBreakCount
            if gained > 0 {
                drillDropOffsetY = rowHeight * 0.72
                spawnRockSparks(at: CGPoint(x: shaftCenterX, y: floorBottomY + rowHeight), count: 16, isFever: engine.isFeverActive)
                spawnFloatingText("💥 \(currentFloorIdx)km 돌파!", at: CGPoint(x: shaftCenterX - 18, y: floorBottomY + rowHeight + 22), color: .yellow)
            }
        }
        drillDropOffsetY *= 0.80
        let drillY = drillBaseY + drillDropOffsetY

        // 쿨러 팬 고속 회전 & 드릴 진동
        let isMoving = engine.currentDrillSpeedKmPerSec > 0.001
        let fanSpeed: CGFloat = engine.isFeverActive ? 0.42 : (isMoving ? 0.22 : 0.06)
        coolerBladesSprite.zRotation -= fanSpeed

        let shakeAmp: CGFloat = engine.isFeverActive ? 3.2 : (isMoving ? 1.4 : 0.3)
        drillContainer.position = CGPoint(
            x: shaftCenterX + CGFloat.random(in: -shakeAmp...shakeAmp),
            y: drillY + CGFloat.random(in: -shakeAmp * 0.5...shakeAmp * 0.5)
        )

        // 피버 / 과열 오라
        if engine.isFeverActive {
            drillAura.fillColor = UIColor(red: 0.25, green: 0.92, blue: 1.0, alpha: 0.32)
            drillAura.setScale(1.15 + 0.1 * sin(CGFloat(currentTime) * 14))
        } else if engine.isOverheated {
            drillAura.fillColor = UIColor(red: 1.0, green: 0.24, blue: 0.14, alpha: 0.34)
            drillAura.setScale(1.05 + 0.08 * sin(CGFloat(currentTime) * 10))
        } else {
            drillAura.fillColor = .clear
        }

        // 현재 층 굴착 진행바 (드릴 바로 아래)
        floorProgressContainer.isHidden = (engine.state.depthKm >= EarthConstants.targetDepthKm) || (engine.activeBoss != nil)
        floorProgressContainer.position = CGPoint(x: shaftCenterX, y: floorBottomY - 12)
        let prog = CGFloat(engine.currentFloorProgress)
        let fullW: CGFloat = 88
        floorProgressFill.path = CGPath(roundedRect: CGRect(x: -fullW / 2, y: -4.5, width: max(4, fullW * prog), height: 9), cornerWidth: 4, cornerHeight: 4, transform: nil)
        floorProgressFill.fillColor = engine.isFeverActive ? .cyan : .systemYellow
        floorProgressLabel.text = "\(currentFloorIdx + 1)km (\(Int((prog * 100).rounded()))%)"

        // 카메라 추적
        if isFollowingDrill {
            let targetY = min(40, drillY + 35)
            cameraNode.position.y += (targetY - cameraNode.position.y) * 0.16
        }

        if engine.shockwavePulseCount != lastShockwaveCount {
            lastShockwaveCount = engine.shockwavePulseCount
            spawnShockwaveRing(at: CGPoint(x: shaftCenterX, y: floorBottomY))
        }

        // 지층 풀링 & 광부 애니메이션
        updateVisibleStrata(aroundY: cameraNode.position.y, engine: engine)
        syncChests(engine: engine)
        syncBossBarrier(engine: engine)

        // 광부 망치 스윙 (모든 가시 층의 광부들 일괄 애니메이션!)
        minerAnimAccumulator += 1.0 / 60.0
        if minerAnimAccumulator >= 0.30 {
            minerAnimAccumulator = 0
            minerAnimFrame = (minerAnimFrame + 1) % 2
            animateVisibleMiners()
        }

        // 광부 머리 위 광석 말풍선 팝업 (원작의 석탄/금괴 아이콘 팝업!)
        oreBubbleAccumulator += 1.0 / 60.0
        if oreBubbleAccumulator >= 1.1 && !engine.isCargoFull {
            oreBubbleAccumulator = 0
            spawnRandomMinerOreBubble(engine: engine)
        }

        // 드릴 암석 파편 튀김
        sparkAccumulator += 1.0 / 60.0
        if isMoving && sparkAccumulator >= (engine.isFeverActive ? 0.04 : 0.10) {
            sparkAccumulator = 0
            spawnRockSparks(at: CGPoint(x: shaftCenterX, y: floorBottomY - 2), count: engine.isFeverActive ? 4 : 2, isFever: engine.isFeverActive)
        }
    }

    // MARK: - Pooled Horizontal Floors (좌측 72% 갱도 + 우측 28% 수직 드릴 공간)

    private func updateVisibleStrata(aroundY camY: CGFloat, engine: GameEngine) {
        let halfSpan: CGFloat = max(size.height, 900) * 0.85
        let minRow = max(0, Int(floor((-camY - halfSpan) / rowHeight)))
        let maxRow = max(0, Int(ceil((-camY + halfSpan) / rowHeight)))

        for (rowIdx, node) in rowNodes where rowIdx < minRow - 1 || rowIdx > maxRow + 1 {
            node.removeFromParent()
            rowNodes.removeValue(forKey: rowIdx)
            rowExcavatedState.removeValue(forKey: rowIdx)
            rowMinerCountState.removeValue(forKey: rowIdx)
        }

        let currentFloorIdx = Int(floor(engine.state.depthKm))
        let totalMinerLevels = engine.state.minerSlots.reduce(0) { $0 + $1.level }
        let minersPerFloor = min(4, max(1, 1 + totalMinerLevels / 2))

        for rowIdx in minRow...maxRow {
            let excavated = rowIdx <= currentFloorIdx
            let needsRebuild = rowNodes[rowIdx] == nil
                || rowExcavatedState[rowIdx] != excavated
                || (excavated && rowMinerCountState[rowIdx] != minersPerFloor)

            if needsRebuild {
                rowNodes[rowIdx]?.removeFromParent()
                let row = buildFloorRow(rowIndex: rowIdx, excavated: excavated, minersPerFloor: minersPerFloor)
                strataContainer.addChild(row)
                rowNodes[rowIdx] = row
                rowExcavatedState[rowIdx] = excavated
                rowMinerCountState[rowIdx] = minersPerFloor
            }
        }
    }

    private func buildFloorRow(rowIndex: Int, excavated: Bool, minersPerFloor: Int) -> SKNode {
        let container = SKNode()
        let centerY = -CGFloat(rowIndex) * rowHeight - rowHeight / 2.0
        container.position = CGPoint(x: 0, y: centerY)

        let depthKm = Double(rowIndex)
        let biome = BiomeCatalog.biome(forDepthKm: depthKm)

        if !excavated {
            // 아직 뚫지 않은 미개척 지층: 화면 가로 전체가 단단한 울퉁불퉁 암반!
            let fullRockTex = TextureAtlasFactory.shared.rockTexture(biome: biome, isFloorStrip: false)
            let leftRock = SKSpriteNode(texture: fullRockTex, size: CGSize(width: sceneWidth * 0.55, height: rowHeight + 1))
            leftRock.position = CGPoint(x: -sceneWidth * 0.25, y: 0)
            leftRock.zPosition = -10
            container.addChild(leftRock)

            let rightRock = SKSpriteNode(texture: fullRockTex, size: CGSize(width: sceneWidth * 0.55, height: rowHeight + 1))
            rightRock.position = CGPoint(x: sceneWidth * 0.25, y: 0)
            rightRock.zPosition = -10
            container.addChild(rightRock)
            return container
        }

        // 굴착 완료된 층 (좌측 72% 가로 갱도 + 우측 28% 어두운 수직 드릴 공간)
        let caveBg = SKSpriteNode(color: UIColor(red: 0.04, green: 0.04, blue: 0.06, alpha: 1), size: CGSize(width: sceneWidth, height: rowHeight + 1))
        caveBg.zPosition = -14
        container.addChild(caveBg)

        // 좌측 가로 갱도 나무 기둥 3개 & 천장 전등 3개 (원작 시그니처!)
        let pillarXs: [CGFloat] = [
            galleryLeftX + galleryWidth * 0.28,
            galleryLeftX + galleryWidth * 0.60,
            galleryLeftX + galleryWidth * 0.94
        ]
        for px in pillarXs {
            let pillar = SKSpriteNode(color: UIColor(red: 0.36, green: 0.22, blue: 0.14, alpha: 1), size: CGSize(width: 9, height: rowHeight - 20))
            pillar.position = CGPoint(x: px, y: 6)
            pillar.zPosition = -9
            container.addChild(pillar)
        }

        let lampXs: [CGFloat] = [
            galleryLeftX + galleryWidth * 0.16,
            galleryLeftX + galleryWidth * 0.48,
            galleryLeftX + galleryWidth * 0.80
        ]
        for lx in lampXs {
            let glow = SKShapeNode(circleOfRadius: 12)
            glow.fillColor = biome.hasVillage
                ? UIColor(red: biome.accentRGB.r, green: biome.accentRGB.g, blue: biome.accentRGB.b, alpha: 0.45)
                : UIColor(red: 1.0, green: 0.96, blue: 0.82, alpha: 0.35)
            glow.strokeColor = .clear
            glow.position = CGPoint(x: lx, y: rowHeight / 2 - 14)
            glow.zPosition = -8
            container.addChild(glow)

            let bulb = SKShapeNode(circleOfRadius: 4)
            bulb.fillColor = .white
            bulb.strokeColor = .clear
            bulb.position = CGPoint(x: lx, y: rowHeight / 2 - 12)
            bulb.zPosition = -7
            container.addChild(bulb)
        }

        // 좌측 갱도 바닥 암반 스트립 (질감 있는 흙/바위 바닥)
        let floorTex = TextureAtlasFactory.shared.rockTexture(biome: biome, isFloorStrip: true)
        let floorStrip = SKSpriteNode(texture: floorTex, size: CGSize(width: galleryWidth + 4, height: 30))
        floorStrip.position = CGPoint(x: galleryLeftX + galleryWidth / 2.0, y: -rowHeight / 2 + 15)
        floorStrip.zPosition = -6
        container.addChild(floorStrip)

        // 층 깊이 라벨 (좌측 하단, 원작처럼 '1km', '2km', '32km')
        let label = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
        label.text = "\(rowIndex + 1)km"
        label.fontSize = 12
        label.fontColor = UIColor.white.withAlphaComponent(0.92)
        label.horizontalAlignmentMode = .left
        label.position = CGPoint(x: galleryLeftX + 10, y: -rowHeight / 2 + 5)
        label.zPosition = -3
        container.addChild(label)

        // 이 층에서 일하는 광부들 (최대 4명이 가로로 일렬 배치!)
        for mIdx in 0..<minersPerFloor {
            let miner = SKSpriteNode(texture: TextureAtlasFactory.shared.minerTexture(variant: rowIndex + mIdx, swingFrame: minerAnimFrame))
            miner.name = "miner_\(rowIndex + mIdx)"
            miner.size = CGSize(width: 44, height: 44)
            let spacing = (galleryWidth - 52) / 4.0
            let mx = galleryLeftX + 34 + CGFloat(mIdx) * spacing
            miner.position = CGPoint(x: mx, y: -rowHeight / 2 + 46)
            miner.zPosition = -4
            container.addChild(miner)
        }

        return container
    }

    private func animateVisibleMiners() {
        for (rowIdx, rowNode) in rowNodes {
            for child in rowNode.children {
                if let sprite = child as? SKSpriteNode, let name = sprite.name, name.hasPrefix("miner_") {
                    let variant = Int(name.dropFirst(6)) ?? rowIdx
                    // 광부마다 살짝 엇박자로 망치질!
                    let frame = (minerAnimFrame + variant) % 2
                    sprite.texture = TextureAtlasFactory.shared.minerTexture(variant: variant, swingFrame: frame)
                }
            }
        }
    }

    private func spawnRandomMinerOreBubble(engine: GameEngine) {
        let excavatedRows = rowNodes.filter { rowExcavatedState[$0.key] == true }
        guard let (rowIdx, rowNode) = excavatedRows.randomElement() else { return }
        let miners = rowNode.children.compactMap { ($0 as? SKSpriteNode)?.name?.hasPrefix("miner_") == true ? ($0 as? SKSpriteNode) : nil }
        guard let miner = miners.randomElement() else { return }

        let available = OreType.availableOres(atDepthKm: Double(rowIdx))
        let ore = available.randomElement()?.ore ?? .coal
        let bubble = SKSpriteNode(texture: TextureAtlasFactory.shared.oreIconTexture(ore: ore))
        bubble.size = CGSize(width: 24, height: 24)
        bubble.position = CGPoint(x: miner.position.x, y: rowNode.position.y + miner.position.y + 26)
        bubble.zPosition = 16
        effectContainer.addChild(bubble)

        let rise = SKAction.moveBy(x: 0, y: 22, duration: 0.75)
        let fade = SKAction.fadeOut(withDuration: 0.75)
        bubble.run(SKAction.sequence([SKAction.group([rise, fade]), .removeFromParent()]))
    }

    // MARK: - Chests & Boss Barrier

    private func syncChests(engine: GameEngine) {
        let activeIDs = Set(engine.activeChests.map(\.id))
        for (id, node) in chestNodes where !activeIDs.contains(id) {
            node.removeFromParent()
            chestNodes.removeValue(forKey: id)
        }

        for chest in engine.activeChests where chestNodes[chest.id] == nil {
            let node = SKSpriteNode(texture: TextureAtlasFactory.shared.chestTexture(kind: chest.kind))
            node.name = "chest_\(chest.id.uuidString)"
            node.size = CGSize(width: 46, height: 38)
            let floorIdx = max(0, Int(floor(chest.depthKm)))
            let y = -CGFloat(floorIdx) * rowHeight - rowHeight / 2.0 - 6
            node.position = CGPoint(x: galleryLeftX + galleryWidth - 36, y: y)
            node.zPosition = 12

            let pulse = SKAction.sequence([
                SKAction.scale(to: 1.12, duration: 0.55),
                SKAction.scale(to: 0.96, duration: 0.55)
            ])
            node.run(SKAction.repeatForever(pulse))
            chestContainer.addChild(node)
            chestNodes[chest.id] = node
        }
    }

    private func syncBossBarrier(engine: GameEngine) {
        guard let boss = engine.activeBoss else {
            bossBarrierNode.isHidden = true
            return
        }
        bossBarrierNode.isHidden = false
        let y = -CGFloat(floor(boss.depthKm) + 1) * rowHeight - 24
        bossBarrierNode.position = CGPoint(x: 0, y: y)

        if bossBarrierNode.children.isEmpty {
            let bar = SKShapeNode(rectOf: CGSize(width: sceneWidth - 32, height: 42), cornerRadius: 10)
            bar.fillColor = UIColor(red: boss.accentRGB.0, green: boss.accentRGB.1, blue: boss.accentRGB.2, alpha: 0.92)
            bar.strokeColor = .white
            bar.lineWidth = 3
            bar.zPosition = 14
            bossBarrierNode.addChild(bar)

            let title = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
            title.name = "bossTitle"
            title.fontSize = 14
            title.fontColor = .black
            title.verticalAlignmentMode = .center
            title.zPosition = 15
            bossBarrierNode.addChild(title)
        }

        if let title = bossBarrierNode.childNode(withName: "bossTitle") as? SKLabelNode {
            title.text = "⚔️ \(boss.name)  HP \(GameFormat.number(engine.activeBossHP))"
        }
    }

    // MARK: - Particles & Floating Text

    private func spawnRockSparks(at point: CGPoint, count: Int, isFever: Bool) {
        let tex = TextureAtlasFactory.shared.sparkParticleTexture()
        for _ in 0..<count {
            let p = SKSpriteNode(texture: tex, size: CGSize(width: isFever ? 8 : 6, height: isFever ? 8 : 6))
            p.color = isFever
                ? [UIColor.cyan, UIColor.magenta, UIColor.yellow].randomElement()!
                : [UIColor(red: 0.54, green: 0.36, blue: 0.22, alpha: 1), UIColor.orange, UIColor.yellow].randomElement()!
            p.colorBlendFactor = 1.0
            p.position = point
            p.zPosition = 16
            effectContainer.addChild(p)

            let dx = CGFloat.random(in: -44...44)
            let dy = CGFloat.random(in: 18...64)
            let move = SKAction.moveBy(x: dx, y: dy, duration: 0.36)
            move.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: 0.36)
            p.run(SKAction.sequence([SKAction.group([move, fade]), .removeFromParent()]))
        }
    }

    private func spawnShockwaveRing(at point: CGPoint) {
        let ring = SKShapeNode(circleOfRadius: 18)
        ring.strokeColor = .cyan
        ring.lineWidth = 4
        ring.fillColor = .clear
        ring.position = point
        ring.zPosition = 18
        effectContainer.addChild(ring)

        let expand = SKAction.scale(to: 6.0, duration: 0.45)
        let fade = SKAction.fadeOut(withDuration: 0.45)
        ring.run(SKAction.sequence([SKAction.group([expand, fade]), .removeFromParent()]))
    }

    private func spawnFloatingText(_ text: String, at point: CGPoint, color: UIColor) {
        let label = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
        label.text = text
        label.fontSize = 15
        label.fontColor = color
        label.position = point
        label.zPosition = 20
        effectContainer.addChild(label)

        let rise = SKAction.moveBy(x: 0, y: 40, duration: 0.65)
        let fade = SKAction.fadeOut(withDuration: 0.65)
        label.run(SKAction.sequence([SKAction.group([rise, fade]), .removeFromParent()]))
    }

    // MARK: - Touch & Scroll Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        lastTouchY = touch.location(in: self).y
        totalDragDistance = 0
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let prevY = lastTouchY, let engine else { return }
        let currentY = touch.location(in: self).y
        let deltaY = currentY - prevY
        lastTouchY = currentY
        totalDragDistance += abs(deltaY)

        if totalDragDistance > 10 {
            isFollowingDrill = false
            let minCamY = -CGFloat(floor(engine.state.depthKm) + 2) * rowHeight
            let maxCamY: CGFloat = 60
            cameraNode.position.y = min(maxCamY, max(minCamY, cameraNode.position.y - deltaY))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer {
            lastTouchY = nil
            totalDragDistance = 0
        }
        guard totalDragDistance < 12, let touch = touches.first, let engine else { return }
        let loc = touch.location(in: worldLayer)

        for chest in engine.activeChests {
            if let node = chestNodes[chest.id], node.contains(loc) {
                engine.openChest(id: chest.id)
                spawnRockSparks(at: node.position, count: 10, isFever: true)
                spawnFloatingText("OPEN!", at: node.position, color: .yellow)
                return
            }
        }

        engine.tapShaft()
        spawnRockSparks(at: loc, count: 6, isFever: engine.isFeverActive)
        if engine.activeBoss != nil {
            spawnFloatingText("-\(GameFormat.number(engine.bladePower * 1.35))", at: loc, color: .systemOrange)
        } else {
            spawnFloatingText(engine.isFeverActive ? "HYPER!" : "DRILL!", at: loc, color: engine.isFeverActive ? .cyan : .white)
        }
    }
}
