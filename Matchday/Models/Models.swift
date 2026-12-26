//
//  Models.swift
//  Matchday
//
//  Created by Sahil Prasad on 14/12/26.
//

import Foundation

enum SportAPILogo {
    static func resolveURL(from raw: String?, teamId: Int?) -> URL? {
        let cleaned = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if cleaned.hasPrefix("https://") {
            return URL(string: cleaned)
        }
        // Agar "espn-17.png" format mein ho toh ESPN CDN ka URL banata hai
        if cleaned.hasPrefix("espn-") && cleaned.hasSuffix(".png") {
            let idPart = cleaned.dropFirst(5).dropLast(4)
            if !idPart.isEmpty {
                return URL(string: "https://a.espncdn.com/i/teamlogos/soccer/500/\(idPart).png")
            }
        }
        // Fallback: teamId se ESPN CDN URL try karta hai
        if let teamId {
            return URL(string: "https://a.espncdn.com/i/teamlogos/soccer/500/\(teamId).png")
        }
        return nil
    }
}

struct FixturesResponse:Codable,Sendable{
    let success:Bool
    let date:String
    let data:[Fixtures]
}

struct Fixtures:Codable,Identifiable,Hashable,Sendable{
    let id:Int
    let homeId:Int?
    let awayId:Int?
    let date:String
    let datetime:String?
    let kickoffUtc:String?
    let updatedAt:String?
    let homeScore:Int?
    let awayScore:Int?
    let result:Int?
    let status:String
    let minute:String?
    let stage:String?
    let leagueId:Int
    let leagueName:String
    let leagueGeo:String?
    let leagueZone:String?
    let homeTeam:String
    let homeShort:String?
    let homeLogo:String?
    let homeGeo:String?
    let awayTeam:String
    let awayShort:String?
    let awayLogo:String?
    let awayGeo:String?
    let penaltyHome:Int?
    let penaltyAway:Int?
    let winner:String?

    enum CodingKeys: String, CodingKey {
        case id
        case homeId = "home_id"
        case awayId = "away_id"
        case date
        case datetime
        case kickoffUtc = "kickoff_utc"
        case updatedAt = "updated_at"
        case homeScore = "home_score"
        case awayScore = "away_score"
        case result
        case status
        case minute
        case stage
        case leagueId = "league_id"
        case leagueName = "league_name"
        case leagueGeo = "league_geo"
        case leagueZone = "league_zone"
        case homeTeam = "home_team"
        case homeShort = "home_short"
        case homeLogo = "home_logo"
        case homeGeo = "home_geo"
        case awayTeam = "away_team"
        case awayShort = "away_short"
        case awayLogo = "away_logo"
        case awayGeo = "away_geo"
        case penaltyHome = "penalty_home"
        case penaltyAway = "penalty_away"
        case winner
    }
}

//MARK: Homescreen pr matches ko filter krne ke options
enum MatchState:String,CaseIterable,Identifiable{
    case all = "All"
    case upcoming = "Upcoming"
    case live = "Live"
    case finished = "Finished"
    var id:String{
        rawValue
    }
}

extension Fixtures{
    var matchState:MatchState{
        let normalized = status.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if ["LIVE" ,"HT","2H","ET","IN PLAY","HALFTIME"].contains(normalized){
            return .live
        }
        if ["FT","AET","PEN","FINISHED","FULL TIME","FINAL","ENDED","FT-PEN"].contains(normalized){
            return .finished
        }
        else{
            return .upcoming
        }
    }
    
    //Quick boolean checks for UI
    var isLive:Bool {
        matchState == .live
    }
    var isFinished:Bool{
        matchState == .finished
    }
    var isUpcoming:Bool{
        matchState == .upcoming
    }
    
    //Agr short name available h to wo dikhao wrna full name
    var displayHomeName:String{
        if let short = homeShort,!short.isEmpty{
            return short
        }
        return homeTeam
    }
    
    var displayAwayName:String{
        if let short = awayShort,!short.isEmpty{
            return short
        }
        return awayTeam
    }
    
    //Card k top badge k liye league name ke sirf phle 2 words
    var shortLeagueBadge:String{
        let words = leagueName.split(separator: " ")
        if( words.count >= 2){
            return words.prefix(2).joined(separator: " ").uppercased()
        }
        return leagueName.uppercased()
    }
    
