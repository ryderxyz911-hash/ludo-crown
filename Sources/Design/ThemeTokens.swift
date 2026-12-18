import SwiftUI
import UIKit

/// Centralized iOS 26/27 Liquid Glass design tokens enforcing the 4/8pt spacing grid,
/// concentric corner radii, semantic content surfaces, and WCAG AA contrast.
enum ThemeTokens {
    // MARK: - 4/8pt Spacing Grid
    static let spaceXS: CGFloat = 4
    static let spaceS: CGFloat = 8
    static let spaceM: CGFloat = 12
    static let spaceL: CGFloat = 16
    static let spaceXL: CGFloat = 20
    static let space2XL: CGFloat = 24
    static let space3XL: CGFloat = 32

    // MARK: - Concentric Radii (outer = inner + padding)
    static let radiusSmall: CGFloat = 12
    static let radiusMedium: CGFloat = 16
    static let radiusCard: CGFloat = 20
    static let radiusContainer: CGFloat = 28

    // MARK: - Touch Target Minimum (Apple HIG)
    static let minTapTarget: CGFloat = 44

    // MARK: - Semantic Surfaces (Content Layer — NEVER wrap these in .glassEffect)
    static let pageBackground = Color(.systemGroupedBackground)
    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let nestedCardBackground = Color(.tertiarySystemGroupedBackground)

    // MARK: - Brand & Currency Accents
    static let crownGold = Color(red: 0.94, green: 0.68, blue: 0.14)
    static let gemCyan = Color(red: 0.14, green: 0.72, blue: 0.92)
    static let successGreen = Color(red: 0.18, green: 0.74, blue: 0.38)
    static let dangerRed = Color(red: 0.90, green: 0.26, blue: 0.30)

    // MARK: - Player Colors (SwiftUI & UIKit)
    static func color(for player: PlayerColor) -> Color {
        switch player {
        case .red:    return Color(red: 0.89, green: 0.24, blue: 0.28)
        case .green:  return Color(red: 0.17, green: 0.73, blue: 0.38)
        case .yellow: return Color(red: 0.92, green: 0.69, blue: 0.10)
        case .blue:   return Color(red: 0.19, green: 0.53, blue: 0.94)
        }
    }

    static func uiColor(for player: PlayerColor) -> UIColor {
        switch player {
        case .red:    return UIColor(red: 0.89, green: 0.24, blue: 0.28, alpha: 1)
        case .green:  return UIColor(red: 0.17, green: 0.73, blue: 0.38, alpha: 1)
        case .yellow: return UIColor(red: 0.94, green: 0.73, blue: 0.12, alpha: 1)
        case .blue:   return UIColor(red: 0.19, green: 0.53, blue: 0.94, alpha: 1)
        }
    }

    static func darkUIColor(for player: PlayerColor) -> UIColor {
        switch player {
        case .red:    return UIColor(red: 0.58, green: 0.11, blue: 0.15, alpha: 1)
        case .green:  return UIColor(red: 0.08, green: 0.46, blue: 0.21, alpha: 1)
        case .yellow: return UIColor(red: 0.64, green: 0.45, blue: 0.04, alpha: 1)
        case .blue:   return UIColor(red: 0.10, green: 0.31, blue: 0.64, alpha: 1)
        }
    }

    static func formatCompact(_ value: Int) -> String {
        if value >= 1_000_000 {
            let m = Double(value) / 1_000_000.0
            return m.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(m))M" : String(format: "%.1fM", m)
        }
        if value >= 10_000 {
            let k = Double(value) / 1_000.0
            return k.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(k))K" : String(format: "%.1fK", k)
        }
        return value.formatted(.number)
    }
}

/// Solid semantic content surface card (strictly Content Layer — no Liquid Glass on cards/rows).
struct ContentSurfaceCard<Content: View>: View {
    let padding: CGFloat
    @ViewBuilder let content: () -> Content

    init(padding: CGFloat = ThemeTokens.spaceL, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ThemeTokens.cardBackground, in: RoundedRectangle(cornerRadius: ThemeTokens.radiusCard, style: .continuous))
    }
}

/// Compact currency pill formatted with monospaced digits for top toolbars & summaries.
struct CurrencyBadge: View {
    let systemImage: String
    let tint: Color
    let amount: Int
    let label: String

    var body: some View {
        HStack(spacing: ThemeTokens.spaceXS) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Text(ThemeTokens.formatCompact(amount))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(amount.formatted()) \(label)")
    }
}
