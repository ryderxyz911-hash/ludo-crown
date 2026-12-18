import SwiftUI
import UIKit

public enum CosmeticRarity: String, Codable, CaseIterable, Sendable {
    case common
    case rare
    case epic
    case legendary

    public var title: String { rawValue.capitalized }

    public var color: Color {
        switch self {
        case .common:    return .secondary
        case .rare:      return Color(red: 0.20, green: 0.56, blue: 0.96)
        case .epic:      return Color(red: 0.65, green: 0.34, blue: 0.94)
        case .legendary: return Color(red: 0.95, green: 0.68, blue: 0.14)
        }
    }
}

public enum CosmeticCurrency: String, Codable, Sendable {
    case coins
    case gems
    case fusionOnly
}

public struct RGBColor: Codable, Equatable, Sendable {
    public let r: Double
    public let g: Double
    public let b: Double

    public init(_ r: Double, _ g: Double, _ b: Double) {
        self.r = r; self.g = g; self.b = b
    }

    public var uiColor: UIColor { UIColor(red: r, green: g, blue: b, alpha: 1) }
    public var swiftUIColor: Color { Color(red: r, green: g, blue: b) }
}

public struct FusionRecipe: Codable, Equatable, Sendable {
    public let dice1Id: String
    public let dice1Cards: Int
    public let dice2Id: String
    public let dice2Cards: Int
}

public struct DiceSkinItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let rarity: CosmeticRarity
    public let currency: CosmeticCurrency
    public let price: Int
    public let bodyColor: RGBColor
    public let borderColor: RGBColor
    public let pipColor: RGBColor
    public let glowColor: RGBColor
    public let sfxPitchShift: Float
    public let fusionRecipe: FusionRecipe?
}

public struct DiceAuraItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let rarity: CosmeticRarity
    public let currency: CosmeticCurrency
    public let price: Int
    public let primaryColor: RGBColor
    public let secondaryColor: RGBColor
    public let idleCycleSeconds: Double
    public let symbol: String
}

public struct BoardThemeItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let rarity: CosmeticRarity
    public let currency: CosmeticCurrency
    public let price: Int
    public let frameOuter: RGBColor
    public let frameInner: RGBColor
    public let cellLight: RGBColor
    public let cellAlt: RGBColor
    public let gridLine: RGBColor
    public let safeStarTint: RGBColor
    public let sceneBackdropTop: RGBColor
    public let sceneBackdropBottom: RGBColor
    public let symbol: String
}

public struct TokenSkinItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let rarity: CosmeticRarity
    public let currency: CosmeticCurrency
    public let price: Int
    public let emblem: String // procedural drawing style key
    public let rimColor: RGBColor
    public let symbol: String
}

public struct EffectCosmeticItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let rarity: CosmeticRarity
    public let currency: CosmeticCurrency
    public let price: Int
    public let primaryColor: RGBColor
    public let secondaryColor: RGBColor
    public let symbol: String
}

public struct AvatarItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let symbol: String
    public let bgColor: RGBColor
    public let price: Int
}

public struct FrameItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let rarity: CosmeticRarity
    public let ringStart: RGBColor
    public let ringEnd: RGBColor
    public let price: Int
}

/// 100% original offline cosmetic catalog inspired by the multi-tier rarity, fusion,
/// aura, board theme, token layer, and FX schemas studied in the pack.
public enum CosmeticsCatalog {

