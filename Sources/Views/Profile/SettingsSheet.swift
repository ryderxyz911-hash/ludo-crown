import SwiftUI

struct SettingsSheet: View {
    @Environment(PlayerProfileStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirm: Bool = false

    var body: some View {
        @Bindable var bindableStore = store

        NavigationStack {
            Form {
                Section("Audio & Haptics") {
                    Toggle("Sound Effects", isOn: $bindableStore.profile.settings.sfxEnabled)
                        .onChange(of: store.profile.settings.sfxEnabled) { _, newValue in
                            SoundBank.shared.isEnabled = newValue
                        }
                    Toggle("Haptic Feedback", isOn: $bindableStore.profile.settings.hapticsEnabled)
                        .onChange(of: store.profile.settings.hapticsEnabled) { _, newValue in
                            HapticsEngine.shared.isEnabled = newValue
                        }
                }

                Section("Gameplay") {
                    Picker("Animation Speed", selection: $bindableStore.profile.settings.speedMultiplier) {
                        Text("1× Standard").tag(1.0)
                        Text("1.5× Brisk").tag(1.5)
                        Text("2× Turbo").tag(2.0)
                    }
                    Toggle("Auto-Move Single Legal Soldier", isOn: $bindableStore.profile.settings.autoMoveSingleOption)
                }

                Section("Quick-Chat Language") {
                    Picker("Language", selection: $bindableStore.profile.settings.language) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                }

                if store.canClaimFreeRefill {
                    Section("Offline Balance Recovery") {
                        Button("Claim Free +2,000 Coins") {
                            store.claimFreeRefill()
                            SoundBank.shared.play(.coinCollect)
                        }
                    }
                }

                Section {
                    Button("Reset All Offline Progress", role: .destructive) {
                        showResetConfirm = true
                    }
                } footer: {
                    Text("Ludo Crown runs 100% offline. Progress is stored locally on your iPhone.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .buttonStyle(.glassProminent)
                }
            }
            .confirmationDialog("Reset All Progress?", isPresented: $showResetConfirm, titleVisibility: .visible) {
                Button("Reset Save Data", role: .destructive) {
                    store.resetAllProgress()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This clears your coins, gems, unlocked cosmetics, chests, and stats permanently.")
            }
        }
    }
}
