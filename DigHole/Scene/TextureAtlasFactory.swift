import SpriteKit
import UIKit

/// CoreGraphics 기반 고해상도(@3x) 프로시저럴 2D 스프라이트 팩토리
/// 외부 이미지 에셋 없이도 선명하고 개성 있는 카툰 스타일 아트워크를 생성·캐싱합니다.
final class TextureAtlasFactory {
    static let shared = TextureAtlasFactory()

    private var drillCache: [Int: SKTexture] = [:]
    private var minerCache: [String: SKTexture] = [:]
    private var chestCache: [ChestKind: SKTexture] = [:]
    private var oreCache: [OreType: SKTexture] = [:]
    private var sparkTexture: SKTexture?
    private var surfaceHQTexture: SKTexture?

    private init() {}

    // MARK: - Drill Rig (티어별 외형 진화)

    func drillTexture(tier: Int) -> SKTexture {
        let bucket = min(5, max(1, (tier + 1) / 2))
        if let cached = drillCache[bucket] { return cached }

        let size = CGSize(width: 112, height: 136)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setLineJoin(.round)
            cg.setLineCap(.round)

            let bodyColors: [(UIColor, UIColor, UIColor)] = [
                // 1: 철수 클래식 옐로우/강철
                (UIColor(red: 0.96, green: 0.72, blue: 0.16, alpha: 1),
                 UIColor(red: 0.52, green: 0.56, blue: 0.62, alpha: 1),
                 UIColor(red: 0.30, green: 0.85, blue: 1.0, alpha: 1)),
                // 2: 합금 오렌지/티타늄
                (UIColor(red: 0.96, green: 0.44, blue: 0.18, alpha: 1),
                 UIColor(red: 0.68, green: 0.74, blue: 0.80, alpha: 1),
                 UIColor(red: 1.0, green: 0.86, blue: 0.25, alpha: 1)),
                // 3: 다이아몬드 시안
                (UIColor(red: 0.18, green: 0.68, blue: 0.94, alpha: 1),
                 UIColor(red: 0.56, green: 0.94, blue: 1.0, alpha: 1),
                 UIColor(red: 0.85, green: 0.98, blue: 1.0, alpha: 1)),
                // 4: 플라즈마 퍼플
                (UIColor(red: 0.58, green: 0.24, blue: 0.92, alpha: 1),
                 UIColor(red: 0.94, green: 0.38, blue: 0.82, alpha: 1),
                 UIColor(red: 0.35, green: 1.0, blue: 0.86, alpha: 1)),
                // 5: 안티매터 골드/네온
                (UIColor(red: 0.14, green: 0.16, blue: 0.26, alpha: 1),
                 UIColor(red: 1.0, green: 0.84, blue: 0.24, alpha: 1),
                 UIColor(red: 0.24, green: 1.0, blue: 0.95, alpha: 1))
            ]
            let palette = bodyColors[bucket - 1]
            let outline = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1)

            // 상단 커넥터 (케이블 연결부)
            let topCap = UIBezierPath(roundedRect: CGRect(x: 38, y: 4, width: 36, height: 14), cornerRadius: 5)
            palette.1.setFill()
            topCap.fill()
            outline.setStroke()
            topCap.lineWidth = 3
            topCap.stroke()

            // 메인 차체 (엔진 + 쿨러 하우징)
            let hull = UIBezierPath(roundedRect: CGRect(x: 18, y: 16, width: 76, height: 50), cornerRadius: 12)
            palette.0.setFill()
            hull.fill()
            outline.setStroke()
            hull.lineWidth = 3.5
            hull.stroke()

            // 사이드 쿨러 핀
            for xPos in [10.0, 92.0] {
                let fin = UIBezierPath(roundedRect: CGRect(x: xPos, y: 24, width: 10, height: 34), cornerRadius: 4)
                palette.1.setFill()
                fin.fill()
                outline.setStroke()
                fin.lineWidth = 2.5
                fin.stroke()
            }

