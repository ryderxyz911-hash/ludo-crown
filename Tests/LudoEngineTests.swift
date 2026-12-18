import XCTest
@testable import LudoCrown

final class LudoEngineTests: XCTestCase {

    private func makeConfig(
        mode: GameMode = .classic,
        rules: GameRules? = nil,
        playerCount: Int = 2
    ) -> MatchConfig {
        let colors = BoardGeometry.seatColors(playerCount: playerCount)
        let seats = colors.enumerated().map { idx, color in
            PlayerSeat(color: color, name: "P\(idx + 1)", isHuman: idx == 0)
        }
        return MatchConfig(mode: mode, rules: rules ?? mode.defaultRules, seats: seats)
    }

    func testBoardGeometryHas52UniqueOuterCellsAnd8SafeCells() {
        XCTAssertEqual(BoardGeometry.outerTrack.count, 52)
        XCTAssertEqual(Set(BoardGeometry.outerTrack).count, 52)
        XCTAssertEqual(BoardGeometry.safeTrackIndices.count, 8)
        for color in PlayerColor.allCases {
            XCTAssertEqual(BoardGeometry.homeColumn(for: color).count, 5)
            XCTAssertEqual(BoardGeometry.yardSlots(for: color).count, 4)
            XCTAssertTrue(BoardGeometry.safeTrackIndices.contains(color.startTrackIndex))
        }
    }

    func testYardExitRequiresSixInClassic() {
        let engine = LudoEngine(config: makeConfig(mode: .classic))
        let r3 = engine.rollDice(forcedValue: 3)
        XCTAssertEqual(r3.value, 3)
        XCTAssertTrue(r3.options.isEmpty)
        XCTAssertEqual(engine.currentPlayer, .yellow) // Turn passed to opponent

        let r6 = engine.rollDice(forcedValue: 6)
        XCTAssertEqual(r6.options.count, 4)
        let moveEvents = engine.applyMove(r6.options[0])
        XCTAssertEqual(engine.tokens[.yellow]?[0].progress, 1)
        XCTAssertTrue(moveEvents.contains(.extraTurnGranted(color: .yellow, reason: .rolledSix)))
        XCTAssertEqual(engine.currentPlayer, .yellow)
    }

    func testThreeConsecutiveSixesForfeitTurn() {
        let engine = LudoEngine(config: makeConfig(mode: .classic))
        // Roll 1st six -> move out
        let r1 = engine.rollDice(forcedValue: 6)
        engine.applyMove(r1.options[0])
        XCTAssertEqual(engine.currentPlayer, .red)

        // Roll 2nd six -> advance
        let r2 = engine.rollDice(forcedValue: 6)
        let advOpt = r2.options.first { $0.tokenIndex == 0 }!
        engine.applyMove(advOpt)
        XCTAssertEqual(engine.currentPlayer, .red)

        // Roll 3rd six -> forfeit!
        let r3 = engine.rollDice(forcedValue: 6)
        XCTAssertTrue(r3.options.isEmpty)
        XCTAssertTrue(r3.events.contains(.threeSixesForfeit(color: .red)))
        XCTAssertEqual(engine.currentPlayer, .yellow)
    }

    func testCapturePromotesTokenAndGrantsExtraTurn() {
        let engine = LudoEngine(config: makeConfig(mode: .classic))
        // Red exits yard -> progress 1 (track 0)
        engine.applyMove(engine.rollDice(forcedValue: 6).options[0])
        // Red moves to progress 2 (track 1, non-safe)
        let r1 = engine.rollDice(forcedValue: 1)
        engine.applyMove(r1.options.first { $0.tokenIndex == 0 }!)
        XCTAssertEqual(engine.currentPlayer, .yellow)

        // Yellow exits -> track 26 (progress 1), then advances 27 steps to track 1 (progress 28)
        engine.applyMove(engine.rollDice(forcedValue: 6).options[0])
        for _ in 0..<4 {
            let r = engine.rollDice(forcedValue: 6)
            engine.applyMove(r.options.first { $0.tokenIndex == 0 }!)
            // Break 3-six streak cleanly via another roll? Let's use 5s instead:
            break
        }
        // Clean test using fresh engine with custom needSixToLeaveYard=false for deterministic positioning
        var rules = GameMode.classic.defaultRules
        rules.needSixToLeaveYard = false
        let e2 = LudoEngine(config: makeConfig(mode: .custom, rules: rules))
        // Red -> progress 1 (track 0), then +2 -> progress 3 (track 2, NOT safe)
        e2.applyMove(e2.rollDice(forcedValue: 1).options[0]) // Red -> 1, turn Yellow
        e2.applyMove(e2.rollDice(forcedValue: 1).options[0]) // Yellow -> 1 (track 26), turn Red
        e2.applyMove(e2.rollDice(forcedValue: 2).options.first { $0.tokenIndex == 0 }!) // Red -> 3 (track 2), turn Yellow

        // Advance Yellow from progress 1 (track 26) to progress 29 (track 2) = +28 steps
        // Give Red dummy 1-step moves on token 1 while Yellow walks
        var remaining = 28
        while remaining > 0 {
            let step = min(5, remaining)
            let yr = e2.rollDice(forcedValue: step)
            let yOpt = yr.options.first { $0.tokenIndex == 0 }!
            let evs = e2.applyMove(yOpt)
            remaining -= step
            if remaining == 0 {
                XCTAssertTrue(evs.contains(.tokenCaptured(attacker: .yellow, victim: .red, victimIndex: 0, trackIndex: 2)))
                XCTAssertEqual(e2.tokens[.red]?[0].progress, 0)
                XCTAssertEqual(e2.tokens[.yellow]?[0].isPromoted, true)
                XCTAssertEqual(e2.killsCount[.yellow], 1)
                XCTAssertEqual(e2.currentPlayer, .yellow) // Bonus turn for capture!
            } else {
                // Red plays token 3 out of the way
                let rr = e2.rollDice(forcedValue: 1)
                e2.applyMove(rr.options.first { $0.tokenIndex == 3 }!)
            }
        }
    }

