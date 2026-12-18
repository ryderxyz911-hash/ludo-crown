import Foundation

// MARK: - Player Color

public enum PlayerColor: String, CaseIterable, Codable, Identifiable, Sendable {
    case red
    case green
    case yellow
    case blue

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .red: return "Red"
        case .green: return "Green"
        case .yellow: return "Yellow"
        case .blue: return "Blue"
        }
    }

    /// Absolute index on the 52-cell outer track where this color enters from yard.
    public var startTrackIndex: Int {
        switch self {
        case .red: return 0
        case .green: return 13
        case .yellow: return 26
        case .blue: return 39
        }
    }

    /// Team assignment for 2v2 Team-Up mode (diagonal partners).
    public var teamIndex: Int {
        switch self {
        case .red, .yellow: return 0
        case .green, .blue: return 1
        }
    }

    public var partnerColor: PlayerColor {
        switch self {
        case .red: return .yellow
        case .yellow: return .red
        case .green: return .blue
        case .blue: return .green
        }
    }

    public var sfSymbol: String {
        switch self {
        case .red: return "flame.fill"
        case .green: return "leaf.fill"
        case .yellow: return "sun.max.fill"
        case .blue: return "drop.fill"
        }
    }
}

// MARK: - Modes & Difficulty

public enum GameMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case classic
    case master
    case quick
    case teamUp
    case passAndPlay
    case custom

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .classic: return "Classic"
        case .master: return "Master"
        case .quick: return "Quick"
        case .teamUp: return "2v2 Team"
        case .passAndPlay: return "Pass & Play"
        case .custom: return "Custom"
        }
    }

    public var subtitle: String {
        switch self {
        case .classic: return "Home all 4 soldiers to win"
        case .master: return "Must capture 1 · Joint blocks on"
        case .quick: return "First soldier home wins · Must capture 1"
        case .teamUp: return "Diagonal partners share victory"
        case .passAndPlay: return "2–4 local players on one iPhone"
        case .custom: return "Tune every rule flag your way"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .classic: return "crown.fill"
        case .master: return "shield.lefthalf.filled"
        case .quick: return "bolt.fill"
        case .teamUp: return "person.2.fill"
        case .passAndPlay: return "iphone.gen3"
        case .custom: return "slider.horizontal.3"
        }
    }

    public var defaultRules: GameRules {
        switch self {
        case .classic, .passAndPlay:
            return GameRules(
                tokensToWin: 4,
                needSixToLeaveYard: true,
                exactRollToHome: true,
                extraTurnOnSix: true,
                extraTurnOnCapture: true,
                extraTurnOnHome: true,
                maxConsecutiveSixes: 3,
                mustKillToEnterHome: false,
                jointTokenAllowed: false,
                teamPlay: false,
                autoMoveSingleOption: true,
                turnTimerSeconds: 20,
                undoEnabled: true,
                maxUndosPerMatch: 3
            )
        case .master:
            return GameRules(
                tokensToWin: 4,
                needSixToLeaveYard: true,
                exactRollToHome: true,
                extraTurnOnSix: true,
                extraTurnOnCapture: true,
                extraTurnOnHome: true,
                maxConsecutiveSixes: 3,
                mustKillToEnterHome: true,
                jointTokenAllowed: true,
                teamPlay: false,
                autoMoveSingleOption: true,
                turnTimerSeconds: 20,
                undoEnabled: true,
                maxUndosPerMatch: 3
            )
        case .quick:
            return GameRules(
                tokensToWin: 1,
                needSixToLeaveYard: true,
                exactRollToHome: true,
                extraTurnOnSix: true,
                extraTurnOnCapture: true,
                extraTurnOnHome: true,
                maxConsecutiveSixes: 3,
                mustKillToEnterHome: true,
                jointTokenAllowed: false,
                teamPlay: false,
                autoMoveSingleOption: true,
                turnTimerSeconds: 15,
                undoEnabled: true,
                maxUndosPerMatch: 2
            )
        case .teamUp:
            return GameRules(
                tokensToWin: 4,
                needSixToLeaveYard: true,
                exactRollToHome: true,
                extraTurnOnSix: true,
                extraTurnOnCapture: true,
                extraTurnOnHome: true,
                maxConsecutiveSixes: 3,
                mustKillToEnterHome: false,
                jointTokenAllowed: true,
                teamPlay: true,
                autoMoveSingleOption: true,
                turnTimerSeconds: 20,
                undoEnabled: true,
                maxUndosPerMatch: 3
            )
        case .custom:
            return GameRules.defaultClassic
        }
    }
}

