import SwiftUI

struct LobbyView: View {
    @Environment(PlayerProfileStore.self) private var store
    let onStartMatch: (MatchConfig) -> Void

    @State private var selectedMode: GameMode = .classic
    @State private var playerCount: Int = 4
    @State private var botDifficulty: BotDifficulty = .smart
    @State private var selectedStake: Int = 500
    @State private var customRules: GameRules = GameRules.defaultClassic
    @State private var localPlayerNames: [String] = ["Player 1", "Player 2", "Player 3", "Player 4"]
    @State private var showCustomSheet: Bool = false

    private var effectiveStake: Int {
        selectedMode == .passAndPlay ? 0 : selectedStake
    }

    private var canAffordStake: Bool {
        effectiveStake == 0 || store.profile.coins >= effectiveStake
    }

    private var activeRules: GameRules {
        var r = (selectedMode == .custom) ? customRules : selectedMode.defaultRules
        r.autoMoveSingleOption = store.profile.settings.autoMoveSingleOption
        return r
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ThemeTokens.spaceXL) {
                    modeSection
                    setupSection
                    if selectedMode != .passAndPlay {
                        stakeSection
                    }
                    launchSection
                }
                .padding(.horizontal, ThemeTokens.spaceL)
                .padding(.vertical, ThemeTokens.spaceM)
            }
            .background(ThemeTokens.pageBackground)
            .navigationTitle("Ludo Crown")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: ThemeTokens.spaceM) {
                        CurrencyBadge(systemImage: "dollarsign.circle.fill", tint: ThemeTokens.crownGold, amount: store.profile.coins, label: "Coins")
                        CurrencyBadge(systemImage: "diamond.fill", tint: ThemeTokens.gemCyan, amount: store.profile.gems, label: "Gems")
                    }
                    .padding(.horizontal, ThemeTokens.spaceS)
                }
            }
            .sheet(isPresented: $showCustomSheet) {
                CustomRulesSheet(
                    mode: selectedMode,
                    rules: $customRules,
                    localPlayerNames: $localPlayerNames,
                    playerCount: playerCount
                )
            }
        }
    }

    // MARK: - Mode Picker Grid (Content Layer — Solid Semantic Surfaces)

    private var modeSection: some View {
        VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
            Text("Game Mode")
                .font(.headline)
                .foregroundStyle(.primary)

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: ThemeTokens.spaceM), GridItem(.flexible(), spacing: ThemeTokens.spaceM)],
                spacing: ThemeTokens.spaceM
            ) {
                ForEach(GameMode.allCases) { mode in
                    ModeCardTile(mode: mode, isSelected: selectedMode == mode) {
                        selectedMode = mode
                        if mode == .teamUp { playerCount = 4 }
                        SoundBank.shared.play(.uiClick)
                    }
                }
            }
        }
    }

    // MARK: - Players & Difficulty Card

    private var setupSection: some View {
        ContentSurfaceCard {
            VStack(alignment: .leading, spacing: ThemeTokens.spaceL) {
                HStack {
                    Text("Match Setup")
                        .font(.headline)
                    Spacer()
                    if selectedMode == .custom || selectedMode == .passAndPlay {
                        Button("Configure", systemImage: "slider.horizontal.3") {
                            showCustomSheet = true
                        }
                        .font(.subheadline.weight(.medium))
                        .buttonStyle(.glass)
                    }
                }

                if selectedMode != .teamUp {
                    VStack(alignment: .leading, spacing: ThemeTokens.spaceS) {
                        Text("Players")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Picker("Players", selection: $playerCount) {
                            Text("2 Players").tag(2)
                            Text("3 Players").tag(3)
                            Text("4 Players").tag(4)
                        }
                        .pickerStyle(.segmented)
                    }
                } else {
                    Label("4 Players · Red & Yellow vs Green & Blue", systemImage: "person.2.fill")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if selectedMode != .passAndPlay {
                    VStack(alignment: .leading, spacing: ThemeTokens.spaceS) {
                        Text("Bot Difficulty")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Picker("Bot Difficulty", selection: $botDifficulty) {
                            ForEach(BotDifficulty.allCases) { diff in
                                Text(diff.title).tag(diff)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }
            }
        }
    }

    // MARK: - Offline Stake Selector

    private var stakeSection: some View {
        ContentSurfaceCard {
            VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
                HStack {
                    Text("Entry Stake")
                        .font(.headline)
                    Spacer()
                    Text("Win \(ThemeTokens.formatCompact(effectiveStake > 0 ? effectiveStake * playerCount : 250))")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(ThemeTokens.crownGold)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ThemeTokens.spaceS) {
                        ForEach(ProgressionData.stakeTiers, id: \.self) { stake in
                            let selected = (selectedStake == stake)
                            let affordable = (stake == 0 || store.profile.coins >= stake)
                            Button {
                                selectedStake = stake
                                SoundBank.shared.play(.uiClick)
                            } label: {
                                Text(stake == 0 ? "Free" : ThemeTokens.formatCompact(stake))
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                                    .padding(.horizontal, ThemeTokens.spaceL)
                                    .frame(minWidth: 64, minHeight: ThemeTokens.minTapTarget)
                                    .background(
                                        selected ? ThemeTokens.crownGold.opacity(0.22) : ThemeTokens.nestedCardBackground,
                                        in: Capsule()
                                    )
                                    .foregroundStyle(selected ? ThemeTokens.crownGold : (affordable ? .primary : .secondary))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(stake == 0 ? "Free practice stake" : "\(stake) coins stake")
                        }
                    }
                }

                if !canAffordStake {
                    HStack(spacing: ThemeTokens.spaceS) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text("Need \(ThemeTokens.formatCompact(effectiveStake)) coins for this table.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Spacer()
                        if store.canClaimFreeRefill {
                            Button("Free +2K") {
                                store.claimFreeRefill()
                                SoundBank.shared.play(.coinCollect)
                            }
                            .font(.footnote.weight(.semibold))
                            .buttonStyle(.glass)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Primary Action (Single Dominant GlassProminent CTA — Inset from Edges)

    private var launchSection: some View {
        VStack(spacing: ThemeTokens.spaceS) {
            Button {
                SoundBank.shared.play(.uiClick)
                onStartMatch(buildMatchConfig())
            } label: {
                Label("Start \(selectedMode.title) Match", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.glassProminent)
            .tint(ThemeTokens.crownGold)
            .disabled(!canAffordStake)
            .padding(.horizontal, ThemeTokens.spaceS)

            Text("100% Offline · Board: \(CosmeticsCatalog.boardTheme(store.profile.equippedBoardTheme).name)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, ThemeTokens.spaceL)
    }

    private func buildMatchConfig() -> MatchConfig {
        let count = (selectedMode == .teamUp) ? 4 : playerCount
        let colors = BoardGeometry.seatColors(playerCount: count)
        let botNames = ["Atlas", "Nova", "Zephyr", "Orion"]
        let botAvatars = ["avatar_knight", "avatar_flame", "avatar_bolt", "avatar_moon"]
        let botDice = ["dice_obsidian", "dice_emerald", "dice_arctic", "dice_coral"]
        let botAuras = ["aura_ember", "aura_volt", "aura_nebula", "aura_none"]

        var seats: [PlayerSeat] = []
        for (idx, color) in colors.enumerated() {
            if idx == 0 {
                var seat = store.makeHumanSeat(color: color)
                if selectedMode == .passAndPlay {
                    seat.name = localPlayerNames[0].trimmingCharacters(in: .whitespaces).isEmpty ? "Player 1" : localPlayerNames[0]
                }
                seats.append(seat)
            } else if selectedMode == .passAndPlay {
                let name = localPlayerNames[idx].trimmingCharacters(in: .whitespaces).isEmpty ? "Player \(idx + 1)" : localPlayerNames[idx]
                seats.append(PlayerSeat(
                    color: color,
                    name: name,
                    isHuman: true,
                    avatarId: botAvatars[idx % botAvatars.count],
                    diceSkinId: store.profile.equippedDiceSkin,
                    diceAuraId: store.profile.equippedDiceAura,
                    tokenSkinId: store.profile.equippedTokenSkin
                ))
            } else {
                seats.append(PlayerSeat(
                    color: color,
                    name: botNames[idx % botNames.count],
                    isHuman: false,
                    botDifficulty: botDifficulty,
                    avatarId: botAvatars[idx % botAvatars.count],
                    frameId: "frame_classic",
                    diceSkinId: botDice[idx % botDice.count],
                    diceAuraId: botAuras[idx % botAuras.count],
                    tokenSkinId: "token_classic",
                    killFxId: "kill_shockwave",
                    safeFxId: "safe_shield",
                    trailId: "trail_none",
                    entryFxId: "entry_tier1"
                ))
            }
        }

        return MatchConfig(
            mode: selectedMode,
            rules: activeRules,
            seats: seats,
            stakeCoins: effectiveStake,
            boardThemeId: store.profile.equippedBoardTheme,
            speedMultiplier: store.profile.settings.speedMultiplier
        )
    }
}

// MARK: - Mode Card (Max 3 Data Points, Solid Semantic Surface)

private struct ModeCardTile: View {
    let mode: GameMode
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: ThemeTokens.spaceS) {
                HStack {
                    Image(systemName: mode.sfSymbol)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(isSelected ? ThemeTokens.crownGold : .secondary)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(ThemeTokens.crownGold)
                    }
                }
                Text(mode.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(mode.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(ThemeTokens.spaceL)
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
            .background(
                isSelected ? ThemeTokens.crownGold.opacity(0.14) : ThemeTokens.cardBackground,
                in: RoundedRectangle(cornerRadius: ThemeTokens.radiusCard, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: ThemeTokens.radiusCard, style: .continuous)
                    .strokeBorder(isSelected ? ThemeTokens.crownGold : .clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    LobbyView(onStartMatch: { _ in })
        .environment(PlayerProfileStore())
}
