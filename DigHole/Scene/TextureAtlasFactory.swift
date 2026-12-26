import SpriteKit
import UIKit

/// CoreGraphics 기반 고해상도(@3x) 프로시저럴 2D 스프라이트 팩토리
/// 원작 《땅파기: 지구를 뚫어라》의 시그니처 비주얼(3단 조립형 거대 드릴, 망치 광부,
/// 지상 노란 크레인 & 빨간 컨테이너, 질감 있는 암반 지층)을 2026 고해상도 카툰 스타일로 렌더링합니다.
final class TextureAtlasFactory {
    static let shared = TextureAtlasFactory()

    private var coolerHousingCache: [Int: SKTexture] = [:]
    private var coolerBladesTex: SKTexture?
    private var engineCache: [Int: SKTexture] = [:]
    private var drillBitCache: [Int: SKTexture] = [:]
    private var minerCache: [String: SKTexture] = [:]
    private var chestCache: [ChestKind: SKTexture] = [:]
    private var oreIconCache: [OreType: SKTexture] = [:]
    private var rockPatternCache: [String: SKTexture] = [:]
    private var sparkTexture: SKTexture?
    private var surfaceSceneTexture: SKTexture?

    private init() {}

    // MARK: - 3-Part Modular Giant Drill (원작의 쿨러+엔진+드릴날 3단 구조)

    func coolerHousingTexture(tier: Int) -> SKTexture {
        let bucket = min(5, max(1, (tier + 1) / 2))
        if let cached = coolerHousingCache[bucket] { return cached }

        let size = CGSize(width: 72, height: 72)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let colors: [UIColor] = [
                UIColor(red: 0.34, green: 0.38, blue: 0.44, alpha: 1),
                UIColor(red: 0.24, green: 0.56, blue: 0.78, alpha: 1),
                UIColor(red: 0.16, green: 0.72, blue: 0.88, alpha: 1),
                UIColor(red: 0.52, green: 0.30, blue: 0.86, alpha: 1),
                UIColor(red: 0.96, green: 0.76, blue: 0.18, alpha: 1)
            ]
            let outline = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1)

            // 외곽 팬 하우징
            let outer = UIBezierPath(ovalIn: CGRect(x: 4, y: 4, width: 64, height: 64))
            colors[bucket - 1].setFill()
            outer.fill()
            outline.setStroke()
            outer.lineWidth = 3.5
            outer.stroke()

