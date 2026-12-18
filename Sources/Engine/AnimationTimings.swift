import Foundation
import SpriteKit

/// Exact measured 60 fps animation durations & easing curves extracted from our study pack.
/// All gameplay speeds scale cleanly by `speedMultiplier` (1.0x / 1.5x / 2.0x).
public enum AnimationTimings {
    // MARK: - Dice Layer Timings (measured @ 60 fps)
    public static let diceActive: TimeInterval = 0.083          // 5 frames
    public static let diceInactive: TimeInterval = 0.167        // 10 frames
    public static let playerTurnNudge: TimeInterval = 0.333     // 20 frames
    public static let playerIdleBeforeNudge: TimeInterval = 3.0
    public static let diceDisable: TimeInterval = 0.433         // 26 frames
    public static let diceRollFront: TimeInterval = 0.600       // normal roll aura front
    public static let diceRollSixFront: TimeInterval = 1.400    // six roll aura front
    public static let extraDiceRollFx: TimeInterval = 0.433     // 26 frames
    public static let extraDicePop: TimeInterval = 0.217        // 13 frames
    public static let undoAnim: TimeInterval = 0.917            // 55 frames
    public static let undoNudge: TimeInterval = 0.250           // 15 frames

    // MARK: - Board & Token Timings
    public static let startingGame: TimeInterval = 0.667        // 40 frames
    public static let tokenArrowFx: TimeInterval = 0.100        // 6 frames
    public static let tokenArrowBob: TimeInterval = 0.500       // sineInOut ±8pt
    public static let tokenShine: TimeInterval = 1.000          // 60 frames
    public static let tokenHopStep: TimeInterval = 0.135        // per-cell hop
    public static let captureReturn: TimeInterval = 0.480       // victim arc back to yard
    public static let safeShieldPulse: TimeInterval = 0.500
    public static let entryEffect: TimeInterval = 1.000         // entryBack + entryFront

    // MARK: - Celebrations & Meta Timings
    public static let confettiBurst: TimeInterval = 4.833
    public static let fireworkBurst: TimeInterval = 5.067
    public static let fusionEntry: TimeInterval = 1.000
    public static let fusionMerging: TimeInterval = 0.300
    public static let fusionMergeEnd: TimeInterval = 1.417

    // MARK: - Verified Easing Vocabulary (sineInOut, backOut, backIn, quadOut, elasticOut, bounceOut)

    public static var backOut: SKActionTimingFunction {
        { t in
            let c1: Float = 1.70158
            let c3: Float = c1 + 1.0
            let x = t - 1.0
            return 1.0 + c3 * x * x * x + c1 * x * x
        }
    }

    public static var backIn: SKActionTimingFunction {
        { t in
            let c1: Float = 1.70158
            let c3: Float = c1 + 1.0
            return c3 * t * t * t - c1 * t * t
        }
    }

    public static var sineInOut: SKActionTimingFunction {
        { t in
            return -(cos(Float.pi * t) - 1.0) / 2.0
        }
    }

    public static var quadOut: SKActionTimingFunction {
        { t in
            return 1.0 - (1.0 - t) * (1.0 - t)
        }
    }

    public static var elasticOut: SKActionTimingFunction {
        { t in
            if t <= 0 { return 0 }
            if t >= 1 { return 1 }
            let c4 = (2.0 * Float.pi) / 3.0
            return pow(2.0, -10.0 * t) * sin((t * 10.0 - 0.75) * c4) + 1.0
        }
    }

    public static var bounceOut: SKActionTimingFunction {
        { t in
            let n1: Float = 7.5625
            let d1: Float = 2.75
            if t < 1.0 / d1 {
                return n1 * t * t
            } else if t < 2.0 / d1 {
                let x = t - 1.5 / d1
                return n1 * x * x + 0.75
            } else if t < 2.5 / d1 {
                let x = t - 2.25 / d1
                return n1 * x * x + 0.9375
            } else {
                let x = t - 2.625 / d1
                return n1 * x * x + 0.984375
            }
        }
    }
}
