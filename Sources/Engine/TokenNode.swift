import SpriteKit
import UIKit

/// Layered SpriteKit Token ("Soldier") node implementing the exact composition studied:
/// base/color/emblem body + periodic 1.0s specular shine + promoted crown badge (`token_top_king`) +
/// disabled dim state + bouncing movable arrow (`tokenArrowFx`) + near-home anticipation glow +
/// parabolic cell-by-cell hop (`0.135s quadOut`) + cosmetic trail + capture fly-back (`backIn` -> `bounceOut`).
@MainActor
public final class TokenNode: SKNode {
    public let owner: PlayerColor
    public let tokenIndex: Int
    private let baseSize: CGFloat

    private let selectRing = SKShapeNode()
    private let anticipationGlow = SKSpriteNode()
    private let bodySprite = SKSpriteNode()
    private let shineSprite = SKSpriteNode()
    private let crownBadge = SKSpriteNode()
    private let arrowIndicator = SKSpriteNode()
    private let jointBadge = SKLabelNode(fontNamed: "AvenirNext-Heavy")

    private var trailColor: UIColor?
    private let arrowKey = "tokenArrowBob"
    private let ringKey = "tokenSelectPulse"
    private let shineKey = "tokenShineLoop"
    private let anticipateKey = "tokenAnticipate"