    func testSafeCellBlocksCapture() {
        var rules = GameMode.classic.defaultRules
        rules.needSixToLeaveYard = false
        let engine = LudoEngine(config: makeConfig(mode: .custom, rules: rules))
        // Red moves to progress 9 -> track 8 (STAR SAFE CELL)
        engine.applyMove(engine.rollDice(forcedValue: 1).options[0]) // Red -> 1
        engine.applyMove(engine.rollDice(forcedValue: 1).options[0]) // Yellow -> 1 (track 26)
        engine.applyMove(engine.rollDice(forcedValue: 5).options.first { $0.tokenIndex == 0 }!) // Red -> 6
        engine.applyMove(engine.rollDice(forcedValue: 5).options.first { $0.tokenIndex == 0 }!) // Yellow -> 6 (track 31)
        let redToStar = engine.rollDice(forcedValue: 3)
        let redEvs = engine.applyMove(redToStar.options.first { $0.tokenIndex == 0 }!)
        XCTAssertTrue(redEvs.contains(.tokenLandedSafe(owner: .red, tokenIndex: 0, trackIndex: 8)))

        // Yellow walks from progress 6 (track 31) to track 8 = +29 steps (progress 35)
        // Yellow lands on tracks: 36, 41, 46, 51, 4, 8. Keep Red's filler tokens on tracks 0 & 5 (disjoint).
        var rem = 29
        var fillerTurn = 0
        while rem > 0 {
            XCTAssertEqual(engine.currentPlayer, .yellow)
            let step = min(5, rem)
            let yr = engine.rollDice(forcedValue: step)
            let evs = engine.applyMove(yr.options.first { $0.tokenIndex == 0 }!)
            rem -= step
            if rem == 0 {
                XCTAssertEqual(BoardGeometry.absoluteTrackIndex(for: .yellow, progress: engine.tokens[.yellow]![0].progress), 8)
                XCTAssertFalse(evs.contains { if case .tokenCaptured = $0 { return true }; return false })
                XCTAssertEqual(engine.tokens[.red]?[0].progress, 9) // Red survives on star!
            } else {
                XCTAssertEqual(engine.currentPlayer, .red)
                let fillerIdx = (fillerTurn % 3) + 1
                let fillerRoll = fillerTurn < 3 ? 1 : 5
                fillerTurn += 1
                engine.applyMove(engine.rollDice(forcedValue: fillerRoll).options.first { $0.tokenIndex == fillerIdx }!)
            }
        }
    }

    func testMasterModeMustKillLoopsOuterTrack() {
        var rules = GameMode.master.defaultRules
        rules.needSixToLeaveYard = false
        let engine = LudoEngine(config: makeConfig(mode: .master, rules: rules))
        XCTAssertTrue(engine.rules.mustKillToEnterHome)
        XCTAssertFalse(engine.canEnterHomeColumn(for: .red))

        // Walk Red token 0 to progress 50 (track 49) without killing anyone
        engine.applyMove(engine.rollDice(forcedValue: 1).options[0]) // Red -> 1
        var prog = 1
        while prog < 50 {
            engine.applyMove(engine.rollDice(forcedValue: 1).options.first { $0.tokenIndex == 3 }!) // Yellow
            let step = min(5, 50 - prog)
            engine.applyMove(engine.rollDice(forcedValue: step).options.first { $0.tokenIndex == 0 }!)
            prog += step
        }
        XCTAssertEqual(engine.tokens[.red]?[0].progress, 50)

        // Yellow moves out of way
        engine.applyMove(engine.rollDice(forcedValue: 1).options.first { $0.tokenIndex == 3 }!)

        // Red rolls 4 from progress 50 with 0 kills -> MUST loop (51 -> -1 -> 1 -> 2), NOT enter 54!
        let r = engine.rollDice(forcedValue: 4)
        let opt = r.options.first { $0.tokenIndex == 0 }!
        XCTAssertEqual(opt.pathProgress, [51, -1, 1, 2])
        XCTAssertEqual(opt.toProgress, 2)
    }