public enum BotDifficulty: String, CaseIterable, Codable, Identifiable, Sendable {
    case casual
    case smart
    case master

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .casual: return "Casual"
        case .smart: return "Smart"
        case .master: return "Master"
        }
    }
}

// MARK: - Rules & Match Config

public struct GameRules: Codable, Equatable, Sendable {
    public var tokensToWin: Int
    public var needSixToLeaveYard: Bool
    public var exactRollToHome: Bool
    public var extraTurnOnSix: Bool
    public var extraTurnOnCapture: Bool
    public var extraTurnOnHome: Bool
    public var maxConsecutiveSixes: Int
    public var mustKillToEnterHome: Bool
    public var jointTokenAllowed: Bool
    public var teamPlay: Bool
    public var autoMoveSingleOption: Bool
    public var turnTimerSeconds: Int
    public var undoEnabled: Bool
    public var maxUndosPerMatch: Int

    public static let defaultClassic = GameMode.classic.defaultRules

    public init(
        tokensToWin: Int = 4,
        needSixToLeaveYard: Bool = true,
        exactRollToHome: Bool = true,
        extraTurnOnSix: Bool = true,
        extraTurnOnCapture: Bool = true,
        extraTurnOnHome: Bool = true,
        maxConsecutiveSixes: Int = 3,
        mustKillToEnterHome: Bool = false,
        jointTokenAllowed: Bool = false,
        teamPlay: Bool = false,
        autoMoveSingleOption: Bool = true,
        turnTimerSeconds: Int = 20,
        undoEnabled: Bool = true,
        maxUndosPerMatch: Int = 3
    ) {
        self.tokensToWin = tokensToWin
        self.needSixToLeaveYard = needSixToLeaveYard
        self.exactRollToHome = exactRollToHome
        self.extraTurnOnSix = extraTurnOnSix
        self.extraTurnOnCapture = extraTurnOnCapture
        self.extraTurnOnHome = extraTurnOnHome
        self.maxConsecutiveSixes = maxConsecutiveSixes
        self.mustKillToEnterHome = mustKillToEnterHome
        self.jointTokenAllowed = jointTokenAllowed
        self.teamPlay = teamPlay
        self.autoMoveSingleOption = autoMoveSingleOption
        self.turnTimerSeconds = turnTimerSeconds
        self.undoEnabled = undoEnabled
        self.maxUndosPerMatch = maxUndosPerMatch
    }
}

public struct PlayerSeat: Codable, Equatable, Identifiable, Sendable {
    public var id: String { color.rawValue }
    public var color: PlayerColor
    public var name: String
    public var isHuman: Bool
    public var botDifficulty: BotDifficulty
    public var avatarId: String
    public var frameId: String
    public var diceSkinId: String
    public var diceAuraId: String
    public var tokenSkinId: String
    public var killFxId: String
    public var safeFxId: String
    public var trailId: String
    public var entryFxId: String

    public init(
        color: PlayerColor,
        name: String,
        isHuman: Bool,
        botDifficulty: BotDifficulty = .smart,
        avatarId: String = "avatar_crown",
        frameId: String = "frame_classic",
        diceSkinId: String = "dice_ivory",
        diceAuraId: String = "aura_none",
        tokenSkinId: String = "token_classic",
        killFxId: String = "kill_shockwave",
        safeFxId: String = "safe_shield",
        trailId: String = "trail_none",
        entryFxId: String = "entry_tier1"
    ) {
        self.color = color
        self.name = name
        self.isHuman = isHuman
        self.botDifficulty = botDifficulty
        self.avatarId = avatarId
        self.frameId = frameId
        self.diceSkinId = diceSkinId
        self.diceAuraId = diceAuraId
        self.tokenSkinId = tokenSkinId
        self.killFxId = killFxId
        self.safeFxId = safeFxId
        self.trailId = trailId
        self.entryFxId = entryFxId
    }
}

public struct MatchConfig: Codable, Equatable, Sendable {
    public var mode: GameMode
    public var rules: GameRules
    public var seats: [PlayerSeat]
    public var stakeCoins: Int
    public var boardThemeId: String
    public var speedMultiplier: Double

    public init(
        mode: GameMode,
        rules: GameRules,
        seats: [PlayerSeat],
        stakeCoins: Int = 500,
        boardThemeId: String = "board_royal_wood",
        speedMultiplier: Double = 1.0
    ) {
        self.mode = mode
        self.rules = rules
        self.seats = seats
        self.stakeCoins = stakeCoins
        self.boardThemeId = boardThemeId
        self.speedMultiplier = speedMultiplier
    }
}

// MARK: - Token & Move Types

