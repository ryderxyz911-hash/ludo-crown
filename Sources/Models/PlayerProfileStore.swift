import Foundation
import Observation

public struct PlayerStats: Codable, Equatable, Sendable {
    public var matchesPlayed: Int = 0
    public var matchesWon: Int = 0
    public var currentWinStreak: Int = 0
    public var bestWinStreak: Int = 0
    public var totalCaptures: Int = 0
    public var totalTokensHomed: Int = 0
    public var totalSixesRolled: Int = 0
    public var masterWins: Int = 0
    public var quickWins: Int = 0
    public var teamWins: Int = 0
    public var chestsOpened: Int = 0
    public var fusionCrafted: Int = 0

    public var winRatePercent: Int {
        guard matchesPlayed > 0 else { return 0 }
        return Int((Double(matchesWon) / Double(matchesPlayed) * 100.0).rounded())
    }
}

public struct UserSettings: Codable, Equatable, Sendable {
    public var sfxEnabled: Bool = true
    public var hapticsEnabled: Bool = true
    public var speedMultiplier: Double = 1.0
    public var autoMoveSingleOption: Bool = true
    public var language: AppLanguage = .english
    public var hasCompletedFTUE: Bool = false
}

public struct PersistedProfile: Codable, Equatable, Sendable {
    public var playerName: String = "Commander"
    public var coins: Int = 5_000
    public var gems: Int = 40
    public var xp: Int = 0

    // Owned item IDs
    public var ownedDiceSkins: Set<String> = ["dice_ivory"]
    public var ownedDiceAuras: Set<String> = ["aura_none"]
    public var ownedBoardThemes: Set<String> = ["board_royal_wood"]
    public var ownedTokenSkins: Set<String> = ["token_classic"]
    public var ownedKillEffects: Set<String> = ["kill_shockwave"]
    public var ownedSafeEffects: Set<String> = ["safe_shield"]
    public var ownedTrails: Set<String> = ["trail_none"]
    public var ownedEntryEffects: Set<String> = ["entry_tier1"]
    public var ownedAvatars: Set<String> = ["avatar_crown", "avatar_knight"]
    public var ownedFrames: Set<String> = ["frame_classic"]

    // Equipped IDs
    public var equippedDiceSkin: String = "dice_ivory"
    public var equippedDiceAura: String = "aura_none"
    public var equippedBoardTheme: String = "board_royal_wood"
    public var equippedTokenSkin: String = "token_classic"
    public var equippedKillEffect: String = "kill_shockwave"
    public var equippedSafeEffect: String = "safe_shield"
    public var equippedTrail: String = "trail_none"
    public var equippedEntryEffect: String = "entry_tier1"
    public var equippedAvatar: String = "avatar_crown"
    public var equippedFrame: String = "frame_classic"

    // Fusion dice cards (diceId -> card count)
    public var diceCards: [String: Int] = [
        "dice_ember": 2,
        "dice_coral": 1,
        "dice_arctic": 1
    ]

    // Victory chests (up to 4 slots)
    public var chests: [OwnedChest] = [
        OwnedChest(tier: .wooden)
    ]

    // Daily streak tracking
    public var streakDayIndex: Int = 0 // 0...6 (number of days claimed in current 7-day cycle)
    public var totalDaysClaimed: Int = 0
    public var lastDailyClaimDayStamp: String? = nil
    public var claimedCumulativeDays: Set<Int> = []

    // Achievements: achievementId -> highest claimed tier index (0, 1, 2)
    public var claimedAchievementTiers: [String: Int] = [:]

    public var stats: PlayerStats = PlayerStats()
    public var settings: UserSettings = UserSettings()
}

@MainActor
@Observable
public final class PlayerProfileStore {
    private static let storageKey = "com.ryder.ludocrown.profile.v1"

    public var profile: PersistedProfile {
        didSet { persist() }
    }

