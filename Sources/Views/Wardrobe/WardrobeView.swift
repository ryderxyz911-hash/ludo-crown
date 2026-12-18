import SwiftUI

enum WardrobeCategory: String, CaseIterable, Identifiable {
    case dice = "Dice"
    case auras = "Auras"
    case boards = "Boards"
    case tokens = "Soldiers"
    case effects = "FX"

    var id: String { rawValue }
}

struct WardrobeView: View {
    @Environment(PlayerProfileStore.self) private var store
    @State private var category: WardrobeCategory = .dice
    @State private var showFusionLab: Bool = false

    private let columns = [
        GridItem(.flexible(), spacing: ThemeTokens.spaceM),
        GridItem(.flexible(), spacing: ThemeTokens.spaceM)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ThemeTokens.spaceL) {
                    Picker("Category", selection: $category) {
                        ForEach(WardrobeCategory.allCases) { cat in
                            Text(cat.rawValue).tag(cat)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch category {
                    case .dice:    diceGrid
                    case .auras:   auraGrid
                    case .boards:  boardGrid
                    case .tokens:  tokenGrid
                    case .effects: effectsSection
                    }
                }
                .padding(.horizontal, ThemeTokens.spaceL)
                .padding(.vertical, ThemeTokens.spaceM)
            }
            .background(ThemeTokens.pageBackground)
            .navigationTitle("Wardrobe")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fusion Lab", systemImage: "flame.fill") {
                        showFusionLab = true
                    }
                    .buttonStyle(.glass)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: ThemeTokens.spaceM) {
                        CurrencyBadge(systemImage: "dollarsign.circle.fill", tint: ThemeTokens.crownGold, amount: store.profile.coins, label: "Coins")
                        CurrencyBadge(systemImage: "diamond.fill", tint: ThemeTokens.gemCyan, amount: store.profile.gems, label: "Gems")
                    }
                    .padding(.horizontal, ThemeTokens.spaceXS)
                }
            }
            .sheet(isPresented: $showFusionLab) {
                FusionLabView()
            }
        }
    }

    // MARK: - Dice Skins Grid

    private var diceGrid: some View {
        LazyVGrid(columns: columns, spacing: ThemeTokens.spaceM) {
            ForEach(CosmeticsCatalog.diceSkins) { item in
                let owned = store.profile.ownedDiceSkins.contains(item.id)
                let equipped = store.profile.equippedDiceSkin == item.id
                CosmeticTileCard(
                    title: item.name,
                    rarity: item.rarity,
                    owned: owned,
                    equipped: equipped,
                    currency: item.currency,
                    price: item.price,
                    canAfford: store.canAfford(currency: item.currency, price: item.price),
                    swatch: {
                        DiceMiniSwatch(skin: item)
                    },
                    action: {
                        if item.currency == .fusionOnly && !owned {
                            showFusionLab = true
                        } else if store.unlockOrEquipDice(item) {
                            SoundBank.shared.play(owned ? .uiClick : .coinCollect)
                        }
                    }
                )
            }
        }
    }

    // MARK: - Dice Auras Grid

    private var auraGrid: some View {
        LazyVGrid(columns: columns, spacing: ThemeTokens.spaceM) {
            ForEach(CosmeticsCatalog.diceAuras) { item in
                let owned = store.profile.ownedDiceAuras.contains(item.id)
                let equipped = store.profile.equippedDiceAura == item.id
                CosmeticTileCard(
                    title: item.name,
                    rarity: item.rarity,
                    owned: owned,
                    equipped: equipped,
                    currency: item.currency,
                    price: item.price,
                    canAfford: store.canAfford(currency: item.currency, price: item.price),
                    swatch: {
                        GradientEmblemSwatch(c1: item.primaryColor.swiftUIColor, c2: item.secondaryColor.swiftUIColor, symbol: item.symbol)
                    },
                    action: {
                        if store.unlockOrEquipAura(item) {
                            SoundBank.shared.play(owned ? .uiClick : .coinCollect)
                        }
                    }
                )
            }
        }
    }

    // MARK: - Board Themes Grid

    private var boardGrid: some View {
        LazyVGrid(columns: columns, spacing: ThemeTokens.spaceM) {
            ForEach(CosmeticsCatalog.boardThemes) { item in
                let owned = store.profile.ownedBoardThemes.contains(item.id)
                let equipped = store.profile.equippedBoardTheme == item.id
                CosmeticTileCard(
                    title: item.name,
                    rarity: item.rarity,
                    owned: owned,
                    equipped: equipped,
                    currency: item.currency,
                    price: item.price,
                    canAfford: store.canAfford(currency: item.currency, price: item.price),
                    swatch: {
                        GradientEmblemSwatch(c1: item.frameOuter.swiftUIColor, c2: item.frameInner.swiftUIColor, symbol: item.symbol)
                    },
                    action: {
                        if store.unlockOrEquipBoard(item) {
                            SoundBank.shared.play(owned ? .uiClick : .coinCollect)
                        }
                    }
                )
            }
        }
    }

    // MARK: - Token Skins Grid

    private var tokenGrid: some View {
        LazyVGrid(columns: columns, spacing: ThemeTokens.spaceM) {
            ForEach(CosmeticsCatalog.tokenSkins) { item in
                let owned = store.profile.ownedTokenSkins.contains(item.id)
                let equipped = store.profile.equippedTokenSkin == item.id
                CosmeticTileCard(
                    title: item.name,
                    rarity: item.rarity,
                    owned: owned,
                    equipped: equipped,
                    currency: item.currency,
                    price: item.price,
                    canAfford: store.canAfford(currency: item.currency, price: item.price),
                    swatch: {
                        GradientEmblemSwatch(c1: ThemeTokens.color(for: .red), c2: item.rimColor.swiftUIColor, symbol: item.symbol)
                    },
                    action: {
                        if store.unlockOrEquipToken(item) {
                            SoundBank.shared.play(owned ? .uiClick : .coinCollect)
                        }
                    }
                )
            }
        }
    }

    // MARK: - Kill / Safe / Trail / Entry FX

    private var effectsSection: some View {
        VStack(alignment: .leading, spacing: ThemeTokens.spaceXL) {
            fxGroup(title: "Capture Effects", items: CosmeticsCatalog.killEffects,
                    ownedSet: store.profile.ownedKillEffects, equippedId: store.profile.equippedKillEffect) { item in
                if store.unlockOrEquipKillFx(item) { SoundBank.shared.play(.captureImpact) }
            }
            fxGroup(title: "Safe Cell Shields", items: CosmeticsCatalog.safeEffects,
                    ownedSet: store.profile.ownedSafeEffects, equippedId: store.profile.equippedSafeEffect) { item in
                if store.unlockOrEquipSafeFx(item) { SoundBank.shared.play(.safeShield) }
            }
            fxGroup(title: "Soldier Trails", items: CosmeticsCatalog.trails,
                    ownedSet: store.profile.ownedTrails, equippedId: store.profile.equippedTrail) { item in
                if store.unlockOrEquipTrail(item) { SoundBank.shared.play(.tokenMove) }
            }
            fxGroup(title: "Match Entry Flair", items: CosmeticsCatalog.entryEffects,
                    ownedSet: store.profile.ownedEntryEffects, equippedId: store.profile.equippedEntryEffect) { item in
                if store.unlockOrEquipEntryFx(item) { SoundBank.shared.play(.homeReach) }
            }
        }
    }

    private func fxGroup(
        title: String,
        items: [EffectCosmeticItem],
        ownedSet: Set<String>,
        equippedId: String,
        onTap: @escaping (EffectCosmeticItem) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
            Text(title).font(.headline)
            LazyVGrid(columns: columns, spacing: ThemeTokens.spaceM) {
                ForEach(items) { item in
                    CosmeticTileCard(
                        title: item.name,
                        rarity: item.rarity,
                        owned: ownedSet.contains(item.id),
                        equipped: equippedId == item.id,
                        currency: item.currency,
                        price: item.price,
                        canAfford: store.canAfford(currency: item.currency, price: item.price),
                        swatch: {
                            GradientEmblemSwatch(c1: item.primaryColor.swiftUIColor, c2: item.secondaryColor.swiftUIColor, symbol: item.symbol)
                        },
                        action: { onTap(item) }
                    )
                }
            }
        }
    }
}

