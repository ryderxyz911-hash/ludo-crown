import Foundation

/// Integer grid coordinate on the 15x15 Ludo board (col 0...14 left-to-right, row 0...14 bottom-to-top).
public struct GridPoint: Equatable, Hashable, Codable, Sendable {
    public let col: Double
    public let row: Double

    public init(_ col: Double, _ row: Double) {
        self.col = col
        self.row = row
    }

    public init(_ col: Int, _ row: Int) {
        self.col = Double(col)
        self.row = Double(row)
    }
}

/// Data-driven 15x15 Ludo board geometry shared by logic and SpriteKit rendering.
public enum BoardGeometry {
    public static let gridSize: Int = 15
    public static let trackLength: Int = 52
    public static let homeColumnStart: Int = 52
    public static let homeProgress: Int = 57

    /// 8 safe outer-track indices: 4 color start cells + 4 star cells (8 steps after each start).
    public static let safeTrackIndices: Set<Int> = [0, 8, 13, 21, 26, 34, 39, 47]
    public static let starTrackIndices: Set<Int> = [8, 21, 34, 47]
    public static let startTrackIndices: Set<Int> = [0, 13, 26, 39]

    /// 52 clockwise outer track cells starting at Red's entry cell (6, 1) and ending at (6, 0).
    /// Layout: Red = bottom-left, Green = top-left, Yellow = top-right, Blue = bottom-right.
    public static let outerTrack: [GridPoint] = [
        // 0...4: Red start up col 6
        GridPoint(6, 1), GridPoint(6, 2), GridPoint(6, 3), GridPoint(6, 4), GridPoint(6, 5),
        // 5...10: Left arm bottom row going left (index 8 = (2,6) star safe)
        GridPoint(5, 6), GridPoint(4, 6), GridPoint(3, 6), GridPoint(2, 6), GridPoint(1, 6), GridPoint(0, 6),
        // 11...12: Left edge turn (index 11 = (0,7) Green home-column gate)
        GridPoint(0, 7), GridPoint(0, 8),
        // 13...17: Green start right along row 8
        GridPoint(1, 8), GridPoint(2, 8), GridPoint(3, 8), GridPoint(4, 8), GridPoint(5, 8),
        // 18...23: Top arm left col going up (index 21 = (6,12) star safe)
        GridPoint(6, 9), GridPoint(6, 10), GridPoint(6, 11), GridPoint(6, 12), GridPoint(6, 13), GridPoint(6, 14),
        // 24...25: Top edge turn (index 24 = (7,14) Yellow home-column gate)
        GridPoint(7, 14), GridPoint(8, 14),
        // 26...30: Yellow start down col 8
        GridPoint(8, 13), GridPoint(8, 12), GridPoint(8, 11), GridPoint(8, 10), GridPoint(8, 9),
        // 31...36: Right arm top row going right (index 34 = (12,8) star safe)
        GridPoint(9, 8), GridPoint(10, 8), GridPoint(11, 8), GridPoint(12, 8), GridPoint(13, 8), GridPoint(14, 8),
        // 37...38: Right edge turn (index 37 = (14,7) Blue home-column gate)
        GridPoint(14, 7), GridPoint(14, 6),
        // 39...43: Blue start left along row 6
        GridPoint(13, 6), GridPoint(12, 6), GridPoint(11, 6), GridPoint(10, 6), GridPoint(9, 6),
        // 44...49: Bottom arm right col going down (index 47 = (8,2) star safe)
        GridPoint(8, 5), GridPoint(8, 4), GridPoint(8, 3), GridPoint(8, 2), GridPoint(8, 1), GridPoint(8, 0),
        // 50...51: Bottom edge turn (index 50 = (7,0) Red home-column gate)
        GridPoint(7, 0), GridPoint(6, 0)
    ]

