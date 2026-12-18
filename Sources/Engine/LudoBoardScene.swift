import SpriteKit
import UIKit

/// 60/120 fps SpriteKit board scene hosting the data-driven 15x15 board, 16 layered tokens
/// with automatic multi-token stacking offsets, 4 corner DiceNodes, path highlights, touch hit-testing,
/// camera micro-shake, and synchronized async event playback.
@MainActor
public final class LudoBoardScene: SKScene {
    public var onDiceTapped: ((PlayerColor) -> Void)?
    public var onTokenTapped: ((PlayerColor, Int) -> Void)?

    private var config: MatchConfig
    private var boardNode = SKSpriteNode()
    private var boardFrameRect: CGRect = .zero
    private var playRect: CGRect = .zero
    private var cellSize: CGFloat = 20

    private var tokenNodes: [PlayerColor: [TokenNode]] = [:]
    private var diceNodes: [PlayerColor: DiceNode] = [:]
    private var fxManager: FXManager?
    private var activeSelectableOptions: [TokenMoveOption] = []
    private var currentSpeed: Double = 1.0

    public init(config: MatchConfig, size: CGSize) {
        self.config = config
        self.currentSpeed = config.speedMultiplier
        super.init(size: size)
        self.scaleMode = .resizeFill
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func updateSpeed(_ speed: Double) {
        self.currentSpeed = speed
    }

    public override func didMove(to view: SKView) {
        super.didMove(to: view)
        let theme = CosmeticsCatalog.boardTheme(config.boardThemeId)
        backgroundColor = theme.sceneBackdropBottom.uiColor
        fxManager = FXManager(scene: self)
        buildBoardAndActors()
    }

    public override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size.width > 50, size.height > 50 else { return }
        if !children.isEmpty {
            layoutBoardAndDice()
        }
    }

    private func buildBoardAndActors() {
        removeAllChildren()
        tokenNodes.removeAll()
        diceNodes.removeAll()

        let theme = CosmeticsCatalog.boardTheme(config.boardThemeId)

        // Subtle backdrop gradient node
        let bg = SKSpriteNode(color: theme.sceneBackdropTop.uiColor, size: size)
        bg.position = CGPoint(x: size.width / 2, y: size.height / 2)
        bg.zPosition = -10
        bg.name = "backdrop"
        addChild(bg)

        // Board sprite
        boardNode = SKSpriteNode(texture: ProceduralTextureFactory.shared.boardTexture(theme: theme))
        boardNode.zPosition = 1
        addChild(boardNode)

        fxManager = FXManager(scene: self)
        layoutBoardAndDice()

        // Create tokens & dice for every seated player
        for seat in config.seats {
            let tSkin = CosmeticsCatalog.tokenSkin(seat.tokenSkinId)
            let trail = CosmeticsCatalog.trail(seat.trailId)
            var list: [TokenNode] = []
            for idx in 0..<4 {
                let node = TokenNode(owner: seat.color, tokenIndex: idx, skin: tSkin, trail: trail, cellSize: cellSize)
                node.position = scenePoint(for: BoardGeometry.yardSlots(for: seat.color)[idx])
                node.zPosition = 20
                addChild(node)
                list.append(node)
            }
            tokenNodes[seat.color] = list

            let dSkin = CosmeticsCatalog.diceSkin(seat.diceSkinId)
            let dAura = CosmeticsCatalog.diceAura(seat.diceAuraId)
            let die = DiceNode(color: seat.color, skin: dSkin, aura: dAura, size: max(54, min(68, cellSize * 2.55)))
            die.position = dicePosition(for: seat.color)
            die.zPosition = 40
            addChild(die)
            diceNodes[seat.color] = die
        }

        // Play measured startingGameAnim (0.667s) + entry flair (1.000s)
        boardNode.setScale(0.92)
        boardNode.alpha = 0.0
        let appear = SKAction.group([
            {
                let s = SKAction.scale(to: 1.0, duration: AnimationTimings.startingGame)
                s.timingFunction = AnimationTimings.backOut
                return s
            }(),
            SKAction.fadeIn(withDuration: AnimationTimings.startingGame * 0.7)
        ])
        boardNode.run(appear)

        if let humanSeat = config.seats.first(where: \.isHuman) {
            let entryFx = CosmeticsCatalog.entryEffect(humanSeat.entryFxId)
            fxManager?.playEntryEffect(at: CGPoint(x: size.width / 2, y: size.height / 2), cosmetic: entryFx)
        }
    }