// MARK: - Reusable Solid Semantic Cosmetic Tile (Max 3 Data Points, >= 44pt Action)

private struct CosmeticTileCard<Swatch: View>: View {
    let title: String
    let rarity: CosmeticRarity
    let owned: Bool
    let equipped: Bool
    let currency: CosmeticCurrency
    let price: Int
    let canAfford: Bool
    @ViewBuilder let swatch: () -> Swatch
    let action: () -> Void

    private var actionLabel: String {
        if equipped { return "Equipped" }
        if owned { return "Equip" }
        if currency == .fusionOnly { return "Forge in Lab" }
        let unit = (currency == .gems) ? "Gems" : "Coins"
        return "\(ThemeTokens.formatCompact(price)) \(unit)"
    }

    private var isButtonDisabled: Bool {
        if equipped { return true }
        if owned || currency == .fusionOnly { return false }
        return !canAfford
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
            HStack {
                swatch()
                Spacer()
                Text(rarity.title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(rarity.color)
                    .padding(.horizontal, ThemeTokens.spaceS)
                    .padding(.vertical, ThemeTokens.spaceXS)
                    .background(rarity.color.opacity(0.14), in: Capsule())
            }

            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Button(action: action) {
                Text(actionLabel)
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, minHeight: ThemeTokens.minTapTarget - 4)
            }
            .buttonStyle(.glass)
            .tint(equipped ? ThemeTokens.successGreen : (owned ? .accentColor : ThemeTokens.crownGold))
            .disabled(isButtonDisabled)
        }
        .padding(ThemeTokens.spaceM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ThemeTokens.cardBackground, in: RoundedRectangle(cornerRadius: ThemeTokens.radiusCard, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ThemeTokens.radiusCard, style: .continuous)
                .strokeBorder(equipped ? ThemeTokens.successGreen.opacity(0.65) : .clear, lineWidth: 1.5)
        )
    }
}

struct DiceMiniSwatch: View {
    let skin: DiceSkinItem

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(skin.bodyColor.swiftUIColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(skin.borderColor.swiftUIColor, lineWidth: 2.5)
                )
            Image(systemName: "die.face.6.fill")
                .font(.title2)
                .foregroundStyle(skin.pipColor.swiftUIColor)
        }
        .frame(width: 48, height: 48)
        .accessibilityHidden(true)
    }
}

private struct GradientEmblemSwatch: View {
    let c1: Color
    let c2: Color
    let symbol: String

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(LinearGradient(colors: [c1, c2], startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
        }
        .frame(width: 48, height: 48)
        .accessibilityHidden(true)
    }
}

#Preview {
    WardrobeView()
        .environment(PlayerProfileStore())
}
