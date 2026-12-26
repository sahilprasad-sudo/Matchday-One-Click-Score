import SwiftUI

// MARK: - Detail Screen Sections Enum
// MatchDetailView ke neeche wale segmented switcher ke 3 tabs.
enum DetailSection: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case tactics = "Tactics"
    case details = "Details"

    var id: String { rawValue }
}

// MARK: - MatchDetailView
// Kisi bhi match card par tap karne par khulne wali full-screen match detail view.
// Isme Match Events, Head-to-Head (H2H), Lineups + Pitch Tactics, Match Stats, aur Team/Player drill-down milte hain.
struct MatchDetailView: View {
    let fixture: Fixtures
    let isFavorite: Bool
    let onToggleFavorite: () -> Void  // Star / Watchlist toggle action
    let onDismiss: () -> Void         // Back button dabane par screen band karne ka action

    @State private var selectedSection: DetailSection = .overview
    @State private var selectedTeamSheet: TeamSheetTarget? // Home ya Away team tap karne par TeamDetailView kholne ke liye

    // API se aane wala extra match data (Events, Stats, Lineups, H2H)
    @State private var events: [FixtureEvent] = []
    @State private var stats: FixtureTeamStatsPair?
    @State private var lineups: FixtureLineupsPair?
    @State private var h2hMatches: [TeamMatch] = []

    private var apiKey: String {
        UserDefaults.standard.string(forKey: "matchday.apiKey") ?? FixtureService.defaultAPIKey
    }