    private func layoutBoardAndDice() {
        if let bg = childNode(withName: "backdrop") as? SKSpriteNode {
            bg.size = size
            bg.position = CGPoint(x: size.width / 2, y: size.height / 2)
        }
        // Leave vertical breathing room above & below board for corner dice trays & Liquid Glass HUD
        let maxBoardW = size.width - 16
        let maxBoardH = size.height - 172
        let side = max(240, min(maxBoardW, maxBoardH))

        boardFrameRect = CGRect(
            x: (size.width - side) / 2.0,
            y: (size.height - side) / 2.0,
            width: side,
            height: side
        )
        boardNode.size = CGSize(width: side, height: side)
        boardNode.position = CGPoint(x: boardFrameRect.midX, y: boardFrameRect.midY)

        // Match exact inset ratio used in ProceduralTextureFactory (playPad = 0.034)
        let pad = side * 0.034
        playRect = boardFrameRect.insetBy(dx: pad, dy: pad)
        cellSize = playRect.width / 15.0

        for (color, die) in diceNodes {
            die.position = dicePosition(for: color)
        }
    }

    private func dicePosition(for color: PlayerColor) -> CGPoint {
        let marginX: CGFloat = min(56, boardFrameRect.width * 0.16)
        let offsetY: CGFloat = 48
        switch color {
        case .red:    return CGPoint(x: boardFrameRect.minX + marginX, y: max(46, boardFrameRect.minY - offsetY))
        case .blue:   return CGPoint(x: boardFrameRect.maxX - marginX, y: max(46, boardFrameRect.minY - offsetY))
        case .green:  return CGPoint(x: boardFrameRect.minX + marginX, y: min(size.height - 46, boardFrameRect.maxY + offsetY))
        case .yellow: return CGPoint(x: boardFrameRect.maxX - marginX, y: min(size.height - 46, boardFrameRect.maxY + offsetY))
        }
    }

    public func scenePoint(for grid: GridPoint) -> CGPoint {
        CGPoint(
            x: playRect.minX + CGFloat(grid.col + 0.5) * cellSize,
            y: playRect.minY + CGFloat(grid.row + 0.5) * cellSize
        )
    }

    // MARK: - Sync & Stacking Layout

    public func syncTokens(from engine: LudoEngine, animated: Bool = false) {
        // Group non-yard, non-home tokens by rounded grid cell so overlapping tokens stack neatly
        var cellGroups: [String: [TokenState]] = [:]
        for color in engine.players {
            for token in (engine.tokens[color] ?? []) {
                let gp = BoardGeometry.gridPoint(for: color, tokenIndex: token.index, progress: token.progress)
                if token.isInYard || token.isHome {
                    if let node = tokenNodes[color]?[token.index] {
                        let pt = scenePoint(for: gp)
                        let scale: CGFloat = token.isHome ? 0.68 : 1.0
                        if animated {
                            node.run(SKAction.group([SKAction.move(to: pt, duration: 0.16), SKAction.scale(to: scale, duration: 0.16)]))
                        } else {
                            node.position = pt
                            node.setScale(scale)
                        }
                        node.setPromoted(token.isPromoted)
                        node.setJointCount(0)
                        node.setNearHomeAnticipation(false)
                        node.zPosition = token.isHome ? 15 : 22
                    }
                } else {
                    let key = "\(Int(gp.col.rounded()))_\(Int(gp.row.rounded()))"
                    cellGroups[key, default: []].append(token)
                }
            }
        }

        for (_, group) in cellGroups {
            let count = group.count
            let scale: CGFloat = count == 1 ? 1.0 : (count == 2 ? 0.80 : 0.68)
            let offsets = stackOffsets(count: count, radius: cellSize * 0.24)

            // Check friendly joint-block counts on this cell
            var colorCounts: [PlayerColor: Int] = [:]
            for t in group { colorCounts[t.color, default: 0] += 1 }

            for (i, token) in group.enumerated() {
                guard let node = tokenNodes[token.color]?[token.index] else { continue }
                let gp = BoardGeometry.gridPoint(for: token.color, tokenIndex: token.index, progress: token.progress)
                let basePt = scenePoint(for: gp)
                let off = offsets[min(i, offsets.count - 1)]
                let pt = CGPoint(x: basePt.x + off.x, y: basePt.y + off.y)
                if animated {
                    node.run(SKAction.group([SKAction.move(to: pt, duration: 0.14), SKAction.scale(to: scale, duration: 0.14)]))
                } else {
                    node.position = pt
                    node.setScale(scale)
                }
                node.setPromoted(token.isPromoted)
                let sameCount = colorCounts[token.color] ?? 1
                node.setJointCount(engine.rules.jointTokenAllowed && sameCount >= 2 ? sameCount : 0)
                node.setNearHomeAnticipation(token.progress >= 52 && token.progress <= 56)
                node.zPosition = 24 + CGFloat(i)
            }
        }
    }

