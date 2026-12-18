import SwiftUI

/// 4-page skippable first-launch tutorial introducing board safe stars, extra turns,
/// Master Mode must-kill & joint blocks, and offline cosmetics/chests.
struct FTUETutorialSheet: View {
    let onFinish: () -> Void
    @State private var page: Int = 0

    private struct Slide: Identifiable {
        let id: Int
        let symbol: String
        let tint: Color
        let title: String
        let body: String
    }

    private let slides: [Slide] = [
        Slide(
            id: 0,
            symbol: "crown.fill",
            tint: ThemeTokens.crownGold,
            title: "Welcome to Ludo Crown",
            body: "Race your 4 soldiers clockwise around the 52-cell board and into your home triangle. Land on the 8 star & start safe cells to stay protected from capture."
        ),
        Slide(
            id: 1,
            symbol: "dice.fill",
            tint: ThemeTokens.color(for: .red),
            title: "Roll 6 & Earn Extra Turns",
            body: "Roll a 6 to deploy a soldier from your yard. Rolling a 6, capturing an opponent, or reaching home grants an extra turn — watch out, three 6s in a row forfeit the turn!"
        ),
        Slide(
            id: 2,
            symbol: "shield.lefthalf.filled",
            tint: ThemeTokens.color(for: .blue),
            title: "Master, Quick & 2v2 Modes",
            body: "In Master Mode you must capture at least 1 rival soldier before entering home, and two friendly soldiers on one cell form a Joint Block that moves together on even rolls."
        ),
        Slide(
            id: 3,
            symbol: "sparkles",
            tint: ThemeTokens.gemCyan,
            title: "100% Offline Progression",
            body: "Earn coins, gems, daily streaks, and Victory Chests by beating smart offline bots. Unlock boards, auras, capture effects, and forge Fusion Dice in the Fusion Lab."
        )
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: ThemeTokens.spaceXL) {
                TabView(selection: $page) {
                    ForEach(slides) { slide in
                        VStack(spacing: ThemeTokens.spaceL) {
                            Spacer()
                            Image(systemName: slide.symbol)
                                .font(.system(size: 64))
                                .foregroundStyle(slide.tint)
                                .padding(ThemeTokens.space2XL)
                                .background(slide.tint.opacity(0.14), in: Circle())

                            Text(slide.title)
                                .font(.title2.weight(.bold))
                                .multilineTextAlignment(.center)

                            Text(slide.body)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, ThemeTokens.spaceL)
                            Spacer()
                        }
                        .tag(slide.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button {
                    if page < slides.count - 1 {
                        withAnimation { page += 1 }
                    } else {
                        onFinish()
                    }
                } label: {
                    Text(page < slides.count - 1 ? "Next" : "Start Playing")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.glassProminent)
                .tint(ThemeTokens.crownGold)
                .padding(.horizontal, ThemeTokens.spaceXL)
                .padding(.bottom, ThemeTokens.spaceL)
            }
            .background(ThemeTokens.pageBackground)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Skip") { onFinish() }
                        .buttonStyle(.glass)
                }
            }
        }
    }
}
