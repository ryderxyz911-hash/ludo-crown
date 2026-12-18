import Foundation

// MARK: - Stake Tiers (from extracted ROOM_COSTS_coins)

public enum ProgressionData {
    public static let stakeTiers: [Int] = [0, 500, 2_000, 10_000, 50_000, 250_000, 2_000_000]

    // MARK: - 7-Day Daily Streak Rewards (inspired by dailyRewardsConfig)
    public struct DailyRewardDay: Identifiable, Sendable {
        public let day: Int
        public var id: Int { day }
        public let coins: Int
        public let gems: Int
        public let bonusChest: ChestTier?
        public let bonusDiceCards: Int
    }

    public static let sevenDayStreak: [DailyRewardDay] = [
        DailyRewardDay(day: 1, coins: 500, gems: 0, bonusChest: nil, bonusDiceCards: 1),
        DailyRewardDay(day: 2, coins: 650, gems: 5, bonusChest: nil, bonusDiceCards: 1),
        DailyRewardDay(day: 3, coins: 800, gems: 5, bonusChest: .wooden, bonusDiceCards: 1),
        DailyRewardDay(day: 4, coins: 1_000, gems: 10, bonusChest: nil, bonusDiceCards: 2),
        DailyRewardDay(day: 5, coins: 1_250, gems: 10, bonusChest: .silver, bonusDiceCards: 2),
        DailyRewardDay(day: 6, coins: 1_600, gems: 15, bonusChest: nil, bonusDiceCards: 2),
        DailyRewardDay(day: 7, coins: 2_500, gems: 25, bonusChest: .gold, bonusDiceCards: 3)
    ]

    public struct CumulativeMilestone: Identifiable, Sendable {
        public let requiredDays: Int
        public var id: Int { requiredDays }
        public let coins: Int
        public let gems: Int
        public let chest: ChestTier
    }

    public static let cumulativeMilestones: [CumulativeMilestone] = [
        CumulativeMilestone(requiredDays: 7, coins: 1_500, gems: 10, chest: .silver),
        CumulativeMilestone(requiredDays: 15, coins: 3_000, gems: 20, chest: .gold),
        CumulativeMilestone(requiredDays: 22, coins: 5_000, gems: 30, chest: .gold),
        CumulativeMilestone(requiredDays: 30, coins: 10_000, gems: 60, chest: .crystal)
    ]

    // MARK: - XP Ranks (inspired by levelConfig)
    public struct RankTier: Sendable {
        public let level: Int
        public let minXP: Int
        public let title: String
    }

    public static let rankTiers: [RankTier] = [
        RankTier(level: 1, minXP: 0, title: "Trainee"),
        RankTier(level: 2, minXP: 50, title: "Novice"),
        RankTier(level: 3, minXP: 120, title: "Rookie"),
        RankTier(level: 4, minXP: 220, title: "Student"),
        RankTier(level: 5, minXP: 350, title: "Amateur I"),
        RankTier(level: 6, minXP: 520, title: "Amateur II"),
        RankTier(level: 7, minXP: 740, title: "Skilled I"),
        RankTier(level: 8, minXP: 1_000, title: "Skilled II"),
        RankTier(level: 9, minXP: 1_350, title: "Semi-Pro"),
        RankTier(level: 10, minXP: 1_800, title: "Tactician"),
        RankTier(level: 11, minXP: 2_400, title: "Champion"),
        RankTier(level: 12, minXP: 3_200, title: "Master"),
        RankTier(level: 13, minXP: 4_300, title: "Grandmaster"),
        RankTier(level: 14, minXP: 5_800, title: "Sovereign Legend")
    ]

    public static func rank(forXP xp: Int) -> (current: RankTier, next: RankTier?, progress: Double) {
        var idx = 0
        for i in rankTiers.indices where xp >= rankTiers[i].minXP {
            idx = i
        }
        let current = rankTiers[idx]
        let next = (idx + 1 < rankTiers.count) ? rankTiers[idx + 1] : nil
        let ratio: Double
        if let n = next {
            let span = max(1, n.minXP - current.minXP)
            ratio = min(1.0, Double(xp - current.minXP) / Double(span))
        } else {
            ratio = 1.0
        }
        return (current, next, ratio)
    }