    //UTC string ye date-time ko Swift k Date object m parse krna
    var kickoffDate:Date?{
        if let kickoffUtc,!kickoffUtc.isEmpty{
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime,.withFractionalSeconds]
            if let parsed = iso.date(from: kickoffUtc){
                return parsed
            }
            let isoPlain = ISO8601DateFormatter()
            isoPlain.formatOptions = [.withInternetDateTime]
            if let parsed = isoPlain.date(from: kickoffUtc){
                return parsed
            }
        }
        if let datetime,!datetime.isEmpty{
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US_POSIX")
            df.timeZone = TimeZone(secondsFromGMT: 0)
            df.dateFormat = "yyyy-MM-dd HH:mm:ss"
            return df.date(from: datetime)
        }
        return nil
    }
    
    //User k local timezone m formatted kickoff time
    var localKickoffTimeText: String {
        guard let kickoffDate else { return status }
        let df = DateFormatter()
        df.dateFormat = "HH:mm"
        return df.string(from: kickoffDate)
    }

    //User k local timezone m formatted date
    var localKickoffDateText: String {
        guard let kickoffDate else {
            return date
        }
        let df = DateFormatter()
        df.dateFormat = "dd MMM"
        return df.string(from: kickoffDate)
    }
    
    // Agr score aa gya toh wo dikhao wrna "VS"
    var scoreText:String{
        if let h = homeScore,let a = awayScore{
            return "\(h) : \(a)"
        }
        return "VS"
    }
    
    //home aur away team ka logo url resolve
    var homeLogoURL:URL?{
        SportAPILogo.resolveURL(from: homeLogo, teamId: homeId)
    }
    
    var awayLogoURL:URL?{
        SportAPILogo.resolveURL(from: awayLogo, teamId: awayId)
    }
}

struct FixtureEventsResponse: Codable, Sendable {
    let success: Bool
    let fixtureId: Int?
    let data: [FixtureEvent]

    enum CodingKeys: String, CodingKey {
        case success, data
        case fixtureId = "fixture_id"
    }
}

struct FixtureEvent: Codable, Identifiable, Hashable, Sendable {
    let id: Int?
    let eventType: String
    let teamSide: String?
    let playerName: String?
    let minute: String?
    let extraInfo: String?

    var stableId: String {
        if let id { return "\(id)" }
        return "\(eventType)-\(minute ?? "")-\(playerName ?? "")"
    }

    enum CodingKeys: String, CodingKey {
        case id, minute
        case eventType = "event_type"
        case teamSide = "team_side"
        case playerName = "player_name"
        case extraInfo = "extra_info"
    }
}

struct FixtureStatsResponse: Codable, Sendable {
    let success: Bool
    let fixtureId: Int?
    let available: Bool?
    let data: FixtureTeamStatsPair?

    enum CodingKeys: String, CodingKey {
        case success, available, data
        case fixtureId = "fixture_id"
    }
}

struct FixtureTeamStatsPair: Codable, Hashable, Sendable {
    let home: FixtureTeamStats?
    let away: FixtureTeamStats?
}

struct FixtureTeamStats: Codable, Hashable, Sendable {
    let shots: Int?
    let shotsOnTarget: Int?
    let shotsOffTarget: Int?
    let fouls: Int?
    let totalPasses: Int?
    let passAccuracy: Double?
    let tackles: Int?
    let tackleSuccess: Double?
    let saves: Int?
    let yellowCards: Int?

    enum CodingKeys: String, CodingKey {
        case shots, fouls, tackles, saves
        case shotsOnTarget = "shots_on_target"
        case shotsOffTarget = "shots_off_target"
        case totalPasses = "total_passes"
        case passAccuracy = "pass_accuracy"
        case tackleSuccess = "tackle_success"
        case yellowCards = "yellow_cards"
    }
}

struct FixtureLineupsResponse: Codable, Sendable {
    let success: Bool
    let fixtureId: Int?
    let available: Bool?
    let data: FixtureLineupsPair?

    enum CodingKeys: String, CodingKey {
        case success, available, data
        case fixtureId = "fixture_id"
    }
}

struct FixtureLineupsPair: Codable, Hashable, Sendable {
    let home: FixtureLineupTeam?
    let away: FixtureLineupTeam?
}