    // MARK: - 12 Original Dice Skins (8 Basic + 4 Fusion)
    public static let diceSkins: [DiceSkinItem] = [
        DiceSkinItem(id: "dice_ivory", name: "Ivory Classic", rarity: .common, currency: .coins, price: 0,
                     bodyColor: RGBColor(0.98, 0.97, 0.95), borderColor: RGBColor(0.80, 0.78, 0.72),
                     pipColor: RGBColor(0.14, 0.17, 0.28), glowColor: RGBColor(0.95, 0.78, 0.30),
                     sfxPitchShift: 0, fusionRecipe: nil),
        DiceSkinItem(id: "dice_obsidian", name: "Obsidian Gold", rarity: .common, currency: .coins, price: 1_500,
                     bodyColor: RGBColor(0.14, 0.15, 0.20), borderColor: RGBColor(0.92, 0.72, 0.22),
                     pipColor: RGBColor(0.98, 0.80, 0.26), glowColor: RGBColor(0.96, 0.74, 0.20),
                     sfxPitchShift: -120, fusionRecipe: nil),
        DiceSkinItem(id: "dice_ember", name: "Crimson Ember", rarity: .common, currency: .coins, price: 2_500,
                     bodyColor: RGBColor(0.76, 0.16, 0.20), borderColor: RGBColor(1.00, 0.56, 0.24),
                     pipColor: RGBColor(1.00, 0.92, 0.72), glowColor: RGBColor(1.00, 0.42, 0.16),
                     sfxPitchShift: -40, fusionRecipe: nil),
        DiceSkinItem(id: "dice_emerald", name: "Emerald Grove", rarity: .rare, currency: .coins, price: 4_000,
                     bodyColor: RGBColor(0.10, 0.50, 0.32), borderColor: RGBColor(0.46, 0.92, 0.64),
                     pipColor: RGBColor(0.94, 1.00, 0.92), glowColor: RGBColor(0.24, 0.88, 0.52),
                     sfxPitchShift: 60, fusionRecipe: nil),
        DiceSkinItem(id: "dice_arctic", name: "Arctic Crystal", rarity: .rare, currency: .coins, price: 5_000,
                     bodyColor: RGBColor(0.78, 0.93, 1.00), borderColor: RGBColor(0.32, 0.74, 0.98),
                     pipColor: RGBColor(0.08, 0.32, 0.62), glowColor: RGBColor(0.35, 0.82, 1.00),
                     sfxPitchShift: 180, fusionRecipe: nil),
        DiceSkinItem(id: "dice_cyber", name: "Cyber Volt", rarity: .rare, currency: .gems, price: 25,
                     bodyColor: RGBColor(0.11, 0.12, 0.26), borderColor: RGBColor(0.16, 0.90, 0.96),
                     pipColor: RGBColor(0.24, 0.96, 1.00), glowColor: RGBColor(0.16, 0.90, 0.96),
                     sfxPitchShift: 220, fusionRecipe: nil),
        DiceSkinItem(id: "dice_coral", name: "Sunset Coral", rarity: .rare, currency: .coins, price: 6_500,
                     bodyColor: RGBColor(0.96, 0.44, 0.36), borderColor: RGBColor(1.00, 0.82, 0.42),
                     pipColor: RGBColor(1.00, 0.98, 0.92), glowColor: RGBColor(1.00, 0.58, 0.30),
                     sfxPitchShift: 90, fusionRecipe: nil),
        DiceSkinItem(id: "dice_velvet", name: "Royal Velvet", rarity: .epic, currency: .gems, price: 45,
                     bodyColor: RGBColor(0.34, 0.14, 0.56), borderColor: RGBColor(0.96, 0.78, 0.34),
                     pipColor: RGBColor(1.00, 0.86, 0.46), glowColor: RGBColor(0.74, 0.42, 1.00),
                     sfxPitchShift: -80, fusionRecipe: nil),

        // 4 Fusion Dice (crafted from 2 basic dice card ingredients)
        DiceSkinItem(id: "dice_fusion_phoenix", name: "Solar Phoenix", rarity: .epic, currency: .fusionOnly, price: 0,
                     bodyColor: RGBColor(0.94, 0.34, 0.12), borderColor: RGBColor(1.00, 0.86, 0.26),
                     pipColor: RGBColor(1.00, 0.96, 0.72), glowColor: RGBColor(1.00, 0.56, 0.12),
                     sfxPitchShift: 140,
                     fusionRecipe: FusionRecipe(dice1Id: "dice_ember", dice1Cards: 2, dice2Id: "dice_coral", dice2Cards: 2)),
        DiceSkinItem(id: "dice_fusion_tempest", name: "Frost Tempest", rarity: .epic, currency: .fusionOnly, price: 0,
                     bodyColor: RGBColor(0.12, 0.46, 0.86), borderColor: RGBColor(0.68, 0.96, 1.00),
                     pipColor: RGBColor(0.90, 0.98, 1.00), glowColor: RGBColor(0.32, 0.86, 1.00),
                     sfxPitchShift: 260,
                     fusionRecipe: FusionRecipe(dice1Id: "dice_arctic", dice1Cards: 2, dice2Id: "dice_cyber", dice2Cards: 2)),
        DiceSkinItem(id: "dice_fusion_jade", name: "Jade Sovereign", rarity: .legendary, currency: .fusionOnly, price: 0,
                     bodyColor: RGBColor(0.06, 0.34, 0.26), borderColor: RGBColor(0.98, 0.80, 0.26),
                     pipColor: RGBColor(0.56, 1.00, 0.76), glowColor: RGBColor(0.36, 0.96, 0.64),
                     sfxPitchShift: 110,
                     fusionRecipe: FusionRecipe(dice1Id: "dice_emerald", dice1Cards: 3, dice2Id: "dice_obsidian", dice2Cards: 2)),
        DiceSkinItem(id: "dice_fusion_astral", name: "Astral Crown", rarity: .legendary, currency: .fusionOnly, price: 0,
                     bodyColor: RGBColor(0.18, 0.12, 0.42), borderColor: RGBColor(0.98, 0.78, 0.32),
                     pipColor: RGBColor(0.88, 0.76, 1.00), glowColor: RGBColor(0.82, 0.52, 1.00),
                     sfxPitchShift: 300,
                     fusionRecipe: FusionRecipe(dice1Id: "dice_velvet", dice1Cards: 3, dice2Id: "dice_cyber", dice2Cards: 3))
    ]