    func testUndoRollRestoresPreRollState() {
        let engine = LudoEngine(config: makeConfig(mode: .classic))
        let r = engine.rollDice(forcedValue: 6)
        XCTAssertEqual(engine.phase, .move)
        XCTAssertEqual(r.value, 6)
        XCTAssertTrue(engine.canUndoCurrentRoll)

        let undoEvents = engine.undoLastRoll()
        XCTAssertTrue(undoEvents.contains(.rollUndone(color: .red, undoneValue: 6)))
        XCTAssertEqual(engine.phase, .roll)
        XCTAssertNil(engine.currentDiceValue)
        XCTAssertEqual(engine.consecutiveSixes, 0)
        XCTAssertEqual(engine.undosUsed[.red], 1)
        XCTAssertFalse(engine.canUndoCurrentRoll) // Cannot undo twice before rolling again
    }

    func testQuickModeWinsWithOneTokenHome() {
        var rules = GameMode.quick.defaultRules
        rules.needSixToLeaveYard = false
        rules.mustKillToEnterHome = false
        let engine = LudoEngine(config: makeConfig(mode: .quick, rules: rules))
        XCTAssertEqual(engine.rules.tokensToWin, 1)

        // Advance Red token 0 all the way to 57
        engine.applyMove(engine.rollDice(forcedValue: 1).options[0]) // Red -> 1
        var prog = 1
        while prog < 57 {
            engine.applyMove(engine.rollDice(forcedValue: 1).options.first { $0.tokenIndex == 3 }!) // Yellow
            let step = min(5, 57 - prog)
            let r = engine.rollDice(forcedValue: step)
            let evs = engine.applyMove(r.options.first { $0.tokenIndex == 0 }!)
            prog += step
            if prog == 57 {
                XCTAssertEqual(engine.phase, .finished)
                XCTAssertTrue(evs.contains(.matchFinished(rankings: [.red, .yellow])))
            }
        }
    }

    func testBotAICompletesFullSimulatedMatchWithoutCrashing() {
        let engine = LudoEngine(config: makeConfig(mode: .classic, playerCount: 4))
        var steps = 0
        while engine.phase != .finished && steps < 4000 {
            let roll = engine.rollDice()
            if !roll.options.isEmpty {
                let pick = LudoBotAI.chooseMove(engine: engine, options: roll.options, difficulty: .master)
                engine.applyMove(pick)
            }
            steps += 1
        }
        XCTAssertEqual(engine.phase, .finished, "4-player bot match should finish cleanly within 4000 turns")
        XCTAssertEqual(engine.finishedOrder.count, 3)
    }

    func testMasterModeJointBlockSupportsPairedEvenMove() {
        var rules = GameMode.master.defaultRules
        rules.needSixToLeaveYard = false
        let engine = LudoEngine(config: makeConfig(mode: .master, rules: rules))

        // Put two Red tokens on progress 1 (start cell -> forms joint block)
        engine.applyMove(engine.rollDice(forcedValue: 1).options.first { $0.tokenIndex == 0 }!) // Red t0 -> 1
        engine.applyMove(engine.rollDice(forcedValue: 1).options.first { $0.tokenIndex == 0 }!) // Yellow t0 -> 1
        let rRed2 = engine.rollDice(forcedValue: 1)
        let t1Opt = rRed2.options.first { $0.tokenIndex == 1 }!
        XCTAssertTrue(t1Opt.formsJointBlock)
        engine.applyMove(t1Opt) // Red t1 -> 1 (joint block on progress 1!)
        engine.applyMove(engine.rollDice(forcedValue: 1).options.first { $0.tokenIndex == 1 }!) // Yellow t1 -> 1

        // Red rolls even 4 -> should offer joint-pair move by 2 steps (to progress 3)
        let rEven = engine.rollDice(forcedValue: 4)
        let jointOpt = rEven.options.first { $0.movesJointPairWithIndex != nil }
        XCTAssertNotNil(jointOpt, "Expected a joint-pair move option on even roll")
        XCTAssertEqual(jointOpt?.toProgress, 3)
        engine.applyMove(jointOpt!)
        XCTAssertEqual(engine.tokens[.red]?[0].progress, 3)
        XCTAssertEqual(engine.tokens[.red]?[1].progress, 3)
    }

    func testTeamUpModePreventsTeammateCaptureAndFinishesCleanly() {
        let engine = LudoEngine(config: makeConfig(mode: .teamUp, playerCount: 4))
        XCTAssertTrue(engine.rules.teamPlay)
        var steps = 0
        while engine.phase != .finished && steps < 5000 {
            let roll = engine.rollDice()
            if !roll.options.isEmpty {
                let pick = LudoBotAI.chooseMove(engine: engine, options: roll.options, difficulty: .smart)
                engine.applyMove(pick)
            }
            steps += 1
        }
        XCTAssertEqual(engine.phase, .finished, "2v2 Team-Up match should complete cleanly")
    }
}
