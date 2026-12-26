import SpriteKit
import UIKit

/// 《지구관통: 철수착굴 2026》 수직 갱도 메인 SpriteKit Scene
/// - 0 km 지상 기지부터 12,742 km 지구 반대편까지 행(Row) 풀링으로 60fps 렌더링
/// - 자유 상하 스크롤 + 드릴 자동 추적 + 보물상자/보스/암석 직접 터치 지원
final class MineShaftScene: SKScene {
    weak var engine: GameEngine?

    // 레이아웃 상수: 1행(Row) = 1층(1 km) — 원작처럼 한 층씩 암반을 깨며 내려가는 구조
    private let pointsPerKm: CGFloat = 96.0
    private let rowHeight: CGFloat = 96.0 // 1행 = 1 km (1층)
    private let shaftWidth: CGFloat = 136.0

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
    private var chestNodes: [UUID: SKSpriteNode] = [:]
    private var minerNodes: [Int: SKSpriteNode] = [:]

    // 드릴 & 케이블 & 현재 층 암반 블록 & 보스 배리어
    private let cableNode = SKShapeNode()
    private let drillContainer = SKNode()
    private let drillSprite = SKSpriteNode()
    private let drillAura = SKShapeNode(circleOfRadius: 56)
    private let rockSlabContainer = SKNode()
    private let rockSlabBox = SKShapeNode()
    private let rockCrackShape = SKShapeNode()
    private let rockHPBarBg = SKShapeNode()
    private let rockHPBarFill = SKShapeNode()
    private let rockHPLabel = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
    private let bossBarrierNode = SKNode()
    private var lastDrillTier: Int = -1
    private var lastShockwaveCount: Int = 0
    private var lastFloorBreakCount: Int = 0
    private var drillDropOffsetY: CGFloat = 0
    private var minerAnimAccumulator: TimeInterval = 0
    private var minerAnimFrame: Int = 0
    private var sparkAccumulator: TimeInterval = 0

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1)
        anchorPoint = CGPoint(x: 0.5, y: 0.5)

        if camera == nil {
            addChild(worldLayer)
            worldLayer.addChild(strataContainer)
            worldLayer.addChild(cableNode)
            worldLayer.addChild(chestContainer)
            worldLayer.addChild(rockSlabContainer)
            worldLayer.addChild(bossBarrierNode)
            worldLayer.addChild(drillContainer)
            worldLayer.addChild(effectContainer)

            setupSurface()
            setupDrill()
            setupRockSlab()
            setupCamera()
        }
    }

    private func setupCamera() {
        cameraNode.position = CGPoint(x: 0, y: -40)
        addChild(cameraNode)
        camera = cameraNode
    }

    private func setupSurface() {
        // 하늘 배경
        let sky = SKSpriteNode(color: UIColor(red: 0.24, green: 0.58, blue: 0.88, alpha: 1), size: CGSize(width: 1400, height: 520))
        sky.position = CGPoint(x: 0, y: 260)
        sky.zPosition = -20
        worldLayer.addChild(sky)

        // 구름 3개
        for (idx, pos) in [CGPoint(x: -130, y: 195), CGPoint(x: 110, y: 230), CGPoint(x: -20, y: 280)].enumerated() {
            let cloud = SKShapeNode(rectOf: CGSize(width: 84 + idx * 14, height: 24), cornerRadius: 12)
            cloud.fillColor = UIColor.white.withAlphaComponent(0.75)
            cloud.strokeColor = .clear
            cloud.position = pos
            cloud.zPosition = -15
            worldLayer.addChild(cloud)
        }

        // 잔디 지표선
        let grass = SKSpriteNode(color: UIColor(red: 0.32, green: 0.68, blue: 0.26, alpha: 1), size: CGSize(width: 1400, height: 22))
        grass.position = CGPoint(x: 0, y: 6)
        grass.zPosition = -5
        worldLayer.addChild(grass)

        // 철수착굴 지상 본사
        let hq = SKSpriteNode(texture: TextureAtlasFactory.shared.surfaceHQBuildingTexture())
        hq.position = CGPoint(x: 0, y: 84)
        hq.zPosition = 2
        worldLayer.addChild(hq)
    }

    private func setupDrill() {
        drillAura.fillColor = UIColor.orange.withAlphaComponent(0.0)
        drillAura.strokeColor = .clear
        drillAura.zPosition = 4
        drillContainer.addChild(drillAura)

        drillSprite.texture = TextureAtlasFactory.shared.drillTexture(tier: 1)
        drillSprite.size = CGSize(width: 88, height: 108)
        drillSprite.zPosition = 6
        drillContainer.addChild(drillSprite)
        drillContainer.zPosition = 10

        cableNode.strokeColor = UIColor(white: 0.72, alpha: 0.55)
        cableNode.lineWidth = 3.0
        cableNode.zPosition = 3
    }

    private func setupRockSlab() {
        let slabSize = CGSize(width: shaftWidth - 4, height: 34)
        rockSlabBox.path = CGPath(roundedRect: CGRect(x: -slabSize.width / 2, y: -slabSize.height / 2, width: slabSize.width, height: slabSize.height), cornerWidth: 6, cornerHeight: 6, transform: nil)
        rockSlabBox.strokeColor = UIColor(white: 0.08, alpha: 0.9)
        rockSlabBox.lineWidth = 2.5
        rockSlabBox.zPosition = 7
        rockSlabContainer.addChild(rockSlabBox)

        rockCrackShape.strokeColor = UIColor(white: 0.06, alpha: 0.9)
        rockCrackShape.lineWidth = 2.2
        rockCrackShape.zPosition = 8
        rockSlabContainer.addChild(rockCrackShape)

        let barW: CGFloat = shaftWidth - 20
        rockHPBarBg.path = CGPath(roundedRect: CGRect(x: -barW / 2, y: -5, width: barW, height: 10), cornerWidth: 4, cornerHeight: 4, transform: nil)
        rockHPBarBg.fillColor = UIColor.black.withAlphaComponent(0.65)
        rockHPBarBg.strokeColor = UIColor.white.withAlphaComponent(0.25)
        rockHPBarBg.lineWidth = 1
        rockHPBarBg.position = CGPoint(x: 0, y: -26)
        rockHPBarBg.zPosition = 12
        rockSlabContainer.addChild(rockHPBarBg)

        rockHPBarFill.fillColor = UIColor(red: 0.98, green: 0.72, blue: 0.16, alpha: 1)
        rockHPBarFill.strokeColor = .clear
        rockHPBarFill.position = CGPoint(x: 0, y: -26)
        rockHPBarFill.zPosition = 13
        rockSlabContainer.addChild(rockHPBarFill)

        rockHPLabel.fontSize = 11
        rockHPLabel.fontColor = .white
        rockHPLabel.verticalAlignmentMode = .center
        rockHPLabel.position = CGPoint(x: 0, y: -42)
        rockHPLabel.zPosition = 13
        rockSlabContainer.addChild(rockHPLabel)

        rockSlabContainer.zPosition = 9
    }

    // MARK: - External Controls

    func snapToDrill() {
        isFollowingDrill = true
    }

    func snapToSurface() {
        isFollowingDrill = false
        let action = SKAction.move(to: CGPoint(x: 0, y: -30), duration: 0.35)
        action.timingMode = .easeOut
        cameraNode.run(action)
    }

    // MARK: - Frame Update (60fps)

    override func update(_ currentTime: TimeInterval) {
        guard let engine else { return }

        let currentFloorIdx = Int(floor(engine.state.depthKm))
        // 현재 층 암반 바로 위에 드릴이 밀착해 파고드는 위치 (층이 깨지면 한 층 아래로 툭 낙하!)
        let floorTopY = -CGFloat(currentFloorIdx) * rowHeight
        let slabY = floorTopY - rowHeight + 22
        let drillBaseY = slabY + 64

        // 층 돌파 이벤트 감지 → 암반 파쇄 폭발 + 드릴 낙하 애니메이션!
        if engine.floorBreakCount != lastFloorBreakCount {
            let gained = engine.floorBreakCount - lastFloorBreakCount
            lastFloorBreakCount = engine.floorBreakCount
            if gained > 0 {
                drillDropOffsetY = rowHeight * 0.65
                spawnRockSparks(at: CGPoint(x: 0, y: floorTopY + 18), count: 14, isFever: engine.isFeverActive)
                spawnFloatingText("💥 \(currentFloorIdx)층 돌파!", at: CGPoint(x: 0, y: floorTopY + 34), color: .yellow)
            }
        }
        drillDropOffsetY *= 0.80
        let drillY = drillBaseY + drillDropOffsetY

        // 현재 층 암반 블록 & 균열 & 체력바 업데이트
        let biome = engine.currentBiome
        rockSlabContainer.isHidden = (engine.state.depthKm >= EarthConstants.targetDepthKm) || (engine.activeBoss != nil)
        rockSlabContainer.position = CGPoint(x: 0, y: slabY)
        rockSlabBox.fillColor = UIColor(red: biome.primaryRGB.r * 1.15, green: biome.primaryRGB.g * 1.15, blue: biome.primaryRGB.b * 1.15, alpha: 1)

        let remRatio = CGFloat(engine.currentFloorRemainingRatio)
        let barW: CGFloat = (shaftWidth - 20) * max(0.03, remRatio)
        let fullW: CGFloat = shaftWidth - 20
        rockHPBarFill.path = CGPath(roundedRect: CGRect(x: -fullW / 2, y: -4.5, width: barW, height: 9), cornerWidth: 4, cornerHeight: 4, transform: nil)
        rockHPBarFill.fillColor = engine.isFeverActive ? .cyan : (remRatio < 0.3 ? .systemRed : .systemOrange)
        rockHPLabel.text = "\(engine.currentFloorNumber)층 암반 · \(Int((remRatio * 100).rounded()))%"

        // 균열 진행도 (진행률 30%, 60%, 85%마다 금이 더 깊어짐)
        let crackPath = CGMutablePath()
        let prog = engine.currentFloorProgress
        if prog > 0.25 {
            crackPath.move(to: CGPoint(x: 0, y: 16))
            crackPath.addLine(to: CGPoint(x: -14, y: 2))
            crackPath.addLine(to: CGPoint(x: -6, y: -12))
        }
        if prog > 0.55 {
            crackPath.move(to: CGPoint(x: 0, y: 16))
            crackPath.addLine(to: CGPoint(x: 18, y: 4))
            crackPath.addLine(to: CGPoint(x: 28, y: -14))
        }
        if prog > 0.80 {
            crackPath.move(to: CGPoint(x: -14, y: 2))
            crackPath.addLine(to: CGPoint(x: -36, y: -10))
            crackPath.move(to: CGPoint(x: 18, y: 4))
            crackPath.addLine(to: CGPoint(x: 42, y: 10))
        }
        rockCrackShape.path = crackPath

        // 드릴 외형 티어 갱신
        let currentTier = engine.state.level(of: .drill)
        if currentTier != lastDrillTier {
            lastDrillTier = currentTier
            drillSprite.texture = TextureAtlasFactory.shared.drillTexture(tier: currentTier)
        }

        // 드릴 위치 & 진동 연출
        let isMoving = engine.currentDrillSpeedKmPerSec > 0.01
        let shakeAmp: CGFloat = engine.isFeverActive ? 4.2 : (isMoving ? 1.8 : 0.4)
        let jitterX = CGFloat.random(in: -shakeAmp...shakeAmp)
        let jitterY = CGFloat.random(in: -shakeAmp * 0.5...shakeAmp * 0.5)
        drillContainer.position = CGPoint(x: jitterX, y: drillY + jitterY)

        // 발열 / 피버 오라
        if engine.isFeverActive {
            drillAura.fillColor = UIColor(red: 0.25, green: 0.92, blue: 1.0, alpha: 0.34)
            drillAura.setScale(1.15 + 0.12 * sin(CGFloat(currentTime) * 14))
        } else if engine.isOverheated {
            drillAura.fillColor = UIColor(red: 1.0, green: 0.24, blue: 0.14, alpha: 0.36)
            drillAura.setScale(1.05 + 0.1 * sin(CGFloat(currentTime) * 10))
        } else {
            drillAura.fillColor = .clear
        }

        // 케이블 업데이트
        let cablePath = CGMutablePath()
        cablePath.move(to: CGPoint(x: 0, y: 62))
        cablePath.addLine(to: CGPoint(x: 0, y: drillY + 48))
        cableNode.path = cablePath

        // 카메라 추적
        if isFollowingDrill {
            let targetY = min(40, drillY + 35)
            cameraNode.position.y += (targetY - cameraNode.position.y) * 0.16
        }

        // 충격전달장치 발동 이펙트
        if engine.shockwavePulseCount != lastShockwaveCount {
            lastShockwaveCount = engine.shockwavePulseCount
            spawnShockwaveRing(at: CGPoint(x: 0, y: drillY - 35))
        }

        // 지층 풀링 업데이트
        updateVisibleStrata(aroundY: cameraNode.position.y, engine: engine)

        // 보물상자 & 보스 배리어 동기화
        syncChests(engine: engine)
        syncBossBarrier(engine: engine)

        // 광부 곡괭이 애니메이션 & 드릴 스파크
        minerAnimAccumulator += 1.0 / 60.0
        if minerAnimAccumulator >= 0.28 {
            minerAnimAccumulator = 0
            minerAnimFrame = (minerAnimFrame + 1) % 2
            for (slotIndex, node) in minerNodes {
                node.texture = TextureAtlasFactory.shared.minerTexture(slotIndex: slotIndex, swingFrame: minerAnimFrame)
            }
        }

        sparkAccumulator += 1.0 / 60.0
        let sparkInterval = engine.isFeverActive ? 0.04 : 0.11
        if isMoving && sparkAccumulator >= sparkInterval {
            sparkAccumulator = 0
            spawnRockSparks(at: CGPoint(x: 0, y: drillY - 52), count: engine.isFeverActive ? 5 : 2, isFever: engine.isFeverActive)
        }
    }

    // MARK: - Pooled Strata Rendering

    private func updateVisibleStrata(aroundY camY: CGFloat, engine: GameEngine) {
        let halfSpan: CGFloat = max(size.height, 900) * 0.85
        let minRow = max(0, Int(floor((-camY - halfSpan) / rowHeight)))
        let maxRow = max(0, Int(ceil((-camY + halfSpan) / rowHeight)))

        // 화면 밖 행 제거
        for (rowIdx, node) in rowNodes where rowIdx < minRow - 1 || rowIdx > maxRow + 1 {
            node.removeFromParent()
            rowNodes.removeValue(forKey: rowIdx)
            rowExcavatedState.removeValue(forKey: rowIdx)
        }

        let currentFloorIdx = Int(floor(engine.state.depthKm))

        // 신규 가시 행 생성 (또는 미굴착→굴착 전환 시 갱신)
        for rowIdx in minRow...maxRow {
            let excavated = rowIdx <= currentFloorIdx
            if rowNodes[rowIdx] == nil || rowExcavatedState[rowIdx] != excavated {
                rowNodes[rowIdx]?.removeFromParent()
                let row = buildStratumRow(rowIndex: rowIdx, excavated: excavated, engine: engine)
                strataContainer.addChild(row)
                rowNodes[rowIdx] = row
                rowExcavatedState[rowIdx] = excavated
            }
        }

        // 고용된 광부 노드 동기화
        syncMiners(engine: engine, minRow: minRow, maxRow: maxRow)
    }

    private func buildStratumRow(rowIndex: Int, excavated: Bool, engine: GameEngine) -> SKNode {
        let container = SKNode()
        let centerY = -CGFloat(rowIndex) * rowHeight - rowHeight / 2.0
        container.position = CGPoint(x: 0, y: centerY)

        let depthKm = Double(rowIndex)
        let biome = BiomeCatalog.biome(forDepthKm: depthKm)
        let rgb = (rowIndex % 2 == 0) ? biome.primaryRGB : biome.secondaryRGB
        let rockColor = UIColor(red: rgb.r, green: rgb.g, blue: rgb.b, alpha: 1)

        // 좌/우 암반 벽
        let wallWidth: CGFloat = 540
        let leftWall = SKSpriteNode(color: rockColor, size: CGSize(width: wallWidth, height: rowHeight + 1))
        leftWall.position = CGPoint(x: -(shaftWidth / 2 + wallWidth / 2), y: 0)
        leftWall.zPosition = -10
        container.addChild(leftWall)

        let rightWall = SKSpriteNode(color: rockColor, size: CGSize(width: wallWidth, height: rowHeight + 1))
        rightWall.position = CGPoint(x: shaftWidth / 2 + wallWidth / 2, y: 0)
        rightWall.zPosition = -10
        container.addChild(rightWall)

        if excavated {
            // 굴착 완료된 층: 중앙 갱도 터널 + 목재/철골 지지대
            let tunnelColor = UIColor(red: rgb.r * 0.38, green: rgb.g * 0.38, blue: rgb.b * 0.38, alpha: 1)
            let tunnel = SKSpriteNode(color: tunnelColor, size: CGSize(width: shaftWidth, height: rowHeight + 1))
            tunnel.zPosition = -12
            container.addChild(tunnel)

            let beam = SKSpriteNode(color: UIColor(white: 0.16, alpha: 0.8), size: CGSize(width: shaftWidth, height: 8))
            beam.position = CGPoint(x: 0, y: rowHeight / 2 - 4)
            beam.zPosition = -8
            container.addChild(beam)
        } else {
            // 아직 뚫지 않은 미개척 암반 층: 중앙까지 꽉 찬 단단한 암석!
            let solidCenter = SKSpriteNode(color: UIColor(red: rgb.r * 0.92, green: rgb.g * 0.92, blue: rgb.b * 0.92, alpha: 1), size: CGSize(width: shaftWidth + 2, height: rowHeight + 1))
            solidCenter.zPosition = -10
            container.addChild(solidCenter)

            let seam = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.22), size: CGSize(width: shaftWidth + 420, height: 2))
            seam.position = CGPoint(x: 0, y: rowHeight / 2 - 1)
            seam.zPosition = -9
            container.addChild(seam)
        }

        // 암벽에 박힌 광맥 클러스터 (결정론적 시드)
        let ores = OreType.availableOres(atDepthKm: depthKm)
        if let topOre = ores.last?.ore {
            let side: CGFloat = (rowIndex % 2 == 0) ? -1 : 1
            let oreNode = SKSpriteNode(texture: TextureAtlasFactory.shared.oreClusterTexture(ore: topOre))
            oreNode.position = CGPoint(x: side * (shaftWidth / 2 + 44 + CGFloat((rowIndex * 19) % 45)), y: CGFloat((rowIndex * 23) % 40) - 20)
            oreNode.zPosition = -6
            container.addChild(oreNode)
        }

        // 지하 마을 장식 (해골 마을 / 슬라임 마을 / 내핵 유적)
        if biome.hasVillage && rowIndex % 3 == 0 {
            let lantern = SKShapeNode(circleOfRadius: 9)
            lantern.fillColor = UIColor(red: biome.accentRGB.r, green: biome.accentRGB.g, blue: biome.accentRGB.b, alpha: 0.85)
            lantern.strokeColor = .white
            lantern.lineWidth = 1.5
            lantern.position = CGPoint(x: (rowIndex % 2 == 0 ? -1 : 1) * (shaftWidth / 2 + 22), y: 12)
            lantern.zPosition = -5
            container.addChild(lantern)
        }

        // 매 층(1 km)마다 층 번호 표지판
        let label = SKLabelNode(fontNamed: "AppleSDGothicNeo-Bold")
        label.text = "\(rowIndex + 1)층 (\(rowIndex) km)"
        label.fontSize = 11
        label.fontColor = excavated ? UIColor.white.withAlphaComponent(0.82) : UIColor.white.withAlphaComponent(0.38)
        label.horizontalAlignmentMode = .right
        label.position = CGPoint(x: -shaftWidth / 2 - 10, y: -5)
        label.zPosition = -4
        container.addChild(label)

        _ = engine
        return container
    }

    private func syncMiners(engine: GameEngine, minRow: Int, maxRow: Int) {
        for slot in engine.state.minerSlots {
            let y = -CGFloat(slot.unlockDepthKm) * pointsPerKm - 24
            let row = Int(floor(-y / rowHeight))
            let isVisible = slot.level > 0 && row >= minRow - 1 && row <= maxRow + 1

            if isVisible {
                if minerNodes[slot.index] == nil {
                    let sprite = SKSpriteNode(texture: TextureAtlasFactory.shared.minerTexture(slotIndex: slot.index, swingFrame: 0))
                    sprite.size = CGSize(width: 42, height: 42)
                    let side: CGFloat = (slot.index % 2 == 0) ? -1 : 1
                    sprite.position = CGPoint(x: side * (shaftWidth / 2 + 30), y: y)
                    sprite.xScale = side < 0 ? 1 : -1
                    sprite.zPosition = 5
                    worldLayer.addChild(sprite)
                    minerNodes[slot.index] = sprite
                }
            } else if let existing = minerNodes[slot.index] {
                existing.removeFromParent()
                minerNodes.removeValue(forKey: slot.index)
            }
        }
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
            node.size = CGSize(width: 52, height: 44)
            let y = -CGFloat(chest.depthKm) * pointsPerKm - 20
            node.position = CGPoint(x: CGFloat(chest.side) * (shaftWidth / 2 + 28), y: y)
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
        let y = -CGFloat(boss.depthKm) * pointsPerKm - 96
        bossBarrierNode.position = CGPoint(x: 0, y: y)

        if bossBarrierNode.children.isEmpty {
            let bar = SKShapeNode(rectOf: CGSize(width: shaftWidth + 36, height: 42), cornerRadius: 10)
            bar.name = "bossBar"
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
                : [UIColor.orange, UIColor.yellow, UIColor(white: 0.75, alpha: 1)].randomElement()!
            p.colorBlendFactor = 1.0
            p.position = point
            p.zPosition = 15
            effectContainer.addChild(p)

            let dx = CGFloat.random(in: -55...55)
            let dy = CGFloat.random(in: 20...75)
            let move = SKAction.moveBy(x: dx, y: dy, duration: 0.35)
            move.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: 0.35)
            p.run(SKAction.sequence([SKAction.group([move, fade]), .removeFromParent()]))
        }
    }

    private func spawnShockwaveRing(at point: CGPoint) {
        let ring = SKShapeNode(circleOfRadius: 18)
        ring.strokeColor = UIColor.cyan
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

        let rise = SKAction.moveBy(x: 0, y: 42, duration: 0.65)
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
            let minCamY = -CGFloat(engine.state.depthKm) * pointsPerKm - 140
            let maxCamY: CGFloat = 120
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

        // 1. 보물상자 터치 판정
        for chest in engine.activeChests {
            if let node = chestNodes[chest.id], node.contains(loc) {
                engine.openChest(id: chest.id)
                spawnRockSparks(at: node.position, count: 10, isFever: true)
                spawnFloatingText("OPEN!", at: node.position, color: .yellow)
                return
            }
        }

        // 2. 일반 갱도/드릴/보스 터치
        engine.tapShaft()
        spawnRockSparks(at: loc, count: 6, isFever: engine.isFeverActive)
        if engine.activeBoss != nil {
            spawnFloatingText("-\(GameFormat.number(engine.bladePower * 1.35))", at: loc, color: .systemOrange)
        } else {
            spawnFloatingText(engine.isFeverActive ? "HYPER!" : "DRILL!", at: loc, color: engine.isFeverActive ? .cyan : .white)
        }
    }
}
