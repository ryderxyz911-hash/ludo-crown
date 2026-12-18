# Ludo Crown (iOS 26 / iOS 27 Liquid Glass · 100% Offline)

A clean-room, 100% offline native iOS Ludo game built with **SwiftUI Liquid Glass**, **SpriteKit (60/120 fps)**, **AVAudioEngine procedural sound synthesis**, and **CoreHaptics** — compiled and tested automatically into an unsigned `.ipa` via GitHub Actions on `macos-26-intel` (Xcode 26.6 / iOS 26.5 SDK).

## Highlights
- **Native iOS 26/27 Liquid Glass UI:** Uses native `TabView` (`.tabBarMinimizeBehavior(.onScrollDown)`), `NavigationStack`, `.buttonStyle(.glass)` / `.buttonStyle(.glassProminent)`, and morphing `GlassEffectContainer` floating HUD controls in match while keeping content cards on solid semantic surfaces.
- **Complete Offline Modes & Rules (`LudoCore`):**
  - **Classic:** Home 4 soldiers to win.
  - **Master:** Must capture at least 1 opponent soldier before entering your home column (loops outer track until first capture) + **Joint Block tokens** (two friendly soldiers block enemies and can move together on even rolls).
  - **Quick:** First soldier home wins + Must-Capture-1.
  - **2v2 Team-Up:** Diagonal partners share victory and finished partners control their teammate's soldiers.
  - **Pass & Play:** 2–4 local human players on one iPhone.
  - **Custom Rules:** Toggle every rule flag (need 6 to exit, exact roll home, extra turns, 3-sixes forfeit, turn timer, undo).
- **3-Tier Tactical Offline Bot AI:** Casual, Smart, and Master difficulty with capture weighting, must-kill awareness, danger evasion, safe-star targeting, and joint-block tactics.
- **60 fps Measured Animation & Juice (`SpriteKit`):**
  - 4-layer Dice stack (`diceBackAura` → `diceSprite` → `diceFrontAura` → `extraDiceRollFx`) with 6 tilted 3D tumble frames, `backOut` result pop, `diceRollFront` (0.60 s), `diceRollSixFront` (1.40 s), `playerTurnNudge` (0.333 s), and `undoAnim` (0.917 s).
  - Layered Soldiers with periodic 1.0 s specular shine, promoted Crown badge on capture, bouncing movable arrows, parabolic cell-by-cell hops, automatic multi-token stacking, cosmetic trails, 4 Capture FX, 3 Safe Cell Shield FX, Match Entry Flair, and 4.83 s Confetti + 5.07 s Fireworks win celebration.
- **Full Offline Progression:** Coins & Gems (zero IAP / zero ads), 7-day Daily Streak + 30-day Milestones, 4-slot Victory Chests, 12 Dice Skins (including 4 craftable **Fusion Dice** in the Fusion Lab), 4 Dice Auras, 6 Board Themes, 6 Soldier Skins, Avatars, Frames, XP Ranks, Multi-Milestone Achievements, Localized Quick-Chat Taunts (EN/UR/AR/HI/ES), and Skippable FTUE Tutorial.

## Downloading & Sideloading the Unsigned `.ipa`
1. Open the **Actions** tab → **Build Unsigned iOS IPA** → latest green run → download **`LudoCrown-unsigned-ipa`**.
2. Unzip to get `LudoCrown-unsigned.ipa`.
3. Install on your iOS 26/27 device using **AltStore**, **SideStore**, **Sideloadly**, **TrollStore**, or Xcode (`Devices and Simulators` after signing with your Apple ID).

## Clean-Room Notice
All source code, procedural vector/CoreGraphics textures, synthesized audio, icons, and progression tables in this repository are 100% original.