    /// 5 colored home-column cells (progress 52...56) leading into the center triangle.
    public static func homeColumn(for color: PlayerColor) -> [GridPoint] {
        switch color {
        case .red:
            return [GridPoint(7, 1), GridPoint(7, 2), GridPoint(7, 3), GridPoint(7, 4), GridPoint(7, 5)]
        case .green:
            return [GridPoint(1, 7), GridPoint(2, 7), GridPoint(3, 7), GridPoint(4, 7), GridPoint(5, 7)]
        case .yellow:
            return [GridPoint(7, 13), GridPoint(7, 12), GridPoint(7, 11), GridPoint(7, 10), GridPoint(7, 9)]
        case .blue:
            return [GridPoint(13, 7), GridPoint(12, 7), GridPoint(11, 7), GridPoint(10, 7), GridPoint(9, 7)]
        }
    }

    /// 4 yard token slots inside each color's 6x6 corner yard (centered cleanly in the inner white/cream bay).
    public static func yardSlots(for color: PlayerColor) -> [GridPoint] {
        switch color {
        case .red:
            return [GridPoint(1.85, 3.15), GridPoint(3.15, 3.15), GridPoint(1.85, 1.85), GridPoint(3.15, 1.85)]
        case .green:
            return [GridPoint(1.85, 12.15), GridPoint(3.15, 12.15), GridPoint(1.85, 10.85), GridPoint(3.15, 10.85)]
        case .yellow:
            return [GridPoint(10.85, 12.15), GridPoint(12.15, 12.15), GridPoint(10.85, 10.85), GridPoint(12.15, 10.85)]
        case .blue:
            return [GridPoint(10.85, 3.15), GridPoint(12.15, 3.15), GridPoint(10.85, 1.85), GridPoint(12.15, 1.85)]
        }
    }

    /// Resting position inside each color's center home triangle (progress == 57).
    public static func homeSpot(for color: PlayerColor, tokenIndex: Int) -> GridPoint {
        let offsets: [(Double, Double)] = [(-0.26, -0.18), (0.26, -0.18), (-0.26, 0.18), (0.26, 0.18)]
        let o = offsets[tokenIndex % 4]
        switch color {
        case .red:    return GridPoint(7.0 + o.0, 6.28 + o.1 * 0.6)
        case .green:  return GridPoint(6.28 + o.1 * 0.6, 7.0 + o.0)
        case .yellow: return GridPoint(7.0 + o.0, 7.72 + o.1 * 0.6)
        case .blue:   return GridPoint(7.72 + o.1 * 0.6, 7.0 + o.0)
        }
    }

    /// Converts a token's relative progress (1...51 or -1 looping corner) to its absolute outer-track index (0...51).
    public static func absoluteTrackIndex(for color: PlayerColor, progress: Int) -> Int? {
        if progress == -1 {
            return (color.startTrackIndex + 51) % trackLength
        }
        guard progress >= 1 && progress <= 51 else { return nil }
        return (color.startTrackIndex + progress - 1) % trackLength
    }

    /// Special looping helper: progress value 0 used only for yard; negative progress values (-1) represent the
    /// corner cell (index 51 relative to color start) traversed when looping in Master mode without a kill.
    public static func gridPoint(for color: PlayerColor, tokenIndex: Int, progress: Int) -> GridPoint {
        if progress == 0 {
            return yardSlots(for: color)[tokenIndex % 4]
        }
        if progress == -1 {
            // The 52nd outer-track cell relative to color start (step 51 -> corner -> step 1)
            let absIdx = (color.startTrackIndex + 51) % trackLength
            return outerTrack[absIdx]
        }
        if progress >= 1 && progress <= 51 {
            let absIdx = (color.startTrackIndex + progress - 1) % trackLength
            return outerTrack[absIdx]
        }
        if progress >= 52 && progress <= 56 {
            return homeColumn(for: color)[progress - 52]
        }
        return homeSpot(for: color, tokenIndex: tokenIndex)
    }

    /// Recommended seating order by player count (2 players sit diagonally opposite for symmetric track distance).
    public static func seatColors(playerCount: Int) -> [PlayerColor] {
        switch playerCount {
        case 2: return [.red, .yellow]
        case 3: return [.red, .green, .yellow]
        default: return [.red, .green, .yellow, .blue]
        }
    }
}
