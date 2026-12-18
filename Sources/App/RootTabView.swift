import SwiftUI

struct ActiveMatchSession: Identifiable {
    let id = UUID()
    let config: MatchConfig
}

/// Root native iOS 26/27 Liquid Glass TabView with `.tabBarMinimizeBehavior(.onScrollDown)`.
struct RootTabView: View {
    @Environment(PlayerProfileStore.self) private var store
    @State private var activeSession: ActiveMatchSession? = nil
    @State private var showFTUE: Bool = false

    var body: some View {
        TabView {
            Tab("Play", systemImage: "crown.fill") {
                LobbyView { config in
                    activeSession = ActiveMatchSession(config: config)
                }
            }

            Tab("Wardrobe", systemImage: "paintbrush.pointed.fill") {
                WardrobeView()
            }

            Tab("Rewards", systemImage: "gift.fill") {
                RewardsView()
            }
            .badge(store.claimableBadgeCount)

            Tab("Profile", systemImage: "person.crop.circle.fill") {
                ProfileView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .fullScreenCover(item: $activeSession) { session in
            MatchView(config: session.config, store: store) { rematchConfig in
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(250))
                    activeSession = ActiveMatchSession(config: rematchConfig)
                }
            }
        }
        .sheet(isPresented: $showFTUE) {
            FTUETutorialSheet {
                store.profile.settings.hasCompletedFTUE = true
                showFTUE = false
            }
        }
        .onAppear {
            SoundBank.shared.isEnabled = store.profile.settings.sfxEnabled
            HapticsEngine.shared.isEnabled = store.profile.settings.hapticsEnabled
            if !store.profile.settings.hasCompletedFTUE {
                showFTUE = true
            }
        }
    }
}

#Preview {
    RootTabView()
        .environment(PlayerProfileStore())
}