    // MARK: - 4 Dice Auras (+ None)
    public static let diceAuras: [DiceAuraItem] = [
        DiceAuraItem(id: "aura_none", name: "Classic Glow", rarity: .common, currency: .coins, price: 0,
                     primaryColor: RGBColor(1.0, 0.86, 0.36), secondaryColor: RGBColor(1.0, 0.96, 0.78),
                     idleCycleSeconds: 1.0, symbol: "sparkles"),
        DiceAuraItem(id: "aura_ember", name: "Ember Halo", rarity: .rare, currency: .coins, price: 4_500,
                     primaryColor: RGBColor(1.0, 0.42, 0.14), secondaryColor: RGBColor(1.0, 0.80, 0.20),
                     idleCycleSeconds: 1.0, symbol: "flame.fill"),
        DiceAuraItem(id: "aura_volt", name: "Volt Pulse", rarity: .epic, currency: .gems, price: 35,
                     primaryColor: RGBColor(0.18, 0.84, 1.0), secondaryColor: RGBColor(0.58, 0.95, 1.0),
                     idleCycleSeconds: 1.0, symbol: "bolt.fill"),
        DiceAuraItem(id: "aura_nebula", name: "Nebula Swirl", rarity: .epic, currency: .gems, price: 55,
                     primaryColor: RGBColor(0.72, 0.36, 1.0), secondaryColor: RGBColor(1.0, 0.44, 0.82),
                     idleCycleSeconds: 1.733, symbol: "hurricane"),
        DiceAuraItem(id: "aura_sovereign", name: "Sovereign Gold", rarity: .legendary, currency: .gems, price: 90,
                     primaryColor: RGBColor(0.98, 0.76, 0.18), secondaryColor: RGBColor(1.0, 0.95, 0.64),
                     idleCycleSeconds: 1.733, symbol: "crown.fill")
    ]