    // MARK: - Achievements (Multi-Milestone)
    public enum AchievementMetric: String, Codable, Sendable {
        case tokensHomed
        case captures
        case masterWins
        case quickWins
        case sixesRolled
        case chestsOpened
        case fusionCrafted
        case teamWins
    }

    public struct AchievementDef: Identifiable, Sendable {
        public let id: String
        public let title: String
        public let detailTemplate: String
        public let metric: AchievementMetric
        public let milestones: [Int]
        public let gemRewards: [Int]
        public let symbol: String
    }

    public static let achievements: [AchievementDef] = [
        AchievementDef(id: "ach_home", title: "Homeward March", detailTemplate: "Bring %d soldiers home",
                       metric: .tokensHomed, milestones: [4, 25, 100], gemRewards: [10, 25, 60], symbol: "house.fill"),
        AchievementDef(id: "ach_kills", title: "Tactical Striker", detailTemplate: "Capture %d opponent soldiers",
                       metric: .captures, milestones: [5, 30, 120], gemRewards: [10, 25, 60], symbol: "scope"),
        AchievementDef(id: "ach_master", title: "Master Strategist", detailTemplate: "Win %d Master mode matches",
                       metric: .masterWins, milestones: [1, 10, 40], gemRewards: [15, 35, 80], symbol: "shield.lefthalf.filled"),
        AchievementDef(id: "ach_quick", title: "Lightning Victor", detailTemplate: "Win %d Quick mode matches",
                       metric: .quickWins, milestones: [2, 15, 50], gemRewards: [10, 25, 55], symbol: "bolt.fill"),
        AchievementDef(id: "ach_sixes", title: "Lucky Sixes", detailTemplate: "Roll %d sixes",
                       metric: .sixesRolled, milestones: [15, 80, 250], gemRewards: [10, 20, 50], symbol: "dice.fill"),
        AchievementDef(id: "ach_chests", title: "Vault Opener", detailTemplate: "Open %d Victory Chests",
                       metric: .chestsOpened, milestones: [3, 15, 50], gemRewards: [10, 25, 65], symbol: "shippingbox.fill"),
        AchievementDef(id: "ach_fusion", title: "Fusion Artisan", detailTemplate: "Forge %d Fusion Dice",
                       metric: .fusionCrafted, milestones: [1, 2, 4], gemRewards: [20, 40, 100], symbol: "flame.fill"),
        AchievementDef(id: "ach_team", title: "Allied Forces", detailTemplate: "Win %d 2v2 Team matches",
                       metric: .teamWins, milestones: [1, 10, 35], gemRewards: [15, 30, 70], symbol: "person.2.fill")
    ]

    // MARK: - Quick-Chat Taunts & Animated Emojis
    public struct TauntItem: Identifiable, Sendable {
        public let id: String
        public let en: String
        public let ur: String
        public let ar: String
        public let hi: String
        public let es: String

        public func text(for lang: AppLanguage) -> String {
            switch lang {
            case .english: return en
            case .urdu:    return ur
            case .arabic:  return ar
            case .hindi:   return hi
            case .spanish: return es
            }
        }
    }

