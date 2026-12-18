import SwiftUI

struct MatchResultSheet: View {
    let viewModel: MatchViewModel
    let onRematch: () -> Void
    let onReturnLobby: () -> Void

    @State private var displayedCoins: Int = 0

    private var didHumanWin: Bool {
        viewModel.settlement?.won ?? (viewModel.finalRankings.first == .red)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ThemeTokens.spaceXL) {
                    // Hero Trophy Header
                    VStack(spacing: ThemeTokens.spaceS) {
                        Image(systemName: didHumanWin ? "trophy.fill" : "flag.checkered")
                            .font(.system(size: 56))
                            .foregroundStyle(didHumanWin ? ThemeTokens.crownGold : .secondary)
                            .symbolEffect(.bounce, value: displayedCoins)

                        Text(didHumanWin ? "Victory!" : "Match Complete")
                            .font(.largeTitle.weight(.bold))

                        if let s = viewModel.settlement {
                            Text(s.won ? "+\(displayedCoins.formatted()) Coins · +\(s.xpEarned) XP" : "+\(s.xpEarned) XP Earned")
                                .font(.headline)
                                .monospacedDigit()
                                .foregroundStyle(s.won ? ThemeTokens.crownGold : .secondary)
                        }
                    }
                    .padding(.top, ThemeTokens.spaceL)

                    // Victory Chest Drop Banner
                    if let chest = viewModel.settlement?.awardedChest {
                        ContentSurfaceCard {
                            HStack(spacing: ThemeTokens.spaceM) {
                                Image(systemName: chest.symbol)
                                    .font(.title2)
                                    .foregroundStyle(ThemeTokens.crownGold)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(chest.title) Earned!")
                                        .font(.headline)
                                    Text("Open it in the Rewards tab for coins, gems & dice cards.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    // Podium Rankings (Solid Content Layer)
                    ContentSurfaceCard {
                        VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
                            Text("Final Standings")
                                .font(.headline)

                            ForEach(Array(viewModel.finalRankings.enumerated()), id: \.element) { idx, color in
                                HStack(spacing: ThemeTokens.spaceM) {
                                    Text("#\(idx + 1)")
                                        .font(.headline)
                                        .monospacedDigit()
                                        .foregroundStyle(idx == 0 ? ThemeTokens.crownGold : .secondary)
                                        .frame(width: 28, alignment: .leading)

                                    Image(systemName: color.sfSymbol)
                                        .foregroundStyle(ThemeTokens.color(for: color))

                                    Text(viewModel.seatName(color))
                                        .font(.body.weight(idx == 0 ? .semibold : .regular))

                                    Spacer()

                                    Text("\(viewModel.engine.killsCount[color] ?? 0) captures")
                                        .font(.caption)
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                                if idx < viewModel.finalRankings.count - 1 {
                                    Divider()
                                }
                            }
                        }
                    }

                    // Actions
                    VStack(spacing: ThemeTokens.spaceM) {
                        Button {
                            SoundBank.shared.play(.uiClick)
                            onRematch()
                        } label: {
                            Label("Play Rematch", systemImage: "arrow.clockwise")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 48)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(ThemeTokens.crownGold)

                        Button {
                            SoundBank.shared.play(.uiClick)
                            onReturnLobby()
                        } label: {
                            Text("Back to Lobby")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 46)
                        }
                        .buttonStyle(.glass)
                    }
                    .padding(.horizontal, ThemeTokens.spaceS)
                }
                .padding(ThemeTokens.spaceL)
            }
            .background(ThemeTokens.pageBackground)
            .interactiveDismissDisabled()
            .onAppear {
                animateCoinCountUp()
            }
        }
    }

    private func animateCoinCountUp() {
        guard let target = viewModel.settlement?.coinsDelta, target > 0 else { return }
        Task { @MainActor in
            let steps = 20
            for i in 1...steps {
                let t = Double(i) / Double(steps)
                let eased = 1.0 - (1.0 - t) * (1.0 - t) // quadOut
                displayedCoins = Int(Double(target) * eased)
                try? await Task.sleep(for: .milliseconds(35))
            }
            displayedCoins = target
        }
    }
}
