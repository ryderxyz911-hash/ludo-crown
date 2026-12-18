import Foundation

/// 3-tier offline bot AI (Casual, Smart, Master) using tactical board evaluation.
public enum LudoBotAI {
    public static func chooseMove(
        engine: LudoEngine,
        options: [TokenMoveOption],
        difficulty: BotDifficulty
    ) -> TokenMoveOption {
        precondition(!options.isEmpty, "Bot asked to choose from empty options")
        if options.count == 1 { return options[0] }

        // Casual bots occasionally make sub-optimal exploratory moves
        if difficulty == .casual && Int.random(in: 0..<100) < 30 {
            return options.randomElement() ?? options[0]
        }

        let scored = options.map { option in
            (option: option, score: evaluate(option: option, engine: engine, difficulty: difficulty))
        }
        let sorted = scored.sorted { $0.score > $1.score }

        if difficulty == .casual && sorted.count >= 2 && Int.random(in: 0..<100) < 25 {
            return sorted[1].option
        }
        return sorted[0].option
    }

    public static func evaluate(
        option: TokenMoveOption,
        engine: LudoEngine,
        difficulty: BotDifficulty
    ) -> Double {
        let owner = option.tokenOwner
        var score: Double = 0

        // 1. Entering home is top priority (wins quick mode or secures a soldier permanently)
        if option.reachesHome {
            score += (engine.rules.tokensToWin == 1) ? 2000 : 420
        }

        // 2. Capturing opponents — massive boost when Must-Kill-To-Enter-Home is still unsatisfied
        if !option.captures.isEmpty {
            let needsKill = engine.rules.mustKillToEnterHome && !engine.canEnterHomeColumn(for: owner)
            let killMultiplier: Double = needsKill ? 2.4 : 1.0
            for victim in option.captures {
                let victimProgressWeight = Double(max(10, victim.fromProgress)) * 3.2
                score += (260.0 + victimProgressWeight) * killMultiplier
            }
        }

        // 3. Leaving yard on 6 — keep active runners on board
        if option.fromProgress == 0 {
            let activeOut = (engine.tokens[owner] ?? []).filter { !$0.isInYard && !$0.isHome }.count
            score += (activeOut == 0) ? 280 : (activeOut == 1 ? 185 : 130)
        }

        // 4. Entering safe home column (untouchable!)
        if option.fromProgress <= 51 && option.toProgress >= BoardGeometry.homeColumnStart {
            score += 210
        }

        // 5. Threat analysis (Smart & Master)
        if difficulty != .casual {
            let threatBefore = dangerScore(for: owner, progress: option.fromProgress, engine: engine)
            let threatAfter = dangerScore(for: owner, progress: option.toProgress, engine: engine)
            // Escaping danger is huge; walking into danger is penalized
            let riskScale: Double = (difficulty == .master) ? 1.35 : 1.0
            score += (threatBefore - threatAfter) * 145.0 * riskScale

            // Stalking an opponent 1...6 cells ahead (especially in Master/Quick must-kill)
            if let destTrack = BoardGeometry.absoluteTrackIndex(for: owner, progress: option.toProgress),
               !BoardGeometry.safeTrackIndices.contains(destTrack) {
                let prey = enemiesAhead(of: owner, trackIndex: destTrack, distance: 1...6, engine: engine)
                if prey > 0 {
                    score += Double(prey) * (difficulty == .master ? 48.0 : 28.0)
                }
            }
        }

        // 6. Landing on a safe star/start cell
        if option.landsOnSafe {
            score += (option.fromProgress == 0) ? 20 : 95
        }

        // 7. Forming a protective joint block in Master/Team mode
        if option.formsJointBlock && engine.rules.jointTokenAllowed {
            score += (difficulty == .master) ? 75 : 40
        }

        // 8. Prefer advancing the furthest soldier smoothly toward home
        if option.toProgress > option.fromProgress {
            score += Double(option.toProgress) * 1.4
        }

        // 9. Small tie-breaker jitter so identical moves feel organic
        score += Double.random(in: 0...4.0)
        return score
    }

    /// Computes how many enemy tokens sit 1...6 steps BEHIND `progress` on the outer track.
    private static func dangerScore(for owner: PlayerColor, progress: Int, engine: LudoEngine) -> Double {
        guard let myTrack = BoardGeometry.absoluteTrackIndex(for: owner, progress: progress),
              !BoardGeometry.safeTrackIndices.contains(myTrack)
        else { return 0 }

        // If protected inside a friendly joint block, danger drops dramatically
        if engine.rules.jointTokenAllowed {
            let friendlies = (engine.tokens[owner] ?? []).filter {
                BoardGeometry.absoluteTrackIndex(for: owner, progress: $0.progress) == myTrack
            }.count
            if friendlies >= 2 { return 0.1 }
        }

        var threats: Double = 0
        for other in engine.players {
            if other == owner || (engine.rules.teamPlay && other.teamIndex == owner.teamIndex) { continue }
            for enemy in (engine.tokens[other] ?? []) {
                guard let enemyTrack = BoardGeometry.absoluteTrackIndex(for: other, progress: enemy.progress) else { continue }
                let delta = (myTrack - enemyTrack + BoardGeometry.trackLength) % BoardGeometry.trackLength
                if delta >= 1 && delta <= 6 {
                    // Closer/probable threat weighted higher by token progress we stand to lose
                    threats += (1.0 + Double(max(0, progress)) / 52.0)
                }
            }
        }
        return threats
    }

    private static func enemiesAhead(
        of owner: PlayerColor,
        trackIndex: Int,
        distance: ClosedRange<Int>,
        engine: LudoEngine
    ) -> Int {
        var count = 0
        for other in engine.players {
            if other == owner || (engine.rules.teamPlay && other.teamIndex == owner.teamIndex) { continue }
            for enemy in (engine.tokens[other] ?? []) {
                guard let enemyTrack = BoardGeometry.absoluteTrackIndex(for: other, progress: enemy.progress),
                      !BoardGeometry.safeTrackIndices.contains(enemyTrack)
                else { continue }
                let delta = (enemyTrack - trackIndex + BoardGeometry.trackLength) % BoardGeometry.trackLength
                if distance.contains(delta) {
                    count += 1
                }
            }
        }
        return count
    }
}