    public static let taunts: [TauntItem] = [
        TauntItem(id: "t1", en: "Good luck!", ur: "Best of luck!", ar: "حظاً سعيداً!", hi: "शुभकामनाएँ!", es: "¡Buena suerte!"),
        TauntItem(id: "t2", en: "Nice move!", ur: "Zabardast chaal!", ar: "حركة رائعة!", hi: "बढ़िया चाल!", es: "¡Buena jugada!"),
        TauntItem(id: "t3", en: "Watch out!", ur: "Bach ke rehna!", ar: "انتبه!", hi: "संभल के!", es: "¡Cuidado!"),
        TauntItem(id: "t4", en: "Oops!", ur: "Oops!", ar: "عفواً!", hi: "ओह!", es: "¡Ups!"),
        TauntItem(id: "t5", en: "My day today!", ur: "Aaj mera din hai!", ar: "اليوم يومي!", hi: "आज मेरा दिन है!", es: "¡Hoy es mi día!"),
        TauntItem(id: "t6", en: "Please spare me!", ur: "Abhi mat maro!", ar: "لا تأكل قطعتي!", hi: "अभी मत काटो!", es: "¡No me captures!"),
        TauntItem(id: "t7", en: "Well played!", ur: "Kamaal khela!", ar: "أحسنت اللعب!", hi: "अच्छा खेले!", es: "¡Bien jugado!"),
        TauntItem(id: "t8", en: "Unlucky!", ur: "Qismat kharab!", ar: "حظ سيئ!", hi: "दुर्भाग्य!", es: "¡Mala suerte!")
    ]

    public struct QuickEmoji: Identifiable, Sendable {
        public let id: String
        public let glyph: String
        public let label: String
    }

    public static let quickEmojis: [QuickEmoji] = [
        QuickEmoji(id: "e1", glyph: "😎", label: "Cool"),
        QuickEmoji(id: "e2", glyph: "🔥", label: "Fire"),
        QuickEmoji(id: "e3", glyph: "😂", label: "Laugh"),
        QuickEmoji(id: "e4", glyph: "😱", label: "Shock"),
        QuickEmoji(id: "e5", glyph: "👑", label: "Crown"),
        QuickEmoji(id: "e6", glyph: "👏", label: "Clap")
    ]
}

// MARK: - Chests

public enum ChestTier: String, Codable, CaseIterable, Sendable {
    case wooden
    case silver
    case gold
    case crystal

    public var title: String {
        switch self {
        case .wooden:  return "Wooden Chest"
        case .silver:  return "Silver Chest"
        case .gold:    return "Gold Chest"
        case .crystal: return "Crystal Chest"
        }
    }

    public var symbol: String {
        switch self {
        case .wooden:  return "shippingbox.fill"
        case .silver:  return "archivebox.fill"
        case .gold:    return "crown.fill"
        case .crystal: return "diamond.fill"
        }
    }

    public var coinRange: ClosedRange<Int> {
        switch self {
        case .wooden:  return 300...650
        case .silver:  return 750...1_600
        case .gold:    return 1_800...4_000
        case .crystal: return 4_500...9_500
        }
    }

    public var gemRange: ClosedRange<Int> {
        switch self {
        case .wooden:  return 2...6
        case .silver:  return 6...14
        case .gold:    return 14...28
        case .crystal: return 30...55
        }
    }

    public var cardCount: Int {
        switch self {
        case .wooden:  return 1
        case .silver:  return 2
        case .gold:    return 3
        case .crystal: return 5
        }
    }
}

public struct OwnedChest: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let tier: ChestTier
    public let earnedAt: Date

    public init(id: UUID = UUID(), tier: ChestTier, earnedAt: Date = Date()) {
        self.id = id
        self.tier = tier
        self.earnedAt = earnedAt
    }
}

public struct DiceCardDrop: Identifiable, Equatable, Sendable {
    public var id: String { diceId }
    public let diceId: String
    public let count: Int

    public init(diceId: String, count: Int) {
        self.diceId = diceId
        self.count = count
    }
}

public struct ChestRewardDrop: Identifiable, Equatable, Sendable {
    public let id = UUID()
    public let tier: ChestTier
    public let coins: Int
    public let gems: Int
    public let diceCards: [DiceCardDrop]

    public static func == (lhs: ChestRewardDrop, rhs: ChestRewardDrop) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Localization

public enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case urdu = "ur"
    case arabic = "ar"
    case hindi = "hi"
    case spanish = "es"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .english: return "English"
        case .urdu:    return "Urdu (اردو)"
        case .arabic:  return "Arabic (العربية)"
        case .hindi:   return "Hindi (हिन्दी)"
        case .spanish: return "Español"
        }
    }
}
