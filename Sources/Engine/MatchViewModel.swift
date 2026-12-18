import Foundation
import Observation
import SpriteKit

public struct FloatingEmoteBubble: Identifiable, Equatable, Sendable {
    public let id = UUID()
    public let color: PlayerColor
    public let text: String
}

/// Main-actor coordinator connecting LudoEngine, LudoBotAI, LudoBoardScene, SoundBank,
/// HapticsEngine, Turn Timer, Missed-Turn Auto-Play, Undo Roll, Quick-Chat Taunts, and Settlement.
@MainActor
@Observable
public final class MatchViewModel {
    public let config: MatchConfig
    public let engine: LudoEngine
    public let scene: LudoBoardScene
    private let profileStore: PlayerProfileStore

    public private(set) var currentPlayer: PlayerColor
    public private(set) var phase: GamePhase
    public private(set) var lastDiceValue: Int? = nil
    public private(set) var legalOptions: [TokenMoveOption] = []
    public private(set) var statusBanner: String = ""
    public private(set) var isAnimating: Bool = false
    public private(set) var timerRemaining: Double = 0
    public private(set) var timerTotal: Double = 0
    public private(set) var activeEmotes: [PlayerColor: FloatingEmoteBubble] = [:]
    public private(set) var settlement: PlayerProfileStore.MatchSettlement? = nil
    public private(set) var finalRankings: [PlayerColor] = []
    public private(set) var showResultSheet: Bool = false
    public var speedMultiplier: Double

    private var timerTask: Task<Void, Never>?
    private var botTask: Task<Void, Never>?
    private var lastSecondTicked: Int = -1
    private var isDismissed: Bool = false

    public var currentSeat: PlayerSeat {
        config.seats.first { $0.color == currentPlayer } ?? config.seats[0]
    }

    public var canHumanRoll: Bool {
        !isAnimating && phase == .roll && currentSeat.isHuman
    }

    public var canHumanUndo: Bool {
        !isAnimating && currentSeat.isHuman && engine.canUndoCurrentRoll
    }

    public var remainingUndosForCurrentPlayer: Int {
        engine.remainingUndos(for: currentPlayer)
    }

    public init(config: MatchConfig, profileStore: PlayerProfileStore) {
        self.config = config
        self.profileStore = profileStore
        self.engine = LudoEngine(config: config)
        self.scene = LudoBoardScene(config: config, size: CGSize(width: 400, height: 640))
        self.currentPlayer = engine.currentPlayer
        self.phase = engine.phase
        self.speedMultiplier = config.speedMultiplier

        SoundBank.shared.isEnabled = profileStore.profile.settings.sfxEnabled
        HapticsEngine.shared.isEnabled = profileStore.profile.settings.hapticsEnabled
        HapticsEngine.shared.prepare()

        scene.onDiceTapped = { [weak self] tappedColor in
            guard let self else { return }
            if tappedColor == self.currentPlayer && self.canHumanRoll {
                self.triggerRoll()
            }
        }
        scene.onTokenTapped = { [weak self] owner, idx in
            guard let self else { return }
            self.handleHumanTokenTap(owner: owner, tokenIndex: idx)
        }

        // Deduct entry stake for non-Pass&Play matches
        if config.mode != .passAndPlay {
            profileStore.deductStakeIfApplicable(config.stakeCoins)
        }
    }

    public func startMatch() {
        syncPublishedState()
        scene.setActiveTurn(color: currentPlayer)
        SoundBank.shared.play(currentSeat.isHuman ? .myTurn : .oppTurn)
        statusBanner = "\(currentSeat.name)'s Turn"
        beginTurnTimerOrBot()
    }

    public func tearDown() {
        isDismissed = true
        timerTask?.cancel()
        botTask?.cancel()
    }

    public func cycleSpeed() {
        let next: Double
        if speedMultiplier < 1.25 { next = 1.5 }
        else if speedMultiplier < 1.75 { next = 2.0 }
        else { next = 1.0 }
        speedMultiplier = next
        profileStore.profile.settings.speedMultiplier = next
        scene.updateSpeed(next)
        SoundBank.shared.play(.uiClick)
    }

    // MARK: - Rolling & Moving