    // MARK: - 6 Board Themes
    public static let boardThemes: [BoardThemeItem] = [
        BoardThemeItem(id: "board_royal_wood", name: "Royal Walnut", rarity: .common, currency: .coins, price: 0,
                       frameOuter: RGBColor(0.32, 0.20, 0.11), frameInner: RGBColor(0.52, 0.35, 0.18),
                       cellLight: RGBColor(0.98, 0.96, 0.92), cellAlt: RGBColor(0.93, 0.90, 0.84),
                       gridLine: RGBColor(0.72, 0.66, 0.58), safeStarTint: RGBColor(0.84, 0.64, 0.16),
                       sceneBackdropTop: RGBColor(0.11, 0.15, 0.27), sceneBackdropBottom: RGBColor(0.06, 0.09, 0.17),
                       symbol: "checkerboard.rectangle"),
        BoardThemeItem(id: "board_marble", name: "Ivory Marble", rarity: .rare, currency: .coins, price: 5_000,
                       frameOuter: RGBColor(0.24, 0.26, 0.32), frameInner: RGBColor(0.84, 0.72, 0.42),
                       cellLight: RGBColor(0.97, 0.98, 0.99), cellAlt: RGBColor(0.90, 0.92, 0.95),
                       gridLine: RGBColor(0.76, 0.79, 0.84), safeStarTint: RGBColor(0.82, 0.66, 0.22),
                       sceneBackdropTop: RGBColor(0.16, 0.19, 0.26), sceneBackdropBottom: RGBColor(0.09, 0.11, 0.16),
                       symbol: "diamond.fill"),
        BoardThemeItem(id: "board_neon", name: "Midnight Neon", rarity: .epic, currency: .gems, price: 40,
                       frameOuter: RGBColor(0.08, 0.09, 0.18), frameInner: RGBColor(0.20, 0.82, 0.98),
                       cellLight: RGBColor(0.14, 0.16, 0.26), cellAlt: RGBColor(0.11, 0.13, 0.22),
                       gridLine: RGBColor(0.26, 0.32, 0.50), safeStarTint: RGBColor(0.22, 0.92, 0.98),
                       sceneBackdropTop: RGBColor(0.04, 0.05, 0.13), sceneBackdropBottom: RGBColor(0.02, 0.02, 0.07),
                       symbol: "bolt.circle.fill"),
        BoardThemeItem(id: "board_forest", name: "Forest Glade", rarity: .rare, currency: .coins, price: 7_500,
                       frameOuter: RGBColor(0.13, 0.28, 0.19), frameInner: RGBColor(0.42, 0.68, 0.40),
                       cellLight: RGBColor(0.94, 0.97, 0.92), cellAlt: RGBColor(0.86, 0.92, 0.83),
                       gridLine: RGBColor(0.62, 0.72, 0.60), safeStarTint: RGBColor(0.86, 0.66, 0.18),
                       sceneBackdropTop: RGBColor(0.07, 0.19, 0.13), sceneBackdropBottom: RGBColor(0.04, 0.10, 0.07),
                       symbol: "leaf.fill"),
        BoardThemeItem(id: "board_ocean", name: "Coral Reef", rarity: .epic, currency: .coins, price: 12_000,
                       frameOuter: RGBColor(0.07, 0.24, 0.38), frameInner: RGBColor(0.22, 0.72, 0.86),
                       cellLight: RGBColor(0.92, 0.97, 0.99), cellAlt: RGBColor(0.83, 0.93, 0.97),
                       gridLine: RGBColor(0.58, 0.75, 0.84), safeStarTint: RGBColor(0.95, 0.56, 0.34),
                       sceneBackdropTop: RGBColor(0.05, 0.18, 0.30), sceneBackdropBottom: RGBColor(0.03, 0.09, 0.18),
                       symbol: "water.waves"),
        BoardThemeItem(id: "board_desert", name: "Desert Palace", rarity: .legendary, currency: .gems, price: 75,
                       frameOuter: RGBColor(0.44, 0.26, 0.10), frameInner: RGBColor(0.94, 0.74, 0.26),
                       cellLight: RGBColor(0.99, 0.95, 0.86), cellAlt: RGBColor(0.94, 0.87, 0.73),
                       gridLine: RGBColor(0.78, 0.64, 0.44), safeStarTint: RGBColor(0.88, 0.54, 0.10),
                       sceneBackdropTop: RGBColor(0.26, 0.14, 0.09), sceneBackdropBottom: RGBColor(0.12, 0.07, 0.05),
                       symbol: "sun.max.fill")
    ]

    // MARK: - 6 Token ("Soldier") Skins
    public static let tokenSkins: [TokenSkinItem] = [
        TokenSkinItem(id: "token_classic", name: "Royal Pawn", rarity: .common, currency: .coins, price: 0,
                      emblem: "ring", rimColor: RGBColor(0.96, 0.96, 0.98), symbol: "circle.inset.filled"),
        TokenSkinItem(id: "token_shield", name: "Knight Crest", rarity: .rare, currency: .coins, price: 3_000,
                      emblem: "shield", rimColor: RGBColor(0.92, 0.76, 0.30), symbol: "shield.fill"),
        TokenSkinItem(id: "token_star", name: "Star Emblem", rarity: .rare, currency: .coins, price: 4_500,
                      emblem: "star", rimColor: RGBColor(1.00, 0.86, 0.36), symbol: "star.fill"),
        TokenSkinItem(id: "token_diamond", name: "Prism Facet", rarity: .epic, currency: .gems, price: 30,
                      emblem: "diamond", rimColor: RGBColor(0.76, 0.94, 1.00), symbol: "rhombus.fill"),
        TokenSkinItem(id: "token_lotus", name: "Lotus Seal", rarity: .epic, currency: .coins, price: 9_000,
                      emblem: "lotus", rimColor: RGBColor(1.00, 0.84, 0.60), symbol: "seal.fill"),
        TokenSkinItem(id: "token_bolt", name: "Thunder Crest", rarity: .legendary, currency: .gems, price: 60,
                      emblem: "bolt", rimColor: RGBColor(0.98, 0.82, 0.24), symbol: "bolt.shield.fill")
    ]

