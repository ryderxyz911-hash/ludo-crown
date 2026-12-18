import SpriteKit
import UIKit

/// 4-layer SpriteKit Dice node mirroring the exact hierarchy measured in our study pack:
/// `diceBackAura` -> `diceSprite` -> `diceFrontAura` -> `extraDiceRollFx`.
/// Implements measured 60 fps clips: diceActive (0.083s), diceInactive (0.167s),
/// playerTurnNudge (0.333s), diceDisable (0.433s), diceRollFront (0.600s),
/// diceRollSixFront (1.400s), extraDiceRollFx (0.433s), and undoAnim (0.917s).
@MainActor
public final class DiceNode: SKNode {
    public let color: PlayerColor
    public private(set) var skin: DiceSkinItem
    public private(set) var aura: DiceAuraItem
    private let dieSize: CGFloat

    // 4-Layer Stack
    private let backAuraNode = SKSpriteNode()
    private let backRingNode = SKShapeNode()
    private let diceSprite = SKSpriteNode()
    private let frontAuraContainer = SKNode()
    private let extraRollFxContainer = SKNode()
    private let trayFrame = SKShapeNode()

    private let nudgeKey = "playerTurnNudgeLoop"
    private let activePulseKey = "diceActivePulse"
    private let idleBackKey = "diceIdleBackLoop"