    public func triggerRoll() {
        guard !isAnimating, phase == .roll, !isDismissed else { return }
        timerTask?.cancel()
        botTask?.cancel()
        isAnimating = true

        let rollingColor = currentPlayer
        let result = engine.rollDice()

        Task { @MainActor in
            await scene.animateDiceRoll(color: rollingColor, value: result.value)
            guard !isDismissed else { return }

            lastDiceValue = result.value

            if result.events.contains(.threeSixesForfeit(color: rollingColor)) {
                statusBanner = "Three 6s — Turn Forfeited!"
                HapticsEngine.shared.warning()
                try? await Task.sleep(for: .milliseconds(Int(550 / speedMultiplier)))
                finishTurnTransition()
                return
            }

            if result.options.isEmpty {
                statusBanner = "No Legal Moves"
                try? await Task.sleep(for: .milliseconds(Int(420 / speedMultiplier)))
                finishTurnTransition()
                return
            }

            syncPublishedState()
            let owner = engine.activeTokenOwner(for: rollingColor)
            scene.highlightSelectableOptions(result.options, activeOwner: owner)
            isAnimating = false

            // Auto-move single distinct token if enabled & human (or if bot)
            let distinctTokens = Set(result.options.map(\.tokenIndex))
            if currentSeat.isHuman {
                if config.rules.autoMoveSingleOption && result.options.count == 1 {
                    try? await Task.sleep(for: .milliseconds(Int(220 / speedMultiplier)))
                    if !isDismissed && phase == .move && !isAnimating {
                        executeMove(result.options[0])
                    }
                } else {
                    statusBanner = distinctTokens.count == 1 ? "Choose Single or Joint Move" : "Tap a Highlighted Soldier"
                    startTurnTimer()
                }
            } else {
                scheduleBotMove(options: result.options)
            }
        }
    }

    public func handleHumanTokenTap(owner: PlayerColor, tokenIndex: Int) {
        guard !isAnimating, phase == .move, currentSeat.isHuman else { return }
        let matching = legalOptions.filter { $0.tokenOwner == owner && $0.tokenIndex == tokenIndex }
        guard let pick = matching.first else { return }
        executeMove(pick)
    }

    public func executeMove(_ option: TokenMoveOption) {
        guard !isAnimating, phase == .move, !isDismissed else { return }
        timerTask?.cancel()
        botTask?.cancel()
        isAnimating = true

        let events = engine.applyMove(option)

        Task { @MainActor in
            await scene.animateEvents(events, engine: engine)
            guard !isDismissed else { return }

            for ev in events {
                switch ev {
                case let .tokenCaptured(attacker, victim, _, _):
                    statusBanner = "\(seatName(attacker)) captured \(seatName(victim))!"
                    maybeBotReact(to: .capture, actor: attacker, victim: victim)
                case let .tokenReachedHome(owner, _):
                    statusBanner = "\(seatName(owner)) reached Home!"
                case let .extraTurnGranted(color, reason):
                    let tag = reason == .rolledSix ? "Rolled 6" : (reason == .capture ? "Capture Bonus" : "Home Bonus")
                    statusBanner = "\(seatName(color)) — \(tag)!"
                case let .matchFinished(rankings):
                    handleMatchFinished(rankings: rankings)
                    return
                default:
                    break
                }
            }

            finishTurnTransition()
        }
    }

    public func triggerUndoRoll() {
        guard canHumanUndo else { return }
        // First undo per match is free; additional undos cost 100 offline coins
        let used = engine.undosUsed[currentPlayer] ?? 0
        if used >= 1 && config.mode != .passAndPlay {
            guard profileStore.spendUndoFee(100) else {
                statusBanner = "Need 100 Coins for Extra Undo"
                HapticsEngine.shared.warning()
                return
            }
        }
        timerTask?.cancel()
        isAnimating = true
        let actor = currentPlayer
        _ = engine.undoLastRoll()

        Task { @MainActor in
            await scene.animateUndo(color: actor)
            guard !isDismissed else { return }
            isAnimating = false
            syncPublishedState()
            statusBanner = "Roll Undone — Tap Dice Again"
            startTurnTimer()
        }
    }

    private func finishTurnTransition() {
        isAnimating = false
        syncPublishedState()
        guard phase != .finished else { return }
        scene.setActiveTurn(color: currentPlayer)
        SoundBank.shared.play(currentSeat.isHuman ? .myTurn : .oppTurn)
        statusBanner = "\(currentSeat.name)'s Turn"
        beginTurnTimerOrBot()
    }

    private func syncPublishedState() {
        currentPlayer = engine.currentPlayer
        phase = engine.phase
        legalOptions = (phase == .move) ? engine.legalMoves() : []
    }

    // MARK: - Bot Scheduling & Turn Timer

    private func beginTurnTimerOrBot() {
        guard !isDismissed, phase != .finished else { return }
        if currentSeat.isHuman {
            startTurnTimer()
        } else {
            botTask?.cancel()
            botTask = Task { @MainActor in
                let delayMs = Int(Double.random(in: 450...780) / speedMultiplier)
                try? await Task.sleep(for: .milliseconds(delayMs))
                guard !Task.isCancelled, !isDismissed, phase == .roll, !currentSeat.isHuman else { return }
                triggerRoll()
            }
        }
    }