            // 내부 어두운 덕트
            let inner = UIBezierPath(ovalIn: CGRect(x: 13, y: 13, width: 46, height: 46))
            UIColor(red: 0.10, green: 0.12, blue: 0.16, alpha: 1).setFill()
            inner.fill()
            outline.setStroke()
            inner.lineWidth = 2.5
            inner.stroke()
        }
        let tex = SKTexture(image: image)
        coolerHousingCache[bucket] = tex
        return tex
    }

    func coolerFanBladesTexture() -> SKTexture {
        if let cached = coolerBladesTex { return cached }
        let size = CGSize(width: 48, height: 48)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            cg.translateBy(x: 24, y: 24)
            let bladeColor = UIColor(red: 0.74, green: 0.80, blue: 0.88, alpha: 1)
            let outline = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1)

            for i in 0..<4 {
                cg.saveGState()
                cg.rotate(by: CGFloat(i) * .pi / 2.0)
                let blade = UIBezierPath(roundedRect: CGRect(x: -5, y: 2, width: 10, height: 18), cornerRadius: 5)
                bladeColor.setFill()
                blade.fill()
                outline.setStroke()
                blade.lineWidth = 1.8
                blade.stroke()
                cg.restoreGState()
            }
            let hub = UIBezierPath(ovalIn: CGRect(x: -6, y: -6, width: 12, height: 12))
            UIColor(red: 0.96, green: 0.76, blue: 0.20, alpha: 1).setFill()
            hub.fill()
            outline.setStroke()
            hub.lineWidth = 2
            hub.stroke()
        }
        let tex = SKTexture(image: image)
        coolerBladesTex = tex
        return tex
    }

    func engineBlockTexture(tier: Int) -> SKTexture {
        let bucket = min(5, max(1, (tier + 1) / 2))
        if let cached = engineCache[bucket] { return cached }

        let size = CGSize(width: 68, height: 74)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let palettes: [(UIColor, UIColor)] = [
                (UIColor(red: 0.44, green: 0.48, blue: 0.54, alpha: 1), UIColor(red: 0.96, green: 0.74, blue: 0.18, alpha: 1)),
                (UIColor(red: 0.88, green: 0.40, blue: 0.18, alpha: 1), UIColor(red: 1.0, green: 0.88, blue: 0.32, alpha: 1)),
                (UIColor(red: 0.18, green: 0.54, blue: 0.86, alpha: 1), UIColor(red: 0.46, green: 0.96, blue: 1.0, alpha: 1)),
                (UIColor(red: 0.46, green: 0.22, blue: 0.78, alpha: 1), UIColor(red: 0.98, green: 0.42, blue: 0.84, alpha: 1)),
                (UIColor(red: 0.14, green: 0.16, blue: 0.24, alpha: 1), UIColor(red: 0.30, green: 1.0, blue: 0.90, alpha: 1))
            ]
            let (bodyColor, accentColor) = palettes[bucket - 1]
            let outline = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1)

            // 메인 엔진 블록
            let body = UIBezierPath(roundedRect: CGRect(x: 8, y: 4, width: 52, height: 66), cornerRadius: 10)
            bodyColor.setFill()
            body.fill()
            outline.setStroke()
            body.lineWidth = 3.2
            body.stroke()

            // 상단 엠블럼 & 배기구
            let emblem = UIBezierPath(roundedRect: CGRect(x: 18, y: 14, width: 32, height: 14), cornerRadius: 5)
            accentColor.setFill()
            emblem.fill()
            outline.setStroke()
            emblem.lineWidth = 2
            emblem.stroke()

            // 엔진 방열 슬릿
            for row in 0..<3 {
                let slit = UIBezierPath(roundedRect: CGRect(x: 16, y: 36 + row * 9, width: 36, height: 4), cornerRadius: 2)
                UIColor.black.withAlphaComponent(0.45).setFill()
                slit.fill()
            }
        }
        let tex = SKTexture(image: image)
        engineCache[bucket] = tex
        return tex
    }

    func drillBitTexture(tier: Int) -> SKTexture {
        let bucket = min(5, max(1, (tier + 1) / 2))
        if let cached = drillBitCache[bucket] { return cached }

        let size = CGSize(width: 64, height: 64)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let bitColors: [UIColor] = [
                UIColor(red: 0.60, green: 0.64, blue: 0.70, alpha: 1),
                UIColor(red: 0.96, green: 0.76, blue: 0.22, alpha: 1),
                UIColor(red: 0.36, green: 0.90, blue: 1.0, alpha: 1),
                UIColor(red: 0.88, green: 0.36, blue: 0.96, alpha: 1),
                UIColor(red: 0.32, green: 1.0, blue: 0.76, alpha: 1)
            ]
            let outline = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1)

            // 상단 축(Shaft)
            let collar = UIBezierPath(roundedRect: CGRect(x: 22, y: 2, width: 20, height: 18), cornerRadius: 4)
            UIColor(red: 0.32, green: 0.36, blue: 0.42, alpha: 1).setFill()
            collar.fill()
            outline.setStroke()
            collar.lineWidth = 2.5
            collar.stroke()

            // 원뿔형 드릴 비트
            let cone = UIBezierPath()
            cone.move(to: CGPoint(x: 10, y: 18))
            cone.addLine(to: CGPoint(x: 54, y: 18))
            cone.addLine(to: CGPoint(x: 32, y: 60))
            cone.close()
            bitColors[bucket - 1].setFill()
            cone.fill()
            outline.setStroke()
            cone.lineWidth = 3
            cone.stroke()

            // 나선 날 3줄
            outline.setStroke()
            for i in 0..<3 {
                let y = CGFloat(27 + i * 11)
                let halfW = CGFloat(18 - i * 5)
                let line = UIBezierPath()
                line.move(to: CGPoint(x: 32 - halfW, y: y - 2))
                line.addLine(to: CGPoint(x: 32 + halfW, y: y + 4))
                line.lineWidth = 2.8
                line.stroke()
            }
        }
        let tex = SKTexture(image: image)
        drillBitCache[bucket] = tex
        return tex
    }

    // MARK: - Miner Sprite (원작 감성의 노란 헬멧 + 대형 망치/곡괭이 광부)

    func minerTexture(variant: Int, swingFrame: Int) -> SKTexture {
        let key = "\(variant % 4)_\(swingFrame % 2)"
        if let cached = minerCache[key] { return cached }

        let size = CGSize(width: 54, height: 54)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let helmets: [UIColor] = [
                UIColor(red: 1.0, green: 0.80, blue: 0.14, alpha: 1),
                UIColor(red: 0.34, green: 0.82, blue: 1.0, alpha: 1),
                UIColor(red: 0.44, green: 0.94, blue: 0.56, alpha: 1),
                UIColor(red: 1.0, green: 0.50, blue: 0.60, alpha: 1)
            ]
            let outline = UIColor(red: 0.08, green: 0.08, blue: 0.10, alpha: 1)

            // 작업복 몸통 (파란 멜빵바지 + 주황 셔츠)
            let shirt = UIBezierPath(roundedRect: CGRect(x: 20, y: 26, width: 16, height: 14), cornerRadius: 4)
            UIColor(red: 0.96, green: 0.48, blue: 0.16, alpha: 1).setFill()
            shirt.fill()
            outline.setStroke()
            shirt.lineWidth = 2
            shirt.stroke()

            let pants = UIBezierPath(roundedRect: CGRect(x: 20, y: 36, width: 16, height: 12), cornerRadius: 3)
            UIColor(red: 0.18, green: 0.36, blue: 0.78, alpha: 1).setFill()
            pants.fill()
            outline.setStroke()
            pants.lineWidth = 2
            pants.stroke()

            // 얼굴
            let face = UIBezierPath(ovalIn: CGRect(x: 19, y: 12, width: 18, height: 16))
            UIColor(red: 1.0, green: 0.84, blue: 0.68, alpha: 1).setFill()
            face.fill()
            outline.setStroke()
            face.lineWidth = 2
            face.stroke()

            // 눈
            let eye = UIBezierPath(ovalIn: CGRect(x: 22, y: 18, width: 3, height: 3))
            outline.setFill()
            eye.fill()

            // 안전모 + 헤드램프
            let helmet = UIBezierPath(roundedRect: CGRect(x: 17, y: 7, width: 22, height: 10), cornerRadius: 5)
            helmets[variant % helmets.count].setFill()
            helmet.fill()
            outline.setStroke()
            helmet.lineWidth = 2
            helmet.stroke()

            let lamp = UIBezierPath(ovalIn: CGRect(x: 18, y: 9, width: 5, height: 5))
            UIColor(red: 1.0, green: 0.98, blue: 0.65, alpha: 1).setFill()
            lamp.fill()

            // 대형 채굴 망치 (원작처럼 큼직하고 귀여운 해머 스윙!)
            let handle = UIBezierPath()
            let hammerHead: UIBezierPath
            if swingFrame % 2 == 0 {
                // 들어올린 포즈
                handle.move(to: CGPoint(x: 24, y: 32))
                handle.addLine(to: CGPoint(x: 14, y: 13))
                hammerHead = UIBezierPath(roundedRect: CGRect(x: 4, y: 6, width: 20, height: 11), cornerRadius: 3)
            } else {
                // 내려친 포즈
                handle.move(to: CGPoint(x: 24, y: 34))
                handle.addLine(to: CGPoint(x: 8, y: 42))
                hammerHead = UIBezierPath(roundedRect: CGRect(x: 2, y: 36, width: 16, height: 12), cornerRadius: 3)
            }
            UIColor(red: 0.58, green: 0.36, blue: 0.18, alpha: 1).setStroke()
            handle.lineWidth = 3.2
            handle.stroke()

            UIColor(red: 0.68, green: 0.72, blue: 0.78, alpha: 1).setFill()
            hammerHead.fill()
            outline.setStroke()
            hammerHead.lineWidth = 2
            hammerHead.stroke()
        }

        let tex = SKTexture(image: image)
        minerCache[key] = tex
        return tex
    }

    // MARK: - Textured Jagged Rock Floor / Bedrock (원작의 울퉁불퉁한 암반 질감)

    func rockTexture(biome: Biome, isFloorStrip: Bool) -> SKTexture {
        let key = "\(biome.id)_\(isFloorStrip ? "strip" : "full")"
        if let cached = rockPatternCache[key] { return cached }

        let size = isFloorStrip ? CGSize(width: 280, height: 34) : CGSize(width: 280, height: 96)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let base = UIColor(red: biome.primaryRGB.r, green: biome.primaryRGB.g, blue: biome.primaryRGB.b, alpha: 1)
            let dark = UIColor(red: biome.secondaryRGB.r * 0.72, green: biome.secondaryRGB.g * 0.72, blue: biome.secondaryRGB.b * 0.72, alpha: 1)
            let light = UIColor(red: min(1, biome.primaryRGB.r * 1.28), green: min(1, biome.primaryRGB.g * 1.28), blue: min(1, biome.primaryRGB.b * 1.28), alpha: 1)

            base.setFill()
            UIRectFill(CGRect(origin: .zero, size: size))

            // 다각형 암석 패싯(Facet) 패턴 — 결정론적 시드로 타일링 자연스럽게
            var seed = biome.index * 97 + (isFloorStrip ? 13 : 31)
            func nextRand() -> CGFloat {
                seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
                return CGFloat(seed % 1000) / 1000.0
            }

            let count = isFloorStrip ? 26 : 54
            for i in 0..<count {
                let cx = nextRand() * size.width
                let cy = nextRand() * size.height
                let w = 14 + nextRand() * 24
                let h = 8 + nextRand() * 16
                let poly = UIBezierPath()
                poly.move(to: CGPoint(x: cx, y: cy - h * 0.5))
                poly.addLine(to: CGPoint(x: cx + w * 0.5, y: cy))
                poly.addLine(to: CGPoint(x: cx + w * 0.2, y: cy + h * 0.5))
                poly.addLine(to: CGPoint(x: cx - w * 0.45, y: cy + h * 0.35))
                poly.close()
                (i % 2 == 0 ? dark : light).withAlphaComponent(0.55).setFill()
                poly.fill()
            }

            if isFloorStrip {
                // 바닥 윗면 하이라이트 (광부가 밟고 서는 지면 강조)
                light.withAlphaComponent(0.75).setFill()
                UIRectFill(CGRect(x: 0, y: 0, width: size.width, height: 5))
                dark.withAlphaComponent(0.85).setFill()
                UIRectFill(CGRect(x: 0, y: size.height - 4, width: size.width, height: 4))
            }
        }

        let tex = SKTexture(image: image)
        rockPatternCache[key] = tex
        return tex
    }

    // MARK: - Surface HQ Scene (원작의 노란 크레인 + 빨간 컨테이너 + 퀘스트/철수착굴 센터)

    func surfaceSceneArtwork() -> SKTexture {
        if let cached = surfaceSceneTexture { return cached }
        let size = CGSize(width: 400, height: 220)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let outline = UIColor(red: 0.08, green: 0.10, blue: 0.14, alpha: 1)

            // 먼 산 실루엣
            let mountain = UIBezierPath()
            mountain.move(to: CGPoint(x: 0, y: 175))
            mountain.addLine(to: CGPoint(x: 75, y: 118))
            mountain.addLine(to: CGPoint(x: 155, y: 162))
            mountain.addLine(to: CGPoint(x: 230, y: 126))
            mountain.addLine(to: CGPoint(x: 310, y: 175))
            mountain.close()
            UIColor(red: 0.45, green: 0.72, blue: 0.84, alpha: 0.75).setFill()
            mountain.fill()

            // 초록 언덕
            let hill = UIBezierPath(roundedRect: CGRect(x: -10, y: 154, width: 325, height: 34), cornerRadius: 16)
            UIColor(red: 0.24, green: 0.62, blue: 0.28, alpha: 1).setFill()
            hill.fill()

            // 지표면 땅 (오른쪽 28%는 드릴 수직 갱도 입구로 열려 있음!)
            let ground = UIBezierPath(rect: CGRect(x: 0, y: 174, width: 292, height: 46))
            UIColor(red: 0.96, green: 0.92, blue: 0.62, alpha: 1).setFill()
            ground.fill()
            outline.setStroke()
            ground.lineWidth = 2.5
            ground.stroke()

            // 1. 좌측 노란 거대 크레인 (원작 시그니처!)
            let yellow = UIColor(red: 0.98, green: 0.86, blue: 0.16, alpha: 1)
            let pillar = UIBezierPath(rect: CGRect(x: 32, y: 36, width: 24, height: 146))
            yellow.setFill()
            pillar.fill()
            outline.setStroke()
            pillar.lineWidth = 2.8
            pillar.stroke()

            let arm = UIBezierPath(rect: CGRect(x: 14, y: 26, width: 235, height: 18))
            yellow.setFill()
            arm.fill()
            outline.setStroke()
            arm.lineWidth = 2.8
            arm.stroke()

            // 크레인 도르래 & 빨간 화물 컨테이너
            let cable = UIBezierPath()
            cable.move(to: CGPoint(x: 112, y: 44))
            cable.addLine(to: CGPoint(x: 112, y: 78))
            outline.setStroke()
            cable.lineWidth = 2.5
            cable.stroke()

            let container = UIBezierPath(roundedRect: CGRect(x: 72, y: 78, width: 82, height: 46), cornerRadius: 4)
            UIColor(red: 0.90, green: 0.16, blue: 0.14, alpha: 1).setFill()
            container.fill()
            outline.setStroke()
            container.lineWidth = 2.8
            container.stroke()

            // 컨테이너 세로 주름선
            UIColor.white.withAlphaComponent(0.45).setStroke()
            for x in stride(from: 82, through: 144, by: 10) {
                let rib = UIBezierPath()
                rib.move(to: CGPoint(x: x, y: 83))
                rib.addLine(to: CGPoint(x: x, y: 119))
                rib.lineWidth = 1.5
                rib.stroke()
            }

            // 2. 우측 철수착굴 본사 / 퀘스트 센터 간판
            let sign = UIBezierPath(roundedRect: CGRect(x: 174, y: 106, width: 118, height: 32), cornerRadius: 8)
            UIColor.white.setFill()
            sign.fill()
            outline.setStroke()
            sign.lineWidth = 2.5
            sign.stroke()

            let stripe = UIBezierPath(rect: CGRect(x: 176, y: 112, width: 114, height: 20))
            UIColor(red: 0.96, green: 0.34, blue: 0.14, alpha: 1).setFill()
            stripe.fill()

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 13, weight: .black),
                .foregroundColor: UIColor.white
            ]
            let title = NSString(string: "철수착굴 HQ")
            let tSize = title.size(withAttributes: attrs)
            title.draw(at: CGPoint(x: 233 - tSize.width / 2, y: 122 - tSize.height / 2), withAttributes: attrs)

            // 간판 기둥 2개
            for px in [190, 268] {
                let leg = UIBezierPath(rect: CGRect(x: px, y: 138, width: 7, height: 38))
                UIColor(red: 0.36, green: 0.40, blue: 0.46, alpha: 1).setFill()
                leg.fill()
                outline.setStroke()
                leg.lineWidth = 2
                leg.stroke()
            }
        }
        let tex = SKTexture(image: image)
        surfaceSceneTexture = tex
        return tex
    }

    // MARK: - Chest, Ore Icon & Spark

    func chestTexture(kind: ChestKind) -> SKTexture {
        if let cached = chestCache[kind] { return cached }
        let size = CGSize(width: 52, height: 44)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let outline = UIColor(red: 0.10, green: 0.08, blue: 0.08, alpha: 1)
            let (fill, trim): (UIColor, UIColor) = {
                switch kind {
                case .normal:
                    return (UIColor(red: 0.62, green: 0.36, blue: 0.18, alpha: 1), UIColor(red: 0.80, green: 0.82, blue: 0.86, alpha: 1))
                case .mineral:
                    return (UIColor(red: 0.22, green: 0.50, blue: 0.78, alpha: 1), UIColor(red: 0.46, green: 0.96, blue: 1.0, alpha: 1))
                case .golden:
                    return (UIColor(red: 0.98, green: 0.78, blue: 0.14, alpha: 1), UIColor(red: 1.0, green: 0.96, blue: 0.66, alpha: 1))
                }
            }()
            let box = UIBezierPath(roundedRect: CGRect(x: 4, y: 8, width: 44, height: 32), cornerRadius: 6)
            fill.setFill()
            box.fill()
            outline.setStroke()
            box.lineWidth = 2.8
            box.stroke()

            let band = UIBezierPath(rect: CGRect(x: 5, y: 19, width: 42, height: 5))
            trim.setFill()
            band.fill()

            let lock = UIBezierPath(roundedRect: CGRect(x: 21, y: 16, width: 10, height: 12), cornerRadius: 3)
            trim.setFill()
            lock.fill()
            outline.setStroke()
            lock.lineWidth = 2
            lock.stroke()
        }
        let tex = SKTexture(image: image)
        chestCache[kind] = tex
        return tex
    }

    func oreIconTexture(ore: OreType) -> SKTexture {
        if let cached = oreIconCache[ore] { return cached }
        let size = CGSize(width: 28, height: 28)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let c = ore.rgb
            let base = UIColor(red: c.r, green: c.g, blue: c.b, alpha: 1)
            let outline = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1)

            // 말풍선 배경 (원작의 광물 획득 아이콘 팝업 느낌)
            let bubble = UIBezierPath(ovalIn: CGRect(x: 1, y: 1, width: 26, height: 26))
            UIColor(white: 0.92, alpha: 0.92).setFill()
            bubble.fill()
            outline.setStroke()
            bubble.lineWidth = 1.6
            bubble.stroke()

            let chunk = UIBezierPath(roundedRect: CGRect(x: 7, y: 7, width: 14, height: 14), cornerRadius: 4)
            base.setFill()
            chunk.fill()
            outline.setStroke()
            chunk.lineWidth = 1.6
            chunk.stroke()

            let shine = UIBezierPath(ovalIn: CGRect(x: 9, y: 9, width: 4, height: 4))
            UIColor.white.withAlphaComponent(0.75).setFill()
            shine.fill()
        }
        let tex = SKTexture(image: image)
        oreIconCache[ore] = tex
        return tex
    }

    func sparkParticleTexture() -> SKTexture {
        if let cached = sparkTexture { return cached }
        let size = CGSize(width: 12, height: 12)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            UIColor.white.setFill()
            UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: 10, height: 10), cornerRadius: 3).fill()
        }
        let tex = SKTexture(image: image)
        sparkTexture = tex
        return tex
    }
}
