import SpriteKit
import SwiftUI

/// Immersive portrait match screen pairing the 60/120fps SpriteKit LudoBoardScene with
/// native iOS 26/27 Liquid Glass floating control clusters (GlassEffectContainer + @Namespace morphing).
struct MatchView: View {
    @Environment(PlayerProfileStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: MatchViewModel
    @State private var showLeaveConfirm: Bool = false
    @State private var showEmoteDrawer: Bool = false
    @Namespace private var glassNS

    let onRematch: (MatchConfig) -> Void

    init(config: MatchConfig, store: PlayerProfileStore, onRematch: @escaping (MatchConfig) -> Void) {
        _viewModel = State(initialValue: MatchViewModel(config: config, profileStore: store))
        self.onRematch = onRematch
    }

    private func seat(for color: PlayerColor) -> PlayerSeat? {
        viewModel.config.seats.first { $0.color == color }
    }

    private var timerRatio: Double {
        guard viewModel.timerTotal > 0 else { return 0 }
        return max(0, min(1, viewModel.timerRemaining / viewModel.timerTotal))
    }

    var body: some View {
        ZStack {
            // Content Layer: 60/120fps SpriteKit Game World
            SpriteView(scene: viewModel.scene, preferredFramesPerSecond: 60)
                .ignoresSafeArea()

            // Floating HUD + Control Layer (Liquid Glass strictly on floating controls)
            VStack(spacing: ThemeTokens.spaceS) {
                topGlassControlBar
                topCornerPlayersRow

                Spacer(minLength: 0)

                // Joint-pair move selector pill when an even roll offers both single & joint move
                if viewModel.phase == .move && viewModel.currentSeat.isHuman && viewModel.legalOptions.contains(where: { $0.movesJointPairWithIndex != nil }) {
                    jointChoicePill
                }

                bottomCornerPlayersRow
                bottomGlassControlCluster
            }
            .padding(.horizontal, ThemeTokens.spaceM)
            .padding(.vertical, ThemeTokens.spaceS)
        }
        .onAppear {
            viewModel.startMatch()
        }
        .onDisappear {
            viewModel.tearDown()
        }
        .confirmationDialog("Leave Match?", isPresented: $showLeaveConfirm, titleVisibility: .visible) {
            Button("Leave to Lobby", role: .destructive) {
                viewModel.tearDown()
                dismiss()
            }
            Button("Keep Playing", role: .cancel) {}
        } message: {
            Text("Leaving now ends this offline match.")
        }
        .sheet(isPresented: Binding(get: { viewModel.showResultSheet }, set: { _ in })) {
            MatchResultSheet(
                viewModel: viewModel,
                onRematch: {
                    let cfg = viewModel.config
                    viewModel.tearDown()
                    dismiss()
                    onRematch(cfg)
                },
                onReturnLobby: {
                    viewModel.tearDown()
                    dismiss()
                }
            )
            .presentationDetents([.large])
        }
    }

    // MARK: - Top Floating Liquid Glass Control Bar

    private var topGlassControlBar: some View {
        GlassEffectContainer(spacing: ThemeTokens.spaceM) {
            HStack(spacing: ThemeTokens.spaceS) {
                Button {
                    showLeaveConfirm = true
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: ThemeTokens.minTapTarget, height: ThemeTokens.minTapTarget)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID("leaveBtn", in: glassNS)
                .accessibilityLabel("Leave Match")

                Spacer(minLength: ThemeTokens.spaceXS)

                Text(viewModel.statusBanner)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .padding(.horizontal, ThemeTokens.spaceL)
                    .frame(minHeight: 38)
                    .glassEffect(.regular, in: .capsule)
                    .glassEffectID("statusBanner", in: glassNS)

                Spacer(minLength: ThemeTokens.spaceXS)

                Button {
                    viewModel.cycleSpeed()
                } label: {
                    Text(viewModel.speedMultiplier == 1.0 ? "1×" : (viewModel.speedMultiplier == 1.5 ? "1.5×" : "2×"))
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .frame(width: ThemeTokens.minTapTarget, height: ThemeTokens.minTapTarget)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID("speedBtn", in: glassNS)
                .accessibilityLabel("Animation Speed")

                Button {
                    store.profile.settings.sfxEnabled.toggle()
                    SoundBank.shared.isEnabled = store.profile.settings.sfxEnabled
                } label: {
                    Image(systemName: store.profile.settings.sfxEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: ThemeTokens.minTapTarget, height: ThemeTokens.minTapTarget)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID("soundBtn", in: glassNS)
                .accessibilityLabel(store.profile.settings.sfxEnabled ? "Mute Sound" : "Unmute Sound")
            }
        }
    }

    // MARK: - 4 Corner Player HUDs

    private var topCornerPlayersRow: some View {
        HStack {
            if let green = seat(for: .green) {
                hudCard(for: green, alignTrailing: false)
            }
            Spacer()
            if let yellow = seat(for: .yellow) {
                hudCard(for: yellow, alignTrailing: true)
            }
        }
    }

    private var bottomCornerPlayersRow: some View {
        HStack {
            if let red = seat(for: .red) {
                hudCard(for: red, alignTrailing: false)
            }
            Spacer()
            if let blue = seat(for: .blue) {
                hudCard(for: blue, alignTrailing: true)
            }
        }
    }

    private func hudCard(for seat: PlayerSeat, alignTrailing: Bool) -> some View {
        PlayerCornerHUD(
            seat: seat,
            isActive: viewModel.currentPlayer == seat.color,
            homedCount: viewModel.engine.homeCount(for: seat.color),
            targetHomeCount: viewModel.config.rules.tokensToWin,
            killsCount: viewModel.engine.killsCount[seat.color] ?? 0,
            requiresKill: viewModel.config.rules.mustKillToEnterHome,
            timerProgress: viewModel.currentPlayer == seat.color ? timerRatio : 0,
            emoteBubble: viewModel.activeEmotes[seat.color],
            alignTrailing: alignTrailing
        )
    }

    private var jointChoicePill: some View {
        GlassEffectContainer(spacing: ThemeTokens.spaceS) {
            HStack(spacing: ThemeTokens.spaceS) {
                if let joint = viewModel.legalOptions.first(where: { $0.movesJointPairWithIndex != nil }) {
                    Button {
                        viewModel.executeMove(joint)
                    } label: {
                        Label("Move 2× Joint Pair", systemImage: "shield.lefthalf.filled")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, ThemeTokens.spaceL)
                            .frame(minHeight: ThemeTokens.minTapTarget)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.tint(ThemeTokens.crownGold).interactive(), in: .capsule)
                }
            }
        }
    }

    // MARK: - Bottom Morphing Liquid Glass Control Cluster (Roll, Undo, Quick-Chat Emotes)

    private var bottomGlassControlCluster: some View {
        GlassEffectContainer(spacing: ThemeTokens.spaceM) {
            VStack(spacing: ThemeTokens.spaceS) {
                if showEmoteDrawer {
                    emoteDrawerBar
                        .glassEffectID("emoteDrawer", in: glassNS)
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
                }

                HStack(spacing: ThemeTokens.spaceM) {
                    // Undo Roll pill
                    if viewModel.config.rules.undoEnabled {
                        Button {
                            viewModel.triggerUndoRoll()
                        } label: {
                            HStack(spacing: ThemeTokens.spaceXS) {
                                Image(systemName: "arrow.uturn.backward")
                                Text("\(viewModel.remainingUndosForCurrentPlayer)")
                                    .monospacedDigit()
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, ThemeTokens.spaceL)
                            .frame(minWidth: 68, minHeight: ThemeTokens.minTapTarget)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .capsule)
                        .glassEffectID("undoBtn", in: glassNS)
                        .opacity(viewModel.canHumanUndo ? 1.0 : 0.45)
                        .disabled(!viewModel.canHumanUndo)
                        .accessibilityLabel("Undo Roll, \(viewModel.remainingUndosForCurrentPlayer) left")
                    }

                    Spacer()

                    // Contextual primary Roll button (synced with in-scene dice tap)
                    if viewModel.canHumanRoll {
                        Button {
                            viewModel.triggerRoll()
                        } label: {
                            Label("Roll Dice", systemImage: "dice.fill")
                                .font(.headline)
                                .foregroundStyle(.primary)
                                .padding(.horizontal, ThemeTokens.spaceXL)
                                .frame(minHeight: ThemeTokens.minTapTarget)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.tint(ThemeTokens.color(for: viewModel.currentPlayer)).interactive(), in: .capsule)
                        .glassEffectID("rollBtn", in: glassNS)
                        .sensoryFeedback(.impact(weight: .light), trigger: viewModel.lastDiceValue)
                    }

                    Spacer()

                    // Quick-Chat / Emoji morphing toggle
                    Button {
                        withAnimation(.spring(response: 0.30, dampingFraction: 0.78)) {
                            showEmoteDrawer.toggle()
                        }
                    } label: {
                        Image(systemName: showEmoteDrawer ? "xmark" : "face.smiling.fill")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                            .frame(width: ThemeTokens.minTapTarget, height: ThemeTokens.minTapTarget)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .glassEffectID("emoteToggle", in: glassNS)
                    .accessibilityLabel(showEmoteDrawer ? "Close Emotes" : "Open Emotes & Taunts")
                }
            }
        }
    }

    private var emoteDrawerBar: some View {
        VStack(spacing: ThemeTokens.spaceS) {
            HStack(spacing: ThemeTokens.spaceS) {
                ForEach(ProgressionData.quickEmojis) { emoji in
                    Button {
                        viewModel.sendEmoteOrTaunt(emoji.glyph)
                        withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) { showEmoteDrawer = false }
                    } label: {
                        Text(emoji.glyph)
                            .font(.title3)
                            .frame(minWidth: ThemeTokens.minTapTarget, minHeight: ThemeTokens.minTapTarget)
                    }
                    .accessibilityLabel(emoji.label)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ThemeTokens.spaceS) {
                    ForEach(ProgressionData.taunts) { taunt in
                        let phrase = taunt.text(for: store.profile.settings.language)
                        Button {
                            viewModel.sendEmoteOrTaunt(phrase)
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) { showEmoteDrawer = false }
                        } label: {
                            Text(phrase)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, ThemeTokens.spaceM)
                                .frame(minHeight: 34)
                                .background(Color.primary.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, ThemeTokens.spaceS)
            }
        }
        .padding(ThemeTokens.spaceS)
        .glassEffect(.regular, in: .rect(cornerRadius: ThemeTokens.radiusCard))
    }
}