    private func scheduleBotMove(options: [TokenMoveOption]) {
        botTask?.cancel()
        let diff = currentSeat.botDifficulty
        botTask = Task { @MainActor in
            let thinkMs = Int(Double.random(in: 360...680) / speedMultiplier)
            try? await Task.sleep(for: .milliseconds(thinkMs))
            guard !Task.isCancelled, !isDismissed, phase == .move else { return }
            let chosen = LudoBotAI.chooseMove(engine: engine, options: options, difficulty: diff)
            executeMove(chosen)
        }
    }

    private func startTurnTimer() {
        timerTask?.cancel()
        let seconds = config.rules.turnTimerSeconds
        guard seconds > 0 else {
            timerTotal = 0
            timerRemaining = 0
            return
        }
        timerTotal = Double(seconds)
        timerRemaining = Double(seconds)
        lastSecondTicked = -1

        timerTask = Task { @MainActor in
            let tick = 0.1
            while timerRemaining > 0 && !Task.isCancelled && !isDismissed {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled, !isDismissed else { return }
                timerRemaining = max(0, timerRemaining - tick)
                let whole = Int(ceil(timerRemaining))
                if whole <= 5 && whole >= 1 && whole != lastSecondTicked {
                    lastSecondTicked = whole
                    SoundBank.shared.play(.lastSecond, volume: 0.75)
                }
            }
            guard !Task.isCancelled, !isDismissed else { return }
            // Auto-play on timeout & increment missed turns counter
            engine.recordMissedTurn(for: currentPlayer)
            if phase == .roll {
                triggerRoll()
            } else if phase == .move, let autoPick = legalOptions.first {
                executeMove(autoPick)
            }
        }
    }

    // MARK: - Quick-Chat Taunts & Emojis (with Bot Reactions)

    public func sendEmoteOrTaunt(_ text: String, from color: PlayerColor? = nil) {
        let sender = color ?? (config.seats.first(where: \.isHuman)?.color ?? currentPlayer)
        SoundBank.shared.play(.uiClick)
        showBubble(text, for: sender)

        // Friendly bot occasionally replies
        if let bot = config.seats.first(where: { !$0.isHuman }), Int.random(in: 0..<100) < 45 {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(900))
                guard !isDismissed else { return }
                let reply = ["😎", "🔥", "👏", ProgressionData.taunts.randomElement()?.text(for: profileStore.profile.settings.language) ?? "Good luck!"].randomElement() ?? "😎"
                showBubble(reply, for: bot.color)
            }
        }
    }

    private enum BotReactTrigger { case capture }

    private func maybeBotReact(to trigger: BotReactTrigger, actor: PlayerColor, victim: PlayerColor) {
        guard Int.random(in: 0..<100) < 55 else { return }
        if let vSeat = config.seats.first(where: { $0.color == victim && !$0.isHuman }) {
            showBubble(["😱", "Oops!"].randomElement() ?? "😱", for: vSeat.color)
        } else if let aSeat = config.seats.first(where: { $0.color == actor && !$0.isHuman }) {
            showBubble(["🔥", "😎"].randomElement() ?? "🔥", for: aSeat.color)
        }
    }

    private func showBubble(_ text: String, for color: PlayerColor) {
        let bubble = FloatingEmoteBubble(color: color, text: text)
        activeEmotes[color] = bubble
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            if activeEmotes[color]?.id == bubble.id {
                activeEmotes[color] = nil
            }
        }
    }

    // MARK: - Settlement

    private func handleMatchFinished(rankings: [PlayerColor]) {
        timerTask?.cancel()
        botTask?.cancel()
        isAnimating = false
        syncPublishedState()
        finalRankings = rankings

        let primaryHuman = config.seats.first(where: \.isHuman)?.color ?? .red
        let humanWon: Bool
        if config.rules.teamPlay {
            humanWon = rankings.prefix(2).contains(primaryHuman)
        } else {
            humanWon = rankings.first == primaryHuman
        }

        if config.mode != .passAndPlay {
            settlement = profileStore.settleMatch(
                mode: config.mode,
                playerCount: config.seats.count,
                stake: config.stakeCoins,
                humanWon: humanWon,
                humanCaptures: engine.killsCount[primaryHuman] ?? 0,
                humanHomed: engine.homeCount(for: primaryHuman),
                humanSixes: engine.sixesCount[primaryHuman] ?? 0
            )
        }

        if !humanWon {
            SoundBank.shared.play(.defeat)
        }
        statusBanner = "\(seatName(rankings.first ?? .red)) Wins!"
        showResultSheet = true
    }

    public func seatName(_ color: PlayerColor) -> String {
        config.seats.first { $0.color == color }?.name ?? color.displayName
    }
}
