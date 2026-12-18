import SwiftUI

struct ProfileView: View {
    @Environment(PlayerProfileStore.self) private var store
    @State private var showSettings: Bool = false
    @State private var showTutorial: Bool = false

    private var rankInfo: (current: ProgressionData.RankTier, next: ProgressionData.RankTier?, progress: Double) {
        ProgressionData.rank(forXP: store.profile.xp)
    }

    private var equippedAvatar: AvatarItem { CosmeticsCatalog.avatar(store.profile.equippedAvatar) }
    private var equippedFrame: FrameItem { CosmeticsCatalog.frame(store.profile.equippedFrame) }

    var body: some View {
        @Bindable var bindableStore = store

        NavigationStack {
            ScrollView {
                VStack(spacing: ThemeTokens.spaceXL) {
                    // Hero Profile & Rank Card
                    ContentSurfaceCard {
                        VStack(spacing: ThemeTokens.spaceL) {
                            HStack(spacing: ThemeTokens.spaceL) {
                                ZStack {
                                    Circle()
                                        .fill(equippedAvatar.bgColor.swiftUIColor)
                                        .frame(width: 64, height: 64)
                                    Image(systemName: equippedAvatar.symbol)
                                        .font(.title2.weight(.bold))
                                        .foregroundStyle(.white)
                                    Circle()
                                        .strokeBorder(
                                            LinearGradient(
                                                colors: [equippedFrame.ringStart.swiftUIColor, equippedFrame.ringEnd.swiftUIColor],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 4
                                        )
                                        .frame(width: 72, height: 72)
                                }

                                VStack(alignment: .leading, spacing: ThemeTokens.spaceXS) {
                                    TextField("Player Name", text: $bindableStore.profile.playerName)
                                        .font(.title3.weight(.bold))
                                        .submitLabel(.done)

                                    Label("Lv. \(rankInfo.current.level) · \(rankInfo.current.title)", systemImage: "crown.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(ThemeTokens.crownGold)
                                }
                            }

                            VStack(alignment: .leading, spacing: ThemeTokens.spaceXS) {
                                ProgressView(value: rankInfo.progress)
                                    .tint(ThemeTokens.crownGold)
                                HStack {
                                    Text("\(store.profile.xp.formatted()) XP")
                                        .font(.caption.weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    if let next = rankInfo.next {
                                        Text("Next: \(next.title) (\(next.minXP) XP)")
                                            .font(.caption)
                                            .monospacedDigit()
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Text("Max Rank Achieved")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(ThemeTokens.crownGold)
                                    }
                                }
                            }
                        }
                    }

                    // Career Stats (2x2 Grid — Max 2 Data Points Per Tile)
                    VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
                        Text("Career Stats")
                            .font(.headline)

                        LazyVGrid(
                            columns: [GridItem(.flexible(), spacing: ThemeTokens.spaceM), GridItem(.flexible(), spacing: ThemeTokens.spaceM)],
                            spacing: ThemeTokens.spaceM
                        ) {
                            statTile(label: "Matches Won", value: "\(store.profile.stats.matchesWon)/\(store.profile.stats.matchesPlayed)", symbol: "trophy.fill", tint: ThemeTokens.crownGold)
                            statTile(label: "Win Rate", value: "\(store.profile.stats.winRatePercent)%", symbol: "chart.line.uptrend.xyaxis", tint: ThemeTokens.successGreen)
                            statTile(label: "Captures", value: "\(store.profile.stats.totalCaptures)", symbol: "scope", tint: ThemeTokens.dangerRed)
                            statTile(label: "Best Streak", value: "\(store.profile.stats.bestWinStreak)", symbol: "flame.fill", tint: .orange)
                        }
                    }

                    // Avatar Picker
                    ContentSurfaceCard {
                        VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
                            Text("Avatars")
                                .font(.headline)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: ThemeTokens.spaceM) {
                                    ForEach(CosmeticsCatalog.avatars) { avatar in
                                        let owned = store.profile.ownedAvatars.contains(avatar.id)
                                        let selected = store.profile.equippedAvatar == avatar.id
                                        Button {
                                            if store.unlockOrEquipAvatar(avatar) {
                                                SoundBank.shared.play(owned ? .uiClick : .coinCollect)
                                            }
                                        } label: {
                                            VStack(spacing: ThemeTokens.spaceXS) {
                                                ZStack {
                                                    Circle()
                                                        .fill(avatar.bgColor.swiftUIColor)
                                                        .frame(width: 48, height: 48)
                                                    Image(systemName: avatar.symbol)
                                                        .foregroundStyle(.white)
                                                }
                                                .overlay(
                                                    Circle().strokeBorder(selected ? ThemeTokens.crownGold : .clear, lineWidth: 2.5)
                                                )
                                                Text(owned ? avatar.name : ThemeTokens.formatCompact(avatar.price))
                                                    .font(.caption2.weight(.semibold))
                                                    .monospacedDigit()
                                                    .foregroundStyle(selected ? ThemeTokens.crownGold : .secondary)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                        .disabled(!owned && store.profile.coins < avatar.price)
                                    }
                                }
                            }
                        }
                    }

                    // Frame Picker
                    ContentSurfaceCard {
                        VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
                            Text("Profile Frames")
                                .font(.headline)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: ThemeTokens.spaceM) {
                                    ForEach(CosmeticsCatalog.frames) { frame in
                                        let owned = store.profile.ownedFrames.contains(frame.id)
                                        let selected = store.profile.equippedFrame == frame.id
                                        Button {
                                            if store.unlockOrEquipFrame(frame) {
                                                SoundBank.shared.play(owned ? .uiClick : .coinCollect)
                                            }
                                        } label: {
                                            VStack(spacing: ThemeTokens.spaceXS) {
                                                Circle()
                                                    .strokeBorder(
                                                        LinearGradient(colors: [frame.ringStart.swiftUIColor, frame.ringEnd.swiftUIColor], startPoint: .topLeading, endPoint: .bottomTrailing),
                                                        lineWidth: 5
                                                    )
                                                    .frame(width: 48, height: 48)
                                                    .overlay {
                                                        if selected {
                                                            Image(systemName: "checkmark")
                                                                .font(.caption.weight(.bold))
                                                                .foregroundStyle(ThemeTokens.crownGold)
                                                        }
                                                    }
                                                Text(owned ? frame.name : ThemeTokens.formatCompact(frame.price))
                                                    .font(.caption2.weight(.semibold))
                                                    .monospacedDigit()
                                                    .foregroundStyle(selected ? ThemeTokens.crownGold : .secondary)
                                                    .lineLimit(1)
                                            }
                                            .frame(width: 68)
                                        }
                                        .buttonStyle(.plain)
                                        .disabled(!owned && store.profile.coins < frame.price)
                                    }
                                }
                            }
                        }
                    }

                    Button {
                        showTutorial = true
                    } label: {
                        Label("Replay How-to-Play Guide", systemImage: "book.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: ThemeTokens.minTapTarget)
                    }
                    .buttonStyle(.glass)
                    .padding(.horizontal, ThemeTokens.spaceS)
                }
                .padding(.horizontal, ThemeTokens.spaceL)
                .padding(.vertical, ThemeTokens.spaceM)
            }
            .background(ThemeTokens.pageBackground)
            .navigationTitle("Profile")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape.fill") {
                        showSettings = true
                    }
                    .buttonStyle(.glass)
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet()
            }
            .sheet(isPresented: $showTutorial) {
                FTUETutorialSheet(onFinish: { showTutorial = false })
            }
        }
    }

    private func statTile(label: String, value: String, symbol: String, tint: Color) -> some View {
        ContentSurfaceCard(padding: ThemeTokens.spaceM) {
            VStack(alignment: .leading, spacing: ThemeTokens.spaceS) {
                Image(systemName: symbol)
                    .font(.headline)
                    .foregroundStyle(tint)
                Text(value)
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ProfileView()
        .environment(PlayerProfileStore())
}
