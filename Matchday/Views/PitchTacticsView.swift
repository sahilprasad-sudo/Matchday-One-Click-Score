import SwiftUI

// MARK: - Formation Layout Enum
// Football pitch par alag-alag formations (4-3-3, 4-2-3-1, 3-5-2) aur har player ki X/Y position (0.0 se 1.0 ke ratio mein).
enum FormationLayout: String, CaseIterable, Identifiable {
    case fourThreeThree = "4-3-3"
    case fourTwoThreeOne = "4-2-3-1"
    case threeFiveTwo = "3-5-2"

    var id: String { rawValue }

    // Home team ke 11 players ki jersey number, position label aur pitch coordinates
    var homeCoordinates: [(number: Int, label: String, x: CGFloat, y: CGFloat)] {
        switch self {
        case .fourThreeThree:
            return [
                (1, "GK", 0.50, 0.91),
                (2, "RB", 0.84, 0.76),
                (4, "CB", 0.62, 0.78),
                (5, "CB", 0.38, 0.78),
                (3, "LB", 0.16, 0.76),
                (6, "CDM", 0.50, 0.64),
                (8, "CM", 0.70, 0.57),
                (10, "CM", 0.30, 0.57),
                (7, "RW", 0.80, 0.42),
                (9, "ST", 0.50, 0.37),
                (11, "LW", 0.20, 0.42)
            ]
        case .fourTwoThreeOne:
            return [
                (1, "GK", 0.50, 0.91),
                (2, "RB", 0.84, 0.77),
                (4, "CB", 0.62, 0.79),
                (5, "CB", 0.38, 0.79),
                (3, "LB", 0.16, 0.77),
                (6, "CDM", 0.36, 0.65),
                (8, "CDM", 0.64, 0.65),
                (7, "RAM", 0.78, 0.52),
                (10, "CAM", 0.50, 0.50),
                (11, "LAM", 0.22, 0.52),
                (9, "ST", 0.50, 0.36)
            ]
        case .threeFiveTwo:
            return [
                (1, "GK", 0.50, 0.91),
                (4, "RCB", 0.72, 0.77),
                (5, "CB", 0.50, 0.79),
                (6, "LCB", 0.28, 0.77),
                (2, "RWB", 0.86, 0.58),
                (8, "RCM", 0.65, 0.60),
                (10, "CAM", 0.50, 0.51),
                (7, "LCM", 0.35, 0.60),
                (3, "LWB", 0.14, 0.58),
                (9, "ST", 0.62, 0.37),
                (11, "ST", 0.38, 0.37)
            ]
        }
    }

    // Away team ke key pressing players ki upar wale half mein positions
    var awayCoordinates: [(number: Int, label: String, x: CGFloat, y: CGFloat)] {
        [
            (1, "GK", 0.50, 0.09),
            (4, "CB", 0.36, 0.22),
            (5, "CB", 0.64, 0.22),
            (8, "CM", 0.30, 0.31),
            (6, "CM", 0.70, 0.31)
        ]
    }
}

// MARK: - PitchTacticsView
// MatchDetailView ke "Tactics" tab mein interactive football pitch aur formation switcher dikhata hai.
struct PitchTacticsView: View {
    let homeShort: String
    let awayShort: String
    @State private var formation: FormationLayout = .fourThreeThree // Default formation: 4-3-3

    var body: some View {
        VStack(spacing: 14) {
            // MARK: - Formation Switcher Pills
            HStack {
                Text("FORMATION")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(MatchdayTheme.textSecondary)

                Spacer()

                HStack(spacing: 6) {
                    ForEach(FormationLayout.allCases) { layout in
                        let isSelected = formation == layout
                        Button {
                            // Formation badalne par players smooth spring animation ke saath nayi position par move hote hain
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                formation = layout
                            }
                        } label: {
                            Text(layout.rawValue)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(isSelected ? MatchdayTheme.textDark : MatchdayTheme.textSecondary)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? MatchdayTheme.lime : MatchdayTheme.surfaceElevated)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // MARK: - Dark Tactical Pitch Canvas
            // GeometryReader pitch ki exact width aur height nikalta hai taaki players sahi jagah place ho sakein
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                ZStack {
                    // Pitch ka dark background card
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(MatchdayTheme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(MatchdayTheme.border, lineWidth: 1.5)
                        )

                    // Ground ki white lines (center circle, halfway line, penalty boxes)
                    PitchLinesOverlay()
                        .stroke(Color.white.opacity(0.12), lineWidth: 1.2)
                        .padding(16)

                    // Away team ke key pressing players (White jerseys)
                    ForEach(formation.awayCoordinates, id: \.number) { node in
                        PlayerNodeView(
                            number: node.number,
                            label: node.label,
                            isLime: false
                        )
                        .position(x: w * node.x, y: h * node.y)
                    }

                    // Home team ki poori 11-player tactical lineup (Electric Lime jerseys)
                    ForEach(formation.homeCoordinates, id: \.number) { node in
                        PlayerNodeView(
                            number: node.number,
                            label: node.label,
                            isLime: true
                        )
                        .position(x: w * node.x, y: h * node.y)
                    }
                }
            }
            .frame(height: 360)

            // MARK: - Team Color Legend
            // Neeche batata hai ki Lime jerseys kis team ki hain aur White kis ki
            HStack(spacing: 18) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(MatchdayTheme.lime)
                        .frame(width: 10, height: 10)
                    Text(homeShort)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textPrimary)
                }
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 10, height: 10)
                    Text("\(awayShort) (Press)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                }
                Spacer()
            }
        }
    }
}

// MARK: - PlayerNodeView
// Pitch par ek single player ki jersey badge (number + position label, jaise "9 ST").
private struct PlayerNodeView: View {
    let number: Int
    let label: String
    let isLime: Bool

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isLime ? MatchdayTheme.lime : Color.white)
                    .frame(width: 28, height: 24)
                    .shadow(color: .black.opacity(0.4), radius: 4, x: 0, y: 2)

                Text("\(number)")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textDark)
            }

            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(MatchdayTheme.textSecondary)
        }
    }
}

// MARK: - PitchLinesOverlay
// Football ground ki boundary, halfway line, center circle aur dono penalty boxes draw karne wala custom Shape.
private struct PitchLinesOverlay: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        // Outer boundary rectangle
        path.addRoundedRect(in: rect, cornerSize: CGSize(width: 14, height: 14))

        // Beech ki halfway line
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))

        // Center circle
        let centerRadius: CGFloat = 34
        path.addEllipse(in: CGRect(
            x: rect.midX - centerRadius,
            y: rect.midY - centerRadius,
            width: centerRadius * 2,
            height: centerRadius * 2
        ))

        // Upar aur neeche ke penalty boxes
        let boxWidth = rect.width * 0.52
        let boxHeight = rect.height * 0.16
        path.addRect(CGRect(x: rect.midX - boxWidth / 2, y: rect.minY, width: boxWidth, height: boxHeight))
        path.addRect(CGRect(x: rect.midX - boxWidth / 2, y: rect.maxY - boxHeight, width: boxWidth, height: boxHeight))

        return path
    }
}
