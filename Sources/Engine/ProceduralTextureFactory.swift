import SpriteKit
import UIKit

/// Generates crisp @3x procedural SpriteKit textures completely clean-room using CoreGraphics:
/// - 15x15 ornate Ludo board for any BoardThemeItem (yards, track cells, home columns, safe stars, entry arrows, center home crown)
/// - Layered Token ("Soldier") sprites (base shadow, color-tinted body, emblem, shine bar, crown badge)
/// - Flat Dice 0...6 faces + 6 tilted 3D tumble frames (`diceroll1...6`) for all 12 DiceSkinItems
/// - Soft particle sprites (glow orb, 5-point star, spark streak, confetti shard, arrow pointer)
@MainActor
public final class ProceduralTextureFactory {
    public static let shared = ProceduralTextureFactory()

    private var boardCache: [String: SKTexture] = [:]
    private var diceFlatCache: [String: SKTexture] = [:]
    private var diceTumbleCache: [String: [SKTexture]] = [:]
    private var tokenBodyCache: [String: SKTexture] = [:]
    private var cachedGlow: SKTexture?
    private var cachedStar: SKTexture?
    private var cachedCrown: SKTexture?
    private var cachedArrow: SKTexture?
    private var cachedShield: SKTexture?

    private init() {}

    // MARK: - Board Texture (15x15 Grid + Frame)

