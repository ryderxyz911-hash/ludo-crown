import Foundation

/// Pure, deterministic Ludo rules engine (zero UIKit/SpriteKit/SwiftUI dependencies).
/// Supports Classic (Room 1), Master (Room 2: Must-Kill + Joint Blocks), Quick (Room 3: 1-Home + Must-Kill),
/// 2v2 Team-Up (diagonal partners + partner assist), Pass & Play, Custom rules, and Undo Roll.
public final class LudoEngine {
    public let config: MatchConfig
    public var rules: GameRules { config.rules }
    public let players: [PlayerColor]

    public private(set) var tokens: [PlayerColor: [TokenState]]
    public private(set) var currentTurnIndex: Int = 0
    public private(set) var phase: GamePhase = .roll
    public private(set) var currentDiceValue: Int? = nil
    public private(set) var consecutiveSixes: Int = 0
    public private(set) var killsCount: [PlayerColor: Int] = [:]
    public private(set) var sixesCount: [PlayerColor: Int] = [:]
    public private(set) var turnsTaken: [PlayerColor: Int] = [:]
    public private(set) var missedTurns: [PlayerColor: Int] = [:]
    public private(set) var undosUsed: [PlayerColor: Int] = [:]
    public private(set) var finishedOrder: [PlayerColor] = []

    private struct RollUndoSnapshot {
        let turnIndex: Int
        let consecutiveSixes: Int
        let sixesCount: [PlayerColor: Int]
        let undoneValue: Int
    }
    private var lastRollSnapshot: RollUndoSnapshot?

    public var currentPlayer: PlayerColor {
        players[currentTurnIndex]
    }

    /// In 2v2 Team-Up mode, once a player finishes all their tokens, they control their partner's tokens.
    public func activeTokenOwner(for actor: PlayerColor) -> PlayerColor {
        if rules.teamPlay && finishedOrder.contains(actor) {
            let partner = actor.partnerColor
            if players.contains(partner) && !finishedOrder.contains(partner) {
                return partner
            }
        }
        return actor
    }

    public func canEnterHomeColumn(for color: PlayerColor) -> Bool {
        guard rules.mustKillToEnterHome else { return true }
        if rules.teamPlay {
            return (killsCount[color] ?? 0) > 0 || (killsCount[color.partnerColor] ?? 0) > 0
        }
        return (killsCount[color] ?? 0) > 0
    }

    public func homeCount(for color: PlayerColor) -> Int {
        (tokens[color] ?? []).filter(\.isHome).count
    }

    public var canUndoCurrentRoll: Bool {
        guard rules.undoEnabled,
              phase == .move,
              lastRollSnapshot != nil,
              (undosUsed[currentPlayer] ?? 0) < rules.maxUndosPerMatch
        else { return false }
        return true
    }

    public func remainingUndos(for color: PlayerColor) -> Int {
        max(0, rules.maxUndosPerMatch - (undosUsed[color] ?? 0))
    }

    public init(config: MatchConfig) {
        self.config = config
        self.players = config.seats.map(\.color)
        var initialTokens: [PlayerColor: [TokenState]] = [:]
        for color in players {
            initialTokens[color] = (0..<4).map { TokenState(color: color, index: $0, progress: 0, isPromoted: false) }
            killsCount[color] = 0
            sixesCount[color] = 0
            turnsTaken[color] = 0
            missedTurns[color] = 0
            undosUsed[color] = 0
        }
        self.tokens = initialTokens
    }

    // MARK: - Rolling

