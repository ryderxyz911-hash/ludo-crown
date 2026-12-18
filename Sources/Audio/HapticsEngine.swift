import UIKit

/// Tactile haptics engine synced to dice tumble, result pop, sixes, token hops, captures, and wins.
@MainActor
public final class HapticsEngine {
    public static let shared = HapticsEngine()

    public var isEnabled: Bool = true

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let notification = UINotificationFeedbackGenerator()
    private let selection = UISelectionFeedbackGenerator()

    private init() {}

    public func prepare() {
        guard isEnabled else { return }
        lightImpact.prepare()
        mediumImpact.prepare()
        heavyImpact.prepare()
    }

    public func diceRollStart() {
        guard isEnabled else { return }
        lightImpact.impactOccurred(intensity: 0.7)
    }

    public func diceLand(isSix: Bool) {
        guard isEnabled else { return }
        if isSix {
            heavyImpact.impactOccurred(intensity: 1.0)
        } else {
            mediumImpact.impactOccurred(intensity: 0.85)
        }
    }

    public func tokenHop() {
        guard isEnabled else { return }
        lightImpact.impactOccurred(intensity: 0.55)
    }

    public func capture() {
        guard isEnabled else { return }
        rigidImpact.impactOccurred(intensity: 1.0)
    }

    public func safeLand() {
        guard isEnabled else { return }
        selection.selectionChanged()
    }

    public func homeReach() {
        guard isEnabled else { return }
        notification.notificationOccurred(.success)
    }

    public func winCelebration() {
        guard isEnabled else { return }
        notification.notificationOccurred(.success)
    }

    public func warning() {
        guard isEnabled else { return }
        notification.notificationOccurred(.warning)
    }
}