    private func stackOffsets(count: Int, radius: CGFloat) -> [CGPoint] {
        switch count {
        case 1: return [.zero]
        case 2: return [CGPoint(x: -radius, y: 0), CGPoint(x: radius, y: 0)]
        case 3: return [CGPoint(x: -radius, y: -radius * 0.5), CGPoint(x: radius, y: -radius * 0.5), CGPoint(x: 0, y: radius * 0.7)]
        default: return [
            CGPoint(x: -radius, y: radius * 0.6), CGPoint(x: radius, y: radius * 0.6),
            CGPoint(x: -radius, y: -radius * 0.6), CGPoint(x: radius, y: -radius * 0.6)
        ]
        }
    }

    // MARK: - Turn & Selection Affordances

    public func setActiveTurn(color: PlayerColor) {
        for (c, die) in diceNodes {
            if c == color {
                die.setActive(speed: currentSpeed)
            } else {
                die.setInactive(animated: true, speed: currentSpeed)
            }
        }
    }

    public func highlightSelectableOptions(_ options: [TokenMoveOption], activeOwner: PlayerColor) {
        activeSelectableOptions = options
        let selectableIndices = Set(options.map(\.tokenIndex))

        for (color, nodes) in tokenNodes {
            for node in nodes {
                if color == activeOwner {
                    let canMove = selectableIndices.contains(node.tokenIndex)
                    node.setSelectable(canMove, dimmed: !options.isEmpty && !canMove)
                    if canMove { node.zPosition = 55 }
                } else {
                    node.setSelectable(false, dimmed: false)
                }
            }
        }

        // Preview path for the first option (or single auto-preview)
        if let first = options.first {
            let pts = first.pathProgress.map { scenePoint(for: BoardGeometry.gridPoint(for: first.tokenOwner, tokenIndex: first.tokenIndex, progress: $0)) }
            if let last = pts.last {
                fxManager?.showPathHighlights(points: pts, landingPoint: last, color: first.tokenOwner, isCapture: !first.captures.isEmpty, cellSize: cellSize)
            }
        } else {
            fxManager?.clearHighlights()
        }
    }

    public func clearSelectionHighlights() {
        activeSelectableOptions = []
        fxManager?.clearHighlights()
        for (_, nodes) in tokenNodes {
            for node in nodes {
                node.setSelectable(false, dimmed: false)
            }
        }
    }

    // MARK: - Event Playback (Synchronized SpriteKit + Audio + Haptics)

    public func animateDiceRoll(color: PlayerColor, value: Int) async {
        SoundBank.shared.play(.diceRoll)
        HapticsEngine.shared.diceRollStart()
        await diceNodes[color]?.playRoll(to: value, speed: currentSpeed)
        SoundBank.shared.play(value == 6 ? .diceSix : .dicePop)
        HapticsEngine.shared.diceLand(isSix: value == 6)
        if value == 6 {
            microShakeBoard(intensity: 4.5)
        }
    }

    public func animateUndo(color: PlayerColor) async {
        clearSelectionHighlights()
        SoundBank.shared.play(.undoRewind)
        await diceNodes[color]?.playUndoRewind(speed: currentSpeed)
    }