    @discardableResult
    public func rollDice(forcedValue: Int? = nil) -> RollResult {
        precondition(phase == .roll, "rollDice called outside .roll phase")
        let actor = currentPlayer
        let value = forcedValue.map { max(1, min(6, $0)) } ?? Int.random(in: 1...6)

        let preSnapshot = RollUndoSnapshot(
            turnIndex: currentTurnIndex,
            consecutiveSixes: consecutiveSixes,
            sixesCount: sixesCount,
            undoneValue: value
        )

        currentDiceValue = value
        turnsTaken[actor, default: 0] += 1
        if value == 6 {
            consecutiveSixes += 1
            sixesCount[actor, default: 0] += 1
        } else {
            consecutiveSixes = 0
        }

        var events: [GameEvent] = [.diceRolled(color: actor, value: value, consecutiveSixes: consecutiveSixes)]

        // Three consecutive sixes forfeit
        if rules.maxConsecutiveSixes > 0 && value == 6 && consecutiveSixes >= rules.maxConsecutiveSixes {
            events.append(.threeSixesForfeit(color: actor))
            consecutiveSixes = 0
            lastRollSnapshot = nil
            advanceTurn(bonus: false, events: &events)
            return RollResult(value: value, options: [], events: events)
        }

        let options = legalMoves()
        if options.isEmpty {
            events.append(.noLegalMoves(color: actor))
            lastRollSnapshot = nil
            advanceTurn(bonus: false, events: &events)
            return RollResult(value: value, options: [], events: events)
        }

        phase = .move
        lastRollSnapshot = preSnapshot
        return RollResult(value: value, options: options, events: events)
    }

    /// Rewinds the current roll back to .roll phase before a token is moved.
    @discardableResult
    public func undoLastRoll() -> [GameEvent] {
        guard canUndoCurrentRoll, let snap = lastRollSnapshot else { return [] }
        let actor = currentPlayer
        currentTurnIndex = snap.turnIndex
        consecutiveSixes = snap.consecutiveSixes
        sixesCount = snap.sixesCount
        currentDiceValue = nil
        phase = .roll
        undosUsed[actor, default: 0] += 1
        lastRollSnapshot = nil
        return [.rollUndone(color: actor, undoneValue: snap.undoneValue)]
    }

    public func recordMissedTurn(for color: PlayerColor) {
        missedTurns[color, default: 0] += 1
    }

    // MARK: - Legal Move Generation

    public func legalMoves() -> [TokenMoveOption] {
        guard let dice = currentDiceValue else { return [] }
        let actor = currentPlayer
        let owner = activeTokenOwner(for: actor)
        guard let ownerTokens = tokens[owner] else { return [] }

        var result: [TokenMoveOption] = []
        var visitedJointProgress: Set<Int> = []

        for token in ownerTokens {
            if token.isHome { continue }

            // 1. Standard single-token move
            if let singleOption = buildMoveOption(
                actor: actor,
                owner: owner,
                token: token,
                steps: dice,
                pairedIndex: nil
            ) {
                result.append(singleOption)
            }

            // 2. Joint pair move (Master/Team mode: even roll moves both tokens on same track cell by dice/2)
            if rules.jointTokenAllowed,
               dice % 2 == 0,
               token.isOnOuterTrack,
               !visitedJointProgress.contains(token.progress) {
                let mates = ownerTokens.filter { $0.index != token.index && $0.progress == token.progress }
                if let partnerToken = mates.first {
                    visitedJointProgress.insert(token.progress)
                    if let jointOption = buildMoveOption(
                        actor: actor,
                        owner: owner,
                        token: token,
                        steps: dice / 2,
                        pairedIndex: partnerToken.index
                    ) {
                        result.append(jointOption)
                    }
                }
            }
        }

        return result
    }