    // MARK: - Kill, Safe, Trail & Entry Effects
    public static let killEffects: [EffectCosmeticItem] = [
        EffectCosmeticItem(id: "kill_shockwave", name: "Shockwave Ring", rarity: .common, currency: .coins, price: 0,
                           primaryColor: RGBColor(1.0, 0.56, 0.20), secondaryColor: RGBColor(1.0, 0.90, 0.50), symbol: "circle.dotted"),
        EffectCosmeticItem(id: "kill_hammer", name: "Royal Hammer", rarity: .rare, currency: .coins, price: 4_000,
                           primaryColor: RGBColor(0.96, 0.74, 0.20), secondaryColor: RGBColor(1.0, 0.34, 0.24), symbol: "hammer.fill"),
        EffectCosmeticItem(id: "kill_lightning", name: "Lightning Strike", rarity: .epic, currency: .gems, price: 35,
                           primaryColor: RGBColor(0.24, 0.88, 1.0), secondaryColor: RGBColor(0.90, 0.98, 1.0), symbol: "bolt.fill"),
        EffectCosmeticItem(id: "kill_vortex", name: "Void Vortex", rarity: .legendary, currency: .gems, price: 65,
                           primaryColor: RGBColor(0.70, 0.30, 1.0), secondaryColor: RGBColor(1.0, 0.38, 0.78), symbol: "tornado")
    ]

    public static let safeEffects: [EffectCosmeticItem] = [
        EffectCosmeticItem(id: "safe_shield", name: "Golden Shield", rarity: .common, currency: .coins, price: 0,
                           primaryColor: RGBColor(0.96, 0.78, 0.22), secondaryColor: RGBColor(1.0, 0.95, 0.70), symbol: "checkmark.shield.fill"),
        EffectCosmeticItem(id: "safe_star", name: "Starlight Halo", rarity: .rare, currency: .coins, price: 3_500,
                           primaryColor: RGBColor(0.32, 0.86, 1.0), secondaryColor: RGBColor(0.94, 0.98, 1.0), symbol: "sparkle"),
        EffectCosmeticItem(id: "safe_prism", name: "Prism Barrier", rarity: .epic, currency: .gems, price: 30,
                           primaryColor: RGBColor(0.32, 0.92, 0.62), secondaryColor: RGBColor(0.68, 0.42, 1.0), symbol: "hexagon.fill")
    ]

    public static let trails: [EffectCosmeticItem] = [
        EffectCosmeticItem(id: "trail_none", name: "Clean Hop", rarity: .common, currency: .coins, price: 0,
                           primaryColor: RGBColor(0.9, 0.9, 0.95), secondaryColor: RGBColor(1, 1, 1), symbol: "circle"),
        EffectCosmeticItem(id: "trail_stardust", name: "Stardust", rarity: .rare, currency: .coins, price: 3_000,
                           primaryColor: RGBColor(1.0, 0.86, 0.32), secondaryColor: RGBColor(1.0, 0.98, 0.80), symbol: "sparkles"),
        EffectCosmeticItem(id: "trail_flame", name: "Ember Wake", rarity: .epic, currency: .coins, price: 7_500,
                           primaryColor: RGBColor(1.0, 0.42, 0.14), secondaryColor: RGBColor(1.0, 0.78, 0.22), symbol: "flame.fill"),
        EffectCosmeticItem(id: "trail_aurora", name: "Aurora Ribbon", rarity: .legendary, currency: .gems, price: 50,
                           primaryColor: RGBColor(0.24, 0.92, 0.80), secondaryColor: RGBColor(0.68, 0.40, 1.0), symbol: "wind")
    ]

    public static let entryEffects: [EffectCosmeticItem] = [
        EffectCosmeticItem(id: "entry_tier1", name: "Crown Flash", rarity: .common, currency: .coins, price: 0,
                           primaryColor: RGBColor(0.96, 0.78, 0.26), secondaryColor: RGBColor(1.0, 0.95, 0.76), symbol: "crown"),
        EffectCosmeticItem(id: "entry_tier2", name: "Flame Ring", rarity: .epic, currency: .coins, price: 8_000,
                           primaryColor: RGBColor(1.0, 0.44, 0.16), secondaryColor: RGBColor(1.0, 0.82, 0.26), symbol: "flame.circle.fill"),
        EffectCosmeticItem(id: "entry_tier3", name: "Sovereign Nova", rarity: .legendary, currency: .gems, price: 60,
                           primaryColor: RGBColor(0.64, 0.36, 1.0), secondaryColor: RGBColor(0.22, 0.90, 1.0), symbol: "burst.fill")
    ]