    var body: some View {
        VStack(spacing: 0) {
            topNavBar
                .padding(.horizontal, 18)
                .padding(.top, 10)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    heroHeader
                    matchupCard

                    // Bottom segmented switcher ke hisaab se section dikhana
                    switch selectedSection {
                    case .overview:
                        overviewSection
                    case .tactics:
                        tacticsAndLineupsSection
                    case .details:
                        detailsAndStatsSection
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 100)
            }

            detailSegmentedBar
                .padding(.horizontal, 18)
                .padding(.bottom, 16)
        }
        .background(MatchdayTheme.background.ignoresSafeArea())
        // Team crest/name tap karne par TeamDetailView sheet khulti hai
        .sheet(item: $selectedTeamSheet) { target in
            TeamDetailView(
                teamId: target.id,
                teamName: target.name,
                logoURL: target.logoURL,
                apiKey: apiKey
            )
        }
        // Match khulte hi Events, Stats, Lineups aur H2H background mein load karo
        .task(id: fixture.id) {
            await loadMatchExtras()
        }
    }

    // MARK: - Top Navigation Bar
    private var topNavBar: some View {
        HStack {
            Button(action: onDismiss) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(MatchdayTheme.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(MatchdayTheme.surfaceElevated))
            }

            Spacer()

            HStack(spacing: 6) {
                if fixture.isLive {
                    Circle()
                        .fill(MatchdayTheme.liveRed)
                        .frame(width: 7, height: 7)
                }
                Text(statusPillText)
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundStyle(fixture.isLive ? MatchdayTheme.textDark : MatchdayTheme.textPrimary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(fixture.isLive ? MatchdayTheme.lime : MatchdayTheme.surfaceElevated)
            )

            Spacer()

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(isFavorite ? MatchdayTheme.textDark : MatchdayTheme.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(isFavorite ? MatchdayTheme.lime : MatchdayTheme.surfaceElevated)
                    )
            }
        }
    }

    // MARK: - Hero Header
    private var heroHeader: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: -4) {
                Text(fixture.leagueName)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.lime)
                    .lineLimit(1)
                Text(selectedSection.rawValue.uppercased())
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textPrimary)
            }

            Spacer()

            HStack(spacing: -10) {
                TeamCrestView(teamName: fixture.homeTeam, teamId: fixture.homeId, logoURL: fixture.homeLogoURL, size: 36)
                TeamCrestView(teamName: fixture.awayTeam, teamId: fixture.awayId, logoURL: fixture.awayLogoURL, size: 36)
            }
        }
    }

    // MARK: - Matchup Scoreboard Card (Tappable Teams)
    // Dono teams par tap karne se unki TeamDetailView (Squad, Matches, Trophies) khulti hai
    private var matchupCard: some View {
        VStack(spacing: 14) {
            HStack(alignment: .center) {
                // Home Team Button
                Button {
                    if let homeId = fixture.homeId {
                        selectedTeamSheet = TeamSheetTarget(id: homeId, name: fixture.homeTeam, logoURL: fixture.homeLogoURL)
                    }
                } label: {
                    VStack(spacing: 8) {
                        TeamCrestView(teamName: fixture.homeTeam, teamId: fixture.homeId, logoURL: fixture.homeLogoURL, size: 54)
                        Text(fixture.homeTeam)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(MatchdayTheme.textPrimary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                        if fixture.homeId != nil {
                            Text("View Team")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.lime)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)

                // Center Score ya Kickoff Time
                VStack(spacing: 6) {
                    Text(fixture.homeScore != nil ? fixture.scoreText : fixture.localKickoffTimeText)
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.lime)
                        .monospacedDigit()

                    Text(fixture.isLive ? (fixture.minute ?? "LIVE") : fixture.localKickoffDateText)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                }

                // Away Team Button
                Button {
                    if let awayId = fixture.awayId {
                        selectedTeamSheet = TeamSheetTarget(id: awayId, name: fixture.awayTeam, logoURL: fixture.awayLogoURL)
                    }
                } label: {
                    VStack(spacing: 8) {
                        TeamCrestView(teamName: fixture.awayTeam, teamId: fixture.awayId, logoURL: fixture.awayLogoURL, size: 54)
                        Text(fixture.awayTeam)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(MatchdayTheme.textPrimary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                        if fixture.awayId != nil {
                            Text("View Team")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.lime)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(MatchdayTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                )
        )
    }

    // MARK: - Overview Section (Schedule, Events, H2H & Watchlist CTA)
    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            infoBanner(
                icon: "clock.fill",
                title: "Kickoff Schedule",
                value: "\(fixture.localKickoffTimeText) Local • \(fixture.localKickoffDateText)"
            )

            if let stage = fixture.stage, !stage.isEmpty {
                infoBanner(
                    icon: "flag.fill",
                    title: "Competition Stage",
                    value: stage
                )
            }

            if let zone = fixture.leagueZone, !zone.isEmpty {
                infoBanner(
                    icon: "globe.europe.africa.fill",
                    title: "Region",
                    value: zone
                )
            }

            // Match Events Timeline (Goals, Yellow/Red Cards, Substitutions)
            if !events.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("MATCH EVENTS")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.lime)
                        .padding(.top, 4)

                    VStack(spacing: 8) {
                        ForEach(events, id: \.stableId) { ev in
                            HStack(spacing: 10) {
                                Text(ev.minute ?? "-")
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.lime)
                                    .frame(width: 38, alignment: .leading)

                                Image(systemName: eventIcon(for: ev.eventType))
                                    .font(.system(size: 13))
                                    .foregroundStyle(eventColor(for: ev.eventType))

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(ev.playerName ?? ev.eventType.capitalized)
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(MatchdayTheme.textPrimary)
                                    if let side = ev.teamSide {
                                        Text(side == "home" ? fixture.displayHomeName : fixture.displayAwayName)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(MatchdayTheme.textSecondary)
                                    }
                                }
                                Spacer()
                            }
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(MatchdayTheme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                                    )
                            )
                        }
                    }
                }
            }

            // Dono teams ke beech pichle 5 Head-to-Head (H2H) matches
            if !h2hMatches.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("HEAD TO HEAD")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.lime)
                        .padding(.top, 4)

                    VStack(spacing: 8) {
                        ForEach(h2hMatches.prefix(5)) { m in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(m.homeTeam) vs \(m.awayTeam)")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(MatchdayTheme.textPrimary)
                                    Text("\(m.leagueName ?? "") • \(m.date)")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(MatchdayTheme.textSecondary)
                                }
                                Spacer()
                                if let h = m.homeScore, let a = m.awayScore {
                                    Text("\(h) : \(a)")
                                        .font(.system(size: 13, weight: .black, design: .rounded))
                                        .foregroundStyle(MatchdayTheme.lime)
                                }
                            }
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(MatchdayTheme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                                    )
                            )
                        }
                    }
                }
            }

            Button(action: onToggleFavorite) {
                HStack {
                    Image(systemName: isFavorite ? "bell.badge.fill" : "bell")
                    Text(isFavorite ? "Saved to Your Watchlist" : "Add Match to Watchlist")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
                .foregroundStyle(MatchdayTheme.textDark)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(MatchdayTheme.lime)
                )
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }

    // MARK: - Tactics & Lineups Section
    // Interactive Pitch Formation ke neeche API se aaye real Starters aur Subs dikhata hai
    private var tacticsAndLineupsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            PitchTacticsView(
                homeShort: fixture.displayHomeName,
                awayShort: fixture.displayAwayName
            )

            if let homeStarters = lineups?.home?.starters, !homeStarters.isEmpty {
                lineupTeamBlock(teamName: fixture.displayHomeName, team: lineups?.home)
            }
            if let awayStarters = lineups?.away?.starters, !awayStarters.isEmpty {
                lineupTeamBlock(teamName: fixture.displayAwayName, team: lineups?.away)
            }
        }
    }

    // Ek team ka Starting XI aur Substitutes card
    private func lineupTeamBlock(teamName: String, team: FixtureLineupTeam?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(teamName.uppercased()) LINEUP")
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(MatchdayTheme.lime)

            VStack(spacing: 6) {
                ForEach(team?.starters ?? []) { p in
                    HStack {
                        Text(p.shirt.map { "#\($0)" } ?? "-")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundStyle(MatchdayTheme.lime)
                            .frame(width: 34, alignment: .leading)
                        Text(p.name + (p.isCaptain == true ? " (C)" : ""))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(MatchdayTheme.textPrimary)
                        Spacer()
                        Text(p.position ?? "")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(MatchdayTheme.textSecondary)
                    }
                    .padding(.vertical, 4)
                }

                if let subs = team?.subs, !subs.isEmpty {
                    Divider().overlay(MatchdayTheme.border)
                    Text("SUBSTITUTES")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(subs) { p in
                        HStack {
                            Text(p.shirt.map { "#\($0)" } ?? "-")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textSecondary)
                                .frame(width: 34, alignment: .leading)
                            Text(p.name)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textPrimary)
                            Spacer()
                            if let mins = p.minsPlayed, mins > 0 {
                                Text("\(mins)'")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(MatchdayTheme.lime)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(MatchdayTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - Details & Match Stats Section
    // Match ke team statistics (Shots, Passes, Tackles, Saves, Fouls) aur metadata dikhata hai
    private var detailsAndStatsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let h = stats?.home, let a = stats?.away {
                VStack(alignment: .leading, spacing: 10) {
                    Text("MATCH STATS")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.lime)

                    VStack(spacing: 10) {
                        statCompareRow(label: "Shots", home: h.shots.map(String.init) ?? "-", away: a.shots.map(String.init) ?? "-")
                        statCompareRow(label: "On Target", home: h.shotsOnTarget.map(String.init) ?? "-", away: a.shotsOnTarget.map(String.init) ?? "-")
                        statCompareRow(label: "Passes", home: h.totalPasses.map(String.init) ?? "-", away: a.totalPasses.map(String.init) ?? "-")
                        statCompareRow(label: "Pass Accuracy", home: h.passAccuracy.map { String(format: "%.1f%%", $0) } ?? "-", away: a.passAccuracy.map { String(format: "%.1f%%", $0) } ?? "-")
                        statCompareRow(label: "Tackles", home: h.tackles.map(String.init) ?? "-", away: a.tackles.map(String.init) ?? "-")
                        statCompareRow(label: "Saves", home: h.saves.map(String.init) ?? "-", away: a.saves.map(String.init) ?? "-")
                        statCompareRow(label: "Fouls", home: h.fouls.map(String.init) ?? "-", away: a.fouls.map(String.init) ?? "-")
                        statCompareRow(label: "Yellow Cards", home: h.yellowCards.map(String.init) ?? "-", away: a.yellowCards.map(String.init) ?? "-")
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(MatchdayTheme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                            )
                    )
                }
            }

            VStack(spacing: 10) {
                detailRow(label: "Competition", value: fixture.leagueName)
                detailRow(label: "Country / Zone", value: fixture.leagueZone ?? "International")
                detailRow(label: "Stage", value: (fixture.stage?.isEmpty == false ? fixture.stage : "Regular Season") ?? "Regular Season")
                detailRow(label: "Match Status", value: fixture.status)
                detailRow(label: "Kickoff (Local)", value: "\(fixture.localKickoffDateText), \(fixture.localKickoffTimeText)")
                detailRow(label: "Kickoff (UTC)", value: fixture.kickoffUtc ?? fixture.datetime ?? "TBA")
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(MatchdayTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                    )
            )
        }
    }

    // Home vs Away stat comparison row
    private func statCompareRow(label: String, home: String, away: String) -> some View {
        HStack {
            Text(home)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(MatchdayTheme.lime)
                .frame(width: 56, alignment: .leading)
            Spacer()
            Text(label)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(MatchdayTheme.textSecondary)
            Spacer()
            Text(away)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(MatchdayTheme.textPrimary)
                .frame(width: 56, alignment: .trailing)
        }
        .padding(.vertical, 3)
    }

    // MARK: - Bottom Segmented Pill Switcher
    private var detailSegmentedBar: some View {
        HStack(spacing: 6) {
            ForEach(DetailSection.allCases) { section in
                let isSelected = selectedSection == section
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        selectedSection = section
                    }
                } label: {
                    Text(section.rawValue)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(isSelected ? MatchdayTheme.textDark : MatchdayTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            Capsule()
                                .fill(isSelected ? MatchdayTheme.lime : MatchdayTheme.surfaceElevated)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(
            Capsule()
                .fill(MatchdayTheme.surface)
                .overlay(
                    Capsule()
                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                )
        )
    }

    private func infoBanner(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(MatchdayTheme.lime)
                .frame(width: 40, height: 40)
                .background(Circle().fill(MatchdayTheme.surfaceElevated))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textSecondary)
                Text(value)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textPrimary)
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(MatchdayTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                )
        )
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(MatchdayTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(MatchdayTheme.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 6)
    }

    private var statusPillText: String {
        if fixture.isLive {
            return "LIVE \(fixture.minute ?? "")"
        }
        return fixture.status.uppercased()
    }

    // Event type ke hisaab se SF Symbol icon
    private func eventIcon(for type: String) -> String {
        switch type.lowercased() {
        case "goal": return "soccerball"
        case "yellow_card", "red_card": return "rectangle.fill"
        default: return "arrow.triangle.2.circlepath"
        }
    }

    // Event type ke hisaab se highlight color
    private func eventColor(for type: String) -> Color {
        switch type.lowercased() {
        case "goal": return MatchdayTheme.lime
        case "yellow_card": return .yellow
        case "red_card": return MatchdayTheme.liveRed
        default: return MatchdayTheme.textSecondary
        }
    }

    // Parallel API calls se Events, Stats, Lineups aur H2H load karta hai
    private func loadMatchExtras() async {
        async let eventsReq = FixtureService.shared.fetchFixtureEvents(fixtureId: fixture.id, apiKey: apiKey)
        async let statsReq = FixtureService.shared.fetchFixtureStats(fixtureId: fixture.id, apiKey: apiKey)
        async let lineupsReq = FixtureService.shared.fetchFixtureLineups(fixtureId: fixture.id, apiKey: apiKey)

        self.events = (try? await eventsReq) ?? []
        self.stats = (try? await statsReq)?.data
        self.lineups = (try? await lineupsReq)?.data

        if let hId = fixture.homeId, let aId = fixture.awayId {
            self.h2hMatches = (try? await FixtureService.shared.fetchHeadToHead(team1: hId, team2: aId, apiKey: apiKey)) ?? []
        }
    }
}

// MARK: - Team Sheet Target
// Kisi team par tap karne par TeamDetailView sheet kholne ke liye target model
struct TeamSheetTarget: Identifiable {
    let id: Int
    let name: String
    let logoURL: URL?
}

// MARK: - TeamDetailView (Team Info, Squad / Players, Matches, Trophies)

enum TeamDetailTab: String, CaseIterable, Identifiable {
    case squad = "Squad"
    case matches = "Matches"
    case trophies = "Trophies"

    var id: String { rawValue }
}

// Team ki complete profile screen: Club info, Squad players, Matches, aur jeete hue Trophies.
struct TeamDetailView: View {
    let teamId: Int
    let teamName: String
    let logoURL: URL?
    let apiKey: String

    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab: TeamDetailTab = .squad
    @State private var teamResponse: TeamResponse?
    @State private var squad: [SquadPlayer] = []
    @State private var trophies: [Trophy] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var selectedPlayer: PlayerSheetTarget? // Squad se player tap karne par PlayerDetailView kholne ke liye

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    teamHeaderCard

                    // Team jin leagues/cups mein khel rahi hai unke horizontal pills
                    if let leagues = teamResponse?.leagues, !leagues.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(leagues) { l in
                                    Text(l.name)
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(MatchdayTheme.lime)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(MatchdayTheme.surfaceElevated))
                                }
                            }
                        }
                    }

                    // 3 Tabs: Squad | Matches | Trophies
                    HStack(spacing: 8) {
                        ForEach(TeamDetailTab.allCases) { tab in
                            let isSelected = selectedTab == tab
                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                    selectedTab = tab
                                }
                            } label: {
                                Text(tab.rawValue)
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? MatchdayTheme.textDark : MatchdayTheme.textSecondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        Capsule()
                                            .fill(isSelected ? MatchdayTheme.lime : MatchdayTheme.surfaceElevated)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if isLoading {
                        ProgressView()
                            .tint(MatchdayTheme.lime)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    } else if let errorMessage {
                        Text(errorMessage)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(MatchdayTheme.liveRed)
                            .padding()
                    } else {
                        switch selectedTab {
                        case .squad:
                            squadSection
                        case .matches:
                            matchesSection
                        case .trophies:
                            trophiesSection
                        }
                    }
                }
                .padding(18)
            }
            .background(MatchdayTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(MatchdayTheme.textPrimary)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(MatchdayTheme.surfaceElevated))
                    }
                }
            }
            // Squad mein kisi player par tap karne par PlayerDetailView khulti hai
            .sheet(item: $selectedPlayer) { target in
                PlayerDetailView(
                    playerName: target.name,
                    playerSlug: target.slug,
                    teamId: target.teamId ?? teamId,
                    shirtNumber: target.shirtNumber,
                    apiKey: apiKey
                )
            }
        }
        .task {
            await loadTeamData()
        }
    }

    // Club crest, city, country, founded year, stadium aur coach card
    private var teamHeaderCard: some View {
        let info = teamResponse?.team
        return HStack(spacing: 16) {
            TeamCrestView(
                teamName: info?.name ?? teamName,
                teamId: teamId,
                logoURL: info?.logoURL ?? logoURL,
                size: 62
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(info?.name ?? teamName)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textPrimary)

                let location = [info?.city, info?.country].compactMap { $0 }.joined(separator: ", ")
                if !location.isEmpty || info?.foundedYear != nil {
                    Text([location.isEmpty ? nil : location, info?.foundedYear.map { "Est. \($0)" }].compactMap { $0 }.joined(separator: " • "))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                }

                if let leagueName = info?.league?.name {
                    Text(leagueName)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.lime)
                }

                HStack(spacing: 10) {
                    if let stadium = info?.stadiumName, !stadium.isEmpty {
                        Label(stadium, systemImage: "sportscourt")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(MatchdayTheme.lime)
                            .lineLimit(1)
                    }
                    if let coach = info?.coachName, !coach.isEmpty {
                        Label(coach, systemImage: "person.fill")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(MatchdayTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(MatchdayTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                )
        )
    }

    // Team ke saare players ki list (jersey number, naam, position, nationality, DOB)
    private var squadSection: some View {
        Group {
            if squad.isEmpty {
                emptyState(icon: "person.3", text: "Squad data not available for this team.")
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(squad, id: \.stableId) { player in
                        Button {
                            selectedPlayer = PlayerSheetTarget(
                                name: player.fullName,
                                slug: player.slug,
                                teamId: teamId,
                                shirtNumber: player.jerseyNumber
                            )
                        } label: {
                            HStack(spacing: 12) {
                                Text(player.jerseyNumber.map { "\($0)" } ?? "–")
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.textDark)
                                    .frame(width: 36, height: 36)
                                    .background(Circle().fill(MatchdayTheme.lime))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(player.fullName)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(MatchdayTheme.textPrimary)
                                    Text([player.position, player.nationality, player.dateOfBirth].compactMap { $0 }.joined(separator: " • "))
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(MatchdayTheme.textSecondary)
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(MatchdayTheme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // Team ke recent aur upcoming matches
    private var matchesSection: some View {
        let allMatches = (teamResponse?.matches ?? []) + (teamResponse?.upcoming ?? []) + (teamResponse?.results ?? [])
        return Group {
            if allMatches.isEmpty {
                emptyState(icon: "calendar", text: "No recent or upcoming matches found.")
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(allMatches) { m in
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(m.homeTeam) vs \(m.awayTeam)")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.textPrimary)
                                Text("\(m.leagueName ?? "") • \(m.date)")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                            }
                            Spacer()
                            if let h = m.homeScore, let a = m.awayScore {
                                Text("\(h) : \(a)")
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.lime)
                            } else {
                                Text(m.status)
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                            }
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(MatchdayTheme.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                                )
                        )
                    }
                }
            }
        }
    }

    // Club ke jeete hue trophies aur titles ki list
    private var trophiesSection: some View {
        Group {
            if trophies.isEmpty {
                emptyState(icon: "trophy", text: "No trophy records available.")
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(trophies) { trophy in
                        HStack(spacing: 12) {
                            Image(systemName: "trophy.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(MatchdayTheme.lime)
                                .frame(width: 38, height: 38)
                                .background(Circle().fill(MatchdayTheme.surfaceElevated))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(trophy.name)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.textPrimary)
                                let meta = [trophy.country, trophy.type?.replacingOccurrences(of: "_", with: " ").capitalized].compactMap { $0 }.joined(separator: " • ")
                                if !meta.isEmpty {
                                    Text(meta)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(MatchdayTheme.textSecondary)
                                }
                            }
                            Spacer()
                            Text(String(trophy.year))
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textDark)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(MatchdayTheme.lime))
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(MatchdayTheme.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                                )
                        )
                    }
                }
            }
        }
    }

    private func emptyState(icon: String, text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30))
                .foregroundStyle(MatchdayTheme.textSecondary)
            Text(text)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(MatchdayTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }

    // Parallel calls se Team info, Squad aur Trophies load karta hai
    private func loadTeamData() async {
        isLoading = true
        errorMessage = nil
        do {
            async let teamReq = FixtureService.shared.fetchTeam(id: teamId, apiKey: apiKey)
            async let squadReq = FixtureService.shared.fetchTeamSquad(id: teamId, apiKey: apiKey)
            async let trophiesReq = FixtureService.shared.fetchTeamTrophies(id: teamId, apiKey: apiKey)

            let teamRes = try await teamReq
            self.teamResponse = teamRes
            let fetchedSquad = (try? await squadReq) ?? teamRes.squad ?? []
            self.squad = fetchedSquad
            self.trophies = (try? await trophiesReq) ?? []
        } catch {
            self.errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

// MARK: - Player Sheet Target & PlayerDetailView

// PlayerDetailView kholne ke liye target model
struct PlayerSheetTarget: Identifiable {
    let id = UUID()
    let name: String
    let slug: String?
    let teamId: Int?
    let shirtNumber: Int?
}

// Player ki complete detail screen: Photo/Jersey, Bio, Next Match, Season Totals, Recent Matches aur Teammates.
struct PlayerDetailView: View {
    let playerName: String
    let playerSlug: String?
    let teamId: Int?
    let shirtNumber: Int?
    let apiKey: String

    @Environment(\.dismiss) private var dismiss
    @State private var statsResponse: PlayerStatsResponse?
    @State private var profileResponse: PlayerProfileResponse?
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    playerHeader

                    if isLoading {
                        ProgressView()
                            .tint(MatchdayTheme.lime)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    } else if let errorMessage {
                        Text(errorMessage)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(MatchdayTheme.liveRed)
                    } else {
                        if let nextMatch = profileResponse?.nextMatch {
                            nextMatchBanner(nextMatch)
                        }
                        if let totals = statsResponse?.totals {
                            totalsGrid(totals)
                        }
                        if let matches = statsResponse?.matches, !matches.isEmpty {
                            recentMatchesSection(matches)
                        }
                        if let teammates = profileResponse?.squad, !teammates.isEmpty {
                            teammatesSection(teammates)
                        }
                    }
                }
                .padding(18)
            }
            .background(MatchdayTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(MatchdayTheme.textPrimary)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(MatchdayTheme.surfaceElevated))
                    }
                }
            }
        }
        .task {
            await loadPlayer()
        }
    }

    // Player ka photo (ya jersey # fallback), naam, position, nationality, DOB, height/weight
    private var playerHeader: some View {
        let p = profileResponse?.player ?? statsResponse?.player
        let number = p?.jerseyNumber ?? p?.shirtNumber ?? shirtNumber
        let teamTitle = profileResponse?.team?.name ?? profileResponse?.team?.fullName ?? p?.team?.name

        return HStack(spacing: 14) {
            if let photo = p?.photoUrl, let url = URL(string: photo) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    jerseyBadge(number)
                }
                .frame(width: 58, height: 58)
                .clipShape(Circle())
            } else {
                jerseyBadge(number)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(p?.fullName ?? playerName)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textPrimary)
                Text([p?.position, p?.nationality, teamTitle].compactMap { $0 }.joined(separator: " • "))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(MatchdayTheme.textSecondary)

                let bio = [
                    p?.dateOfBirth.map { "DOB: \($0)" },
                    p?.height.map { "\($0) cm" },
                    p?.weight.map { "\($0) kg" }
                ].compactMap { $0 }.joined(separator: " • ")

                if !bio.isEmpty {
                    Text(bio)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(MatchdayTheme.lime)
                }
            }
            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(MatchdayTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                )
        )
    }

    private func jerseyBadge(_ number: Int?) -> some View {
        Text(number.map { "#\($0)" } ?? "–")
            .font(.system(size: 20, weight: .black, design: .rounded))
            .foregroundStyle(MatchdayTheme.textDark)
            .frame(width: 56, height: 56)
            .background(Circle().fill(MatchdayTheme.lime))
    }

    // Player ke agle scheduled match ka banner
    private func nextMatchBanner(_ nextMatch: PlayerNextMatch) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("NEXT MATCH")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundStyle(MatchdayTheme.lime)
                Text("\(nextMatch.homeTeam) vs \(nextMatch.awayTeam)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textPrimary)
                Text("\(nextMatch.leagueName ?? "") • \(nextMatch.date)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(MatchdayTheme.textSecondary)
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(MatchdayTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                )
        )
    }

    // Season Totals Grid (Apps, Goals, Assists, Mins, Shots, Passes, Tackles, Saves)
    private func totalsGrid(_ totals: PlayerStatsTotals) -> some View {
        let stats: [(String, Int)] = [
            ("Apps", totals.appearances ?? 0),
            ("Goals", totals.goals ?? 0),
            ("Assists", totals.assists ?? 0),
            ("Mins", totals.minsPlayed ?? 0),
            ("Shots", totals.shotsTotal ?? 0),
            ("Passes", totals.totalPasses ?? 0),
            ("Tackles", totals.tackles ?? 0),
            ("Saves", totals.saves ?? 0)
        ]

        return VStack(alignment: .leading, spacing: 10) {
            Text("SEASON TOTALS")
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(MatchdayTheme.textSecondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 82), spacing: 10)], spacing: 10) {
                ForEach(stats, id: \.0) { label, value in
                    VStack(spacing: 4) {
                        Text("\(value)")
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundStyle(MatchdayTheme.lime)
                        Text(label)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(MatchdayTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(MatchdayTheme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                            )
                    )
                }
            }
        }
    }

    // Har match ke individual player stats (minutes, starter/sub, goals, assists, shots, passes, tackles)
    private func recentMatchesSection(_ matches: [PlayerMatchStats]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("RECENT MATCHES")
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(MatchdayTheme.textSecondary)

            LazyVStack(spacing: 10) {
                ForEach(matches) { m in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(m.homeTeam) \(m.homeScore ?? 0) - \(m.awayScore ?? 0) \(m.awayTeam)")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.textPrimary)
                                Text("\(m.leagueName ?? "") • \(m.date)")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(m.minsPlayed ?? 0)' \(m.isStarter == 1 ? "(XI)" : "(Sub)")")
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.lime)
                                Text("G:\(m.goals ?? 0) A:\(m.assists ?? 0)")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                            }
                        }

                        HStack(spacing: 12) {
                            if let pos = m.position { Text(pos) }
                            if let shots = m.shotsTotal { Text("Shots: \(shots)") }
                            if let passes = m.totalPasses { Text("Passes: \(passes)") }
                            if let tackles = m.tackles { Text("Tackles: \(tackles)") }
                            if let saves = m.saves, saves > 0 { Text("Saves: \(saves)") }
                        }
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(MatchdayTheme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                            )
                    )
                }
            }
        }
    }

    // Player ke teammates ki horizontal scrollable strip
    private func teammatesSection(_ teammates: [SquadPlayer]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("TEAMMATES")
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(MatchdayTheme.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(teammates.prefix(12), id: \.stableId) { tm in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tm.fullName)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textPrimary)
                            Text(tm.position ?? "")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(MatchdayTheme.textSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(MatchdayTheme.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                                )
                        )
                    }
                }
            }
        }
    }

    // Player ke stats aur (agar slug ho toh) full profile fetch karta hai
    private func loadPlayer() async {
        isLoading = true
        errorMessage = nil
        do {
            async let statsReq = FixtureService.shared.fetchPlayerStats(
                name: playerName,
                teamId: teamId,
                shirtNumber: shirtNumber,
                apiKey: apiKey
            )
            if let playerSlug, !playerSlug.isEmpty {
                self.profileResponse = try? await FixtureService.shared.fetchPlayerProfile(slug: playerSlug, apiKey: apiKey)
            }
            self.statsResponse = try await statsReq
        } catch {
            self.errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