struct FixtureLineupTeam: Codable, Hashable, Sendable {
    let starters: [FixtureLineupPlayer]?
    let subs: [FixtureLineupPlayer]?
}

struct FixtureLineupPlayer: Codable, Identifiable, Hashable, Sendable {
    let name: String
    let position: String?
    let shirt: Int?
    let isCaptain: Bool?
    let minsPlayed: Int?

    var id: String { "\(name)-\(shirt ?? 0)" }

    enum CodingKeys: String, CodingKey {
        case name, position, shirt
        case isCaptain = "is_captain"
        case minsPlayed = "mins_played"
    }
}

struct HeadToHeadResponse: Codable, Sendable {
    let success: Bool
    let team1: Int?
    let team2: Int?
    let data: [TeamMatch]
}

// MARK: - Teams Models

struct TeamResponse: Codable, Sendable {
    let success: Bool
    let team: TeamInfo?
    let matches: [TeamMatch]?
    let leagues: [TeamLeagueRef]?
    let results: [TeamMatch]?
    let upcoming: [TeamMatch]?
    let squad: [SquadPlayer]?
}

struct TeamInfo: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let shortName: String?
    let slug: String?
    let leagueId: Int?
    let geo: String?
    let country: String?
    let city: String?
    let coachName: String?
    let stadiumName: String?
    let foundedYear: Int?
    let logoFile: String?
    let league: TeamLeagueRef?

    enum CodingKeys: String, CodingKey {
        case id, name, slug, geo, country, city, league
        case shortName = "short_name"
        case leagueId = "league_id"
        case coachName = "coach_name"
        case stadiumName = "stadium_name"
        case foundedYear = "founded_year"
        case logoFile = "logo_file"
    }

    var logoURL: URL? {
        SportAPILogo.resolveURL(from: logoFile, teamId: id)
    }
}

struct TeamLeagueRef: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let slug: String?
}

struct TeamMatch: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let homeId: Int?
    let awayId: Int?
    let date: String
    let datetime: String?
    let homeScore: Int?
    let awayScore: Int?
    let result: Int?
    let status: String
    let leagueId: Int?
    let leagueName: String?
    let leagueSlug: String?
    let homeTeam: String
    let homeSlug: String?
    let awayTeam: String
    let awaySlug: String?

    enum CodingKeys: String, CodingKey {
        case id, date, datetime, result, status
        case homeId = "home_id"
        case awayId = "away_id"
        case homeScore = "home_score"
        case awayScore = "away_score"
        case leagueId = "league_id"
        case leagueName = "league_name"
        case leagueSlug = "league_slug"
        case homeTeam = "home_team"
        case homeSlug = "home_slug"
        case awayTeam = "away_team"
        case awaySlug = "away_slug"
    }
}

struct SquadResponse: Codable, Sendable {
    let success: Bool
    let squad: [SquadPlayer]
}

struct SquadPlayer: Codable, Hashable, Sendable {
    let id: Int?
    let fullName: String
    let position: String?
    let jerseyNumber: Int?
    let nationality: String?
    let dateOfBirth: String?
    let height: Int?
    let weight: Int?
    let slug: String?

    var stableId: String {
        if let id { return "\(id)" }
        return "\(fullName)-\(jerseyNumber ?? 0)"
    }

    enum CodingKeys: String, CodingKey {
        case id, position, nationality, height, weight, slug
        case fullName = "full_name"
        case jerseyNumber = "jersey_number"
        case dateOfBirth = "date_of_birth"
    }
}

struct TrophiesResponse: Codable, Sendable {
    let success: Bool
    let trophies: [Trophy]
}

struct Trophy: Codable, Identifiable, Hashable, Sendable {
    let year: Int
    let position: Int?
    let tournamentId: Int?
    let name: String
    let shortName: String?
    let type: String?
    let country: String?

    var id: String { "\(year)-\(name)" }

    enum CodingKeys: String, CodingKey {
        case year, position, name, type, country
        case tournamentId = "tournament_id"
        case shortName = "short_name"
    }
}

// MARK: - Standings Models

struct StandingsLeaguesResponse: Codable, Sendable {
    let success: Bool
    let data: [StandingLeagueInfo]
}

struct StandingLeagueInfo: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let slug: String?
    let zone: String?
    let geo: String?
}