            // 중앙 코어 윈도우 (빛나는 에너지 창)
            let windowRect = CGRect(x: 34, y: 28, width: 44, height: 22)
            let windowPath = UIBezierPath(roundedRect: windowRect, cornerRadius: 8)
            palette.2.setFill()
            windowPath.fill()
            outline.setStroke()
            windowPath.lineWidth = 2.5
            windowPath.stroke()

            // 하이라이트 반사광
            let glint = UIBezierPath(roundedRect: CGRect(x: 40, y: 32, width: 14, height: 5), cornerRadius: 2.5)
            UIColor.white.withAlphaComponent(0.7).setFill()
            glint.fill()

            // 원뿔형 드릴 비트 (아래쪽을 향하는 거대 스크류)
            let cone = UIBezierPath()
            cone.move(to: CGPoint(x: 24, y: 66))
            cone.addLine(to: CGPoint(x: 88, y: 66))
            cone.addLine(to: CGPoint(x: 56, y: 132))
            cone.close()
            palette.1.setFill()
            cone.fill()
            outline.setStroke()
            cone.lineWidth = 3.5
            cone.stroke()

            // 드릴 나선 홈 (4줄)
            outline.setStroke()
            for i in 0..<4 {
                let y = CGFloat(78 + i * 13)
                let halfW = CGFloat(28 - i * 6)
                let spiral = UIBezierPath()
                spiral.move(to: CGPoint(x: 56 - halfW, y: y - 3))
                spiral.addLine(to: CGPoint(x: 56 + halfW, y: y + 5))
                spiral.lineWidth = 3
                spiral.stroke()
            }
        }

        let texture = SKTexture(image: image)
        drillCache[bucket] = texture
        return texture
    }

    // MARK: - Miner Sprite

    func minerTexture(slotIndex: Int, swingFrame: Int) -> SKTexture {
        let key = "\(slotIndex % 5)_\(swingFrame % 2)"
        if let cached = minerCache[key] { return cached }

        let size = CGSize(width: 48, height: 48)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            let helmetColors: [UIColor] = [
                UIColor(red: 1.0, green: 0.80, blue: 0.14, alpha: 1),
                UIColor(red: 0.30, green: 0.78, blue: 1.0, alpha: 1),
                UIColor(red: 0.42, green: 0.94, blue: 0.56, alpha: 1),
                UIColor(red: 0.96, green: 0.44, blue: 0.52, alpha: 1),
                UIColor(red: 0.76, green: 0.54, blue: 1.0, alpha: 1)
            ]
            let outline = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1)

            // 몸통 (작업복)
            let body = UIBezierPath(roundedRect: CGRect(x: 15, y: 24, width: 18, height: 18), cornerRadius: 5)
            UIColor(red: 0.22, green: 0.40, blue: 0.68, alpha: 1).setFill()
            body.fill()
            outline.setStroke()
            body.lineWidth = 2.2
            body.stroke()

            // 얼굴
            let head = UIBezierPath(ovalIn: CGRect(x: 15, y: 10, width: 18, height: 16))
            UIColor(red: 0.99, green: 0.84, blue: 0.70, alpha: 1).setFill()
            head.fill()
            outline.setStroke()
            head.lineWidth = 2.2
            head.stroke()

            // 안전모
            let helmet = UIBezierPath(roundedRect: CGRect(x: 13, y: 6, width: 22, height: 11), cornerRadius: 5)
            helmetColors[slotIndex % helmetColors.count].setFill()
            helmet.fill()
            outline.setStroke()
            helmet.lineWidth = 2.2
            helmet.stroke()

            // 헤드램프
            let lamp = UIBezierPath(ovalIn: CGRect(x: 28, y: 8, width: 6, height: 6))
            UIColor(red: 1.0, green: 0.98, blue: 0.65, alpha: 1).setFill()
            lamp.fill()

            // 곡괭이 (프레임에 따라 각도 변화)
            let handle = UIBezierPath()
            if swingFrame % 2 == 0 {
                handle.move(to: CGPoint(x: 28, y: 30))
                handle.addLine(to: CGPoint(x: 42, y: 14))
            } else {
                handle.move(to: CGPoint(x: 28, y: 30))
                handle.addLine(to: CGPoint(x: 44, y: 34))
            }
            UIColor(red: 0.62, green: 0.42, blue: 0.24, alpha: 1).setStroke()
            handle.lineWidth = 3
            handle.stroke()

            let tip = UIBezierPath()
            if swingFrame % 2 == 0 {
                tip.move(to: CGPoint(x: 37, y: 10))
                tip.addLine(to: CGPoint(x: 45, y: 18))
            } else {
                tip.move(to: CGPoint(x: 42, y: 27))
                tip.addLine(to: CGPoint(x: 45, y: 40))
            }
            UIColor(red: 0.82, green: 0.88, blue: 0.94, alpha: 1).setStroke()
            tip.lineWidth = 3.5
            tip.stroke()
        }

        let texture = SKTexture(image: image)
        minerCache[key] = texture
        return texture
    }

    // MARK: - Treasure Chest

    func chestTexture(kind: ChestKind) -> SKTexture {
        if let cached = chestCache[kind] { return cached }

        let size = CGSize(width: 56, height: 48)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            let outline = UIColor(red: 0.10, green: 0.08, blue: 0.08, alpha: 1)
            let fill: UIColor
            let trim: UIColor
            switch kind {
            case .normal:
                fill = UIColor(red: 0.60, green: 0.36, blue: 0.18, alpha: 1)
                trim = UIColor(red: 0.78, green: 0.80, blue: 0.84, alpha: 1)
            case .mineral:
                fill = UIColor(red: 0.20, green: 0.46, blue: 0.72, alpha: 1)
                trim = UIColor(red: 0.44, green: 0.94, blue: 1.0, alpha: 1)
            case .golden:
                fill = UIColor(red: 0.98, green: 0.76, blue: 0.14, alpha: 1)
                trim = UIColor(red: 1.0, green: 0.96, blue: 0.64, alpha: 1)
            }

            let box = UIBezierPath(roundedRect: CGRect(x: 6, y: 10, width: 44, height: 32), cornerRadius: 7)
            fill.setFill()
            box.fill()
            outline.setStroke()
            box.lineWidth = 3
            box.stroke()

            let band = UIBezierPath(rect: CGRect(x: 7, y: 21, width: 42, height: 5))
            trim.setFill()
            band.fill()

            let lock = UIBezierPath(roundedRect: CGRect(x: 23, y: 18, width: 10, height: 12), cornerRadius: 3)
            trim.setFill()
            lock.fill()
            outline.setStroke()
            lock.lineWidth = 2
            lock.stroke()
        }

        let texture = SKTexture(image: image)
        chestCache[kind] = texture
        return texture
    }

    // MARK: - Ore Vein Cluster

    func oreClusterTexture(ore: OreType) -> SKTexture {
        if let cached = oreCache[ore] { return cached }

        let size = CGSize(width: 34, height: 34)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            let c = ore.rgb
            let baseColor = UIColor(red: c.r, green: c.g, blue: c.b, alpha: 1)
            let outline = UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 0.85)

            let crystals: [CGRect] = [
                CGRect(x: 4, y: 12, width: 12, height: 14),
                CGRect(x: 12, y: 5, width: 14, height: 20),
                CGRect(x: 20, y: 14, width: 10, height: 12)
            ]
            for rect in crystals {
                let p = UIBezierPath(roundedRect: rect, cornerRadius: 4)
                baseColor.setFill()
                p.fill()
                outline.setStroke()
                p.lineWidth = 2
                p.stroke()
            }

            let shine = UIBezierPath(ovalIn: CGRect(x: 15, y: 9, width: 5, height: 5))
            UIColor.white.withAlphaComponent(0.75).setFill()
            shine.fill()
        }

        let texture = SKTexture(image: image)
        oreCache[ore] = texture
        return texture
    }

    // MARK: - Particle Spark

    func sparkParticleTexture() -> SKTexture {
        if let cached = sparkTexture { return cached }
        let size = CGSize(width: 14, height: 14)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            let path = UIBezierPath(ovalIn: CGRect(x: 1, y: 1, width: 12, height: 12))
            UIColor.white.setFill()
            path.fill()
        }
        let tex = SKTexture(image: image)
        sparkTexture = tex
        return tex
    }

    // MARK: - Surface HQ ("철수착굴")

    func surfaceHQBuildingTexture() -> SKTexture {
        if let cached = surfaceHQTexture { return cached }
        let size = CGSize(width: 340, height: 150)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { _ in
            let outline = UIColor(red: 0.10, green: 0.12, blue: 0.16, alpha: 1)

            // 좌측 본사 건물
            let hq = UIBezierPath(roundedRect: CGRect(x: 14, y: 48, width: 112, height: 96), cornerRadius: 8)
            UIColor(red: 0.24, green: 0.30, blue: 0.40, alpha: 1).setFill()
            hq.fill()
            outline.setStroke()
            hq.lineWidth = 3
            hq.stroke()

            // 지붕 간판 ("철수착굴")
            let sign = UIBezierPath(roundedRect: CGRect(x: 20, y: 20, width: 100, height: 28), cornerRadius: 6)
            UIColor(red: 0.98, green: 0.72, blue: 0.14, alpha: 1).setFill()
            sign.fill()
            outline.setStroke()
            sign.lineWidth = 2.5
            sign.stroke()

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 15, weight: .black),
                .foregroundColor: outline
            ]
            let title = NSString(string: "철수착굴")
            let tSize = title.size(withAttributes: attrs)
            title.draw(at: CGPoint(x: 70 - tSize.width / 2, y: 34 - tSize.height / 2), withAttributes: attrs)

            // 창문들
            for row in 0..<2 {
                for col in 0..<3 {
                    let w = UIBezierPath(roundedRect: CGRect(x: 26 + col * 30, y: 64 + row * 28, width: 20, height: 18), cornerRadius: 3)
                    UIColor(red: 0.56, green: 0.88, blue: 1.0, alpha: 0.9).setFill()
                    w.fill()
                }
            }

            // 중앙 크레인 아치 (갱도 입구)
            let crane = UIBezierPath()
            crane.move(to: CGPoint(x: 132, y: 144))
            crane.addLine(to: CGPoint(x: 144, y: 34))
            crane.addLine(to: CGPoint(x: 196, y: 34))
            crane.addLine(to: CGPoint(x: 208, y: 144))
            UIColor(red: 0.94, green: 0.58, blue: 0.14, alpha: 1).setStroke()
            crane.lineWidth = 7
            crane.stroke()

            // 우측 광석 사일로 (적재시설)
            let silo = UIBezierPath(roundedRect: CGRect(x: 224, y: 56, width: 96, height: 88), cornerRadius: 16)
            UIColor(red: 0.34, green: 0.38, blue: 0.46, alpha: 1).setFill()
            silo.fill()
            outline.setStroke()
            silo.lineWidth = 3
            silo.stroke()

            let siloLabel = NSString(string: "CARGO")
            let sAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 13, weight: .heavy),
                .foregroundColor: UIColor(red: 0.95, green: 0.86, blue: 0.35, alpha: 1)
            ]
            let sSize = siloLabel.size(withAttributes: sAttrs)
            siloLabel.draw(at: CGPoint(x: 272 - sSize.width / 2, y: 92 - sSize.height / 2), withAttributes: sAttrs)
        }

        let tex = SKTexture(image: image)
        surfaceHQTexture = tex
        return tex
    }
}