    public init(color: PlayerColor, skin: DiceSkinItem, aura: DiceAuraItem, size: CGFloat = 68) {
        self.color = color
        self.skin = skin
        self.aura = aura
        self.dieSize = size
        super.init()
        self.name = "dice_\(color.rawValue)"
        setupLayers()
        setIdleReady()
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupLayers() {
        let factory = ProceduralTextureFactory.shared

        // 0. Subtle player-colored tray halo
        let trayRect = CGRect(x: -dieSize * 0.64, y: -dieSize * 0.64, width: dieSize * 1.28, height: dieSize * 1.28)
        trayFrame.path = UIBezierPath(roundedRect: trayRect, cornerRadius: dieSize * 0.28).cgPath
        trayFrame.fillColor = ThemeTokens.uiColor(for: color).withAlphaComponent(0.24)
        trayFrame.strokeColor = ThemeTokens.uiColor(for: color).withAlphaComponent(0.75)
        trayFrame.lineWidth = 2.5
        trayFrame.zPosition = 0
        addChild(trayFrame)

        // 1. diceAnimBack — continuous aura behind die
        backAuraNode.texture = factory.softGlowTexture()
        backAuraNode.size = CGSize(width: dieSize * 1.85, height: dieSize * 1.85)
        backAuraNode.color = aura.primaryColor.uiColor
        backAuraNode.colorBlendFactor = 1.0
        backAuraNode.blendMode = .add
        backAuraNode.alpha = 0.0
        backAuraNode.zPosition = 1
        addChild(backAuraNode)

        backRingNode.path = CGPath(ellipseIn: CGRect(x: -dieSize * 0.68, y: -dieSize * 0.68, width: dieSize * 1.36, height: dieSize * 1.36), transform: nil)
        backRingNode.strokeColor = aura.secondaryColor.uiColor
        backRingNode.fillColor = .clear
        backRingNode.lineWidth = 2.0
        backRingNode.alpha = 0.0
        backRingNode.zPosition = 1.5
        addChild(backRingNode)

        // 2. dice1 — primary flat/tumble sprite
        diceSprite.texture = factory.diceFaceTexture(value: 0, skin: skin)
        diceSprite.size = CGSize(width: dieSize, height: dieSize)
        diceSprite.zPosition = 2
        addChild(diceSprite)

        // 3. diceAnimFront — burst over die on roll / six
        frontAuraContainer.zPosition = 3
        addChild(frontAuraContainer)

        // 4. extraDiceRollFx — bonus glow rings on 6
        extraRollFxContainer.zPosition = 4
        addChild(extraRollFxContainer)
    }

    public func applyCosmetics(skin: DiceSkinItem, aura: DiceAuraItem) {
        self.skin = skin
        self.aura = aura
        backAuraNode.color = aura.primaryColor.uiColor
        backRingNode.strokeColor = aura.secondaryColor.uiColor
        diceSprite.texture = ProceduralTextureFactory.shared.diceFaceTexture(value: 0, skin: skin)
    }

    public func setIdleReady() {
        diceSprite.texture = ProceduralTextureFactory.shared.diceFaceTexture(value: 0, skin: skin)
        setInactive(animated: false)
    }

    // MARK: - State Clips (Measured Timings)

    public func setActive(speed: Double = 1.0) {
        removeAction(forKey: nudgeKey)
        diceSprite.removeAction(forKey: activePulseKey)
        backAuraNode.removeAction(forKey: idleBackKey)

        let dur = AnimationTimings.diceActive / speed
        let pop = SKAction.scale(to: 1.08, duration: dur)
        pop.timingFunction = AnimationTimings.backOut
        let settle = SKAction.scale(to: 1.0, duration: dur)
        diceSprite.run(SKAction.sequence([pop, settle]))
        diceSprite.alpha = 1.0
        trayFrame.alpha = 1.0

        // Gentle breathing pulse (sineInOut)
        let up = SKAction.scale(to: 1.06, duration: 0.55 / speed)
        up.timingFunction = AnimationTimings.sineInOut
        let down = SKAction.scale(to: 0.99, duration: 0.55 / speed)
        down.timingFunction = AnimationTimings.sineInOut
        diceSprite.run(SKAction.repeatForever(SKAction.sequence([up, down])), withKey: activePulseKey)

        // Start diceIdleBack aura loop behind die
        let cycle = max(0.8, aura.idleCycleSeconds) / speed
        backAuraNode.alpha = 0.55
        let glowUp = SKAction.group([
            SKAction.scale(to: 1.16, duration: cycle * 0.5),
            SKAction.fadeAlpha(to: 0.78, duration: cycle * 0.5)
        ])
        glowUp.timingFunction = AnimationTimings.sineInOut
        let glowDown = SKAction.group([
            SKAction.scale(to: 0.94, duration: cycle * 0.5),
            SKAction.fadeAlpha(to: 0.35, duration: cycle * 0.5)
        ])
        glowDown.timingFunction = AnimationTimings.sineInOut
        backAuraNode.run(SKAction.repeatForever(SKAction.sequence([glowUp, glowDown])), withKey: idleBackKey)

        // Schedule playerTurnNudge after 3s idle (0.333s shake)
        let wait = SKAction.wait(forDuration: AnimationTimings.playerIdleBeforeNudge)
        let nudgeStep = AnimationTimings.playerTurnNudge / 4.0
        let wiggle = SKAction.sequence([
            SKAction.rotate(byAngle: 0.09, duration: nudgeStep),
            SKAction.rotate(byAngle: -0.18, duration: nudgeStep),
            SKAction.rotate(byAngle: 0.16, duration: nudgeStep),
            SKAction.rotate(toAngle: 0, duration: nudgeStep)
        ])
        run(SKAction.repeatForever(SKAction.sequence([wait, SKAction.run { [weak self] in
            Task { @MainActor [weak self] in
                self?.diceSprite.runSync(wiggle)
            }
        }])), withKey: nudgeKey)
    }

    public func setInactive(animated: Bool = true, speed: Double = 1.0) {
        removeAction(forKey: nudgeKey)
        diceSprite.removeAction(forKey: activePulseKey)
        backAuraNode.removeAction(forKey: idleBackKey)
        let dur = animated ? (AnimationTimings.diceInactive / speed) : 0.0
        diceSprite.run(SKAction.group([
            SKAction.scale(to: 0.88, duration: dur),
            SKAction.rotate(toAngle: 0, duration: dur),
            SKAction.fadeAlpha(to: 0.62, duration: dur)
        ]))
        backAuraNode.run(SKAction.fadeAlpha(to: 0.0, duration: dur))
        trayFrame.run(SKAction.fadeAlpha(to: 0.45, duration: dur))
    }

    public func setDisabled(speed: Double = 1.0) {
        removeAction(forKey: nudgeKey)
        diceSprite.removeAction(forKey: activePulseKey)
        let dur = AnimationTimings.diceDisable / speed
        diceSprite.run(SKAction.group([
            SKAction.fadeAlpha(to: 0.38, duration: dur),
            SKAction.scale(to: 0.84, duration: dur)
        ]))
        backAuraNode.run(SKAction.fadeAlpha(to: 0.0, duration: dur))
    }

    // MARK: - Roll Sequence (6-Frame 3D Tumble + BackOut Result Pop + Aura Front)

    public func playRoll(to value: Int, speed: Double = 1.0) async {
        removeAction(forKey: nudgeKey)
        diceSprite.removeAction(forKey: activePulseKey)

        let factory = ProceduralTextureFactory.shared
        let tumbleFrames = factory.diceTumbleFrames(skin: skin)
        let rollDur = 0.50 / speed
        let frameDur = rollDur / Double(tumbleFrames.count * 2)

        // Start roll front aura (0.600s) over die
        spawnFrontAura(isSix: false, speed: speed)

        // 1. Tumble cycle + upward arc lift
        let seqFrames = tumbleFrames + tumbleFrames.reversed()
        let animateFrames = SKAction.animate(with: seqFrames, timePerFrame: frameDur, resize: false, restore: false)
        let liftUp = SKAction.moveBy(x: 0, y: 14, duration: rollDur * 0.48)
        liftUp.timingFunction = AnimationTimings.quadOut
        let dropDown = SKAction.moveBy(x: 0, y: -14, duration: rollDur * 0.52)
        dropDown.timingFunction = AnimationTimings.sineInOut
        let scalePop = SKAction.sequence([
            SKAction.scale(to: 1.18, duration: rollDur * 0.45),
            SKAction.scale(to: 0.96, duration: rollDur * 0.55)
        ])

        await diceSprite.runAsync(SKAction.group([animateFrames, SKAction.sequence([liftUp, dropDown]), scalePop]))

        // 2. Snap to flat result face with backOut pop
        diceSprite.texture = factory.diceFaceTexture(value: value, skin: skin)
        diceSprite.zRotation = 0
        diceSprite.setScale(0.76)

        let popTarget: CGFloat = (value == 6) ? 1.20 : 1.06
        let landPop = SKAction.scale(to: popTarget, duration: 0.16 / speed)
        landPop.timingFunction = AnimationTimings.backOut
        let settle = SKAction.scale(to: 1.0, duration: 0.10 / speed)

        if value == 6 {
            spawnFrontAura(isSix: true, speed: speed)
            spawnExtraRollFx(speed: speed)
        }

        await diceSprite.runAsync(SKAction.sequence([landPop, settle]))
    }

    /// Rewind animation matching `undoAnim` (0.917s scaled by speed).
    public func playUndoRewind(speed: Double = 1.0) async {
        let dur = (AnimationTimings.undoAnim * 0.55) / speed
        let spin = SKAction.rotate(byAngle: -.pi * 2.0, duration: dur)
        spin.timingFunction = AnimationTimings.backIn
        let shrink = SKAction.scale(to: 0.72, duration: dur * 0.5)
        let grow = SKAction.scale(to: 1.0, duration: dur * 0.5)
        grow.timingFunction = AnimationTimings.backOut
        await diceSprite.runAsync(SKAction.group([spin, SKAction.sequence([shrink, grow])]))
        diceSprite.texture = ProceduralTextureFactory.shared.diceFaceTexture(value: 0, skin: skin)
        diceSprite.zRotation = 0
        setActive(speed: speed)
    }

    // MARK: - Layered Aura & Six Bonus FX

    private func spawnFrontAura(isSix: Bool, speed: Double) {
        let dur = (isSix ? AnimationTimings.diceRollSixFront : AnimationTimings.diceRollFront) / speed
        let glowTex = ProceduralTextureFactory.shared.softGlowTexture()
        let starTex = ProceduralTextureFactory.shared.starTexture()

        // Expanding energy ring
        let ring = SKShapeNode(circleOfRadius: dieSize * 0.45)
        ring.strokeColor = isSix ? aura.secondaryColor.uiColor : aura.primaryColor.uiColor
        ring.fillColor = .clear
        ring.lineWidth = isSix ? 4.5 : 2.5
        ring.blendMode = .add
        frontAuraContainer.addChild(ring)

        let expand = SKAction.scale(to: isSix ? 2.45 : 1.65, duration: dur * 0.55)
        expand.timingFunction = AnimationTimings.quadOut
        let fade = SKAction.fadeOut(withDuration: dur * 0.55)
        ring.run(SKAction.sequence([SKAction.group([expand, fade]), .removeFromParent()]))

        // Sparkle particles matching aura colors
        let sparkCount = isSix ? 16 : 7
        for i in 0..<sparkCount {
            let p = SKSpriteNode(texture: isSix && i % 2 == 0 ? starTex : glowTex)
            let pSize: CGFloat = isSix ? CGFloat.random(in: 10...20) : CGFloat.random(in: 8...14)
            p.size = CGSize(width: pSize, height: pSize)
            p.color = (i % 2 == 0) ? aura.primaryColor.uiColor : aura.secondaryColor.uiColor
            p.colorBlendFactor = 1.0
            p.blendMode = .add
            frontAuraContainer.addChild(p)

            let angle = (CGFloat(i) / CGFloat(sparkCount)) * .pi * 2.0 + CGFloat.random(in: -0.2...0.2)
            let dist = dieSize * (isSix ? CGFloat.random(in: 0.75...1.35) : CGFloat.random(in: 0.45...0.85))
            let move = SKAction.move(to: CGPoint(x: cos(angle) * dist, y: sin(angle) * dist), duration: dur * 0.65)
            move.timingFunction = AnimationTimings.quadOut
            let fadeP = SKAction.sequence([SKAction.wait(forDuration: dur * 0.25), SKAction.fadeOut(withDuration: dur * 0.40)])
            p.run(SKAction.sequence([SKAction.group([move, fadeP, SKAction.rotate(byAngle: .pi, duration: dur * 0.65)]), .removeFromParent()]))
        }
    }

    private func spawnExtraRollFx(speed: Double) {
        let dur = AnimationTimings.extraDiceRollFx / speed
        let badge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        badge.text = "6! +1 ROLL"
        badge.fontSize = 14
        badge.fontColor = UIColor(red: 1.0, green: 0.90, blue: 0.34, alpha: 1)
        badge.position = CGPoint(x: 0, y: dieSize * 0.56)
        badge.setScale(0.2)
        extraRollFxContainer.addChild(badge)

        let pop = SKAction.scale(to: 1.08, duration: AnimationTimings.extraDicePop / speed)
        pop.timingFunction = AnimationTimings.backOut
        let rise = SKAction.moveBy(x: 0, y: 18, duration: dur + 0.35 / speed)
        let fade = SKAction.sequence([SKAction.wait(forDuration: dur), SKAction.fadeOut(withDuration: 0.35 / speed)])
        badge.run(SKAction.sequence([SKAction.group([pop, rise, fade]), .removeFromParent()]))
    }
}

extension SKNode {
    @MainActor
    func runSync(_ action: SKAction) {
        self.run(action)
    }

    @MainActor
    func runAsync(_ action: SKAction) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            self.run(action) {
                Task { @MainActor in
                    continuation.resume()
                }
            }
        }
    }
}