struct StandingsResponse: Codable, Sendable {
    let success: Bool
    let league: StandingLeagueInfo?
    let season: String?
    let stage: String?
    let format: String?
    let data: [StandingRow]
    let groups: [StandingGroup]?
}

struct StandingGroup: Codable, Identifiable, Hashable, Sendable {
    let name: String?
    let data: [StandingRow]?

    var id: String { name ?? UUID().uuidString }
}

struct StandingRow: Codable, Identifiable, Hashable, Sendable {
    let position: Int
    let team: StandingTeam
    let played: Int
    let won: Int
    let draw: Int
    let lost: Int
    let goalsFor: Int
    let goalsAgainst: Int
    let goalDifference: Int
    let points: Int
    let form: [TeamFormMatch]?

    var id: Int { team.id }

    enum CodingKeys: String, CodingKey {
        case position, team, played, won, draw, lost, points, form
        case goalsFor = "goals_for"
        case goalsAgainst = "goals_against"
        case goalDifference = "goal_difference"
    }
}

struct StandingTeam: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let shortName: String?
    let slug: String?
    let logo: String?

    enum CodingKeys: String, CodingKey {
        case id, name, slug, logo
        case shortName = "short_name"
    }

    var logoURL: URL? {
        SportAPILogo.resolveURL(from: logo, teamId: id)
    }
}

struct TeamFormMatch: Codable, Hashable, Sendable {
    let result: String
    let date: String
    let homeTeam: String
    let awayTeam: String
    let homeScore: Int
    let awayScore: Int
    let isHome: Bool

    enum CodingKeys: String, CodingKey {
        case result, date
        case homeTeam = "home_team"
        case awayTeam = "away_team"
        case homeScore = "home_score"
        case awayScore = "away_score"
        case isHome = "is_home"
    }
}

// MARK: - Leagues Models

struct LeaguesResponse: Codable, Sendable {
    let success: Bool
    let data: [CountryLeagues]
}

struct CountryLeagues: Codable, Identifiable, Hashable, Sendable {
    let country: String
    let geo: String?
    let leagues: [APILeagueSummary]

    var id: String { country }
}

struct APILeagueSummary: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let geo: String?
    let domestic: Int?
    let hasStandings: Bool?
    let hasFixtures: Bool?
    let fixturesCount: Int?
    let teamsCount: Int?

    enum CodingKeys: String, CodingKey {
        case id, name, geo, domestic
        case hasStandings = "has_standings"
        case hasFixtures = "has_fixtures"
        case fixturesCount = "fixtures_count"
        case teamsCount = "teams_count"
    }
}

struct LeagueDetailResponse: Codable, Identifiable, Sendable {
    let success: Bool
    let id: Int
    let name: String
    let geo: String?
    let country: String?
    let domestic: Int?
    let teams: [LeagueTeamRef]?
    let upcomingFixtures: [LeagueFixtureSummary]?
    let recentResults: [LeagueFixtureSummary]?

    enum CodingKeys: String, CodingKey {
        case success, id, name, geo, country, domestic, teams
        case upcomingFixtures = "upcoming_fixtures"
        case recentResults = "recent_results"
    }
}

struct LeagueTeamRef: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let logoFile: String?

    enum CodingKeys: String, CodingKey {
        case id, name
        case logoFile = "logo_file"
    }

    var logoURL: URL? {
        SportAPILogo.resolveURL(from: logoFile, teamId: id)
    }
}

struct LeagueFixtureSummary: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let date: String
    let datetime: String?
    let homeTeam: String
    let awayTeam: String
    let homeScore: Int?
    let awayScore: Int?

    enum CodingKeys: String, CodingKey {
        case id, date, datetime
        case homeTeam = "home_team"
        case awayTeam = "away_team"
        case homeScore = "home_score"
        case awayScore = "away_score"
    }
}

// MARK: - Players Models

struct PlayerProfileResponse: Codable, Sendable {
    let success: Bool
    let player: PlayerProfile
    let team: PlayerTeamInfo?
    let league: TeamLeagueRef?
    let linked: Bool?
    let nextMatch: PlayerNextMatch?
    let squad: [SquadPlayer]?

    enum CodingKeys: String, CodingKey {
        case success, player, team, league, linked, squad
        case nextMatch = "next_match"
    }
}

