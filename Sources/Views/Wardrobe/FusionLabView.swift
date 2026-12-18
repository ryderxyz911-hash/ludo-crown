import SwiftUI

/// Dice Fusion Lab inspired by `diceConfig` fusion recipes (`f1_dice`/`f2_dice`)
/// and the measured `dice_fusion_popup` timeline (entry 1.0s -> merging 0.30s -> mergeEnd 1.42s).
struct FusionLabView: View {
    @Environment(PlayerProfileStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var forgingDice: DiceSkinItem? = nil
    @State private var fusionPhase: Int = 0 // 0 idle, 1 merging, 2 forged
    @State private var packDropMessage: String? = nil

    private var fusionDice: [DiceSkinItem] {
        CosmeticsCatalog.diceSkins.filter { $0.fusionRecipe != nil }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ThemeTokens.spaceXL) {
                    // Card Pack Card (earn cards offline using coins)
                    ContentSurfaceCard {
                        HStack(spacing: ThemeTokens.spaceM) {
                            Image(systemName: "rectangle.stack.badge.plus")
                                .font(.title2)
                                .foregroundStyle(ThemeTokens.crownGold)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Dice Card Pack")
                                    .font(.headline)
                                Text("3 random fusion ingredient cards")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("1.2K Coins") {
                                if let drops = store.buyDiceCardPack() {
                                    SoundBank.shared.play(.chestOpen)
                                    let names = drops.map { "\(CosmeticsCatalog.diceSkin($0.diceId).name) ×\($0.count)" }
                                    packDropMessage = "Received: " + names.joined(separator: ", ")
                                }
                            }
                            .font(.footnote.weight(.semibold))
                            .monospacedDigit()
                            .buttonStyle(.glassProminent)
                            .tint(ThemeTokens.crownGold)
                            .disabled(store.profile.coins < 1_200)
                        }
                    }

                    if let msg = packDropMessage {
                        Text(msg)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(ThemeTokens.successGreen)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Active Fusion Ritual Banner
                    if let target = forgingDice {
                        ContentSurfaceCard {
                            VStack(spacing: ThemeTokens.spaceM) {
                                ZStack {
                                    Circle()
                                        .fill(target.glowColor.swiftUIColor.opacity(fusionPhase == 2 ? 0.35 : 0.16))
                                        .frame(width: 96, height: 96)
                                        .scaleEffect(fusionPhase == 1 ? 1.25 : 1.0)
                                    DiceMiniSwatch(skin: target)
                                        .scaleEffect(fusionPhase == 2 ? 1.35 : (fusionPhase == 1 ? 0.85 : 1.0))
                                        .rotationEffect(.degrees(fusionPhase == 1 ? 360 : 0))
                                }
                                .animation(reduceMotion ? .none : .spring(response: 0.45, dampingFraction: 0.65), value: fusionPhase)

                                Text(fusionPhase == 2 ? "\(target.name) Forged & Equipped!" : "Fusing \(target.name)...")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }

                    // Fusion Recipes List
                    VStack(spacing: ThemeTokens.spaceM) {
                        ForEach(fusionDice) { item in
                            if let recipe = item.fusionRecipe {
                                fusionRecipeCard(item: item, recipe: recipe)
                            }
                        }
                    }
                }
                .padding(ThemeTokens.spaceL)
            }
            .background(ThemeTokens.pageBackground)
            .navigationTitle("Fusion Lab")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .buttonStyle(.glass)
                }
            }
        }
    }

    private func fusionRecipeCard(item: DiceSkinItem, recipe: FusionRecipe) -> some View {
        let owned = store.profile.ownedDiceSkins.contains(item.id)
        let d1 = CosmeticsCatalog.diceSkin(recipe.dice1Id)
        let d2 = CosmeticsCatalog.diceSkin(recipe.dice2Id)
        let have1 = store.profile.diceCards[recipe.dice1Id, default: 0]
        let have2 = store.profile.diceCards[recipe.dice2Id, default: 0]
        let ready = store.canCraftFusion(item)

        return ContentSurfaceCard {
            VStack(alignment: .leading, spacing: ThemeTokens.spaceM) {
                HStack(spacing: ThemeTokens.spaceM) {
                    DiceMiniSwatch(skin: item)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).font(.headline)
                        Text(item.rarity.title)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(item.rarity.color)
                    }
                    Spacer()
                    if owned {
                        Label("Forged", systemImage: "checkmark.seal.fill")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(ThemeTokens.successGreen)
                    } else {
                        Button("Forge") {
                            runFusionRitual(item)
                        }
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.glassProminent)
                        .tint(ThemeTokens.crownGold)
                        .disabled(!ready || forgingDice != nil)
                    }
                }

                HStack(spacing: ThemeTokens.spaceM) {
                    ingredientPill(name: d1.name, have: have1, need: recipe.dice1Cards)
                    Image(systemName: "plus")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    ingredientPill(name: d2.name, have: have2, need: recipe.dice2Cards)
                }
            }
        }
    }

    private func ingredientPill(name: String, have: Int, need: Int) -> some View {
        let met = have >= need
        return HStack(spacing: ThemeTokens.spaceXS) {
            Text(name)
                .font(.caption.weight(.medium))
                .lineLimit(1)
            Text("\(min(have, need))/\(need)")
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(met ? ThemeTokens.successGreen : .secondary)
        }
        .padding(.horizontal, ThemeTokens.spaceM)
        .padding(.vertical, ThemeTokens.spaceS)
        .background(ThemeTokens.nestedCardBackground, in: Capsule())
    }

    private func runFusionRitual(_ item: DiceSkinItem) {
        forgingDice = item
        fusionPhase = 1
        SoundBank.shared.play(.fusionMerge)
        HapticsEngine.shared.diceRollStart()

        Task { @MainActor in
            let mergeMs = reduceMotion ? 100 : Int(AnimationTimings.fusionMerging * 1000 + 350)
            try? await Task.sleep(for: .milliseconds(mergeMs))
            if store.craftFusion(item) {
                fusionPhase = 2
                SoundBank.shared.play(.celebrateWin)
                HapticsEngine.shared.winCelebration()
            }
            try? await Task.sleep(for: .milliseconds(Int(AnimationTimings.fusionMergeEnd * 1000)))
            forgingDice = nil
            fusionPhase = 0
        }
    }
}
