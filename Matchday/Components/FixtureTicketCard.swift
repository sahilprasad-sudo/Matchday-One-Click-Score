//
//  FixtureTicketCard.swift
//  Matchday
//
//  Created by Sahil Prasad on 20/12/26.
//

import SwiftUI

// MARK: - FixtureTicketCard
// Har match ko ek stadium ticket ke style mein dikhane wala reusable card component.
struct FixtureTicketCard: View {
    let fixture: Fixtures
    let isFeatured: Bool     // List ka pehla match ya featured match lime color mein highlight hota hai
    let isFavorite: Bool            // Kya ye match user ki watchlist mein saved hai
    let onToggleFavorite: () -> Void // Star button dabane par chalne wala callback

    // Featured ya LIVE matches ko bright lime gradient mein highlight kiya jata hai
    private var isHighlighted: Bool {
        isFeatured || fixture.isLive
    }

    // Highlighted card par dark text aur normal dark card par white text
    private var primaryTextColor: Color {
        isHighlighted ? MatchdayTheme.textDark : MatchdayTheme.textPrimary
    }

    private var secondaryTextColor: Color {
        isHighlighted ? MatchdayTheme.textDark.opacity(0.68) : MatchdayTheme.textSecondary
    }

    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Top Matchup Section (Teams, Score, League)
            ZStack {
                // Card ka background gradient (Lime ya Dark)
                if isHighlighted {
                    LinearGradient(
                        colors: [MatchdayTheme.lime, MatchdayTheme.limeMuted],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else {
                    LinearGradient(
                        colors: [MatchdayTheme.surfaceElevated, MatchdayTheme.surface],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }

                VStack(spacing: 14) {
                    // Card Header: League Pill + Stage + Favorite Star Button
                    HStack(spacing: 8) {
                        HStack(spacing: 6) {
                            // Live match par laal dot
                            if fixture.isLive {
                                Circle()
                                    .fill(MatchdayTheme.liveRed)
                                    .frame(width: 7, height: 7)
                            }
                            Text(fixture.shortLeagueBadge)
                                .font(.system(size: 10, weight: .black, design: .rounded))
                                .tracking(0.6)
                                .lineLimit(1)
                        }
                        .foregroundStyle(isHighlighted ? MatchdayTheme.lime : MatchdayTheme.textPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(isHighlighted ? MatchdayTheme.textDark : Color.white.opacity(0.08))
                        )

                        // Agar tournament stage (jaise "Final") hai toh dikhao
                        if let stage = fixture.stage, !stage.isEmpty {
                            Text(stage)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(secondaryTextColor)
                                .lineLimit(1)
                        }

                        Spacer()

                        // Watchlist mein add/remove karne wala Star button
                        Button(action: onToggleFavorite) {
                            Image(systemName: isFavorite ? "star.fill" : "star")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(
                                    isFavorite
                                        ? (isHighlighted ? MatchdayTheme.lime : MatchdayTheme.textDark)
                                        : primaryTextColor
                                )
                                .frame(width: 30, height: 30)
                                .background(
                                    Circle()
                                        .fill(
                                            isFavorite
                                                ? (isHighlighted ? MatchdayTheme.textDark : MatchdayTheme.lime)
                                                : (isHighlighted ? Color.black.opacity(0.10) : Color.white.opacity(0.08))
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    // Teams + Center VS / Score Pill
                    HStack(alignment: .center, spacing: 10) {
                        // Home Team Crest & Name
                        VStack(spacing: 8) {
                            TeamCrestView(teamName: fixture.homeTeam, teamId: fixture.homeId, logoURL: fixture.homeLogoURL, size: 46)
                            Text(fixture.displayHomeName)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(primaryTextColor)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)

                        // Center Score / VS Pill
                        VStack(spacing: 4) {
                            Text(fixture.scoreText)
                                .font(.system(size: 15, weight: .black, design: .rounded))
                                .foregroundStyle(isHighlighted ? MatchdayTheme.lime : MatchdayTheme.textDark)
                                .monospacedDigit()
                                .padding(.horizontal, fixture.homeScore != nil ? 14 : 13)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(isHighlighted ? MatchdayTheme.textDark : MatchdayTheme.lime)
                                )

                            // Live match mein current minute dikhana
                            if fixture.isLive {
                                Text(fixture.minute ?? "LIVE")
                                    .font(.system(size: 10, weight: .black, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.liveRed)
                            }
                        }

                        // Away Team Crest & Name
                        VStack(spacing: 8) {
                            TeamCrestView(teamName: fixture.awayTeam, teamId: fixture.awayId, logoURL: fixture.awayLogoURL, size: 46)
                            Text(fixture.displayAwayName)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(primaryTextColor)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 16)
            }

            // MARK: - Perforated Ticket Divider
            // Ticket ke upar aur neeche wale hisse ke beech dashed (kati hui) line
            ZStack {
                Color(hex: "101210")
                TicketDashedLine()
                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(Color.white.opacity(0.14))
                    .padding(.horizontal, 18)
            }
            .frame(height: 1)

            // MARK: - Bottom Dark Stub (Kickoff Time, Date & Status)
            ZStack {
                Color(hex: "101210")

                HStack(spacing: 12) {
                    // Local Kickoff Time + Date
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(fixture.isLive ? "IN PLAY" : fixture.localKickoffTimeText)
                            .font(.system(size: fixture.isLive ? 14 : 20, weight: .black, design: .rounded))
                            .foregroundStyle(fixture.isLive ? MatchdayTheme.liveRed : MatchdayTheme.lime)
                            .monospacedDigit()

                        Text("• \(fixture.localKickoffDateText)")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(MatchdayTheme.textSecondary)
                    }

                    Spacer()

                    // Status Badge + Right Arrow (detail screen kholne ka cue)
                    HStack(spacing: 6) {
                        Text(statusLabel)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(statusForeground)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(statusBackground)
                            )

                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(MatchdayTheme.textSecondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
            }
        }
        // Poore card ko TicketShape mein clip karna (side notches ke saath)
        .clipShape(TicketShape(cornerRadius: 24, notchRadius: 10, notchPosition: 0.72))
        .overlay(
            TicketShape(cornerRadius: 24, notchRadius: 10, notchPosition: 0.72)
                .stroke(
                    isHighlighted ? MatchdayTheme.lime.opacity(0.4) : MatchdayTheme.border,
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.35), radius: 14, x: 0, y: 8)
    }

    // Status pill ka text aur colors match ke state ke hisaab se
    private var statusLabel: String {
        if fixture.isLive { return "LIVE" }
        if fixture.isFinished { return fixture.status.uppercased() }
        return "UPCOMING"
    }

    private var statusBackground: Color {
        if fixture.isLive { return MatchdayTheme.liveRed.opacity(0.18) }
        if fixture.isFinished { return Color.white.opacity(0.08) }
        return MatchdayTheme.lime.opacity(0.14)
    }

    private var statusForeground: Color {
        if fixture.isLive { return MatchdayTheme.liveRed }
        if fixture.isFinished { return MatchdayTheme.textSecondary }
        return MatchdayTheme.lime
    }
}

// Ticket ke beech mein horizontal line draw karne wala helper shape
private struct TicketDashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.width, y: rect.midY))
        return path
    }
}

// Xcode Canvas Preview
#Preview {
    
//    ZStack {
//        MatchdayTheme.background.ignoresSafeArea()
//        VStack(spacing: 16) {
//            FixtureTicketCard(
//                fixture: Fixtures.previewSamples[0],
//                isFeatured: true,
//                isFavorite: true,
//                onToggleFavorite: {}
//            )
//            FixtureTicketCard(
//                fixture: Fixtures.previewSamples[2],
//                isFeatured: false,
//                isFavorite: false,
//                onToggleFavorite: {}
//            )
//        }
//        .padding()
//    }
}