public struct TokenState: Codable, Equatable, Sendable {
    public let color: PlayerColor
    public let index: Int
    /// 0 = yard, 1...51 = outer track (relative to color start), 52...56 = home column, 57 = home.
    public var progress: Int
    /// Promoted ("King/Crown") once this token captures an opponent.
    public var isPromoted: Bool

    public var isInYard: Bool { progress == 0 }
    public var isOnOuterTrack: Bool { (progress >= 1 && progress <= 51) || progress == -1 }
    public var isInHomeColumn: Bool { progress >= 52 && progress <= 56 }
    public var isHome: Bool { progress == BoardGeometry.homeProgress }

    public init(color: PlayerColor, index: Int, progress: Int = 0, isPromoted: Bool = false) {
        self.color = color
        self.index = index
        self.progress = progress
        self.isPromoted = isPromoted
    }
}

public struct CaptureTarget: Equatable, Sendable {
    public let color: PlayerColor
    public let tokenIndex: Int
    public let fromProgress: Int
    public let trackIndex: Int

    public init(color: PlayerColor, tokenIndex: Int, fromProgress: Int, trackIndex: Int) {
        self.color = color
        self.tokenIndex = tokenIndex
        self.fromProgress = fromProgress
        self.trackIndex = trackIndex
    }
}

public struct TokenMoveOption: Equatable, Identifiable, Sendable {
    public var id: String { "\(tokenOwner.rawValue)_\(tokenIndex)_\(toProgress)_\(movesJointPairWithIndex ?? -1)" }
    public let actorColor: PlayerColor
    public let tokenOwner: PlayerColor
    public let tokenIndex: Int
    public let fromProgress: Int
    public let toProgress: Int
    /// Step-by-step progress waypoints for cell-by-cell hop animation (supports looping on track in Master mode).
    public let pathProgress: [Int]
    public let captures: [CaptureTarget]
    public let landsOnSafe: Bool
    public let reachesHome: Bool
    public let formsJointBlock: Bool
    /// In Master/Team mode, if moving a joint pair together (half distance on even roll), holds the partner token's index.
    public let movesJointPairWithIndex: Int?

    public init(
        actorColor: PlayerColor,
        tokenOwner: PlayerColor,
        tokenIndex: Int,
        fromProgress: Int,
        toProgress: Int,
        pathProgress: [Int],
        captures: [CaptureTarget],
        landsOnSafe: Bool,
        reachesHome: Bool,
        formsJointBlock: Bool,
        movesJointPairWithIndex: Int? = nil
    ) {
        self.actorColor = actorColor
        self.tokenOwner = tokenOwner
        self.tokenIndex = tokenIndex
        self.fromProgress = fromProgress
        self.toProgress = toProgress
        self.pathProgress = pathProgress
        self.captures = captures
        self.landsOnSafe = landsOnSafe
        self.reachesHome = reachesHome
        self.formsJointBlock = formsJointBlock
        self.movesJointPairWithIndex = movesJointPairWithIndex
    }
}

// MARK: - Phase & Events

public enum GamePhase: String, Codable, Equatable, Sendable {
    case roll
    case move
    case finished
}

public enum ExtraTurnReason: String, Codable, Equatable, Sendable {
    case rolledSix
    case capture
    case reachedHome
}

public enum GameEvent: Equatable, Sendable {
    case turnStarted(color: PlayerColor)
    case diceRolled(color: PlayerColor, value: Int, consecutiveSixes: Int)
    case threeSixesForfeit(color: PlayerColor)
    case noLegalMoves(color: PlayerColor)
    case tokenMoved(owner: PlayerColor, tokenIndex: Int, from: Int, to: Int, path: [Int], pairedIndex: Int?)
    case tokenCaptured(attacker: PlayerColor, victim: PlayerColor, victimIndex: Int, trackIndex: Int)
    case tokenLandedSafe(owner: PlayerColor, tokenIndex: Int, trackIndex: Int)
    case tokenReachedHome(owner: PlayerColor, tokenIndex: Int)
    case extraTurnGranted(color: PlayerColor, reason: ExtraTurnReason)
    case playerFinished(color: PlayerColor, rank: Int)
    case teamWon(teamIndex: Int, colors: [PlayerColor])
    case matchFinished(rankings: [PlayerColor])
    case rollUndone(color: PlayerColor, undoneValue: Int)
}

public struct RollResult: Equatable, Sendable {
    public let value: Int
    public let options: [TokenMoveOption]
    public let events: [GameEvent]

    public init(value: Int, options: [TokenMoveOption], events: [GameEvent]) {
        self.value = value
        self.options = options
        self.events = events
    }
}