    public init(owner: PlayerColor, tokenIndex: Int, skin: TokenSkinItem, trail: EffectCosmeticItem, cellSize: CGFloat) {
        self.owner = owner
        self.tokenIndex = tokenIndex
        self.baseSize = cellSize * 0.94
        self.trailColor = (trail.id == "trail_none") ? nil : trail.primaryColor.uiColor
        super.init()
        self.name = "token_\(owner.rawValue)_\(tokenIndex)"
        setupLayers(skin: skin)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupLayers(skin: TokenSkinItem) {
        let factory = ProceduralTextureFactory.shared

        // Selectable pulsing ring under token
        let ringR = baseSize * 0.56
        selectRing.path = CGPath(ellipseIn: CGRect(x: -ringR, y: -ringR * 0.85, width: ringR * 2, height: ringR * 1.7), transform: nil)
        selectRing.strokeColor = UIColor(red: 1.0, green: 0.88, blue: 0.28, alpha: 1.0)
        selectRing.fillColor = ThemeTokens.uiColor(for: owner).withAlphaComponent(0.24)
        selectRing.lineWidth = 3.0
        selectRing.isHidden = true
        selectRing.zPosition = 0
        addChild(selectRing)

        // Near-home anticipation glow (progress 51...56)
        anticipationGlow.texture = factory.softGlowTexture()
        anticipationGlow.size = CGSize(width: baseSize * 1.55, height: baseSize * 1.55)
        anticipationGlow.color = UIColor(red: 1.0, green: 0.86, blue: 0.30, alpha: 1.0)
        anticipationGlow.colorBlendFactor = 1.0
        anticipationGlow.blendMode = .add
        anticipationGlow.alpha = 0
        anticipationGlow.zPosition = 0.5
        addChild(anticipationGlow)

        // Primary layered pawn body
        bodySprite.texture = factory.tokenTexture(color: owner, skin: skin)
        bodySprite.size = CGSize(width: baseSize, height: baseSize)
        bodySprite.anchorPoint = CGPoint(x: 0.5, y: 0.22)
        bodySprite.zPosition = 1
        addChild(bodySprite)

        // Periodic specular shine highlight (tokenShine = 1.000s)
        shineSprite.texture = factory.softGlowTexture()
        shineSprite.size = CGSize(width: baseSize * 0.42, height: baseSize * 0.42)
        shineSprite.color = .white
        shineSprite.colorBlendFactor = 1.0
        shineSprite.blendMode = .add
        shineSprite.alpha = 0
        shineSprite.position = CGPoint(x: -baseSize * 0.18, y: baseSize * 0.50)
        shineSprite.zPosition = 2
        addChild(shineSprite)
        startPeriodicShine()

        // Promoted crown badge (`token_top_king`)
        crownBadge.texture = factory.crownBadgeTexture()
        crownBadge.size = CGSize(width: baseSize * 0.52, height: baseSize * 0.38)
        crownBadge.position = CGPoint(x: 0, y: baseSize * 0.88)
        crownBadge.isHidden = true
        crownBadge.zPosition = 3
        addChild(crownBadge)

        // Joint-block indicator badge ("2×")
        jointBadge.text = "2×"
        jointBadge.fontSize = max(9, baseSize * 0.26)
        jointBadge.fontColor = .white
        jointBadge.position = CGPoint(x: baseSize * 0.32, y: baseSize * 0.04)
        jointBadge.isHidden = true
        jointBadge.zPosition = 3.5
        addChild(jointBadge)

        // Bouncing arrow above movable tokens (`tokenArrowFx`)
        arrowIndicator.texture = factory.arrowPointerTexture()
        arrowIndicator.size = CGSize(width: baseSize * 0.56, height: baseSize * 0.56)
        arrowIndicator.position = CGPoint(x: 0, y: baseSize * 1.15)
        arrowIndicator.isHidden = true
        arrowIndicator.zPosition = 4
        addChild(arrowIndicator)
    }

    private func startPeriodicShine() {
        let wait = SKAction.wait(forDuration: Double.random(in: 2.8...5.2))
        let sweep = SKAction.group([
            SKAction.sequence([
                SKAction.fadeAlpha(to: 0.65, duration: AnimationTimings.tokenShine * 0.35),
                SKAction.fadeAlpha(to: 0.0, duration: AnimationTimings.tokenShine * 0.65)
            ]),
            SKAction.moveBy(x: baseSize * 0.38, y: -baseSize * 0.12, duration: AnimationTimings.tokenShine)
        ])
        let reset = SKAction.move(to: CGPoint(x: -baseSize * 0.18, y: baseSize * 0.50), duration: 0)
        shineSprite.run(SKAction.repeatForever(SKAction.sequence([wait, sweep, reset])), withKey: shineKey)
    }

    // MARK: - Visual State Updates

    public func setPromoted(_ promoted: Bool, animated: Bool = false) {
        let wasHidden = crownBadge.isHidden
        crownBadge.isHidden = !promoted
        if promoted && wasHidden && animated {
            crownBadge.setScale(0.1)
            let pop = SKAction.scale(to: 1.0, duration: 0.28)
            pop.timingFunction = AnimationTimings.backOut
            crownBadge.run(pop)
        }
    }

    public func setJointCount(_ count: Int) {
        if count >= 2 {
            jointBadge.text = "\(count)×"
            jointBadge.isHidden = false
        } else {
            jointBadge.isHidden = true
        }
    }

    public func setNearHomeAnticipation(_ active: Bool) {
        if active {
            guard anticipationGlow.action(forKey: anticipateKey) == nil else { return }
            let up = SKAction.fadeAlpha(to: 0.65, duration: 0.55)
            up.timingFunction = AnimationTimings.sineInOut
            let down = SKAction.fadeAlpha(to: 0.15, duration: 0.55)
            down.timingFunction = AnimationTimings.sineInOut
            anticipationGlow.run(SKAction.repeatForever(SKAction.sequence([up, down])), withKey: anticipateKey)
        } else {
            anticipationGlow.removeAction(forKey: anticipateKey)
            anticipationGlow.alpha = 0
        }
    }

    public func setSelectable(_ selectable: Bool, dimmed: Bool) {
        arrowIndicator.removeAction(forKey: arrowKey)
        selectRing.removeAction(forKey: ringKey)

        if selectable {
            bodySprite.alpha = 1.0
            bodySprite.colorBlendFactor = 0.0

            // Pop-in bouncing arrow (`tokenArrowFx` 0.100s + ±8pt sineInOut loop)
            arrowIndicator.isHidden = false
            arrowIndicator.position = CGPoint(x: 0, y: baseSize * 1.15)
            arrowIndicator.setScale(0.2)
            let pop = SKAction.scale(to: 1.0, duration: AnimationTimings.tokenArrowFx)
            pop.timingFunction = AnimationTimings.backOut
            let up = SKAction.moveBy(x: 0, y: 8, duration: AnimationTimings.tokenArrowBob * 0.5)
            up.timingFunction = AnimationTimings.sineInOut
            let down = SKAction.moveBy(x: 0, y: -8, duration: AnimationTimings.tokenArrowBob * 0.5)
            down.timingFunction = AnimationTimings.sineInOut
            arrowIndicator.run(SKAction.sequence([pop, SKAction.repeatForever(SKAction.sequence([up, down]))]), withKey: arrowKey)

            // Pulsing selection ring
            selectRing.isHidden = false
            selectRing.setScale(0.92)
            let rUp = SKAction.scale(to: 1.14, duration: 0.45)
            rUp.timingFunction = AnimationTimings.sineInOut
            let rDown = SKAction.scale(to: 0.92, duration: 0.45)
            rDown.timingFunction = AnimationTimings.sineInOut
            selectRing.run(SKAction.repeatForever(SKAction.sequence([rUp, rDown])), withKey: ringKey)
        } else {
            arrowIndicator.isHidden = true
            selectRing.isHidden = true
            bodySprite.alpha = dimmed ? 0.52 : 1.0
            bodySprite.color = .gray
            bodySprite.colorBlendFactor = dimmed ? 0.45 : 0.0
        }
    }

    // MARK: - Cell-by-Cell Parabolic Hop + Trail + Capture Return

    public func hop(to target: CGPoint, speed: Double, parentScene: SKScene?) async {
        let dur = AnimationTimings.tokenHopStep / speed

        // Optional cosmetic trail spark behind hop
        if let trailColor, let parentScene {
            let spark = SKSpriteNode(texture: ProceduralTextureFactory.shared.softGlowTexture())
            spark.size = CGSize(width: baseSize * 0.55, height: baseSize * 0.55)
            spark.color = trailColor
            spark.colorBlendFactor = 1.0
            spark.blendMode = .add
            spark.position = self.position
            spark.zPosition = self.zPosition - 1
            parentScene.addChild(spark)
            spark.runSync(SKAction.sequence([
                SKAction.group([SKAction.fadeOut(withDuration: 0.34 / speed), SKAction.scale(to: 0.25, duration: 0.34 / speed)]),
                .removeFromParent()
            ]))
        }

        let move = SKAction.move(to: target, duration: dur)
        move.timingFunction = AnimationTimings.quadOut

        let hopUp = SKAction.moveBy(x: 0, y: 12, duration: dur * 0.48)
        hopUp.timingFunction = AnimationTimings.quadOut
        let hopDown = SKAction.moveBy(x: 0, y: -12, duration: dur * 0.52)
        hopDown.timingFunction = AnimationTimings.sineInOut

        // Subtle squash-and-stretch on take-off & landing
        let stretch = SKAction.group([SKAction.scaleX(to: 0.90, duration: dur * 0.4), SKAction.scaleY(to: 1.12, duration: dur * 0.4)])
        let squash = SKAction.group([SKAction.scaleX(to: 1.08, duration: dur * 0.3), SKAction.scaleY(to: 0.92, duration: dur * 0.3)])
        let restore = SKAction.scale(to: 1.0, duration: dur * 0.3)

        bodySprite.runSync(SKAction.sequence([hopUp, hopDown]))
        bodySprite.runSync(SKAction.sequence([stretch, squash, restore]))
        await runAsync(move)
    }

    /// Victim captured fly-back animation (`backIn` launch -> `bounceOut` yard landing).
    public func flyBackCaptured(to yardPoint: CGPoint, speed: Double) async {
        let dur = AnimationTimings.captureReturn / speed
        let spin = SKAction.rotate(byAngle: .pi * 3.0, duration: dur)
        let move = SKAction.move(to: yardPoint, duration: dur)
        move.timingFunction = AnimationTimings.backIn
        let scaleSeq = SKAction.sequence([
            SKAction.scale(to: 0.45, duration: dur * 0.65),
            {
                let b = SKAction.scale(to: 1.0, duration: dur * 0.35)
                b.timingFunction = AnimationTimings.bounceOut
                return b
            }()
        ])
        await runAsync(SKAction.group([move, spin, scaleSeq]))
        zRotation = 0
        setScale(1.0)
    }
}