    public func boardTexture(theme: BoardThemeItem, boardPixelSize: CGFloat = 960) -> SKTexture {
        let key = "\(theme.id)_\(Int(boardPixelSize))"
        if let hit = boardCache[key] { return hit }

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: boardPixelSize, height: boardPixelSize))
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            let full = CGRect(x: 0, y: 0, width: boardPixelSize, height: boardPixelSize)

            // Outer frame bevel
            let outerPath = UIBezierPath(roundedRect: full, cornerRadius: boardPixelSize * 0.042)
            theme.frameOuter.uiColor.setFill()
            outerPath.fill()

            let borderPad = boardPixelSize * 0.022
            let innerFrame = full.insetBy(dx: borderPad, dy: borderPad)
            let innerPath = UIBezierPath(roundedRect: innerFrame, cornerRadius: boardPixelSize * 0.030)
            theme.frameInner.uiColor.setFill()
            innerPath.fill()

            let playPad = boardPixelSize * 0.034
            let playRect = full.insetBy(dx: playPad, dy: playPad)
            let cell = playRect.width / 15.0

            // Clip grid inside rounded inner play rect
            cg.saveGState()
            UIBezierPath(roundedRect: playRect, cornerRadius: boardPixelSize * 0.018).addClip()

            // Helper mapping BoardGeometry (col 0..14 left->right, row 0..14 bottom->top) into UIKit top-down rect
            func cellRect(col: Int, row: Int) -> CGRect {
                let x = playRect.minX + CGFloat(col) * cell
                let y = playRect.minY + CGFloat(14 - row) * cell
                return CGRect(x: x, y: y, width: cell, height: cell)
            }

            // Base alternating grid cells
            for r in 0..<15 {
                for c in 0..<15 {
                    let rect = cellRect(col: c, row: r)
                    ((r + c) % 2 == 0 ? theme.cellLight.uiColor : theme.cellAlt.uiColor).setFill()
                    cg.fill(rect)
                }
            }

            // Color Home Columns (5 cells each) & Color Start Cells
            for color in PlayerColor.allCases {
                let fillCol = ThemeTokens.uiColor(for: color)
                for pt in BoardGeometry.homeColumn(for: color) {
                    let rect = cellRect(col: Int(pt.col), row: Int(pt.row))
                    fillCol.withAlphaComponent(0.90).setFill()
                    cg.fill(rect)
                }
                let startPt = BoardGeometry.outerTrack[color.startTrackIndex]
                let sRect = cellRect(col: Int(startPt.col), row: Int(startPt.row))
                fillCol.setFill()
                cg.fill(sRect)
                drawStar(in: cg, center: CGPoint(x: sRect.midX, y: sRect.midY), radius: cell * 0.30, fill: UIColor.white.withAlphaComponent(0.92))
            }

            // 4 Star Safe Cells (8, 21, 34, 47)
            for idx in BoardGeometry.starTrackIndices {
                let pt = BoardGeometry.outerTrack[idx]
                let rect = cellRect(col: Int(pt.col), row: Int(pt.row))
                theme.safeStarTint.uiColor.withAlphaComponent(0.18).setFill()
                cg.fill(rect)
                drawStar(in: cg, center: CGPoint(x: rect.midX, y: rect.midY), radius: cell * 0.33, fill: theme.safeStarTint.uiColor)
            }

            // Home-column entry directional arrows at track gates (50=Red, 11=Green, 24=Yellow, 37=Blue)
            let gateInfo: [(PlayerColor, Int, CGFloat)] = [
                (.red, 50, -.pi / 2),    // points UP into (7,1)
                (.green, 11, 0),         // points RIGHT into (1,7)
                (.yellow, 24, .pi / 2),  // points DOWN into (7,13)
                (.blue, 37, .pi)         // points LEFT into (13,7)
            ]
            for (color, trackIdx, angle) in gateInfo {
                let pt = BoardGeometry.outerTrack[trackIdx]
                let rect = cellRect(col: Int(pt.col), row: Int(pt.row))
                drawEntryArrow(in: cg, center: CGPoint(x: rect.midX, y: rect.midY), size: cell * 0.28, angle: angle, color: ThemeTokens.uiColor(for: color))
            }

            // Crisp track grid lines
            theme.gridLine.uiColor.setStroke()
            cg.setLineWidth(max(1.0, cell * 0.028))
            for i in 0...15 {
                let x = playRect.minX + CGFloat(i) * cell
                cg.move(to: CGPoint(x: x, y: playRect.minY))
                cg.addLine(to: CGPoint(x: x, y: playRect.maxY))
                let y = playRect.minY + CGFloat(i) * cell
                cg.move(to: CGPoint(x: playRect.minX, y: y))
                cg.addLine(to: CGPoint(x: playRect.maxX, y: y))
            }
            cg.strokePath()

            // 4 Corner 6x6 Yards (Red BL, Green TL, Yellow TR, Blue BR)
            let yardOrigins: [(PlayerColor, Int, Int)] = [
                (.red, 0, 0),
                (.green, 0, 9),
                (.yellow, 9, 9),
                (.blue, 9, 0)
            ]
            for (color, c0, r0) in yardOrigins {
                let yTop = playRect.minY + CGFloat(15 - (r0 + 6)) * cell
                let yardRect = CGRect(x: playRect.minX + CGFloat(c0) * cell, y: yTop, width: cell * 6, height: cell * 6)
                ThemeTokens.uiColor(for: color).setFill()
                cg.fill(yardRect)

                // Subtle inner gradient sheen
                ThemeTokens.darkUIColor(for: color).withAlphaComponent(0.28).setStroke()
                cg.setLineWidth(cell * 0.14)
                cg.stroke(yardRect.insetBy(dx: cell * 0.07, dy: cell * 0.07))

                // Inner rounded bay
                let bay = yardRect.insetBy(dx: cell * 0.72, dy: cell * 0.72)
                let bayPath = UIBezierPath(roundedRect: bay, cornerRadius: cell * 0.65)
                theme.cellLight.uiColor.setFill()
                bayPath.fill()
                ThemeTokens.darkUIColor(for: color).withAlphaComponent(0.35).setStroke()
                bayPath.lineWidth = cell * 0.07
                bayPath.stroke()

                // 4 recessed token pads inside bay
                for slot in BoardGeometry.yardSlots(for: color) {
                    let cx = playRect.minX + CGFloat(slot.col + 0.5) * cell
                    let cy = playRect.minY + CGFloat(14.5 - slot.row) * cell
                    let r = cell * 0.50
                    let padRect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    ThemeTokens.uiColor(for: color).withAlphaComponent(0.20).setFill()
                    cg.fillEllipse(in: padRect)
                    ThemeTokens.uiColor(for: color).withAlphaComponent(0.65).setStroke()
                    cg.setLineWidth(cell * 0.06)
                    cg.strokeEllipse(in: padRect)
                }
            }

            // Center 3x3 Home Triangles
            let centerRect = CGRect(
                x: playRect.minX + 6 * cell,
                y: playRect.minY + 6 * cell,
                width: 3 * cell,
                height: 3 * cell
            )
            let mid = CGPoint(x: centerRect.midX, y: centerRect.midY)
            let tl = CGPoint(x: centerRect.minX, y: centerRect.minY)
            let tr = CGPoint(x: centerRect.maxX, y: centerRect.minY)
            let bl = CGPoint(x: centerRect.minX, y: centerRect.maxY)
            let br = CGPoint(x: centerRect.maxX, y: centerRect.maxY)

            // Red = bottom triangle, Green = left, Yellow = top, Blue = right
            fillTriangle(cg, bl, br, mid, color: ThemeTokens.uiColor(for: .red))
            fillTriangle(cg, tl, bl, mid, color: ThemeTokens.uiColor(for: .green))
            fillTriangle(cg, tl, tr, mid, color: ThemeTokens.uiColor(for: .yellow))
            fillTriangle(cg, tr, br, mid, color: ThemeTokens.uiColor(for: .blue))

            // Diagonal dividers & center crown medallion
            UIColor.white.withAlphaComponent(0.85).setStroke()
            cg.setLineWidth(cell * 0.06)
            cg.move(to: tl); cg.addLine(to: br)
            cg.move(to: tr); cg.addLine(to: bl)
            cg.strokePath()
            cg.stroke(centerRect)

            let medR = cell * 0.56
            let medRect = CGRect(x: mid.x - medR, y: mid.y - medR, width: medR * 2, height: medR * 2)
            UIColor(red: 0.14, green: 0.18, blue: 0.30, alpha: 0.94).setFill()
            cg.fillEllipse(in: medRect)
            UIColor(red: 0.98, green: 0.78, blue: 0.24, alpha: 1).setStroke()
            cg.setLineWidth(cell * 0.08)
            cg.strokeEllipse(in: medRect)
            drawMiniCrown(in: cg, center: mid, width: cell * 0.64, height: cell * 0.44, fill: UIColor(red: 0.98, green: 0.80, blue: 0.26, alpha: 1))

            cg.restoreGState()
        }

        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        boardCache[key] = tex
        return tex
    }

    // MARK: - Layered Token ("Soldier") Texture

    public func tokenTexture(color: PlayerColor, skin: TokenSkinItem) -> SKTexture {
        let key = "\(color.rawValue)_\(skin.id)"
        if let hit = tokenBodyCache[key] { return hit }

        let size: CGFloat = 144
        let img = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { ctx in
            let cg = ctx.cgContext
            let baseColor = ThemeTokens.uiColor(for: color)
            let darkColor = ThemeTokens.darkUIColor(for: color)

            // Contact drop shadow
            UIColor.black.withAlphaComponent(0.32).setFill()
            cg.fillEllipse(in: CGRect(x: 20, y: 98, width: 104, height: 34))

            // Sculpted pawn body silhouette (pin / teardrop soldier shape)
            let bodyPath = UIBezierPath()
            bodyPath.move(to: CGPoint(x: 72, y: 122))
            bodyPath.addCurve(to: CGPoint(x: 24, y: 58), controlPoint1: CGPoint(x: 34, y: 110), controlPoint2: CGPoint(x: 24, y: 84))
            bodyPath.addArc(withCenter: CGPoint(x: 72, y: 58), radius: 48, startAngle: .pi, endAngle: 0, clockwise: true)
            bodyPath.addCurve(to: CGPoint(x: 72, y: 122), controlPoint1: CGPoint(x: 120, y: 84), controlPoint2: CGPoint(x: 110, y: 110))
            bodyPath.close()

            // Outer metallic rim
            skin.rimColor.uiColor.setFill()
            bodyPath.fill()
            darkColor.setStroke()
            bodyPath.lineWidth = 4.0
            bodyPath.stroke()

            // Inner tinted disc
            let discRect = CGRect(x: 32, y: 18, width: 80, height: 80)
            cg.saveGState()
            UIBezierPath(ovalIn: discRect).addClip()
            let colors = [baseColor.cgColor, darkColor.cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.15, 1.0]) {
                cg.drawRadialGradient(grad, startCenter: CGPoint(x: 60, y: 42), startRadius: 6, endCenter: CGPoint(x: 72, y: 58), endRadius: 46, options: [])
            }
            cg.restoreGState()

            // Glossy top specular crescent
            UIColor.white.withAlphaComponent(0.38).setFill()
            cg.fillEllipse(in: CGRect(x: 44, y: 24, width: 42, height: 22))

            // Skin-specific center emblem
            let center = CGPoint(x: 72, y: 58)
            switch skin.emblem {
            case "star":
                drawStar(in: cg, center: center, radius: 22, fill: UIColor.white.withAlphaComponent(0.92))
            case "diamond":
                let p = UIBezierPath()
                p.move(to: CGPoint(x: center.x, y: center.y - 22))
                p.addLine(to: CGPoint(x: center.x + 17, y: center.y))
                p.addLine(to: CGPoint(x: center.x, y: center.y + 22))
                p.addLine(to: CGPoint(x: center.x - 17, y: center.y))
                p.close()
                UIColor.white.withAlphaComponent(0.90).setFill()
                p.fill()
            case "shield":
                let p = UIBezierPath()
                p.move(to: CGPoint(x: center.x - 16, y: center.y - 16))
                p.addLine(to: CGPoint(x: center.x + 16, y: center.y - 16))
                p.addLine(to: CGPoint(x: center.x + 14, y: center.y + 4))
                p.addLine(to: CGPoint(x: center.x, y: center.y + 20))
                p.addLine(to: CGPoint(x: center.x - 14, y: center.y + 4))
                p.close()
                UIColor.white.withAlphaComponent(0.92).setFill()
                p.fill()
            case "bolt":
                let p = UIBezierPath()
                p.move(to: CGPoint(x: center.x + 4, y: center.y - 21))
                p.addLine(to: CGPoint(x: center.x - 13, y: center.y + 2))
                p.addLine(to: CGPoint(x: center.x - 1, y: center.y + 2))
                p.addLine(to: CGPoint(x: center.x - 5, y: center.y + 21))
                p.addLine(to: CGPoint(x: center.x + 13, y: center.y - 3))
                p.addLine(to: CGPoint(x: center.x + 1, y: center.y - 3))
                p.close()
                UIColor(red: 1, green: 0.94, blue: 0.52, alpha: 0.96).setFill()
                p.fill()
            case "lotus":
                for k in 0..<6 {
                    let a = CGFloat(k) * .pi / 3.0
                    let px = center.x + cos(a) * 11
                    let py = center.y + sin(a) * 11
                    UIColor.white.withAlphaComponent(0.86).setFill()
                    cg.fillEllipse(in: CGRect(x: px - 7, y: py - 7, width: 14, height: 14))
                }
            default:
                // Classic inner ivory ring
                UIColor.white.withAlphaComponent(0.90).setFill()
                cg.fillEllipse(in: CGRect(x: 54, y: 40, width: 36, height: 36))
                baseColor.setFill()
                cg.fillEllipse(in: CGRect(x: 61, y: 47, width: 22, height: 22))
            }
        }
        let tex = SKTexture(image: img)
        tokenBodyCache[key] = tex
        return tex
    }

    // MARK: - Dice Flat Faces (0 = Crown Ready, 1...6 = Pip Faces) & 6 Tilted 3D Tumble Frames

    public func diceFaceTexture(value: Int, skin: DiceSkinItem) -> SKTexture {
        let key = "\(skin.id)_flat_\(value)"
        if let hit = diceFlatCache[key] { return hit }

        let size: CGFloat = 160
        let img = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(x: 14, y: 14, width: size - 28, height: size - 28)

            // Soft drop shadow
            cg.saveGState()
            cg.setShadow(offset: CGSize(width: 0, height: 6), blur: 10, color: UIColor.black.withAlphaComponent(0.32).cgColor)
            let body = UIBezierPath(roundedRect: rect, cornerRadius: 28)
            skin.bodyColor.uiColor.setFill()
            body.fill()
            cg.restoreGState()

            // Beveled border
            skin.borderColor.uiColor.setStroke()
            body.lineWidth = 5.0
            body.stroke()

            // Subtle inner sheen
            let inner = rect.insetBy(dx: 7, dy: 7)
            let innerPath = UIBezierPath(roundedRect: inner, cornerRadius: 22)
            UIColor.white.withAlphaComponent(0.14).setStroke()
            innerPath.lineWidth = 2.0
            innerPath.stroke()

            if value == 0 {
                // Ready-to-roll crown emblem (analogous to dice0)
                drawMiniCrown(in: cg, center: CGPoint(x: size / 2, y: size / 2), width: 64, height: 46, fill: skin.pipColor.uiColor)
            } else {
                drawPips(in: cg, value: value, in: rect, pipColor: skin.pipColor.uiColor)
            }
        }

        let tex = SKTexture(image: img)
        diceFlatCache[key] = tex
        return tex
    }

    /// 6 tilted 3D-perspective tumble frames cycled during `rollMovement` before landing on the flat face.
    public func diceTumbleFrames(skin: DiceSkinItem) -> [SKTexture] {
        if let hit = diceTumbleCache[skin.id] { return hit }
        var frames: [SKTexture] = []
        let size: CGFloat = 160
        let angles: [CGFloat] = [-0.42, -0.18, 0.16, 0.44, 0.24, -0.26]
        let facePairs: [(Int, Int)] = [(1, 4), (5, 2), (3, 6), (6, 2), (4, 5), (2, 3)]

        for idx in 0..<6 {
            let img = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { ctx in
                let cg = ctx.cgContext
                cg.translateBy(x: size / 2, y: size / 2)
                cg.rotate(by: angles[idx])

                // Side bevel (gives convincing 3D cube depth while tumbling)
                let sideRect = CGRect(x: -50, y: -44, width: 108, height: 96)
                skin.borderColor.uiColor.setFill()
                UIBezierPath(roundedRect: sideRect, cornerRadius: 24).fill()

                // Tilted front face
                let frontRect = CGRect(x: -54, y: -52, width: 98, height: 98)
                let fp = UIBezierPath(roundedRect: frontRect, cornerRadius: 22)
                skin.bodyColor.uiColor.setFill()
                fp.fill()
                skin.borderColor.uiColor.setStroke()
                fp.lineWidth = 4
                fp.stroke()

                // Motion blur streak sheen
                UIColor.white.withAlphaComponent(0.24).setFill()
                cg.fill(CGRect(x: -44, y: -44, width: 78, height: 14))

                drawPips(in: cg, value: facePairs[idx].0, in: frontRect, pipColor: skin.pipColor.uiColor.withAlphaComponent(0.88))
            }
            frames.append(SKTexture(image: img))
        }
        diceTumbleCache[skin.id] = frames
        return frames
    }

    // MARK: - Shared Particle & Indicator Sprites

    public func softGlowTexture() -> SKTexture {
        if let hit = cachedGlow { return hit }
        let size: CGFloat = 64
        let img = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { ctx in
            let cg = ctx.cgContext
            let colors = [UIColor.white.cgColor, UIColor.white.withAlphaComponent(0.35).cgColor, UIColor.clear.cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 0.45, 1.0]) {
                let c = CGPoint(x: size / 2, y: size / 2)
                cg.drawRadialGradient(grad, startCenter: c, startRadius: 0, endCenter: c, endRadius: size / 2, options: [])
            }
        }
        let tex = SKTexture(image: img)
        cachedGlow = tex
        return tex
    }

    public func starTexture() -> SKTexture {
        if let hit = cachedStar { return hit }
        let size: CGFloat = 48
        let img = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { ctx in
            drawStar(in: ctx.cgContext, center: CGPoint(x: 24, y: 24), radius: 20, fill: .white)
        }
        let tex = SKTexture(image: img)
        cachedStar = tex
        return tex
    }

    public func crownBadgeTexture() -> SKTexture {
        if let hit = cachedCrown { return hit }
        let size: CGFloat = 64
        let img = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { ctx in
            drawMiniCrown(in: ctx.cgContext, center: CGPoint(x: 32, y: 34), width: 46, height: 32, fill: UIColor(red: 1.0, green: 0.82, blue: 0.22, alpha: 1))
        }
        let tex = SKTexture(image: img)
        cachedCrown = tex
        return tex
    }

    public func arrowPointerTexture() -> SKTexture {
        if let hit = cachedArrow { return hit }
        let size: CGFloat = 48
        let img = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { ctx in
            let cg = ctx.cgContext
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 24, y: 42))
            path.addLine(to: CGPoint(x: 6, y: 18))
            path.addLine(to: CGPoint(x: 16, y: 18))
            path.addLine(to: CGPoint(x: 16, y: 6))
            path.addLine(to: CGPoint(x: 32, y: 6))
            path.addLine(to: CGPoint(x: 32, y: 18))
            path.addLine(to: CGPoint(x: 42, y: 18))
            path.close()
            UIColor(red: 1.0, green: 0.86, blue: 0.24, alpha: 1).setFill()
            path.fill()
            UIColor(red: 0.36, green: 0.22, blue: 0.02, alpha: 1).setStroke()
            path.lineWidth = 3.0
            path.stroke()
            _ = cg
        }
        let tex = SKTexture(image: img)
        cachedArrow = tex
        return tex
    }

    public func shieldTexture() -> SKTexture {
        if let hit = cachedShield { return hit }
        let size: CGFloat = 80
        let img = UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { _ in
            let p = UIBezierPath()
            p.move(to: CGPoint(x: 40, y: 8))
            p.addLine(to: CGPoint(x: 68, y: 20))
            p.addLine(to: CGPoint(x: 62, y: 50))
            p.addLine(to: CGPoint(x: 40, y: 72))
            p.addLine(to: CGPoint(x: 18, y: 50))
            p.addLine(to: CGPoint(x: 12, y: 20))
            p.close()
            UIColor.white.withAlphaComponent(0.32).setFill()
            p.fill()
            UIColor.white.setStroke()
            p.lineWidth = 4
            p.stroke()
        }
        let tex = SKTexture(image: img)
        cachedShield = tex
        return tex
    }

    // MARK: - Drawing Primitives

    private func drawPips(in cg: CGContext, value: Int, in rect: CGRect, pipColor: UIColor) {
        let r = rect.width * 0.092
        let lx = rect.minX + rect.width * 0.27
        let mx = rect.midX
        let rx = rect.minX + rect.width * 0.73
        let ty = rect.minY + rect.height * 0.27
        let my = rect.midY
        let by = rect.minY + rect.height * 0.73

        let pts: [CGPoint]
        switch value {
        case 1: pts = [CGPoint(x: mx, y: my)]
        case 2: pts = [CGPoint(x: lx, y: ty), CGPoint(x: rx, y: by)]
        case 3: pts = [CGPoint(x: lx, y: ty), CGPoint(x: mx, y: my), CGPoint(x: rx, y: by)]
        case 4: pts = [CGPoint(x: lx, y: ty), CGPoint(x: rx, y: ty), CGPoint(x: lx, y: by), CGPoint(x: rx, y: by)]
        case 5: pts = [CGPoint(x: lx, y: ty), CGPoint(x: rx, y: ty), CGPoint(x: mx, y: my), CGPoint(x: lx, y: by), CGPoint(x: rx, y: by)]
        default: pts = [CGPoint(x: lx, y: ty), CGPoint(x: rx, y: ty), CGPoint(x: lx, y: my), CGPoint(x: rx, y: my), CGPoint(x: lx, y: by), CGPoint(x: rx, y: by)]
        }

        let drawR = (value == 1) ? r * 1.28 : r
        for pt in pts {
            pipColor.setFill()
            cg.fillEllipse(in: CGRect(x: pt.x - drawR, y: pt.y - drawR, width: drawR * 2, height: drawR * 2))
            UIColor.white.withAlphaComponent(0.28).setFill()
            cg.fillEllipse(in: CGRect(x: pt.x - drawR * 0.55, y: pt.y - drawR * 0.62, width: drawR * 0.65, height: drawR * 0.55))
        }
    }

    private func drawStar(in cg: CGContext, center: CGPoint, radius: CGFloat, fill: UIColor) {
        let path = UIBezierPath()
        let inner = radius * 0.44
        for i in 0..<10 {
            let angle = CGFloat(i) * .pi / 5.0 - .pi / 2.0
            let rad = (i % 2 == 0) ? radius : inner
            let pt = CGPoint(x: center.x + cos(angle) * rad, y: center.y + sin(angle) * rad)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.close()
        fill.setFill()
        path.fill()
        _ = cg
    }

    private func drawEntryArrow(in cg: CGContext, center: CGPoint, size: CGFloat, angle: CGFloat, color: UIColor) {
        cg.saveGState()
        cg.translateBy(x: center.x, y: center.y)
        cg.rotate(by: angle)
        let p = UIBezierPath()
        p.move(to: CGPoint(x: size, y: 0))
        p.addLine(to: CGPoint(x: -size * 0.65, y: -size * 0.72))
        p.addLine(to: CGPoint(x: -size * 0.25, y: 0))
        p.addLine(to: CGPoint(x: -size * 0.65, y: size * 0.72))
        p.close()
        color.withAlphaComponent(0.88).setFill()
        p.fill()
        cg.restoreGState()
    }

    private func fillTriangle(_ cg: CGContext, _ p1: CGPoint, _ p2: CGPoint, _ p3: CGPoint, color: UIColor) {
        let p = UIBezierPath()
        p.move(to: p1); p.addLine(to: p2); p.addLine(to: p3); p.close()
        color.setFill()
        p.fill()
        _ = cg
    }

    private func drawMiniCrown(in cg: CGContext, center: CGPoint, width: CGFloat, height: CGFloat, fill: UIColor) {
        let hw = width / 2
        let hh = height / 2
        let p = UIBezierPath()
        p.move(to: CGPoint(x: center.x - hw, y: center.y + hh))
        p.addLine(to: CGPoint(x: center.x - hw * 1.06, y: center.y - hh * 0.55))
        p.addLine(to: CGPoint(x: center.x - hw * 0.42, y: center.y + hh * 0.10))
        p.addLine(to: CGPoint(x: center.x, y: center.y - hh))
        p.addLine(to: CGPoint(x: center.x + hw * 0.42, y: center.y + hh * 0.10))
        p.addLine(to: CGPoint(x: center.x + hw * 1.06, y: center.y - hh * 0.55))
        p.addLine(to: CGPoint(x: center.x + hw, y: center.y + hh))
        p.close()
        fill.setFill()
        p.fill()
        UIColor.black.withAlphaComponent(0.28).setStroke()
        p.lineWidth = max(1.5, width * 0.04)
        p.stroke()
        _ = cg
    }
}