    public init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(PersistedProfile.self, from: data) {
            self.profile = decoded
        } else {
            self.profile = PersistedProfile()
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    // MARK: - Daily Rewards

    private var todayStamp: String {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day], from: Date())
        return "\(comps.year ?? 2026)-\(comps.month ?? 1)-\(comps.day ?? 1)"
    }

    public var canClaimDailyReward: Bool {
        profile.lastDailyClaimDayStamp != todayStamp
    }

    public var nextDailyRewardDayNumber: Int {
        (profile.streakDayIndex % 7) + 1
    }

    @discardableResult
    public func claimDailyReward() -> ProgressionData.DailyRewardDay? {
        guard canClaimDailyReward else { return nil }
        let idx = profile.streakDayIndex % 7
        let reward = ProgressionData.sevenDayStreak[idx]
        profile.coins += reward.coins
        profile.gems += reward.gems
        if let chest = reward.bonusChest, profile.chests.count < 4 {
            profile.chests.append(OwnedChest(tier: chest))
        }
        grantRandomBasicDiceCards(count: reward.bonusDiceCards)
        profile.streakDayIndex = (idx + 1) % 7
        profile.totalDaysClaimed += 1
        profile.lastDailyClaimDayStamp = todayStamp
        return reward
    }

    public func canClaimCumulative(_ milestone: ProgressionData.CumulativeMilestone) -> Bool {
        profile.totalDaysClaimed >= milestone.requiredDays && !profile.claimedCumulativeDays.contains(milestone.requiredDays)
    }

    @discardableResult
    public func claimCumulative(_ milestone: ProgressionData.CumulativeMilestone) -> Bool {
        guard canClaimCumulative(milestone) else { return false }
        profile.coins += milestone.coins
        profile.gems += milestone.gems
        if profile.chests.count < 4 {
            profile.chests.append(OwnedChest(tier: milestone.chest))
        }
        profile.claimedCumulativeDays.insert(milestone.requiredDays)
        return true
    }

    // MARK: - Bankruptcy Free Refill (Offline Guarantee)

    public var canClaimFreeRefill: Bool {
        profile.coins < 500
    }

    public func claimFreeRefill() {
        guard canClaimFreeRefill else { return }
        profile.coins += 2_000
    }

    // MARK: - Cosmetics Unlock & Equip

    public func canAfford(currency: CosmeticCurrency, price: Int) -> Bool {
        switch currency {
        case .coins: return profile.coins >= price
        case .gems: return profile.gems >= price
        case .fusionOnly: return false
        }
    }

    private func spend(currency: CosmeticCurrency, price: Int) -> Bool {
        guard canAfford(currency: currency, price: price) else { return false }
        switch currency {
        case .coins: profile.coins -= price
        case .gems: profile.gems -= price
        case .fusionOnly: return false
        }
        return true
    }

    @discardableResult
    public func unlockOrEquipDice(_ item: DiceSkinItem) -> Bool {
        if profile.ownedDiceSkins.contains(item.id) {
            profile.equippedDiceSkin = item.id
            return true
        }
        guard spend(currency: item.currency, price: item.price) else { return false }
        profile.ownedDiceSkins.insert(item.id)
        profile.equippedDiceSkin = item.id
        return true
    }

    @discardableResult
    public func unlockOrEquipAura(_ item: DiceAuraItem) -> Bool {
        if profile.ownedDiceAuras.contains(item.id) {
            profile.equippedDiceAura = item.id
            return true
        }
        guard spend(currency: item.currency, price: item.price) else { return false }
        profile.ownedDiceAuras.insert(item.id)
        profile.equippedDiceAura = item.id
        return true
    }

    @discardableResult
    public func unlockOrEquipBoard(_ item: BoardThemeItem) -> Bool {
        if profile.ownedBoardThemes.contains(item.id) {
            profile.equippedBoardTheme = item.id
            return true
        }
        guard spend(currency: item.currency, price: item.price) else { return false }
        profile.ownedBoardThemes.insert(item.id)
        profile.equippedBoardTheme = item.id
        return true
    }

    @discardableResult
    public func unlockOrEquipToken(_ item: TokenSkinItem) -> Bool {
        if profile.ownedTokenSkins.contains(item.id) {
            profile.equippedTokenSkin = item.id
            return true
        }
        guard spend(currency: item.currency, price: item.price) else { return false }
        profile.ownedTokenSkins.insert(item.id)
        profile.equippedTokenSkin = item.id
        return true
    }

    @discardableResult
    public func unlockOrEquipKillFx(_ item: EffectCosmeticItem) -> Bool {
        if profile.ownedKillEffects.contains(item.id) {
            profile.equippedKillEffect = item.id
            return true
        }
        guard spend(currency: item.currency, price: item.price) else { return false }
        profile.ownedKillEffects.insert(item.id)
        profile.equippedKillEffect = item.id
        return true
    }

    @discardableResult
    public func unlockOrEquipSafeFx(_ item: EffectCosmeticItem) -> Bool {
        if profile.ownedSafeEffects.contains(item.id) {
            profile.equippedSafeEffect = item.id
            return true
        }
        guard spend(currency: item.currency, price: item.price) else { return false }
        profile.ownedSafeEffects.insert(item.id)
        profile.equippedSafeEffect = item.id
        return true
    }

    @discardableResult
    public func unlockOrEquipTrail(_ item: EffectCosmeticItem) -> Bool {
        if profile.ownedTrails.contains(item.id) {
            profile.equippedTrail = item.id
            return true
        }
        guard spend(currency: item.currency, price: item.price) else { return false }
        profile.ownedTrails.insert(item.id)
        profile.equippedTrail = item.id
        return true
    }

    @discardableResult
    public func unlockOrEquipEntryFx(_ item: EffectCosmeticItem) -> Bool {
        if profile.ownedEntryEffects.contains(item.id) {
            profile.equippedEntryEffect = item.id
            return true
        }
        guard spend(currency: item.currency, price: item.price) else { return false }
        profile.ownedEntryEffects.insert(item.id)
        profile.equippedEntryEffect = item.id
        return true
    }

    @discardableResult
    public func unlockOrEquipAvatar(_ item: AvatarItem) -> Bool {
        if profile.ownedAvatars.contains(item.id) {
            profile.equippedAvatar = item.id
            return true
        }
        guard spend(currency: .coins, price: item.price) else { return false }
        profile.ownedAvatars.insert(item.id)
        profile.equippedAvatar = item.id
        return true
    }

    @discardableResult
    public func unlockOrEquipFrame(_ item: FrameItem) -> Bool {
        if profile.ownedFrames.contains(item.id) {
            profile.equippedFrame = item.id
            return true
        }
        guard spend(currency: .coins, price: item.price) else { return false }
        profile.ownedFrames.insert(item.id)
        profile.equippedFrame = item.id
        return true
    }

    // MARK: - Dice Fusion Crafting

    public func canCraftFusion(_ item: DiceSkinItem) -> Bool {
        guard let recipe = item.fusionRecipe, !profile.ownedDiceSkins.contains(item.id) else { return false }
        let c1 = profile.diceCards[recipe.dice1Id, default: 0]
        let c2 = profile.diceCards[recipe.dice2Id, default: 0]
        return c1 >= recipe.dice1Cards && c2 >= recipe.dice2Cards
    }

    @discardableResult
    public func craftFusion(_ item: DiceSkinItem) -> Bool {
        guard canCraftFusion(item), let recipe = item.fusionRecipe else { return false }
        profile.diceCards[recipe.dice1Id, default: 0] -= recipe.dice1Cards
        profile.diceCards[recipe.dice2Id, default: 0] -= recipe.dice2Cards
        profile.ownedDiceSkins.insert(item.id)
        profile.equippedDiceSkin = item.id
        profile.stats.fusionCrafted += 1
        profile.xp += 120
        return true
    }

    public func buyDiceCardPack(costCoins: Int = 1_200) -> [DiceCardDrop]? {
        guard profile.coins >= costCoins else { return nil }
        profile.coins -= costCoins
        return grantRandomBasicDiceCards(count: 3)
    }

    @discardableResult
    private func grantRandomBasicDiceCards(count: Int) -> [DiceCardDrop] {
        let ingredients = CosmeticsCatalog.diceSkins.filter { $0.fusionRecipe == nil && $0.id != "dice_ivory" }
        var granted: [String: Int] = [:]
        for _ in 0..<count {
            if let pick = ingredients.randomElement() {
                profile.diceCards[pick.id, default: 0] += 1
                granted[pick.id, default: 0] += 1
            }
        }
        return granted.map { DiceCardDrop(diceId: $0.key, count: $0.value) }.sorted { $0.diceId < $1.diceId }
    }

    // MARK: - Victory Chests

    public func openChest(_ chest: OwnedChest) -> ChestRewardDrop? {
        guard let idx = profile.chests.firstIndex(where: { $0.id == chest.id }) else { return nil }
        profile.chests.remove(at: idx)
        let coins = Int.random(in: chest.tier.coinRange)
        let gems = Int.random(in: chest.tier.gemRange)
        let cards = grantRandomBasicDiceCards(count: chest.tier.cardCount)
        profile.coins += coins
        profile.gems += gems
        profile.stats.chestsOpened += 1
        profile.xp += 45
        return ChestRewardDrop(tier: chest.tier, coins: coins, gems: gems, diceCards: cards)
    }

    // MARK: - Achievements

    public func metricValue(for metric: ProgressionData.AchievementMetric) -> Int {
        switch metric {
        case .tokensHomed:   return profile.stats.totalTokensHomed
        case .captures:      return profile.stats.totalCaptures
        case .masterWins:    return profile.stats.masterWins
        case .quickWins:     return profile.stats.quickWins
        case .sixesRolled:   return profile.stats.totalSixesRolled
        case .chestsOpened:  return profile.stats.chestsOpened
        case .fusionCrafted: return profile.stats.fusionCrafted
        case .teamWins:      return profile.stats.teamWins
        }
    }

    public func nextClaimableAchievementTier(for def: ProgressionData.AchievementDef) -> Int? {
        let claimed = profile.claimedAchievementTiers[def.id] ?? -1
        let nextTier = claimed + 1
        guard nextTier < def.milestones.count else { return nil }
        return metricValue(for: def.metric) >= def.milestones[nextTier] ? nextTier : nil
    }

    @discardableResult
    public func claimAchievement(_ def: ProgressionData.AchievementDef) -> Int? {
        guard let tier = nextClaimableAchievementTier(for: def) else { return nil }
        let gems = def.gemRewards[tier]
        profile.gems += gems
        profile.xp += 60
        profile.claimedAchievementTiers[def.id] = tier
        return gems
    }

    public var claimableBadgeCount: Int {
        var count = canClaimDailyReward ? 1 : 0
        count += profile.chests.count
        for def in ProgressionData.achievements where nextClaimableAchievementTier(for: def) != nil {
            count += 1
        }
        return count
    }

    // MARK: - Match Settlement

    public struct MatchSettlement: Sendable {
        public let won: Bool
        public let coinsDelta: Int
        public let xpEarned: Int
        public let awardedChest: ChestTier?
        public let previousRankTitle: String
        public let newRankTitle: String
    }

    public func deductStakeIfApplicable(_ stake: Int) {
        guard stake > 0 else { return }
        profile.coins = max(0, profile.coins - stake)
    }

    public func spendUndoFee(_ fee: Int) -> Bool {
        guard profile.coins >= fee else { return false }
        profile.coins -= fee
        return true
    }

    public func settleMatch(
        mode: GameMode,
        playerCount: Int,
        stake: Int,
        humanWon: Bool,
        humanCaptures: Int,
        humanHomed: Int,
        humanSixes: Int
    ) -> MatchSettlement {
        let prevRank = ProgressionData.rank(forXP: profile.xp).current.title

        profile.stats.matchesPlayed += 1
        profile.stats.totalCaptures += humanCaptures
        profile.stats.totalTokensHomed += humanHomed
        profile.stats.totalSixesRolled += humanSixes

        let payout: Int
        let xpEarned: Int
        var awardedChest: ChestTier? = nil

        if humanWon {
            profile.stats.matchesWon += 1
            profile.stats.currentWinStreak += 1
            profile.stats.bestWinStreak = max(profile.stats.bestWinStreak, profile.stats.currentWinStreak)
            if mode == .master { profile.stats.masterWins += 1 }
            if mode == .quick { profile.stats.quickWins += 1 }
            if mode == .teamUp { profile.stats.teamWins += 1 }

            let pot = stake > 0 ? stake * playerCount : 250
            payout = pot
            profile.coins += pot
            xpEarned = 85 + humanCaptures * 12 + humanHomed * 10
            profile.xp += xpEarned

            if profile.chests.count < 4 {
                let tier: ChestTier
                if stake >= 50_000 || profile.stats.currentWinStreak >= 5 {
                    tier = .crystal
                } else if stake >= 10_000 || mode == .master {
                    tier = .gold
                } else if stake >= 2_000 || profile.stats.currentWinStreak >= 2 {
                    tier = .silver
                } else {
                    tier = .wooden
                }
                profile.chests.append(OwnedChest(tier: tier))
                awardedChest = tier
            }
        } else {
            profile.stats.currentWinStreak = 0
            payout = 0
            xpEarned = 25 + humanCaptures * 8 + humanHomed * 5
            profile.xp += xpEarned
        }

        let newRank = ProgressionData.rank(forXP: profile.xp).current.title
        return MatchSettlement(
            won: humanWon,
            coinsDelta: humanWon ? payout : -stake,
            xpEarned: xpEarned,
            awardedChest: awardedChest,
            previousRankTitle: prevRank,
            newRankTitle: newRank
        )
    }

    public func makeHumanSeat(color: PlayerColor = .red) -> PlayerSeat {
        PlayerSeat(
            color: color,
            name: profile.playerName,
            isHuman: true,
            botDifficulty: .smart,
            avatarId: profile.equippedAvatar,
            frameId: profile.equippedFrame,
            diceSkinId: profile.equippedDiceSkin,
            diceAuraId: profile.equippedDiceAura,
            tokenSkinId: profile.equippedTokenSkin,
            killFxId: profile.equippedKillEffect,
            safeFxId: profile.equippedSafeEffect,
            trailId: profile.equippedTrail,
            entryFxId: profile.equippedEntryEffect
        )
    }

    public func resetAllProgress() {
        let lang = profile.settings.language
        var fresh = PersistedProfile()
        fresh.settings.language = lang
        fresh.settings.hasCompletedFTUE = true
        profile = fresh
    }
}
