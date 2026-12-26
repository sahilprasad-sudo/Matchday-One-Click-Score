//
//  FixtureStore.swift
//  Matchday
//
//  Created by Sahil Prasad on 18/12/26.
//

import Foundation
import Observation

struct LeagueSummary: Identifiable, Hashable {
    let id: Int
    let name: String
    let zone: String
    let geo: String
    let matchCount: Int
}

@Observable
final class FixtureStore {
    var selectedDate: Date = Date()         // currently selected date
    var fixtures: [Fixtures] = []           // selected date ke saare matches
    var isLoading: Bool = false
    var errorMessage: String?

    // filters aur search state
    var selectedLeagueId: Int? = nil        // agr koi specific league select krni ho toh
    var selectedState: MatchState = .all    // All / Upcoming / Live / Finished filter
    var searchQuery: String = ""            // search bar m likha gya text

    // User ki API key jo change hote hi UserDefaults mein save ho jaati hai
    var apiKey: String {
        didSet {
            UserDefaults.standard.set(apiKey, forKey: "matchday.apiKey")
        }
    }

    // Favorite / Watchlist matches ko track krne k liye
    private(set) var favoriteIds: Set<Int> = []
    private(set) var savedFixturesById: [Int: Fixtures] = [:]

    // UserDefaults storage keys
    private static let favoriteKey = "matchday.favoriteIds"
    private static let savedFixtureKey = "matchday.savedFixtures"

    // Badi aur popular leagues ko list mein sabse upar dikhane k liye priority order
    private static let priorityLeagues: [String] = [
        "Premier League",
        "UEFA Champions League",
        "Spanish La Liga",
        "Italian Serie A",
        "German Bundesliga",
        "French Ligue 1",
        "UEFA Europa League",
        "Indian Super League",
        "Argentine Liga Profesional"
    ]

    init() {
        // Pehle se saved API key load karo, warna default key use karo
        self.apiKey = UserDefaults.standard.string(forKey: "matchday.apiKey") ?? FixtureService.defaultAPIKey
        // Saved watchlist matches load karo
        loadFavorites()
    }