    private func buildMoveOption(
        actor: PlayerColor,
        owner: PlayerColor,
        token: TokenState,
        steps: Int,
        pairedIndex: Int?
    ) -> TokenMoveOption? {
        // Leaving yard
        if token.isInYard {
            guard pairedIndex == nil else { return nil }
            guard steps == 6 || !rules.needSixToLeaveYard else { return nil }
            let to = 1
            let path = [1]
            let destTrack = BoardGeometry.absoluteTrackIndex(for: owner, progress: to)
            let safe = destTrack.map { BoardGeometry.safeTrackIndices.contains($0) } ?? false
            let captures = findCaptures(owner: owner, destinationProgress: to, isJointPair: false)
            let formsJoint = rules.jointTokenAllowed && hasFriendlyTokenAt(owner: owner, progress: to, excluding: [token.index])
            return TokenMoveOption(
                actorColor: actor,
                tokenOwner: owner,
                tokenIndex: token.index,
                fromProgress: 0,
                toProgress: to,
                pathProgress: path,
                captures: captures,
                landsOnSafe: safe,
                reachesHome: false,
                formsJointBlock: formsJoint,
                movesJointPairWithIndex: nil
            )
        }

        // Compute step path from current progress
        let (destination, path) = computePath(for: owner, from: token.progress, steps: steps)
        guard let to = destination, !path.isEmpty else { return nil }

        // Check enemy joint-block obstruction along the path (single tokens cannot pass/land on enemy joint block)
        if rules.jointTokenAllowed && pairedIndex == nil {
            for stepProg in path {
                if let trackIdx = BoardGeometry.absoluteTrackIndex(for: owner, progress: stepProg),
                   hasEnemyJointBlock(for: owner, atTrackIndex: trackIdx) {
                    return nil
                }
            }
        }

        // Joint pairs cannot enter home column unless both fit; for clarity joint moves stay on outer track / home col cleanly
        if pairedIndex != nil && to > BoardGeometry.homeProgress {
            return nil
        }

        let destTrack = BoardGeometry.absoluteTrackIndex(for: owner, progress: to)
        let safe = destTrack.map { BoardGeometry.safeTrackIndices.contains($0) } ?? false
        let captures = findCaptures(owner: owner, destinationProgress: to, isJointPair: pairedIndex != nil)
        let excluded = pairedIndex.map { [token.index, $0] } ?? [token.index]
        let formsJoint = rules.jointTokenAllowed &&
            to != BoardGeometry.homeProgress &&
            ((to >= 1 && to <= 51) || to == -1) &&
            (pairedIndex != nil || hasFriendlyTokenAt(owner: owner, progress: to, excluding: excluded))

        return TokenMoveOption(
            actorColor: actor,
            tokenOwner: owner,
            tokenIndex: token.index,
            fromProgress: token.progress,
            toProgress: to,
            pathProgress: path,
            captures: captures,
            landsOnSafe: safe,
            reachesHome: to == BoardGeometry.homeProgress,
            formsJointBlock: formsJoint,
            movesJointPairWithIndex: pairedIndex
        )
    }

    private func computePath(for owner: PlayerColor, from: Int, steps: Int) -> (Int?, [Int]) {
        guard steps > 0 else { return (nil, []) }

        // Currently on corner looping cell (-1, i.e., 52nd ring cell before start)
        if from == -1 {
            let path = (1...steps).map { $0 }
            return (steps, path)
        }

        // Already inside home column (52...56)
        if from >= BoardGeometry.homeColumnStart {
            let target = from + steps
            if target > BoardGeometry.homeProgress {
                if rules.exactRollToHome { return (nil, []) }
                let clamped = BoardGeometry.homeProgress
                return (clamped, Array((from + 1)...clamped))
            }
            return (target, Array((from + 1)...target))
        }

        // On outer track (1...51)
        let rawTarget = from + steps
        if rawTarget <= 51 {
            return (rawTarget, Array((from + 1)...rawTarget))
        }

        // Crossing past 51: enter home column if permitted, otherwise loop outer track (Master/Quick Must-Kill)
        if canEnterHomeColumn(for: owner) {
            if rawTarget > BoardGeometry.homeProgress {
                if rules.exactRollToHome { return (nil, []) }
                return (BoardGeometry.homeProgress, Array((from + 1)...BoardGeometry.homeProgress))
            }
            return (rawTarget, Array((from + 1)...rawTarget))
        } else {
            // Loop on 52-cell outer ring: 51 -> -1 (corner) -> 1 -> 2 ...
            var path: [Int] = []
            var ringPos = from - 1 // 0...50
            for _ in 0..<steps {
                ringPos = (ringPos + 1) % BoardGeometry.trackLength
                let prog = (ringPos == 51) ? -1 : (ringPos + 1)
                path.append(prog)
            }
            return (path.last, path)
        }
    }

