import SpriteKit
import UIKit

/// 2026 고퀄리티 프로시저럴 2D 아트워크 팩토리 (CoreGraphics CGGradient + 스페큘러 하이라이트 + 볼류메트릭 라이팅)
/// 원작의 아이코닉한 3단 드릴·가로 갱도·크레인 구성을 현대적 인디/애플 아케이드 수준의 질감과 조명으로 승화합니다.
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
    private var caveBackCache: [String: SKTexture] = [:]
    private var lampConeCache: [String: SKTexture] = [:]
    private var sparkTexture: SKTexture?
    private var surfaceSceneTexture: SKTexture?
    private var skyGradientTexture: SKTexture?

    private init() {}

    // MARK: - Gradient Helper

    private func fillLinearGradient(
        _ cg: CGContext,
        in rect: CGRect,
        colors: [UIColor],
        start: CGPoint,
        end: CGPoint
    ) {
        let space = CGColorSpaceCreateDeviceRGB()
        let cgColors = colors.map(\.cgColor) as CFArray
        guard let grad = CGGradient(colorsSpace: space, colors: cgColors, locations: nil) else { return }
        cg.saveGState()
        cg.clip(to: rect)
        cg.drawLinearGradient(grad, start: start, end: end, options: [])
        cg.restoreGState()
    }

    // MARK: - 1. 3-Part Metallic Giant Drill

    func coolerHousingTexture(tier: Int) -> SKTexture {
        let bucket = min(5, max(1, (tier + 1) / 2))
        if let cached = coolerHousingCache[bucket] { return cached }

        let size = CGSize(width: 76, height: 76)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let palettes: [(UIColor, UIColor, UIColor)] = [
                (UIColor(red: 0.50, green: 0.56, blue: 0.64, alpha: 1), UIColor(red: 0.24, green: 0.28, blue: 0.34, alpha: 1), UIColor(red: 0.32, green: 0.86, blue: 1.0, alpha: 1)),
                (UIColor(red: 0.32, green: 0.72, blue: 0.94, alpha: 1), UIColor(red: 0.14, green: 0.34, blue: 0.56, alpha: 1), UIColor(red: 0.55, green: 0.96, blue: 1.0, alpha: 1)),
                (UIColor(red: 0.20, green: 0.86, blue: 0.88, alpha: 1), UIColor(red: 0.08, green: 0.40, blue: 0.50, alpha: 1), UIColor(red: 0.85, green: 1.0, blue: 1.0, alpha: 1)),
                (UIColor(red: 0.66, green: 0.36, blue: 0.98, alpha: 1), UIColor(red: 0.28, green: 0.14, blue: 0.52, alpha: 1), UIColor(red: 0.96, green: 0.54, blue: 1.0, alpha: 1)),
                (UIColor(red: 1.0, green: 0.84, blue: 0.26, alpha: 1), UIColor(red: 0.58, green: 0.38, blue: 0.08, alpha: 1), UIColor(red: 0.30, green: 1.0, blue: 0.94, alpha: 1))
            ]
            let (light, dark, glow) = palettes[bucket - 1]
            let outline = UIColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 1)

            // 외곽 메탈릭 베벨 링
            let outerPath = UIBezierPath(ovalIn: CGRect(x: 4, y: 4, width: 68, height: 68))
            cg.saveGState()
            outerPath.addClip()
            fillLinearGradient(cg, in: CGRect(x: 4, y: 4, width: 68, height: 68), colors: [light, dark], start: CGPoint(x: 12, y: 8), end: CGPoint(x: 64, y: 68))
            cg.restoreGState()
            outline.setStroke()
            outerPath.lineWidth = 2.6
            outerPath.stroke()

            // 리벳 8개
            for i in 0..<8 {
                let angle = CGFloat(i) * .pi / 4.0
                let rx = 38 + cos(angle) * 28.5
                let ry = 38 + sin(angle) * 28.5
                UIColor.white.withAlphaComponent(0.55).setFill()
                UIBezierPath(ovalIn: CGRect(x: rx - 2, y: ry - 2, width: 4, height: 4)).fill()
            }

            // 내부 터빈 덕트 + 네온 냉각 링
            let inner = UIBezierPath(ovalIn: CGRect(x: 14, y: 14, width: 48, height: 48))
            UIColor(red: 0.07, green: 0.09, blue: 0.13, alpha: 1).setFill()
            inner.fill()
            glow.withAlphaComponent(0.75).setStroke()
            inner.lineWidth = 2.2
            inner.stroke()
        }
        let tex = SKTexture(image: image)
        coolerHousingCache[bucket] = tex
        return tex
    }

    func coolerFanBladesTexture() -> SKTexture {
        if let cached = coolerBladesTex { return cached }
        let size = CGSize(width: 50, height: 50)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            cg.translateBy(x: 25, y: 25)
            let outline = UIColor(red: 0.06, green: 0.08, blue: 0.12, alpha: 1)

            for i in 0..<5 {
                cg.saveGState()
                cg.rotate(by: CGFloat(i) * (2.0 * .pi / 5.0))
                let blade = UIBezierPath()
                blade.move(to: CGPoint(x: -3, y: 3))
                blade.addCurve(to: CGPoint(x: 2, y: 20), controlPoint1: CGPoint(x: -9, y: 11), controlPoint2: CGPoint(x: -4, y: 20))
                blade.addCurve(to: CGPoint(x: 4, y: 3), controlPoint1: CGPoint(x: 8, y: 16), controlPoint2: CGPoint(x: 7, y: 8))
                blade.close()
                UIColor(red: 0.76, green: 0.86, blue: 0.94, alpha: 0.95).setFill()
                blade.fill()
                outline.setStroke()
                blade.lineWidth = 1.4
                blade.stroke()
                cg.restoreGState()
            }
            let hub = UIBezierPath(ovalIn: CGRect(x: -6.5, y: -6.5, width: 13, height: 13))
            UIColor(red: 0.98, green: 0.78, blue: 0.22, alpha: 1).setFill()
            hub.fill()
            outline.setStroke()
            hub.lineWidth = 1.8
            hub.stroke()
        }
        let tex = SKTexture(image: image)
        coolerBladesTex = tex
        return tex
    }

    func engineBlockTexture(tier: Int) -> SKTexture {
        let bucket = min(5, max(1, (tier + 1) / 2))
        if let cached = engineCache[bucket] { return cached }

        let size = CGSize(width: 72, height: 76)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let palettes: [(UIColor, UIColor, UIColor)] = [
                (UIColor(red: 0.96, green: 0.72, blue: 0.16, alpha: 1), UIColor(red: 0.62, green: 0.40, blue: 0.06, alpha: 1), UIColor(red: 0.30, green: 0.88, blue: 1.0, alpha: 1)),
                (UIColor(red: 0.96, green: 0.44, blue: 0.18, alpha: 1), UIColor(red: 0.56, green: 0.18, blue: 0.08, alpha: 1), UIColor(red: 1.0, green: 0.90, blue: 0.35, alpha: 1)),
                (UIColor(red: 0.22, green: 0.64, blue: 0.96, alpha: 1), UIColor(red: 0.08, green: 0.28, blue: 0.56, alpha: 1), UIColor(red: 0.55, green: 1.0, blue: 1.0, alpha: 1)),
                (UIColor(red: 0.62, green: 0.28, blue: 0.96, alpha: 1), UIColor(red: 0.26, green: 0.10, blue: 0.48, alpha: 1), UIColor(red: 1.0, green: 0.48, blue: 0.88, alpha: 1)),
                (UIColor(red: 0.22, green: 0.26, blue: 0.38, alpha: 1), UIColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1), UIColor(red: 0.26, green: 1.0, blue: 0.88, alpha: 1))
            ]
            let (light, dark, core) = palettes[bucket - 1]
            let outline = UIColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 1)

            // 좌우 유압 피스톤
            for px in [3.0, 61.0] {
                let piston = UIBezierPath(roundedRect: CGRect(x: px, y: 14, width: 8, height: 48), cornerRadius: 3)
                UIColor(red: 0.62, green: 0.68, blue: 0.76, alpha: 1).setFill()
                piston.fill()
                outline.setStroke()
                piston.lineWidth = 1.8
                piston.stroke()
            }

            // 원통형 메탈 그라데이션 차체
            let bodyRect = CGRect(x: 10, y: 4, width: 52, height: 68)
            let body = UIBezierPath(roundedRect: bodyRect, cornerRadius: 10)
            cg.saveGState()
            body.addClip()
            fillLinearGradient(cg, in: bodyRect, colors: [dark, light, light, dark], start: CGPoint(x: 10, y: 0), end: CGPoint(x: 62, y: 0))
            cg.restoreGState()
            outline.setStroke()
            body.lineWidth = 2.6
            body.stroke()

            // 상단 발광 에너지 코어 창
            let coreRect = CGRect(x: 18, y: 14, width: 36, height: 18)
            let corePath = UIBezierPath(roundedRect: coreRect, cornerRadius: 6)
            core.setFill()
            corePath.fill()
            UIColor.white.withAlphaComponent(0.65).setFill()
            UIBezierPath(roundedRect: CGRect(x: 22, y: 17, width: 16, height: 4), cornerRadius: 2).fill()
            outline.setStroke()
            corePath.lineWidth = 2
            corePath.stroke()

            // 하단 안전 사선 줄무늬 & 방열 그릴
            for row in 0..<3 {
                let slit = UIBezierPath(roundedRect: CGRect(x: 17, y: 40 + row * 8, width: 38, height: 4), cornerRadius: 2)
                UIColor.black.withAlphaComponent(0.55).setFill()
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

        let size = CGSize(width: 66, height: 68)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let palettes: [(UIColor, UIColor)] = [
                (UIColor(red: 0.84, green: 0.88, blue: 0.94, alpha: 1), UIColor(red: 0.36, green: 0.40, blue: 0.48, alpha: 1)),
                (UIColor(red: 1.0, green: 0.88, blue: 0.36, alpha: 1), UIColor(red: 0.68, green: 0.44, blue: 0.08, alpha: 1)),
                (UIColor(red: 0.62, green: 0.98, blue: 1.0, alpha: 1), UIColor(red: 0.12, green: 0.56, blue: 0.82, alpha: 1)),
                (UIColor(red: 0.98, green: 0.54, blue: 1.0, alpha: 1), UIColor(red: 0.48, green: 0.14, blue: 0.68, alpha: 1)),
                (UIColor(red: 0.48, green: 1.0, blue: 0.86, alpha: 1), UIColor(red: 0.08, green: 0.48, blue: 0.52, alpha: 1))
            ]
            let (light, dark) = palettes[bucket - 1]
            let outline = UIColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 1)

            // 상단 회전 샤프트
            let collar = UIBezierPath(roundedRect: CGRect(x: 21, y: 2, width: 24, height: 16), cornerRadius: 4)
            UIColor(red: 0.28, green: 0.32, blue: 0.38, alpha: 1).setFill()
            collar.fill()
            outline.setStroke()
            collar.lineWidth = 2.2
            collar.stroke()

            // 메탈릭 원뿔형 드릴 비트
            let cone = UIBezierPath()
            cone.move(to: CGPoint(x: 9, y: 16))
            cone.addLine(to: CGPoint(x: 57, y: 16))
            cone.addLine(to: CGPoint(x: 33, y: 64))
            cone.close()

            cg.saveGState()
            cone.addClip()
            fillLinearGradient(cg, in: CGRect(x: 9, y: 16, width: 48, height: 48), colors: [dark, light, dark], start: CGPoint(x: 9, y: 16), end: CGPoint(x: 57, y: 16))
            cg.restoreGState()
            outline.setStroke()
            cone.lineWidth = 2.6
            cone.stroke()

            // 입체 나선 날 (하이라이트 + 그림자)
            for i in 0..<3 {
                let y = CGFloat(26 + i * 12)
                let halfW = CGFloat(19 - i * 5)
                let shadowLine = UIBezierPath()
                shadowLine.move(to: CGPoint(x: 33 - halfW, y: y - 1))
                shadowLine.addLine(to: CGPoint(x: 33 + halfW, y: y + 5))
                outline.setStroke()
                shadowLine.lineWidth = 3.2
                shadowLine.stroke()

                let shineLine = UIBezierPath()
                shineLine.move(to: CGPoint(x: 33 - halfW + 2, y: y - 3))
                shineLine.addLine(to: CGPoint(x: 33 + halfW - 2, y: y + 2))
                UIColor.white.withAlphaComponent(0.6).setStroke()
                shineLine.lineWidth = 1.4
                shineLine.stroke()
            }
        }
        let tex = SKTexture(image: image)
        drillBitCache[bucket] = tex
        return tex
    }

    // MARK: - 2. High-Craft Miner Sprite

    func minerTexture(variant: Int, swingFrame: Int) -> SKTexture {
        let key = "\(variant % 4)_\(swingFrame % 2)"
        if let cached = minerCache[key] { return cached }

        let size = CGSize(width: 56, height: 56)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let helmets: [UIColor] = [
                UIColor(red: 1.0, green: 0.80, blue: 0.16, alpha: 1),
                UIColor(red: 0.30, green: 0.84, blue: 1.0, alpha: 1),
                UIColor(red: 0.38, green: 0.94, blue: 0.62, alpha: 1),
                UIColor(red: 1.0, green: 0.48, blue: 0.62, alpha: 1)
            ]
            let outline = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1)

            // 발밑 부드러운 그림자
            UIColor.black.withAlphaComponent(0.35).setFill()
            UIBezierPath(ovalIn: CGRect(x: 16, y: 46, width: 24, height: 7)).fill()

            // 몸통 + 작업복
            let shirt = UIBezierPath(roundedRect: CGRect(x: 20, y: 26, width: 17, height: 14), cornerRadius: 5)
            UIColor(red: 0.96, green: 0.48, blue: 0.18, alpha: 1).setFill()
            shirt.fill()
            outline.setStroke()
            shirt.lineWidth = 1.8
            shirt.stroke()

            let pants = UIBezierPath(roundedRect: CGRect(x: 20, y: 36, width: 17, height: 12), cornerRadius: 4)
            UIColor(red: 0.16, green: 0.38, blue: 0.76, alpha: 1).setFill()
            pants.fill()
            outline.setStroke()
            pants.lineWidth = 1.8
            pants.stroke()

            // 얼굴 + 볼터치
            let face = UIBezierPath(ovalIn: CGRect(x: 19, y: 12, width: 18, height: 16))
            UIColor(red: 1.0, green: 0.85, blue: 0.72, alpha: 1).setFill()
            face.fill()
            outline.setStroke()
            face.lineWidth = 1.8
            face.stroke()

            UIColor(red: 1.0, green: 0.58, blue: 0.58, alpha: 0.55).setFill()
            UIBezierPath(ovalIn: CGRect(x: 21, y: 21, width: 4, height: 2.5)).fill()

            outline.setFill()
            UIBezierPath(ovalIn: CGRect(x: 22, y: 17.5, width: 2.8, height: 3.2)).fill()

            // 입체 헬멧 + 하이라이트 + 헤드램프 빛
            let helmet = UIBezierPath(roundedRect: CGRect(x: 17, y: 7, width: 22, height: 10.5), cornerRadius: 5)
            helmets[variant % helmets.count].setFill()
            helmet.fill()
            UIColor.white.withAlphaComponent(0.45).setFill()
            UIBezierPath(roundedRect: CGRect(x: 23, y: 9, width: 11, height: 3), cornerRadius: 1.5).fill()
            outline.setStroke()
            helmet.lineWidth = 1.8
            helmet.stroke()

            // 헤드램프 글로우
            UIColor(red: 1.0, green: 0.96, blue: 0.55, alpha: 0.95).setFill()
            UIBezierPath(ovalIn: CGRect(x: 17, y: 9.5, width: 5.5, height: 5.5)).fill()

            // 메탈릭 대형 채굴 해머
            let handle = UIBezierPath()
            let head: UIBezierPath
            if swingFrame % 2 == 0 {
                handle.move(to: CGPoint(x: 24, y: 32))
                handle.addLine(to: CGPoint(x: 13, y: 13))
                head = UIBezierPath(roundedRect: CGRect(x: 3, y: 6, width: 20, height: 10), cornerRadius: 3.5)
            } else {
                handle.move(to: CGPoint(x: 24, y: 34))
                handle.addLine(to: CGPoint(x: 8, y: 42))
                head = UIBezierPath(roundedRect: CGRect(x: 2, y: 36, width: 16, height: 11), cornerRadius: 3.5)
            }
            UIColor(red: 0.62, green: 0.40, blue: 0.22, alpha: 1).setStroke()
            handle.lineWidth = 3
            handle.stroke()

            UIColor(red: 0.74, green: 0.80, blue: 0.88, alpha: 1).setFill()
            head.fill()
            outline.setStroke()
            head.lineWidth = 1.8
            head.stroke()
        }

        let tex = SKTexture(image: image)
        minerCache[key] = tex
        return tex
    }

    // MARK: - 3. Atmospheric Cave Back-Wall & Volumetric Lamp Light

    func caveBackWallTexture(biome: Biome) -> SKTexture {
        if let cached = caveBackCache[biome.id] { return cached }
        let size = CGSize(width: 280, height: 92)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let topCol = UIColor(red: biome.secondaryRGB.r * 0.26, green: biome.secondaryRGB.g * 0.26, blue: biome.secondaryRGB.b * 0.32, alpha: 1)
            let botCol = UIColor(red: biome.secondaryRGB.r * 0.42, green: biome.secondaryRGB.g * 0.38, blue: biome.secondaryRGB.b * 0.44, alpha: 1)
            fillLinearGradient(cg, in: CGRect(origin: .zero, size: size), colors: [topCol, botCol], start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 92))

            // 은은한 암벽 음영 블록
            var seed = biome.index * 53 + 7
            func nextR() -> CGFloat {
                seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
                return CGFloat(seed % 1000) / 1000.0
            }
            for _ in 0..<24 {
                let x = nextR() * size.width
                let y = nextR() * size.height
                let w = 22 + nextR() * 34
                let h = 14 + nextR() * 18
                UIColor.black.withAlphaComponent(0.18).setFill()
                UIBezierPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: 4).fill()
            }
        }
        let tex = SKTexture(image: image)
        caveBackCache[biome.id] = tex
        return tex
    }

    func lampLightConeTexture(biome: Biome) -> SKTexture {
        if let cached = lampConeCache[biome.id] { return cached }
        let size = CGSize(width: 78, height: 74)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let tint = biome.hasVillage
                ? UIColor(red: biome.accentRGB.r, green: biome.accentRGB.g, blue: biome.accentRGB.b, alpha: 0.30)
                : UIColor(red: 1.0, green: 0.88, blue: 0.58, alpha: 0.28)

            let cone = UIBezierPath()
            cone.move(to: CGPoint(x: 33, y: 4))
            cone.addLine(to: CGPoint(x: 45, y: 4))
            cone.addLine(to: CGPoint(x: 74, y: 72))
            cone.addLine(to: CGPoint(x: 4, y: 72))
            cone.close()

            cg.saveGState()
            cone.addClip()
            fillLinearGradient(cg, in: CGRect(origin: .zero, size: size), colors: [tint, tint.withAlphaComponent(0.0)], start: CGPoint(x: 39, y: 4), end: CGPoint(x: 39, y: 72))
            cg.restoreGState()

            // 산업용 전등 갓 + 전구
            let shade = UIBezierPath()
            shade.move(to: CGPoint(x: 30, y: 8))
            shade.addLine(to: CGPoint(x: 48, y: 8))
            shade.addLine(to: CGPoint(x: 44, y: 2))
            shade.addLine(to: CGPoint(x: 34, y: 2))
            shade.close()
            UIColor(red: 0.22, green: 0.25, blue: 0.30, alpha: 1).setFill()
            shade.fill()

            UIColor(red: 1.0, green: 0.98, blue: 0.82, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 35, y: 7, width: 8, height: 5)).fill()
        }
        let tex = SKTexture(image: image)
        lampConeCache[biome.id] = tex
        return tex
    }

    // MARK: - 4. Layered Rock Floor & Un-dug Bedrock

    func rockTexture(biome: Biome, isFloorStrip: Bool) -> SKTexture {
        let key = "\(biome.id)_\(isFloorStrip ? "strip" : "full")"
        if let cached = rockPatternCache[key] { return cached }

        let size = isFloorStrip ? CGSize(width: 280, height: 32) : CGSize(width: 280, height: 92)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let base = UIColor(red: biome.primaryRGB.r, green: biome.primaryRGB.g, blue: biome.primaryRGB.b, alpha: 1)
            let dark = UIColor(red: biome.secondaryRGB.r * 0.65, green: biome.secondaryRGB.g * 0.65, blue: biome.secondaryRGB.b * 0.65, alpha: 1)
            let light = UIColor(red: min(1, biome.primaryRGB.r * 1.32), green: min(1, biome.primaryRGB.g * 1.32), blue: min(1, biome.primaryRGB.b * 1.32), alpha: 1)

            fillLinearGradient(cg, in: CGRect(origin: .zero, size: size), colors: [base, dark], start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: size.height))

            var seed = biome.index * 97 + (isFloorStrip ? 13 : 31)
            func nextRand() -> CGFloat {
                seed = (seed &* 1103515245 &+ 12345) & 0x7fffffff
                return CGFloat(seed % 1000) / 1000.0
            }

            let count = isFloorStrip ? 28 : 56
            for i in 0..<count {
                let cx = nextRand() * size.width
                let cy = nextRand() * size.height
                let w = 16 + nextRand() * 26
                let h = 8 + nextRand() * 16
                let poly = UIBezierPath()
                poly.move(to: CGPoint(x: cx, y: cy - h * 0.45))
                poly.addLine(to: CGPoint(x: cx + w * 0.48, y: cy - h * 0.1))
                poly.addLine(to: CGPoint(x: cx + w * 0.25, y: cy + h * 0.5))
                poly.addLine(to: CGPoint(x: cx - w * 0.45, y: cy + h * 0.3))
                poly.close()
                (i % 2 == 0 ? dark : light).withAlphaComponent(0.45).setFill()
                poly.fill()
            }

            if isFloorStrip {
                // 바닥 윗면 입체 림 라이트
                light.withAlphaComponent(0.85).setFill()
                UIRectFill(CGRect(x: 0, y: 0, width: size.width, height: 4))
                UIColor.black.withAlphaComponent(0.45).setFill()
                UIRectFill(CGRect(x: 0, y: size.height - 4, width: size.width, height: 4))
            }
        }

        let tex = SKTexture(image: image)
        rockPatternCache[key] = tex
        return tex
    }

    // MARK: - 5. High-Craft Atmospheric Sky & Surface HQ

    func skyGradientBackdrop() -> SKTexture {
        if let cached = skyGradientTexture { return cached }
        let size = CGSize(width: 420, height: 440)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            fillLinearGradient(
                cg,
                in: CGRect(origin: .zero, size: size),
                colors: [
                    UIColor(red: 0.08, green: 0.28, blue: 0.58, alpha: 1),
                    UIColor(red: 0.18, green: 0.56, blue: 0.86, alpha: 1),
                    UIColor(red: 0.58, green: 0.84, blue: 0.96, alpha: 1),
                    UIColor(red: 0.96, green: 0.88, blue: 0.72, alpha: 1)
                ],
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: size.height)
            )
        }
        let tex = SKTexture(image: image)
        skyGradientTexture = tex
        return tex
    }

    func surfaceSceneArtwork() -> SKTexture {
        if let cached = surfaceSceneTexture { return cached }
        let size = CGSize(width: 400, height: 230)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let outline = UIColor(red: 0.08, green: 0.10, blue: 0.14, alpha: 1)

            // 1. 원경 설산 레이어 (파스텔 블루 대기 원근감)
            let farMtn = UIBezierPath()
            farMtn.move(to: CGPoint(x: 0, y: 185))
            farMtn.addLine(to: CGPoint(x: 68, y: 112))
            farMtn.addLine(to: CGPoint(x: 138, y: 158))
            farMtn.addLine(to: CGPoint(x: 215, y: 108))
            farMtn.addLine(to: CGPoint(x: 295, y: 162))
            farMtn.addLine(to: CGPoint(x: 360, y: 132))
            farMtn.addLine(to: CGPoint(x: 400, y: 185))
            farMtn.close()
            UIColor(red: 0.36, green: 0.56, blue: 0.76, alpha: 0.65).setFill()
            farMtn.fill()

            // 2. 중경 초록 언덕
            let hill = UIBezierPath()
            hill.move(to: CGPoint(x: 0, y: 192))
            hill.addQuadCurve(to: CGPoint(x: 160, y: 162), controlPoint: CGPoint(x: 75, y: 146))
            hill.addQuadCurve(to: CGPoint(x: 300, y: 185), controlPoint: CGPoint(x: 235, y: 170))
            hill.addLine(to: CGPoint(x: 300, y: 205))
            hill.addLine(to: CGPoint(x: 0, y: 205))
            hill.close()
            UIColor(red: 0.22, green: 0.52, blue: 0.34, alpha: 1).setFill()
            hill.fill()

            // 3. 지표면 콘크리트 + 잔디 패드 (우측 28%는 드릴 수직 갱도 입구!)
            let grassTop = UIBezierPath(roundedRect: CGRect(x: 0, y: 182, width: 292, height: 10), cornerRadius: 3)
            UIColor(red: 0.34, green: 0.72, blue: 0.34, alpha: 1).setFill()
            grassTop.fill()

            let padRect = CGRect(x: 0, y: 190, width: 292, height: 40)
            fillLinearGradient(cg, in: padRect, colors: [UIColor(red: 0.44, green: 0.48, blue: 0.54, alpha: 1), UIColor(red: 0.26, green: 0.29, blue: 0.34, alpha: 1)], start: CGPoint(x: 0, y: 190), end: CGPoint(x: 0, y: 230))
            outline.setStroke()
            UIBezierPath(rect: padRect).stroke()

            // 갱도 입구 안전 노란-검정 경계선
            let safetyEdge = UIBezierPath(rect: CGRect(x: 278, y: 190, width: 14, height: 40))
            UIColor(red: 0.98, green: 0.78, blue: 0.14, alpha: 1).setFill()
            safetyEdge.fill()

            // 4. 모던 스틸 트러스 노란 크레인 + 광택 빨간 컨테이너
            let yellowLight = UIColor(red: 1.0, green: 0.84, blue: 0.20, alpha: 1)
            let yellowDark = UIColor(red: 0.80, green: 0.56, blue: 0.08, alpha: 1)

            let pillarRect = CGRect(x: 28, y: 38, width: 22, height: 152)
            fillLinearGradient(cg, in: pillarRect, colors: [yellowLight, yellowDark], start: CGPoint(x: 28, y: 0), end: CGPoint(x: 50, y: 0))
            outline.setStroke()
            let pillarPath = UIBezierPath(rect: pillarRect)
            pillarPath.lineWidth = 2.2
            pillarPath.stroke()

            // 트러스 X자 보강대
            for y in stride(from: 48, through: 168, by: 24) {
                let xBrace = UIBezierPath()
                xBrace.move(to: CGPoint(x: 29, y: y))
                xBrace.addLine(to: CGPoint(x: 49, y: y + 20))
                xBrace.move(to: CGPoint(x: 49, y: y))
                xBrace.addLine(to: CGPoint(x: 29, y: y + 20))
                outline.withAlphaComponent(0.45).setStroke()
                xBrace.lineWidth = 1.5
                xBrace.stroke()
            }

            let armRect = CGRect(x: 12, y: 26, width: 236, height: 16)
            fillLinearGradient(cg, in: armRect, colors: [yellowLight, yellowDark], start: CGPoint(x: 0, y: 26), end: CGPoint(x: 0, y: 42))
            let armPath = UIBezierPath(roundedRect: armRect, cornerRadius: 3)
            outline.setStroke()
            armPath.lineWidth = 2.2
            armPath.stroke()

            // 도르래 & 케이블
            let cable = UIBezierPath()
            cable.move(to: CGPoint(x: 108, y: 42))
            cable.addLine(to: CGPoint(x: 108, y: 78))
            outline.setStroke()
            cable.lineWidth = 2.4
            cable.stroke()

            // 메탈릭 빨간 화물 컨테이너
            let contRect = CGRect(x: 68, y: 78, width: 82, height: 48)
            let contPath = UIBezierPath(roundedRect: contRect, cornerRadius: 5)
            cg.saveGState()
            contPath.addClip()
            fillLinearGradient(cg, in: contRect, colors: [UIColor(red: 0.94, green: 0.24, blue: 0.20, alpha: 1), UIColor(red: 0.64, green: 0.10, blue: 0.10, alpha: 1)], start: CGPoint(x: 0, y: 78), end: CGPoint(x: 0, y: 126))
            cg.restoreGState()
            outline.setStroke()
            contPath.lineWidth = 2.4
            contPath.stroke()

            for x in stride(from: 78, through: 140, by: 10) {
                let rib = UIBezierPath()
                rib.move(to: CGPoint(x: x, y: 83))
                rib.addLine(to: CGPoint(x: x, y: 121))
                UIColor.white.withAlphaComponent(0.32).setStroke()
                rib.lineWidth = 1.5
                rib.stroke()
            }

            // 5. 모던 글래스-스틸 '철수착굴 2026' 본사 건물
            let hqRect = CGRect(x: 170, y: 108, width: 106, height: 82)
            let hqPath = UIBezierPath(roundedRect: hqRect, cornerRadius: 8)
            cg.saveGState()
            hqPath.addClip()
            fillLinearGradient(cg, in: hqRect, colors: [UIColor(red: 0.24, green: 0.30, blue: 0.40, alpha: 1), UIColor(red: 0.14, green: 0.18, blue: 0.25, alpha: 1)], start: CGPoint(x: 0, y: 108), end: CGPoint(x: 0, y: 190))
            cg.restoreGState()
            outline.setStroke()
            hqPath.lineWidth = 2.4
            hqPath.stroke()

            // 파란 발광 유리창
            for row in 0..<2 {
                for col in 0..<3 {
                    let w = UIBezierPath(roundedRect: CGRect(x: 180 + col * 30, y: 140 + row * 22, width: 22, height: 14), cornerRadius: 3)
                    UIColor(red: 0.42, green: 0.86, blue: 1.0, alpha: 0.85).setFill()
                    w.fill()
                }
            }

            // 네온 오렌지 루프 간판
            let sign = UIBezierPath(roundedRect: CGRect(x: 174, y: 112, width: 98, height: 22), cornerRadius: 5)
            UIColor(red: 0.98, green: 0.42, blue: 0.14, alpha: 1).setFill()
            sign.fill()

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12, weight: .black),
                .foregroundColor: UIColor.white
            ]
            let title = NSString(string: "철수착굴 HQ")
            let tSize = title.size(withAttributes: attrs)
            title.draw(at: CGPoint(x: 223 - tSize.width / 2, y: 123 - tSize.height / 2), withAttributes: attrs)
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
            let outline = UIColor(red: 0.08, green: 0.08, blue: 0.10, alpha: 1)
            let (fill, trim): (UIColor, UIColor) = {
                switch kind {
                case .normal:
                    return (UIColor(red: 0.62, green: 0.36, blue: 0.18, alpha: 1), UIColor(red: 0.82, green: 0.86, blue: 0.90, alpha: 1))
                case .mineral:
                    return (UIColor(red: 0.18, green: 0.48, blue: 0.82, alpha: 1), UIColor(red: 0.46, green: 0.96, blue: 1.0, alpha: 1))
                case .golden:
                    return (UIColor(red: 0.98, green: 0.78, blue: 0.14, alpha: 1), UIColor(red: 1.0, green: 0.96, blue: 0.68, alpha: 1))
                }
            }()
            let box = UIBezierPath(roundedRect: CGRect(x: 4, y: 8, width: 44, height: 32), cornerRadius: 7)
            fill.setFill()
            box.fill()
            outline.setStroke()
            box.lineWidth = 2.6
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

            let bubble = UIBezierPath(ovalIn: CGRect(x: 1, y: 1, width: 26, height: 26))
            UIColor(red: 0.12, green: 0.15, blue: 0.22, alpha: 0.92).setFill()
            bubble.fill()
            base.withAlphaComponent(0.9).setStroke()
            bubble.lineWidth = 1.8
            bubble.stroke()

            let chunk = UIBezierPath(roundedRect: CGRect(x: 7, y: 7, width: 14, height: 14), cornerRadius: 4)
            base.setFill()
            chunk.fill()
            outline.setStroke()
            chunk.lineWidth = 1.4
            chunk.stroke()

            let shine = UIBezierPath(ovalIn: CGRect(x: 9, y: 9, width: 4, height: 4))
            UIColor.white.withAlphaComponent(0.8).setFill()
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