struct PlayerProfile: Codable, Hashable, Sendable {
    let id: Int?
    let fullName: String?
    let slug: String?
    let position: String?
    let nationality: String?
    let dateOfBirth: String?
    let height: Int?
    let weight: Int?
    let photoUrl: String?
    let jerseyNumber: Int?
    let shirtNumber: Int?
    let teamId: Int?
    let team: PlayerStatsTeamRef?

    enum CodingKeys: String, CodingKey {
        case id, slug, position, nationality, height, weight, team
        case fullName = "full_name"
        case dateOfBirth = "date_of_birth"
        case photoUrl = "photo_url"
        case jerseyNumber = "jersey_number"
        case shirtNumber = "shirt_number"
        case teamId = "team_id"
    }
}

struct PlayerTeamInfo: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let fullName: String?
    let name: String?
    let slug: String?
    let country: String?
    let geo: String?
    let leagueId: Int?

    enum CodingKeys: String, CodingKey {
        case id, name, slug, country, geo
        case fullName = "full_name"
        case leagueId = "league_id"
    }
}

struct PlayerStatsTeamRef: Codable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
}

struct PlayerNextMatch: Codable, Hashable, Sendable {
    let date: String
    let datetime: String?
    let homeTeam: String
    let homeSlug: String?
    let awayTeam: String
    let awaySlug: String?
    let leagueName: String?

    enum CodingKeys: String, CodingKey {
        case date, datetime
        case homeTeam = "home_team"
        case homeSlug = "home_slug"
        case awayTeam = "away_team"
        case awaySlug = "away_slug"
        case leagueName = "league_name"
    }
}

struct PlayerStatsResponse: Codable, Sendable {
    let success: Bool
    let player: PlayerProfile?
    let totals: PlayerStatsTotals?
    let matches: [PlayerMatchStats]?
}

struct PlayerStatsTotals: Codable, Hashable, Sendable {
    let appearances: Int?
    let goals: Int?
    let assists: Int?
    let minsPlayed: Int?
    let shotsTotal: Int?
    let totalPasses: Int?
    let tackles: Int?
    let saves: Int?

    enum CodingKeys: String, CodingKey {
        case appearances, goals, assists, tackles, saves
        case minsPlayed = "mins_played"
        case shotsTotal = "shots_total"
        case totalPasses = "total_passes"
    }
}

struct PlayerMatchStats: Codable, Identifiable, Hashable, Sendable {
    let goals: Int?
    let assists: Int?
    let minsPlayed: Int?
    let shotsTotal: Int?
    let totalPasses: Int?
    let tackles: Int?
    let saves: Int?
    let position: String?
    let shirtNumber: Int?
    let isStarter: Int?
    let date: String
    let homeScore: Int?
    let awayScore: Int?
    let homeId: Int?
    let awayId: Int?
    let homeTeam: String
    let awayTeam: String
    let leagueName: String?

    var id: String { "\(date)-\(homeTeam)-\(awayTeam)" }

    enum CodingKeys: String, CodingKey {
        case goals, assists, tackles, saves, position, date
        case minsPlayed = "mins_played"
        case shotsTotal = "shots_total"
        case totalPasses = "total_passes"
        case shirtNumber = "shirt_number"
        case isStarter = "is_starter"
        case homeScore = "home_score"
        case awayScore = "away_score"
        case homeId = "home_id"
        case awayId = "away_id"
        case homeTeam = "home_team"
        case awayTeam = "away_team"
        case leagueName = "league_name"
    }
}

struct TopPlayersResponse: Codable, Sendable {
    let success: Bool
    let seasonFrom: String?
    let data: [PlayerLeader]

    enum CodingKeys: String, CodingKey {
        case success, data
        case seasonFrom = "season_from"
    }
}

struct PlayerLeader: Codable, Identifiable, Hashable, Sendable {
    let rank: Int
    let playerName: String
    let teamId: Int
    let teamName: String
    let goals: Int?
    let penalties: Int?
    let assists: Int?
    let yellowCards: Int?
    let redCards: Int?
    let totalCards: Int?

    var id: String { "\(rank)-\(playerName)-\(teamId)" }

    enum CodingKeys: String, CodingKey {
        case rank, goals, penalties, assists
        case playerName = "player_name"
        case teamId = "team_id"
        case teamName = "team_name"
        case yellowCards = "yellow_cards"
        case redCards = "red_cards"
        case totalCards = "total_cards"
    }
}