    private func isTeammate(_ a: PlayerColor, _ b: PlayerColor) -> Bool {
        if a == b { return true }
        return rules.teamPlay && a.teamIndex == b.teamIndex
    }

    private func hasFriendlyTokenAt(owner: PlayerColor, progress: Int, excluding: [Int]) -> Bool {
        guard let list = tokens[owner] else { return false }
        return list.contains { !excluding.contains($0.index) && $0.progress == progress }
    }

    private func hasEnemyJointBlock(for owner: PlayerColor, atTrackIndex trackIdx: Int) -> Bool {
        for other in players where !isTeammate(owner, other) {
            let count = (tokens[other] ?? []).filter {
                BoardGeometry.absoluteTrackIndex(for: other, progress: $0.progress) == trackIdx
            }.count
            if count >= 2 { return true }
        }
        return false
    }

    private func findCaptures(owner: PlayerColor, destinationProgress: Int, isJointPair: Bool) -> [CaptureTarget] {
        guard let destTrack = BoardGeometry.absoluteTrackIndex(for: owner, progress: destinationProgress),
              !BoardGeometry.safeTrackIndices.contains(destTrack)
        else { return [] }

        var targets: [CaptureTarget] = []
        for other in players where !isTeammate(owner, other) {
            let occupants = (tokens[other] ?? []).filter {
                BoardGeometry.absoluteTrackIndex(for: other, progress: $0.progress) == destTrack
            }
            if occupants.isEmpty { continue }
            // Single token cannot capture an enemy joint block if jointTokenAllowed is on
            if rules.jointTokenAllowed && occupants.count >= 2 && !isJointPair {
                continue
            }
            for victim in occupants {
                targets.append(CaptureTarget(
                    color: other,
                    tokenIndex: victim.index,
                    fromProgress: victim.progress,
                    trackIndex: destTrack
                ))
            }
        }
        return targets
    }

    // MARK: - Applying Moves

    @discardableResult
    public func applyMove(_ option: TokenMoveOption) -> [GameEvent] {
        precondition(phase == .move, "applyMove called outside .move phase")
        let valid = legalMoves()
        precondition(valid.contains(option), "Illegal move supplied to applyMove")

        let actor = currentPlayer
        let owner = option.tokenOwner
        lastRollSnapshot = nil

        // Update primary token (and paired token if joint move)
        tokens[owner]?[option.tokenIndex].progress = option.toProgress
        if let paired = option.movesJointPairWithIndex {
            tokens[owner]?[paired].progress = option.toProgress
        }

        var events: [GameEvent] = [
            .tokenMoved(
                owner: owner,
                tokenIndex: option.tokenIndex,
                from: option.fromProgress,
                to: option.toProgress,
                path: option.pathProgress,
                pairedIndex: option.movesJointPairWithIndex
            )
        ]

        var bonusReason: ExtraTurnReason? = nil
        if currentDiceValue == 6 && rules.extraTurnOnSix {
            bonusReason = .rolledSix
        }

        // Captures
        if !option.captures.isEmpty {
            for hit in option.captures {
                tokens[hit.color]?[hit.tokenIndex].progress = 0
                killsCount[actor, default: 0] += 1
                if owner != actor {
                    killsCount[owner, default: 0] += 1
                }
                events.append(.tokenCaptured(
                    attacker: actor,
                    victim: hit.color,
                    victimIndex: hit.tokenIndex,
                    trackIndex: hit.trackIndex
                ))
            }
            // Promote attacker token to Crowned / King status
            tokens[owner]?[option.tokenIndex].isPromoted = true
            if let paired = option.movesJointPairWithIndex {
                tokens[owner]?[paired].isPromoted = true
            }
            if rules.extraTurnOnCapture {
                bonusReason = .capture
            }
        }

        // Safe cell landing
        if option.landsOnSafe,
           let trackIdx = BoardGeometry.absoluteTrackIndex(for: owner, progress: option.toProgress) {
            events.append(.tokenLandedSafe(owner: owner, tokenIndex: option.tokenIndex, trackIndex: trackIdx))
        }

        // Home reached
        if option.reachesHome {
            events.append(.tokenReachedHome(owner: owner, tokenIndex: option.tokenIndex))
            if let paired = option.movesJointPairWithIndex {
                events.append(.tokenReachedHome(owner: owner, tokenIndex: paired))
            }
            if rules.extraTurnOnHome {
                bonusReason = .reachedHome
            }

            if !finishedOrder.contains(owner) && homeCount(for: owner) >= rules.tokensToWin {
                finishedOrder.append(owner)
                events.append(.playerFinished(color: owner, rank: finishedOrder.count))
            }
        }

        // Check match completion
        if checkMatchCompletion(events: &events) {
            phase = .finished
            currentDiceValue = nil
            return events
        }

        // Grant extra turn or rotate to next active player
        let actorStillActive = !finishedOrder.contains(actor) || (rules.teamPlay && !finishedOrder.contains(actor.partnerColor))
        if let reason = bonusReason, actorStillActive {
            events.append(.extraTurnGranted(color: actor, reason: reason))
            advanceTurn(bonus: true, events: &events)
        } else {
            advanceTurn(bonus: false, events: &events)
        }

        return events
    }