    // MARK: - Avatars & Profile Frames
    public static let avatars: [AvatarItem] = [
        AvatarItem(id: "avatar_crown", name: "Royal", symbol: "crown.fill", bgColor: RGBColor(0.84, 0.58, 0.12), price: 0),
        AvatarItem(id: "avatar_knight", name: "Shield", symbol: "shield.lefthalf.filled", bgColor: RGBColor(0.20, 0.46, 0.86), price: 0),
        AvatarItem(id: "avatar_flame", name: "Blaze", symbol: "flame.fill", bgColor: RGBColor(0.86, 0.26, 0.24), price: 1_000),
        AvatarItem(id: "avatar_bolt", name: "Spark", symbol: "bolt.fill", bgColor: RGBColor(0.14, 0.66, 0.78), price: 1_500),
        AvatarItem(id: "avatar_star", name: "Astral", symbol: "star.circle.fill", bgColor: RGBColor(0.54, 0.28, 0.84), price: 2_500),
        AvatarItem(id: "avatar_leaf", name: "Sylvan", symbol: "leaf.fill", bgColor: RGBColor(0.16, 0.64, 0.36), price: 2_500),
        AvatarItem(id: "avatar_moon", name: "Lunar", symbol: "moon.stars.fill", bgColor: RGBColor(0.22, 0.26, 0.58), price: 3_500),
        AvatarItem(id: "avatar_trophy", name: "Victor", symbol: "trophy.fill", bgColor: RGBColor(0.76, 0.48, 0.10), price: 5_000)
    ]

    public static let frames: [FrameItem] = [
        FrameItem(id: "frame_classic", name: "Silver Trim", rarity: .common, ringStart: RGBColor(0.72, 0.76, 0.82), ringEnd: RGBColor(0.50, 0.54, 0.62), price: 0),
        FrameItem(id: "frame_gold", name: "Gilded Crown", rarity: .rare, ringStart: RGBColor(0.98, 0.80, 0.24), ringEnd: RGBColor(0.78, 0.48, 0.08), price: 2_500),
        FrameItem(id: "frame_emerald", name: "Emerald Crest", rarity: .rare, ringStart: RGBColor(0.26, 0.88, 0.52), ringEnd: RGBColor(0.08, 0.50, 0.30), price: 4_000),
        FrameItem(id: "frame_cyber", name: "Neon Prism", rarity: .epic, ringStart: RGBColor(0.18, 0.90, 1.00), ringEnd: RGBColor(0.62, 0.34, 1.00), price: 7_500),
        FrameItem(id: "frame_crimson", name: "Crimson Valor", rarity: .epic, ringStart: RGBColor(0.98, 0.30, 0.34), ringEnd: RGBColor(0.98, 0.68, 0.18), price: 10_000),
        FrameItem(id: "frame_sovereign", name: "Sovereign Aurora", rarity: .legendary, ringStart: RGBColor(0.98, 0.76, 0.22), ringEnd: RGBColor(0.74, 0.38, 1.00), price: 18_000)
    ]

    // MARK: - Lookup Helpers
    public static func diceSkin(_ id: String) -> DiceSkinItem {
        diceSkins.first { $0.id == id } ?? diceSkins[0]
    }
    public static func diceAura(_ id: String) -> DiceAuraItem {
        diceAuras.first { $0.id == id } ?? diceAuras[0]
    }
    public static func boardTheme(_ id: String) -> BoardThemeItem {
        boardThemes.first { $0.id == id } ?? boardThemes[0]
    }
    public static func tokenSkin(_ id: String) -> TokenSkinItem {
        tokenSkins.first { $0.id == id } ?? tokenSkins[0]
    }
    public static func killEffect(_ id: String) -> EffectCosmeticItem {
        killEffects.first { $0.id == id } ?? killEffects[0]
    }
    public static func safeEffect(_ id: String) -> EffectCosmeticItem {
        safeEffects.first { $0.id == id } ?? safeEffects[0]
    }
    public static func trail(_ id: String) -> EffectCosmeticItem {
        trails.first { $0.id == id } ?? trails[0]
    }
    public static func entryEffect(_ id: String) -> EffectCosmeticItem {
        entryEffects.first { $0.id == id } ?? entryEffects[0]
    }
    public static func avatar(_ id: String) -> AvatarItem {
        avatars.first { $0.id == id } ?? avatars[0]
    }
    public static func frame(_ id: String) -> FrameItem {
        frames.first { $0.id == id } ?? frames[0]
    }
}
