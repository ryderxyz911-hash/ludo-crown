import SwiftUI

/// Compact corner player card (max 3 data points: Avatar+Frame, Name, Home/Kills progress + Active Turn Timer Ring).
struct PlayerCornerHUD: View {
    let seat: PlayerSeat
    let isActive: Bool
    let homedCount: Int
    let targetHomeCount: Int
    let killsCount: Int
    let requiresKill: Bool
    let timerProgress: Double // 0...1
    let emoteBubble: FloatingEmoteBubble?
    let alignTrailing: Bool

    private var avatar: AvatarItem { CosmeticsCatalog.avatar(seat.avatarId) }
    private var frame: FrameItem { CosmeticsCatalog.frame(seat.frameId) }
    private var playerColor: Color { ThemeTokens.color(for: seat.color) }

    var body: some View {
        ZStack(alignment: alignTrailing ? .topTrailing : .topLeading) {
            HStack(spacing: ThemeTokens.spaceS) {
                if !alignTrailing { avatarBadge }

                VStack(alignment: alignTrailing ? .trailing : .leading, spacing: 2) {
                    Text(seat.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    HStack(spacing: ThemeTokens.spaceXS) {
                        Label("\(homedCount)/\(targetHomeCount)", systemImage: "house.fill")
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.88))

                        if requiresKill {
                            Image(systemName: killsCount > 0 ? "checkmark.shield.fill" : "lock.fill")
                                .font(.caption2)
                                .foregroundStyle(killsCount > 0 ? ThemeTokens.successGreen : .orange)
                                .accessibilityLabel(killsCount > 0 ? "Home unlocked" : "Capture required")
                        }
                    }
                }

                if alignTrailing { avatarBadge }
            }
            .padding(.horizontal, ThemeTokens.spaceM)
            .padding(.vertical, ThemeTokens.spaceS)
            .background(
                RoundedRectangle(cornerRadius: ThemeTokens.radiusMedium, style: .continuous)
                    .fill(Color.black.opacity(isActive ? 0.62 : 0.40))
            )
            .overlay(
                RoundedRectangle(cornerRadius: ThemeTokens.radiusMedium, style: .continuous)
                    .strokeBorder(isActive ? playerColor : Color.white.opacity(0.16), lineWidth: isActive ? 2 : 1)
            )
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(seat.name), \(homedCount) of \(targetHomeCount) soldiers home\(isActive ? ", active turn" : "")")

            if let bubble = emoteBubble {
                Text(bubble.text)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, ThemeTokens.spaceM)
                    .padding(.vertical, ThemeTokens.spaceXS)
                    .glassEffect(.regular, in: .capsule)
                    .offset(y: -34)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: emoteBubble?.id)
    }

    private var avatarBadge: some View {
        ZStack {
            Circle()
                .fill(avatar.bgColor.swiftUIColor)
                .frame(width: 34, height: 34)
            Image(systemName: avatar.symbol)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)

            // Frame gradient ring
            Circle()
                .strokeBorder(
                    LinearGradient(colors: [frame.ringStart.swiftUIColor, frame.ringEnd.swiftUIColor], startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 2.5
                )
                .frame(width: 36, height: 36)

            // Turn countdown ring when active
            if isActive && timerProgress > 0 {
                Circle()
                    .trim(from: 0, to: timerProgress)
                    .stroke(timerProgress < 0.25 ? ThemeTokens.dangerRed : ThemeTokens.crownGold, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 40, height: 40)
            }
        }
    }
}
