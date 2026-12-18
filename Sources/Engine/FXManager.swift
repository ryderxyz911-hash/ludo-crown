import SpriteKit
import UIKit

/// SpriteKit VFX manager reproducing the exact measured celebration & gameplay effects:
/// - 4 Kill FX (Shockwave, Royal Hammer, Lightning Strike, Void Vortex)
/// - 3 Safe Cell FX (Golden Shield, Starlight Halo, Prism Barrier)
/// - Home sparkle dissolve (`token_hide`)
/// - 3 Entry Effects (1.000s)
/// - Confetti burst (4.833s) & Fireworks (5.067s)
/// - Path Preview Highlighter (`BoardPathHighlighter`)
@MainActor
public final class FXManager {
    private weak var scene: SKScene?
    private let fxLayer = SKNode()
    private let highlightLayer = SKNode()

    public init(scene: SKScene) {
        self.scene = scene
        highlightLayer.zPosition = 8
        fxLayer.zPosition = 90
        scene.addChild(highlightLayer)
        scene.addChild(fxLayer)
    }

    // MARK: - Board Path Highlighter

    public func clearHighlights() {
        highlightLayer.removeAllChildren()
    }

    public func showPathHighlights(points: [CGPoint], landingPoint: CGPoint, color: PlayerColor, isCapture: Bool, cellSize: CGFloat) {
        clearHighlights()
        let tint = ThemeTokens.uiColor(for: color)

        for (idx, pt) in points.enumerated() {
            let isLast = (idx == points.count - 1)
            let r = isLast ? cellSize * 0.38 : cellSize * 0.16
            let dot = SKShapeNode(circleOfRadius: r)
            dot.position = pt
            dot.fillColor = (isLast && isCapture) ? UIColor.systemRed.withAlphaComponent(0.38) : tint.withAlphaComponent(isLast ? 0.34 : 0.45)
            dot.strokeColor = (isLast && isCapture) ? UIColor.systemRed : tint
            dot.lineWidth = isLast ? 2.5 : 1.0
            highlightLayer.addChild(dot)

            if isLast {
                let up = SKAction.scale(to: 1.15, duration: 0.38)
                up.timingFunction = AnimationTimings.sineInOut
                let down = SKAction.scale(to: 0.90, duration: 0.38)
                down.timingFunction = AnimationTimings.sineInOut
                dot.run(SKAction.repeatForever(SKAction.sequence([up, down])))
            }
        }
        _ = landingPoint
    }

    // MARK: - 4 Kill / Capture FX

