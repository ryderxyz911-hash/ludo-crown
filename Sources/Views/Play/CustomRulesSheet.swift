import SwiftUI

struct CustomRulesSheet: View {
    let mode: GameMode
    @Binding var rules: GameRules
    @Binding var localPlayerNames: [String]
    let playerCount: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                if mode == .passAndPlay {
                    Section("Local Player Names") {
                        ForEach(0..<playerCount, id: \.self) { idx in
                            let color = BoardGeometry.seatColors(playerCount: playerCount)[idx]
                            HStack(spacing: ThemeTokens.spaceM) {
                                Image(systemName: color.sfSymbol)
                                    .foregroundStyle(ThemeTokens.color(for: color))
                                    .accessibilityHidden(true)
                                TextField("Player \(idx + 1)", text: $localPlayerNames[idx])
                                    .submitLabel(.done)
                            }
                        }
                    }
                }

                if mode == .custom {
                    Section("Win & Entry Rules") {
                        Picker("Soldiers Home to Win", selection: $rules.tokensToWin) {
                            Text("1 (Quick)").tag(1)
                            Text("4 (Full)").tag(4)
                        }
                        Toggle("Need a 6 to Leave Yard", isOn: $rules.needSixToLeaveYard)
                        Toggle("Exact Roll to Enter Home", isOn: $rules.exactRollToHome)
                        Toggle("Must Capture 1 Before Home", isOn: $rules.mustKillToEnterHome)
                        Toggle("Joint Block Tokens Allowed", isOn: $rules.jointTokenAllowed)
                    }

                    Section("Extra Turns & Penalties") {
                        Toggle("Extra Turn on Rolling 6", isOn: $rules.extraTurnOnSix)
                        Toggle("Extra Turn on Capture", isOn: $rules.extraTurnOnCapture)
                        Toggle("Extra Turn on Reaching Home", isOn: $rules.extraTurnOnHome)
                        Picker("3 Consecutive Sixes", selection: $rules.maxConsecutiveSixes) {
                            Text("Forfeit Turn").tag(3)
                            Text("No Limit").tag(0)
                        }
                    }

                    Section("Timer & Undo") {
                        Picker("Turn Timer", selection: $rules.turnTimerSeconds) {
                            Text("Off").tag(0)
                            Text("15 seconds").tag(15)
                            Text("20 seconds").tag(20)
                            Text("30 seconds").tag(30)
                        }
                        Toggle("Undo Roll Enabled", isOn: $rules.undoEnabled)
                    }
                }
            }
            .navigationTitle(mode == .passAndPlay ? "Pass & Play Setup" : "Custom Rules")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .buttonStyle(.glassProminent)
                }
            }
        }
    }
}