    public func animateEvents(_ events: [GameEvent], engine: LudoEngine) async {
        clearSelectionHighlights()

        for event in events {
            switch event {
            case let .tokenMoved(owner, tokenIndex, _, _, path, pairedIndex):
                guard let primary = tokenNodes[owner]?[tokenIndex] else { continue }
                let partner = pairedIndex.flatMap { tokenNodes[owner]?[$0] }
                primary.zPosition = 65
                partner?.zPosition = 64

                for (stepIdx, prog) in path.enumerated() {
                    let pt = scenePoint(for: BoardGeometry.gridPoint(for: owner, tokenIndex: tokenIndex, progress: prog))
                    SoundBank.shared.play(.tokenMove, stepPitchIndex: stepIdx)
                    HapticsEngine.shared.tokenHop()
                    if let partner {
                        let p2 = CGPoint(x: pt.x + cellSize * 0.22, y: pt.y)
                        async let a: Void = primary.hop(to: CGPoint(x: pt.x - cellSize * 0.22, y: pt.y), speed: currentSpeed, parentScene: self)
                        async let b: Void = partner.hop(to: p2, speed: currentSpeed, parentScene: self)
                        _ = await (a, b)
                    } else {
                        await primary.hop(to: pt, speed: currentSpeed, parentScene: self)
                    }
                }

            case let .tokenCaptured(attacker, victim, victimIndex, trackIndex):
                let seat = config.seats.first { $0.color == attacker }
                let killCosmetic = CosmeticsCatalog.killEffect(seat?.killFxId ?? "kill_shockwave")
                let hitPt = scenePoint(for: BoardGeometry.outerTrack[trackIndex])

                SoundBank.shared.play(.captureImpact)
                HapticsEngine.shared.capture()
                microShakeBoard(intensity: 7.5)
                fxManager?.playKillEffect(at: hitPt, cosmetic: killCosmetic, speed: currentSpeed)

                if let victimNode = tokenNodes[victim]?[victimIndex] {
                    let yardPt = scenePoint(for: BoardGeometry.yardSlots(for: victim)[victimIndex])
                    await victimNode.flyBackCaptured(to: yardPt, speed: currentSpeed)
                }

            case let .tokenLandedSafe(owner, _, trackIndex):
                let seat = config.seats.first { $0.color == owner }
                let safeCosmetic = CosmeticsCatalog.safeEffect(seat?.safeFxId ?? "safe_shield")
                let pt = scenePoint(for: BoardGeometry.outerTrack[trackIndex])
                SoundBank.shared.play(.safeShield)
                HapticsEngine.shared.safeLand()
                fxManager?.playSafeEffect(at: pt, cosmetic: safeCosmetic, speed: currentSpeed)

            case let .tokenReachedHome(owner, tokenIndex):
                let pt = scenePoint(for: BoardGeometry.homeSpot(for: owner, tokenIndex: tokenIndex))
                SoundBank.shared.play(.homeReach)
                HapticsEngine.shared.homeReach()
                fxManager?.playHomeEffect(at: pt, color: owner, speed: currentSpeed)

            case .matchFinished:
                SoundBank.shared.play(.celebrateWin)
                HapticsEngine.shared.winCelebration()
                fxManager?.playWinCelebration(in: frame)

            default:
                break
            }
        }

        syncTokens(from: engine, animated: true)
    }

    private func microShakeBoard(intensity: CGFloat) {
        let origin = CGPoint(x: boardFrameRect.midX, y: boardFrameRect.midY)
        let s1 = SKAction.moveBy(x: intensity, y: -intensity * 0.6, duration: 0.035)
        let s2 = SKAction.moveBy(x: -intensity * 2, y: intensity * 1.2, duration: 0.045)
        let s3 = SKAction.move(to: origin, duration: 0.045)
        boardNode.run(SKAction.sequence([s1, s2, s3]))
    }

    // MARK: - Touch Handling (Generous >=44pt Hit Zones)

    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        // 1. Check dice tap first (generous 48pt radius)
        for (color, die) in diceNodes {
            let dist = hypot(location.x - die.position.x, location.y - die.position.y)
            if dist <= max(44, cellSize * 1.8) {
                onDiceTapped?(color)
                return
            }
        }

        // 2. Check selectable tokens (pick nearest within generous 38pt touch radius)
        var bestMatch: (PlayerColor, Int, CGFloat)? = nil
        for opt in activeSelectableOptions {
            guard let node = tokenNodes[opt.tokenOwner]?[opt.tokenIndex] else { continue }
            let d = hypot(location.x - node.position.x, location.y - node.position.y)
            if d <= max(36, cellSize * 1.55) {
                if bestMatch == nil || d < bestMatch!.2 {
                    bestMatch = (opt.tokenOwner, opt.tokenIndex, d)
                }
            }
        }
        if let match = bestMatch {
            onTokenTapped?(match.0, match.1)
        }
    }
}