    public func playKillEffect(at point: CGPoint, cosmetic: EffectCosmeticItem, speed: Double = 1.0) {
        let factory = ProceduralTextureFactory.shared
        let c1 = cosmetic.primaryColor.uiColor
        let c2 = cosmetic.secondaryColor.uiColor
        let dur = 0.52 / speed

        // Impact flash orb
        let flash = SKSpriteNode(texture: factory.softGlowTexture())
        flash.position = point
        flash.size = CGSize(width: 96, height: 96)
        flash.color = c2
        flash.colorBlendFactor = 1.0
        flash.blendMode = .add
        fxLayer.addChild(flash)
        flash.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 1.8, duration: dur * 0.45), SKAction.fadeOut(withDuration: dur * 0.45)]),
            .removeFromParent()
        ]))

        // Expanding shockwave ring
        let ring = SKShapeNode(circleOfRadius: 16)
        ring.position = point
        ring.strokeColor = c1
        ring.fillColor = .clear
        ring.lineWidth = 5
        ring.blendMode = .add
        fxLayer.addChild(ring)
        let ringScale = SKAction.scale(to: 3.4, duration: dur * 0.7)
        ringScale.timingFunction = AnimationTimings.quadOut
        ring.run(SKAction.sequence([SKAction.group([ringScale, SKAction.fadeOut(withDuration: dur * 0.7)]), .removeFromParent()]))

        // Style-specific flourish
        if cosmetic.id == "kill_lightning" {
            let bolt = CGMutablePath()
            bolt.move(to: CGPoint(x: point.x - 10, y: point.y + 95))
            bolt.addLine(to: CGPoint(x: point.x + 12, y: point.y + 42))
            bolt.addLine(to: CGPoint(x: point.x - 8, y: point.y + 24))
            bolt.addLine(to: CGPoint(x: point.x + 4, y: point.y))
            let shape = SKShapeNode(path: bolt)
            shape.strokeColor = c1
            shape.lineWidth = 4.5
            shape.glowWidth = 8
            fxLayer.addChild(shape)
            shape.run(SKAction.sequence([SKAction.wait(forDuration: 0.14 / speed), SKAction.fadeOut(withDuration: 0.18 / speed), .removeFromParent()]))
        } else if cosmetic.id == "kill_vortex" {
            for k in 0..<3 {
                let swirl = SKShapeNode(circleOfRadius: CGFloat(14 + k * 10))
                swirl.position = point
                swirl.strokeColor = (k % 2 == 0) ? c1 : c2
                swirl.lineWidth = 3
                fxLayer.addChild(swirl)
                swirl.run(SKAction.sequence([
                    SKAction.group([SKAction.scale(to: 0.1, duration: dur), SKAction.rotate(byAngle: .pi * 3, duration: dur), SKAction.fadeOut(withDuration: dur)]),
                    .removeFromParent()
                ]))
            }
        }

        // Radial spark burst (14 shards)
        let starTex = factory.starTexture()
        for i in 0..<14 {
            let shard = SKSpriteNode(texture: starTex)
            let s = CGFloat.random(in: 9...18)
            shard.size = CGSize(width: s, height: s)
            shard.position = point
            shard.color = (i % 2 == 0) ? c1 : c2
            shard.colorBlendFactor = 1.0
            shard.blendMode = .add
            fxLayer.addChild(shard)

            let angle = (CGFloat(i) / 14.0) * .pi * 2.0 + CGFloat.random(in: -0.2...0.2)
            let dist = CGFloat.random(in: 36...74)
            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: dur)
            move.timingFunction = AnimationTimings.quadOut
            shard.run(SKAction.sequence([
                SKAction.group([move, SKAction.fadeOut(withDuration: dur), SKAction.rotate(byAngle: .pi * 1.5, duration: dur)]),
                .removeFromParent()
            ]))
        }
    }

    // MARK: - 3 Safe Cell FX (0.500s Shield Pulse)

    public func playSafeEffect(at point: CGPoint, cosmetic: EffectCosmeticItem, speed: Double = 1.0) {
        let dur = AnimationTimings.safeShieldPulse / speed
        let shield = SKSpriteNode(texture: ProceduralTextureFactory.shared.shieldTexture())
        shield.position = CGPoint(x: point.x, y: point.y + 12)
        shield.size = CGSize(width: 46, height: 46)
        shield.color = cosmetic.primaryColor.uiColor
        shield.colorBlendFactor = 0.85
        shield.setScale(0.3)
        fxLayer.addChild(shield)

        let pop = SKAction.scale(to: 1.15, duration: dur * 0.45)
        pop.timingFunction = AnimationTimings.backOut
        let fade = SKAction.group([SKAction.moveBy(x: 0, y: 18, duration: dur * 0.55), SKAction.fadeOut(withDuration: dur * 0.55)])
        shield.run(SKAction.sequence([pop, fade, .removeFromParent()]))
    }

    // MARK: - Home Sparkle Dissolve (`token_hide`)

    public func playHomeEffect(at point: CGPoint, color: PlayerColor, speed: Double = 1.0) {
        let dur = 0.75 / speed
        let starTex = ProceduralTextureFactory.shared.starTexture()
        let tint = ThemeTokens.uiColor(for: color)

        for i in 0..<18 {
            let star = SKSpriteNode(texture: starTex)
            let s = CGFloat.random(in: 8...18)
            star.size = CGSize(width: s, height: s)
            star.position = point
            star.color = (i % 3 == 0) ? UIColor(red: 1, green: 0.86, blue: 0.28, alpha: 1) : tint
            star.colorBlendFactor = 1.0
            star.blendMode = .add
            fxLayer.addChild(star)

            let angle = (CGFloat(i) / 18.0) * .pi * 2.0
            let dist = CGFloat.random(in: 30...80)
            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist + 14, duration: dur)
            move.timingFunction = AnimationTimings.quadOut
            star.run(SKAction.sequence([
                SKAction.group([move, SKAction.fadeOut(withDuration: dur), SKAction.scale(to: 0.2, duration: dur)]),
                .removeFromParent()
            ]))
        }
    }

    // MARK: - Match Entry Effect (1.000s)

    public func playEntryEffect(at point: CGPoint, cosmetic: EffectCosmeticItem) {
        let dur = AnimationTimings.entryEffect
        let ring = SKShapeNode(circleOfRadius: 28)
        ring.position = point
        ring.strokeColor = cosmetic.primaryColor.uiColor
        ring.fillColor = cosmetic.secondaryColor.uiColor.withAlphaComponent(0.14)
        ring.lineWidth = 4
        ring.blendMode = .add
        fxLayer.addChild(ring)

        let scale = SKAction.scale(to: 4.2, duration: dur)
        scale.timingFunction = AnimationTimings.quadOut
        ring.run(SKAction.sequence([SKAction.group([scale, SKAction.fadeOut(withDuration: dur)]), .removeFromParent()]))
    }

    // MARK: - Win Celebration: Confetti (4.833s) & Fireworks (5.067s)

    public func playWinCelebration(in bounds: CGRect) {
        let palette: [UIColor] = [
            ThemeTokens.uiColor(for: .red),
            ThemeTokens.uiColor(for: .green),
            ThemeTokens.uiColor(for: .yellow),
            ThemeTokens.uiColor(for: .blue),
            UIColor(red: 1.0, green: 0.84, blue: 0.24, alpha: 1),
            UIColor.white
        ]

        // Multi-wave confetti shower spanning ~4.833s
        for i in 0..<72 {
            let shard = SKSpriteNode(color: palette[i % palette.count], size: CGSize(width: CGFloat.random(in: 6...11), height: CGFloat.random(in: 10...16)))
            shard.position = CGPoint(x: CGFloat.random(in: bounds.minX...bounds.maxX), y: bounds.maxY + CGFloat.random(in: 10...120))
            fxLayer.addChild(shard)

            let delay = Double.random(in: 0...1.6)
            let fallDur = AnimationTimings.confettiBurst - delay - Double.random(in: 0.4...1.2)
            let driftX = CGFloat.random(in: -70...70)
            let fall = SKAction.moveBy(x: driftX, y: -(bounds.height + 160), duration: max(1.6, fallDur))
            let spin = SKAction.rotate(byAngle: CGFloat.random(in: -10...10), duration: max(1.6, fallDur))
            let fade = SKAction.sequence([SKAction.wait(forDuration: max(1.0, fallDur * 0.72)), SKAction.fadeOut(withDuration: 0.6)])
            shard.run(SKAction.sequence([SKAction.wait(forDuration: delay), SKAction.group([fall, spin, fade]), .removeFromParent()]))
        }

        // 5 staggered firework bursts across ~5.067s
        let starTex = ProceduralTextureFactory.shared.starTexture()
        for burstIdx in 0..<5 {
            let delay = Double(burstIdx) * 0.78
            let bx = CGFloat.random(in: (bounds.minX + 60)...(bounds.maxX - 60))
            let by = CGFloat.random(in: bounds.midY...(bounds.maxY - 80))
            let bColor = palette[burstIdx % palette.count]

            fxLayer.run(SKAction.sequence([
                SKAction.wait(forDuration: delay),
                SKAction.run { [weak self] in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        SoundBank.shared.play(.fireworkPop, volume: 0.65)
                        for k in 0..<18 {
                            let s = SKSpriteNode(texture: starTex)
                            s.size = CGSize(width: 14, height: 14)
                            s.position = CGPoint(x: bx, y: by)
                            s.color = (k % 3 == 0) ? .white : bColor
                            s.colorBlendFactor = 1.0
                            s.blendMode = .add
                            self.fxLayer.addChild(s)

                            let angle = (CGFloat(k) / 18.0) * .pi * 2.0
                            let dist = CGFloat.random(in: 45...105)
                            let move = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist - 18, duration: 1.05)
                            move.timingFunction = AnimationTimings.quadOut
                            s.runSync(SKAction.sequence([SKAction.group([move, SKAction.fadeOut(withDuration: 1.05)]), .removeFromParent()]))
                        }
                    }
                }
            ]))
        }
    }
}