    private func checkMatchCompletion(events: inout [GameEvent]) -> Bool {
        if rules.teamPlay {
            for team in [0, 1] {
                let members = players.filter { $0.teamIndex == team }
                if !members.isEmpty && members.allSatisfy({ finishedOrder.contains($0) }) {
                    let losers = players.filter { $0.teamIndex != team }
                    let rankings = members + losers
                    events.append(.teamWon(teamIndex: team, colors: members))
                    events.append(.matchFinished(rankings: rankings))
                    return true
                }
            }
            return false
        }

        let activeRemaining = players.filter { !finishedOrder.contains($0) }
        if activeRemaining.count <= 1 {
            let rankings = finishedOrder + activeRemaining
            events.append(.matchFinished(rankings: rankings))
            return true
        }
        return false
    }

    private func advanceTurn(bonus: Bool, events: inout [GameEvent]) {
        phase = .roll
        currentDiceValue = nil

        if bonus {
            events.append(.turnStarted(color: currentPlayer))
            return
        }

        consecutiveSixes = 0
        for step in 1...players.count {
            let idx = (currentTurnIndex + step) % players.count
            let candidate = players[idx]
            let canPlay = !finishedOrder.contains(candidate) ||
                (rules.teamPlay && !finishedOrder.contains(candidate.partnerColor))
            if canPlay {
                currentTurnIndex = idx
                events.append(.turnStarted(color: candidate))
                return
            }
        }
    }

    // MARK: - Helpers for UI & AI

    /// Returns all tokens currently sharing a given outer-track absolute index.
    public func tokensAtTrackIndex(_ trackIndex: Int) -> [TokenState] {
        var found: [TokenState] = []
        for color in players {
            for token in (tokens[color] ?? []) {
                if BoardGeometry.absoluteTrackIndex(for: color, progress: token.progress) == trackIndex {
                    found.append(token)
                }
            }
        }
        return found
    }

    /// Returns progress summary (0.0...1.0) for player corner HUD.
    public func completionRatio(for color: PlayerColor) -> Double {
        let list = tokens[color] ?? []
        let targetTokens = max(1, rules.tokensToWin)
        let sorted = list.map { max(0, $0.progress) }.sorted(by: >).prefix(targetTokens)
        let sum = sorted.reduce(0, +)
        return min(1.0, Double(sum) / Double(targetTokens * BoardGeometry.homeProgress))
    }
}
