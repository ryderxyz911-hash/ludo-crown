import SwiftUI

/// Animated Victory Chest reveal modal inspired by `chest_animation_overlay_Timeline`
/// (`chestEntry` -> `chestBounce` -> `rewardReveal`).
struct ChestOpenSheet: View {
    let drop: ChestRewardDrop
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: ThemeTokens.spaceXL) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(ThemeTokens.crownGold.opacity(revealed ? 0.28 : 0.08))
                        .frame(width: 140, height: 140)
                        .scaleEffect(revealed ? 1.15 : 0.75)

                    Image(systemName: drop.tier.symbol)
                        .font(.system(size: 64))
                        .foregroundStyle(ThemeTokens.crownGold)
                        .scaleEffect(revealed ? 1.0 : 0.4)
                        .rotationEffect(.degrees(revealed ? 0 : -14))
                }
                .animation(reduceMotion ? .none : .spring(response: 0.45, dampingFraction: 0.60), value: revealed)

                Text(drop.tier.title)
                    .font(.title.weight(.bold))

                if revealed {
                    ContentSurfaceCard {
                        VStack(spacing: ThemeTokens.spaceM) {
                            HStack {
                                Label("Coins", systemImage: "dollarsign.circle.fill")
                                    .foregroundStyle(ThemeTokens.crownGold)
                                Spacer()
                                Text("+\(drop.coins.formatted())")
                                    .font(.headline)
                                    .monospacedDigit()
                            }
                            Divider()
                            HStack {
                                Label("Gems", systemImage: "diamond.fill")
                                    .foregroundStyle(ThemeTokens.gemCyan)
                                Spacer()
                                Text("+\(drop.gems.formatted())")
                                    .font(.headline)
                                    .monospacedDigit()
                            }
                            if !drop.diceCards.isEmpty {
                                Divider()
                                ForEach(drop.diceCards, id: \.diceId) { entry in
                                    let skin = CosmeticsCatalog.diceSkin(entry.diceId)
                                    HStack {
                                        Label("\(skin.name) Card", systemImage: "die.face.5.fill")
                                            .foregroundStyle(skin.rarity.color)
                                        Spacer()
                                        Text("×\(entry.count)")
                                            .font(.headline)
                                            .monospacedDigit()
                                    }
                                }
                            }
                        }
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                Spacer()

                Button {
                    SoundBank.shared.play(.coinCollect)
                    dismiss()
                } label: {
                    Text("Collect Rewards")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.glassProminent)
                .tint(ThemeTokens.crownGold)
                .padding(.horizontal, ThemeTokens.spaceS)
            }
            .padding(ThemeTokens.spaceL)
            .background(ThemeTokens.pageBackground)
            .onAppear {
                withAnimation(reduceMotion ? .none : .spring(response: 0.45, dampingFraction: 0.68).delay(0.15)) {
                    revealed = true
                }
            }
        }
    }
}
