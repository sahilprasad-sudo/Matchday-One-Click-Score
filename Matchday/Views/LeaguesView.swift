import SwiftUI

// MARK: - LeaguesView
// Selected date par chal rahi leagues + duniya bhar ki saari leagues dikhane wali screen.
// Kisi bhi league par tap karne par LeagueDetailSheetView (Standings, Teams, Players, Fixtures) khulti hai.
struct LeaguesView: View {
    @Bindable var store: FixtureStore
    var onSelectLeague: (Int) -> Void   // "Matches" dabane par Fixtures tab mein us league ko filter karne ka closure

    @State private var showAllWorldLeagues = false       // Toggle: Active Today vs All Leagues
    @State private var countryLeagues: [CountryLeagues] = [] // Country-wise grouped saari leagues
    @State private var isLoadingAllLeagues = false
    @State private var searchText = ""                  // All Leagues search bar ka text
    @State private var selectedLeagueSheet: LeagueSheetTarget? // Tap ki gayi league ki sheet kholne ke liye

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Editorial Header
                VStack(alignment: .leading, spacing: -4) {
                    Text("Explore")
                        .font(.system(size: 22, weight: .regular, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                    Text("LEAGUES")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textPrimary)
                }

                // Mode Switcher: Aaj ke active competitions vs saari world leagues
                HStack(spacing: 8) {
                    modePill(title: "Active Today", isSelected: !showAllWorldLeagues) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            showAllWorldLeagues = false
                        }
                    }
                    modePill(title: "All Leagues", isSelected: showAllWorldLeagues) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            showAllWorldLeagues = true
                        }
                        // Pehli baar "All Leagues" kholne par hi API se saari leagues fetch karo
                        if countryLeagues.isEmpty {
                            Task { await loadAllLeagues() }
                        }
                    }
                }

                if showAllWorldLeagues {
                    allWorldLeaguesSection
                } else {
                    activeTodayLeaguesSection
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 110) // Bottom floating tab bar ke liye jagah
        }
        .background(MatchdayTheme.background.ignoresSafeArea())
        // Kisi league par tap karne par uski Standings, Teams aur Top Players sheet khulti hai
        .sheet(item: $selectedLeagueSheet) { target in
            LeagueDetailSheetView(
                leagueId: target.id,
                leagueName: target.name,
                leagueZone: target.zone,
                apiKey: store.apiKey,
                onFilterFixtures: {
                    selectedLeagueSheet = nil
                    onSelectLeague(target.id)
                }
            )
        }
    }

    // MARK: - Active Today Leagues
    // Sirf selected date par chal rahe matches ki leagues dikhata hai
    private var activeTodayLeaguesSection: some View {
        Group {
            if store.availableLeagues.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "trophy")
                        .font(.system(size: 38))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                    Text("No active competitions on \(store.selectedDateString)")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 50)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(store.availableLeagues) { league in
                        Button {
                            selectedLeagueSheet = LeagueSheetTarget(
                                id: league.id,
                                name: league.name,
                                zone: league.zone
                            )
                        } label: {
                            HStack(spacing: 14) {
                                // Left Badge: Country / Region code
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(MatchdayTheme.surfaceElevated)
                                        .frame(width: 46, height: 46)

                                    Text(league.geo.isEmpty ? "INT" : league.geo)
                                        .font(.system(size: 13, weight: .black, design: .rounded))
                                        .foregroundStyle(MatchdayTheme.lime)
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(league.name)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(MatchdayTheme.textPrimary)
                                        .lineLimit(1)

                                    Text(league.zone.isEmpty ? "International" : league.zone)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(MatchdayTheme.textSecondary)
                                }

                                Spacer()

                                // Right Pill: Aaj ke matches ka count
                                Text("\(league.matchCount)")
                                    .font(.system(size: 13, weight: .black, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.textDark)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(MatchdayTheme.lime))
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(MatchdayTheme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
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

    // MARK: - All World Leagues (Grouped by Country)
    // `/api/leagues` se aayi saari leagues ko country ke hisaab se group aur search karke dikhata hai
    private var allWorldLeaguesSection: some View {
        VStack(spacing: 14) {
            // Country ya League search karne ka bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(MatchdayTheme.textSecondary)
                TextField("Search country or league...", text: $searchText)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(MatchdayTheme.textPrimary)
                    .autocorrectionDisabled()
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

            if isLoadingAllLeagues {
                ProgressView()
                    .tint(MatchdayTheme.lime)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(filteredCountryLeagues) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            // Country heading
                            Text(group.country.uppercased())
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(MatchdayTheme.lime)
                                .padding(.leading, 4)

                            ForEach(group.leagues) { league in
                                Button {
                                    selectedLeagueSheet = LeagueSheetTarget(
                                        id: league.id,
                                        name: league.name,
                                        zone: group.country
                                    )
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(league.name)
                                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                                .foregroundStyle(MatchdayTheme.textPrimary)

                                            // Teams count, fixtures count aur standings availability badge
                                            HStack(spacing: 8) {
                                                if let teams = league.teamsCount, teams > 0 {
                                                    Text("\(teams) Teams")
                                                }
                                                if let fixtures = league.fixturesCount, fixtures > 0 {
                                                    Text("• \(fixtures) Fixtures")
                                                }
                                                if league.hasStandings == true {
                                                    Text("• Table")
                                                        .foregroundStyle(MatchdayTheme.lime)
                                                }
                                            }
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(MatchdayTheme.textSecondary)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(MatchdayTheme.textSecondary)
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
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }

    // Search text ke hisaab se country aur leagues ko filter karta hai
    private var filteredCountryLeagues: [CountryLeagues] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return countryLeagues }
        return countryLeagues.compactMap { group in
            if group.country.lowercased().contains(q) {
                return group
            }
            let matchingLeagues = group.leagues.filter { $0.name.lowercased().contains(q) }
            if matchingLeagues.isEmpty { return nil }
            return CountryLeagues(country: group.country, geo: group.geo, leagues: matchingLeagues)
        }
    }

    // Active Today / All Leagues toggle pill button
    private func modePill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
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

    // API se saari world leagues load karta hai
    private func loadAllLeagues() async {
        isLoadingAllLeagues = true
        if let fetched = try? await FixtureService.shared.fetchLeagues(apiKey: store.apiKey) {
            self.countryLeagues = fetched
        }
        isLoadingAllLeagues = false
    }
}

// MARK: - League Detail Sheet (Standings, Teams, Top Players, Fixtures)

// Sheet kholne ke liye selected league ka data
struct LeagueSheetTarget: Identifiable {
    let id: Int
    let name: String
    let zone: String
}

// League sheet ke andar ke 3 tabs
enum LeagueDetailTab: String, CaseIterable, Identifiable {
    case standings = "Standings"
    case teams = "Teams"
    case leaders = "Players"

    var id: String { rawValue }
}

// Kisi bhi league par tap karne par khulne wali detail sheet:
// Isme Points Table (Standings), League Teams + Fixtures, aur Top Scorers/Assists/Cards milte hain.
struct LeagueDetailSheetView: View {
    let leagueId: Int
    let leagueName: String
    let leagueZone: String
    let apiKey: String
    var onFilterFixtures: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab: LeagueDetailTab = .standings
    @State private var standings: StandingsResponse?
    @State private var leagueDetail: LeagueDetailResponse?
    @State private var topScorers: [PlayerLeader] = []
    @State private var topAssists: [PlayerLeader] = []
    @State private var topCards: [PlayerLeader] = []
    @State private var isLoading = true

    @State private var selectedTeam: TeamSheetTarget?
    @State private var selectedPlayer: PlayerSheetTarget?

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Header Card: League ka naam, season aur "Matches" filter button
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(leagueZone.isEmpty ? "Competition" : leagueZone)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.lime)
                            Text(leagueName)
                                .font(.system(size: 24, weight: .black, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textPrimary)
                            if let season = standings?.season {
                                Text("Season \(season)")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                            }
                        }
                        Spacer()
                        Button(action: onFilterFixtures) {
                            Label("Matches", systemImage: "sportscourt.fill")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textDark)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(MatchdayTheme.lime))
                        }
                    }

                    // Segmented Tabs (Standings | Teams | Players)
                    HStack(spacing: 8) {
                        ForEach(LeagueDetailTab.allCases) { tab in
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
                    } else {
                        switch selectedTab {
                        case .standings:
                            standingsSection
                        case .teams:
                            teamsSection
                        case .leaders:
                            playersLeadersSection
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
            // Standings ya Teams list se kisi team par tap karne par TeamDetailView khulti hai
            .sheet(item: $selectedTeam) { target in
                TeamDetailView(
                    teamId: target.id,
                    teamName: target.name,
                    logoURL: target.logoURL,
                    apiKey: apiKey
                )
            }
            // Top Players list se kisi player par tap karne par PlayerDetailView khulti hai
            .sheet(item: $selectedPlayer) { target in
                PlayerDetailView(
                    playerName: target.name,
                    playerSlug: target.slug,
                    teamId: target.teamId,
                    shirtNumber: target.shirtNumber,
                    apiKey: apiKey
                )
            }
        }
        .task {
            await loadLeagueData()
        }
    }

    // MARK: - Standings Table (Regular League & Group Stage dono support karta hai)
    private var standingsSection: some View {
        let rows = standings?.data ?? []
        let groups = standings?.groups ?? []

        return Group {
            if !groups.isEmpty {
                // Cup / Group stage tournament ke liye har group ka alag table
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            if let name = group.name {
                                Text(name.uppercased())
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.lime)
                            }
                            standingsTableCard(rows: group.data ?? [])
                        }
                    }
                }
            } else if rows.isEmpty {
                emptyBox(icon: "list.number", text: "Standings not available for this competition.")
            } else {
                standingsTableCard(rows: rows)
            }
        }
    }

    // Points table ka reusable card: #, Team, P, W, D, L, GD, PTS + recent form W/D/L dots
    private func standingsTableCard(rows: [StandingRow]) -> some View {
        VStack(spacing: 0) {
            // Table Header Row
            HStack(spacing: 6) {
                Text("#").frame(width: 20, alignment: .leading)
                Text("TEAM")
                Spacer()
                Text("P").frame(width: 22)
                Text("W").frame(width: 22)
                Text("D").frame(width: 22)
                Text("L").frame(width: 22)
                Text("GD").frame(width: 28)
                Text("PTS").frame(width: 30, alignment: .trailing)
            }
            .font(.system(size: 10, weight: .black, design: .rounded))
            .foregroundStyle(MatchdayTheme.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider().overlay(MatchdayTheme.border)

            ForEach(rows) { row in
                Button {
                    selectedTeam = TeamSheetTarget(
                        id: row.team.id,
                        name: row.team.name,
                        logoURL: row.team.logoURL
                    )
                } label: {
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            // Top 4 positions ko lime highlight milta hai
                            Text("\(row.position)")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(row.position <= 4 ? MatchdayTheme.lime : MatchdayTheme.textSecondary)
                                .frame(width: 20, alignment: .leading)

                            TeamCrestView(
                                teamName: row.team.name,
                                teamId: row.team.id,
                                logoURL: row.team.logoURL,
                                size: 22
                            )

                            Text(row.team.shortName ?? row.team.name)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textPrimary)
                                .lineLimit(1)

                            Spacer()

                            Text("\(row.played)").frame(width: 22)
                                .foregroundStyle(MatchdayTheme.textSecondary)
                            Text("\(row.won)").frame(width: 22)
                                .foregroundStyle(MatchdayTheme.textSecondary)
                            Text("\(row.draw)").frame(width: 22)
                                .foregroundStyle(MatchdayTheme.textSecondary)
                            Text("\(row.lost)").frame(width: 22)
                                .foregroundStyle(MatchdayTheme.textSecondary)
                            Text("\(row.goalDifference)").frame(width: 28)
                                .foregroundStyle(MatchdayTheme.textSecondary)
                            Text("\(row.points)")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(MatchdayTheme.lime)
                                .frame(width: 30, alignment: .trailing)
                        }

                        // Pichle 5 matches ka Form (W/D/L dots) aur Goals For/Against
                        if let form = row.form, !form.isEmpty {
                            HStack(spacing: 4) {
                                Text("Form:")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                                ForEach(Array(form.suffix(5).enumerated()), id: \.offset) { _, match in
                                    Text(match.result)
                                        .font(.system(size: 9, weight: .black, design: .rounded))
                                        .foregroundStyle(MatchdayTheme.textDark)
                                        .frame(width: 16, height: 16)
                                        .background(
                                            Circle().fill(formColor(for: match.result))
                                        )
                                }
                                Spacer()
                                Text("GF \(row.goalsFor) : GA \(row.goalsAgainst)")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                            }
                            .padding(.leading, 26)
                        }
                    }
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.plain)

                if row.id != rows.last?.id {
                    Divider().overlay(MatchdayTheme.border.opacity(0.6))
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(MatchdayTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                )
        )
    }

    // W = Lime, D = Grey, L = Red
    private func formColor(for result: String) -> Color {
        switch result.uppercased() {
        case "W": return MatchdayTheme.lime
        case "D": return MatchdayTheme.textSecondary
        default: return MatchdayTheme.liveRed
        }
    }

    // MARK: - Teams & League Fixtures Section
    // League ki saari teams, upcoming fixtures aur recent results dikhata hai
    private var teamsSection: some View {
        let teams = leagueDetail?.teams ?? []
        let upcoming = leagueDetail?.upcomingFixtures ?? []
        let recent = leagueDetail?.recentResults ?? []

        return VStack(alignment: .leading, spacing: 18) {
            if teams.isEmpty && upcoming.isEmpty && recent.isEmpty {
                emptyBox(icon: "shield", text: "No teams or fixtures available for this league.")
            } else {
                if !teams.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("TEAMS (\(teams.count))")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundStyle(MatchdayTheme.lime)

                        LazyVStack(spacing: 8) {
                            ForEach(teams) { team in
                                Button {
                                    selectedTeam = TeamSheetTarget(
                                        id: team.id,
                                        name: team.name,
                                        logoURL: team.logoURL
                                    )
                                } label: {
                                    HStack(spacing: 12) {
                                        TeamCrestView(
                                            teamName: team.name,
                                            teamId: team.id,
                                            logoURL: team.logoURL,
                                            size: 36
                                        )
                                        Text(team.name)
                                            .font(.system(size: 15, weight: .bold, design: .rounded))
                                            .foregroundStyle(MatchdayTheme.textPrimary)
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

                if !upcoming.isEmpty {
                    leagueFixturesBlock(title: "UPCOMING FIXTURES", fixtures: upcoming)
                }

                if !recent.isEmpty {
                    leagueFixturesBlock(title: "RECENT RESULTS", fixtures: recent)
                }
            }
        }
    }

    // Upcoming ya Recent fixtures ki compact rows dikhane wala helper
    private func leagueFixturesBlock(title: String, fixtures: [LeagueFixtureSummary]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(MatchdayTheme.lime)

            LazyVStack(spacing: 8) {
                ForEach(fixtures) { f in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(f.homeTeam) vs \(f.awayTeam)")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textPrimary)
                            Text(f.date)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(MatchdayTheme.textSecondary)
                        }
                        Spacer()
                        if let h = f.homeScore, let a = f.awayScore {
                            Text("\(h) : \(a)")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundStyle(MatchdayTheme.lime)
                        }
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

    // MARK: - Top Players (Scorers, Assists & Cards)
    // League ke top goal scorers, assist leaders aur discipline cards leaders dikhata hai
    private var playersLeadersSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            if topScorers.isEmpty && topAssists.isEmpty && topCards.isEmpty {
                emptyBox(icon: "figure.soccer", text: "Player leaderboards not available.")
            } else {
                if !topScorers.isEmpty {
                    leaderBlock(title: "TOP SCORERS", leaders: topScorers) { leader in
                        if let pen = leader.penalties, pen > 0 {
                            return "\(leader.goals ?? 0) G (\(pen)P)"
                        }
                        return "\(leader.goals ?? 0) G"
                    }
                }
                if !topAssists.isEmpty {
                    leaderBlock(title: "TOP ASSISTS", leaders: topAssists) { leader in
                        "\(leader.assists ?? 0) A"
                    }
                }
                if !topCards.isEmpty {
                    leaderBlock(title: "TOP CARDS", leaders: topCards) { leader in
                        "Y:\(leader.yellowCards ?? 0) R:\(leader.redCards ?? 0)"
                    }
                }
            }
        }
    }

    // Leaderboard rows: player par tap karne par uske teamId ke saath PlayerDetailView khulti hai
    private func leaderBlock(title: String, leaders: [PlayerLeader], metric: @escaping (PlayerLeader) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(MatchdayTheme.lime)

            LazyVStack(spacing: 8) {
                ForEach(leaders) { leader in
                    Button {
                        selectedPlayer = PlayerSheetTarget(
                            name: leader.playerName,
                            slug: nil,
                            teamId: leader.teamId,
                            shirtNumber: nil
                        )
                    } label: {
                        HStack(spacing: 12) {
                            Text("\(leader.rank)")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textSecondary)
                                .frame(width: 24)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(leader.playerName)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.textPrimary)
                                Text(leader.teamName)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                            }
                            Spacer()
                            Text(metric(leader))
                                .font(.system(size: 12, weight: .black, design: .rounded))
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
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func emptyBox(icon: String, text: String) -> some View {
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

    // Parallel API calls se ek saath Standings, League Detail, Top Scorers, Assists aur Cards load karta hai
    private func loadLeagueData() async {
        isLoading = true
        async let standingsReq = FixtureService.shared.fetchStandings(leagueId: leagueId, apiKey: apiKey)
        async let detailReq = FixtureService.shared.fetchLeagueDetail(id: leagueId, apiKey: apiKey)
        async let scorersReq = FixtureService.shared.fetchTopScorers(leagueId: leagueId, apiKey: apiKey)
        async let assistsReq = FixtureService.shared.fetchTopAssists(leagueId: leagueId, apiKey: apiKey)
        async let cardsReq = FixtureService.shared.fetchTopCards(leagueId: leagueId, apiKey: apiKey)

        self.standings = try? await standingsReq
        self.leagueDetail = try? await detailReq
        self.topScorers = (try? await scorersReq) ?? []
        self.topAssists = (try? await assistsReq) ?? []
        self.topCards = (try? await cardsReq) ?? []
        isLoading = false
    }
}
