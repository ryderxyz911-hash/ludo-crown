import SwiftUI

struct RewardsView: View {
    @Environment(PlayerProfileStore.self) private var store
    @State private var openedDrop: ChestRewardDrop? = nil
    @State private var dailyClaimToast: String? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ThemeTokens.spaceXL) {
                    dailyStreakSection
                    cumulativeMilestoneSection
                    chestsSection
                    achievementsSection
                }
                .padding(.horizontal, ThemeTokens.spaceL)
                .padding(.vertical, ThemeTokens.spaceM)
            }
            .background(ThemeTokens.pageBackground)
            .navigationTitle("Rewards")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: ThemeTokens.spaceM) {
                        CurrencyBadge(systemImage: "dollarsign.circle.fill", tint: ThemeTokens.crownGold, amount: store.profile.coins, label: "Coins")
                        CurrencyBadge(systemImage: "diamond.fill", tint: ThemeTokens.gemCyan, amount: store.profile.gems, label: "Gems")
                    }
                    .padding(.horizontal, ThemeTokens.spaceXS)
                }
            }
            .sheet(item: $openedDrop) { drop in
                ChestOpenSheet(drop: drop)
            }
        }
    }

    // MARK: - 7-Day Daily Streak

    private var dailyStreakSection: some View {
        ContentSurfaceCard {
            VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("7-Day Daily Streak")
                            .font(.headline)
                        Text("Day \(store.nextDailyRewardDayNumber) of 7 · \(store.profile.totalDaysClaimed) total days")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(store.canClaimDailyReward ? "Claim" : "Claimed") {
                        if let day = store.claimDailyReward() {
                            SoundBank.shared.play(.coinCollect)
                            HapticsEngine.shared.homeReach()
                            dailyClaimToast = "Day \(day.day) claimed: +\(day.coins) Coins" + (day.gems > 0 ? ", +\(day.gems) Gems" : "")
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.glassProminent)
                    .tint(ThemeTokens.crownGold)
                    .disabled(!store.canClaimDailyReward)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ThemeTokens.spaceS) {
                        ForEach(ProgressionData.sevenDayStreak) { reward in
                            let isPast = reward.day < store.nextDailyRewardDayNumber
                            let isToday = reward.day == store.nextDailyRewardDayNumber
                            VStack(spacing: ThemeTokens.spaceXS) {
                                Text("D\(reward.day)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(isToday ? ThemeTokens.crownGold : .secondary)
                                Image(systemName: isPast ? "checkmark.circle.fill" : (reward.bonusChest != nil ? "shippingbox.fill" : "dollarsign.circle.fill"))
                                    .font(.body)
                                    .foregroundStyle(isPast ? ThemeTokens.successGreen : ThemeTokens.crownGold)
                                Text(ThemeTokens.formatCompact(reward.coins))
                                    .font(.caption2.weight(.semibold))
                                    .monospacedDigit()
                            }
                            .frame(width: 56, height: 68)
                            .background(
                                isToday ? ThemeTokens.crownGold.opacity(0.18) : ThemeTokens.nestedCardBackground,
                                in: RoundedRectangle(cornerRadius: ThemeTokens.radiusSmall, style: .continuous)
                            )
                        }
                    }
                }

                if let toast = dailyClaimToast {
                    Text(toast)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(ThemeTokens.successGreen)
                }
            }
        }
    }

    // MARK: - 30-Day Cumulative Milestones

    private var cumulativeMilestoneSection: some View {
        ContentSurfaceCard {
            VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
                Text("30-Day Milestones")
                    .font(.headline)

                HStack(spacing: ThemeTokens.spaceS) {
                    ForEach(ProgressionData.cumulativeMilestones) { ms in
                        let claimed = store.profile.claimedCumulativeDays.contains(ms.requiredDays)
                        let ready = store.canClaimCumulative(ms)
                        Button {
                            if store.claimCumulative(ms) {
                                SoundBank.shared.play(.chestOpen)
                                HapticsEngine.shared.homeReach()
                            }
                        } label: {
                            VStack(spacing: ThemeTokens.spaceXS) {
                                Text("\(ms.requiredDays)d")
                                    .font(.caption.weight(.bold))
                                    .monospacedDigit()
                                Image(systemName: claimed ? "checkmark.circle.fill" : ms.chest.symbol)
                                    .foregroundStyle(claimed ? ThemeTokens.successGreen : (ready ? ThemeTokens.crownGold : .secondary))
                                Text("+\(ms.gems)G")
                                    .font(.caption2.weight(.semibold))
                                    .monospacedDigit()
                            }
                            .frame(maxWidth: .infinity, minHeight: 68)
                            .background(
                                ready ? ThemeTokens.crownGold.opacity(0.20) : ThemeTokens.nestedCardBackground,
                                in: RoundedRectangle(cornerRadius: ThemeTokens.radiusSmall, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(!ready)
                    }
                }
            }
        }
    }

    // MARK: - Victory Chests (Up to 4 Slots)

    private var chestsSection: some View {
        VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
            HStack {
                Text("Victory Chests")
                    .font(.headline)
                Spacer()
                Text("\(store.profile.chests.count)/4 Slots")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            if store.profile.chests.isEmpty {
                ContentSurfaceCard {
                    HStack(spacing: ThemeTokens.spaceM) {
                        Image(systemName: "shippingbox")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("No Chests Waiting")
                                .font(.subheadline.weight(.semibold))
                            Text("Win offline matches to earn Wooden, Silver, Gold, and Crystal chests.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } else {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: ThemeTokens.spaceM), GridItem(.flexible(), spacing: ThemeTokens.spaceM)],
                    spacing: ThemeTokens.spaceM
                ) {
                    ForEach(store.profile.chests) { chest in
                        ContentSurfaceCard(padding: ThemeTokens.spaceM) {
                            VStack(spacing: ThemeTokens.spaceS) {
                                Image(systemName: chest.tier.symbol)
                                    .font(.title)
                                    .foregroundStyle(chestColor(chest.tier))
                                Text(chest.tier.title)
                                    .font(.subheadline.weight(.semibold))
                                Button("Open Now") {
                                    if let drop = store.openChest(chest) {
                                        SoundBank.shared.play(.chestOpen)
                                        HapticsEngine.shared.winCelebration()
                                        openedDrop = drop
                                    }
                                }
                                .font(.footnote.weight(.semibold))
                                .buttonStyle(.glassProminent)
                                .tint(chestColor(chest.tier))
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Achievements List

    private var achievementsSection: some View {
        VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
            Text("Achievements")
                .font(.headline)

            LazyVStack(spacing: ThemeTokens.spaceM) {
                ForEach(ProgressionData.achievements) { def in
                    achievementRow(def)
                }
            }
        }
    }

    private func achievementRow(_ def: ProgressionData.AchievementDef) -> some View {
        let current = store.metricValue(for: def.metric)
        let claimedIdx = store.profile.claimedAchievementTiers[def.id] ?? -1
        let nextIdx = min(def.milestones.count - 1, claimedIdx + 1)
        let allClaimed = claimedIdx >= def.milestones.count - 1
        let target = def.milestones[nextIdx]
        let rewardGems = def.gemRewards[nextIdx]
        let claimable = store.nextClaimableAchievementTier(for: def) != nil

        return ContentSurfaceCard(padding: ThemeTokens.spaceM) {
            HStack(spacing: ThemeTokens.spaceM) {
                Image(systemName: def.symbol)
                    .font(.title3)
                    .foregroundStyle(allClaimed ? ThemeTokens.successGreen : ThemeTokens.crownGold)
                    .frame(width: 36, height: 36)
                    .background(ThemeTokens.nestedCardBackground, in: Circle())

                VStack(alignment: .leading, spacing: ThemeTokens.spaceXS) {
                    Text(def.title)
                        .font(.subheadline.weight(.semibold))
                    Text(String(format: def.detailTemplate, target))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ProgressView(value: min(1.0, Double(current) / Double(max(1, target))))
                        .tint(claimable ? ThemeTokens.successGreen : ThemeTokens.crownGold)
                }

                Spacer(minLength: ThemeTokens.spaceS)

                if allClaimed {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(ThemeTokens.successGreen)
                } else if claimable {
                    Button("+\(rewardGems)G") {
                        if store.claimAchievement(def) != nil {
                            SoundBank.shared.play(.coinCollect)
                            HapticsEngine.shared.homeReach()
                        }
                    }
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .buttonStyle(.glassProminent)
                    .tint(ThemeTokens.gemCyan)
                } else {
                    Text("\(min(current, target))/\(target)")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func chestColor(_ tier: ChestTier) -> Color {
        switch tier {
        case .wooden:  return Color(red: 0.72, green: 0.46, blue: 0.24)
        case .silver:  return Color(red: 0.62, green: 0.70, blue: 0.80)
        case .gold:    return ThemeTokens.crownGold
        case .crystal: return ThemeTokens.gemCyan
        }
    }
}

#Preview {
    RewardsView()
        .environment(PlayerProfileStore())
}