    // Calendar strip k liye pichle din se lekar upcoming 7 days wale dates ki list
    var dateStrip: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (-1...7).compactMap {
            calendar.date(byAdding: .day, value: $0, to: today)
        }
    }

    // Selected date ko API format ("yyyy-MM-dd") m return krta h
    var selectedDateString: String {
        Self.apiDateString(from: selectedDate)
    }

    static func apiDateString(from date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: date)
    }

    // Current fixtures ko league ke hisab se group krke sorted LeagueSummary list bnata h
    var availableLeagues: [LeagueSummary] {
        var grouped: [Int: [Fixtures]] = [:]
        for fixture in fixtures {
            grouped[fixture.leagueId, default: []].append(fixture)
        }
        return grouped.compactMap { leagueId, items in
            guard let first = items.first else {
                return nil
            }
            return LeagueSummary(
                id: leagueId,
                name: first.leagueName,
                zone: first.leagueZone ?? "",
                geo: first.leagueGeo ?? "",
                matchCount: items.count
            )
        }
        // Priority leagues ko upar aur baaki ko alphabetically sort karta hai
        .sorted { lhs, rhs in
            let lPriority = Self.priorityLeagues.firstIndex(of: lhs.name) ?? Int.max
            let rPriority = Self.priorityLeagues.firstIndex(of: rhs.name) ?? Int.max
            if lPriority != rPriority {
                return lPriority < rPriority
            }
            return lhs.name < rhs.name
        }
    }

    // League, status aur search query k hisab se filtered aur sorted matches return krta h
    var filteredFixtures: [Fixtures] {
        fixtures.filter { fixture in
            // 1. League filter check
            if let selectedLeagueId, fixture.leagueId != selectedLeagueId {
                return false
            }
            // 2. Match state filter check (Live / Upcoming / Finished)
            if selectedState != .all && fixture.matchState != selectedState {
                return false
            }
            // 3. Search text check (Home team, Away team, League ya Country mein)
            let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !query.isEmpty {
                let matchesHome = fixture.homeTeam.lowercased().contains(query)
                let matchesAway = fixture.awayTeam.lowercased().contains(query)
                let matchesLeague = fixture.leagueName.lowercased().contains(query)
                let matchesZone = (fixture.leagueZone ?? "").lowercased().contains(query)
                return matchesHome || matchesAway || matchesLeague || matchesZone
            }
            return true
        }
        // Sorting: Sabse pehle LIVE matches, phir UPCOMING, phir FINISHED; uske andar kickoff time ke hisaab se
        .sorted { lhs, rhs in
            let lRank = sortRank(for: lhs.matchState)
            let rRank = sortRank(for: rhs.matchState)
            if lRank != rRank {
                return lRank < rRank
            }
            let lDate = lhs.kickoffDate ?? .distantFuture
            let rDate = rhs.kickoffDate ?? .distantFuture
            if lDate != rDate {
                return lDate < rDate
            }
            return lhs.id < rhs.id
        }
    }

    // Sorting ke liye priority rank: Live (0) -> Upcoming (1) -> Finished (2)
    private func sortRank(for state: MatchState) -> Int {
        switch state {
        case .live: return 0
        case .upcoming: return 1
        case .finished: return 2
        case .all: return 3
        }
    }

    // Header m dikhane k liye Live aur Upcoming matches ka count
    var liveCount: Int {
        fixtures.filter(\.isLive).count
    }

    var upcomingCount: Int {
        fixtures.filter(\.isUpcoming).count
    }

    // Watchlist tab k liye saare saved matches kickoff time k hisab se sorted
    var favoriteFixtures: [Fixtures] {
        favoriteIds
            .compactMap { savedFixturesById[$0] }
            .sorted {
                ($0.kickoffDate ?? .distantFuture) < ($1.kickoffDate ?? .distantFuture)
            }
    }

    // Check krta h koi match favorite list m h ya nhi
    func isFavorite(_ fixture: Fixtures) -> Bool {
        favoriteIds.contains(fixture.id)
    }

    // Match ko watchlist mein add ya remove karta hai aur disk par save karta hai
    func toggleFavorite(_ fixture: Fixtures) {
        if favoriteIds.contains(fixture.id) {
            favoriteIds.remove(fixture.id)
            savedFixturesById.removeValue(forKey: fixture.id)
        } else {
            favoriteIds.insert(fixture.id)
            savedFixturesById[fixture.id] = fixture
        }
        persistFavorites()
    }

    // Nayi date select karne par league filter reset karke us date ke matches load karta hai
    func selectDate(_ date: Date) async {
        selectedDate = date
        selectedLeagueId = nil
        await loadFixtures(forceRefresh: false)
    }

    // FixtureService se matches fetch karke UI state update karta hai
    @MainActor
    func loadFixtures(forceRefresh: Bool = false) async {
        guard !apiKey.isEmpty else {
            return
        }
        isLoading = true
        errorMessage = nil
        let dateStr = selectedDateString

        do {
            let fetched = try await FixtureService.shared.fetchFixtures(
                for: dateStr,
                apiKey: apiKey,
                forceRefresh: forceRefresh
            )
            self.fixtures = fetched
            // Jo matches watchlist mein hain, unke scores aur status bhi latest data se update kar do
            for fixture in fetched where favoriteIds.contains(fixture.id) {
                savedFixturesById[fixture.id] = fixture
            }
            persistFavorites()
        } catch {
            self.errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // Cache clear karke fresh data laane ke liye (Settings screen se)
    func clearCacheAndReload() async {
        FixtureService.shared.clearCache()
        await loadFixtures(forceRefresh: true)
    }

    // Watchlist ke saare saved matches delete karne ke liye
    func clearFavorites() {
        favoriteIds.removeAll()
        savedFixturesById.removeAll()
        persistFavorites()
    }

    // App khulne par UserDefaults se saved favorite IDs aur Fixture objects wapas load karta hai
    private func loadFavorites() {
        if let ids = UserDefaults.standard.array(forKey: Self.favoriteKey) as? [Int] {
            favoriteIds = Set(ids)
        }
        if let data = UserDefaults.standard.data(forKey: Self.savedFixtureKey),
           let decoded = try? JSONDecoder().decode([Fixtures].self, from: data) {
            savedFixturesById = Dictionary(uniqueKeysWithValues: decoded.map { ($0.id, $0) })
        }
    }

    // Favorite IDs aur unke Fixture objects ko JSON mein encode karke UserDefaults mein save karta hai
    private func persistFavorites() {
        UserDefaults.standard.set(Array(favoriteIds), forKey: Self.favoriteKey)
        let list = Array(savedFixturesById.values)
        if let encoded = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(encoded, forKey: Self.savedFixtureKey)
        }
    }
}
