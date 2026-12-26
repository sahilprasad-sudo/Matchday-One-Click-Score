//
//  FixtureService.swift
//  Matchday
//
//  Created by Sahil Prasad on 15/12/26.
//

import Foundation

//Error Types
enum FixtureAPIErrors:LocalizedError{
    case invalidURL
    case httpError(Int) //any status other than 200-299
    case decodingError(String)
    case networkingError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API endpoint URL."
        case .httpError(let code):
            if code == 429 {
                return "Daily API request limit reached (HTTP 429). Try again later."
            }
            return "Server returned HTTP \(code)."
        case .decodingError(let error):
            return "Could not parse data: \(error)"
        case .networkingError(let error):
            return error
        }
    }
}

//MARK: API se details fetch krne wala singleton service
final class FixtureService{
    static let shared = FixtureService()
    
    static let defaultAPIKey: String = {
        if let envKey = EnvLoader.sportAPIKey, !envKey.isEmpty {
            
            return envKey
        }

        return "Invalid API Key"
    }()
    private let apiRoot = "https://sportapi.ai/api"
    
    private let session:URLSession
    private var memoryCache:[String:[Fixtures]] = [:]
    
    private init() {
           let config = URLSessionConfiguration.default
        // 15 seconds tak response na aaye toh request timeout ho jayegi
           config.timeoutIntervalForRequest = 15
           // System ke purane HTTP cache ko ignore karke fresh data laana
           config.requestCachePolicy = .reloadIgnoringLocalCacheData
           self.session = URLSession(configuration: config)
       }
    
    func getData<T:Decodable>(_ urlString:String,apiKey:String)async throws -> T{
        
        //1.Sbse phle check krna h ki url valid h ya nhi
        guard let url = URL(string: urlString) else{
            throw FixtureAPIErrors.invalidURL
        }
        
        //2.Request m API key header aur JSON accept header lgna
        var request = URLRequest(url:url)
        request.httpMethod = "GET"
        request.setValue(apiKey, forHTTPHeaderField: "X-Api-Key")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        //3.Ab network call initiate krna h
        let data: Data
        let response: URLResponse
        do{
            (data,response) = try await session.data(for: request)
        }catch{
            throw FixtureAPIErrors.networkingError(error.localizedDescription)
        }
        
        //2.Ab check krna h ki HTTP status 200-299 k beech h ya nhi
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode){
            throw FixtureAPIErrors.httpError(http.statusCode)
        }
        
        //3.Ab JSON data m convert krna h
        do{
           return try JSONDecoder().decode(T.self, from: data)
        }
        catch{
            throw FixtureAPIErrors.decodingError(error.localizedDescription)
        }
        
    }
    
    //MARK: - Fixtures
    
    //1.Di gayi date k liye matches fetch krta h(phle memory cache check krta h)
    func fetchFixtures(for dateString:String,apiKey : String,forceRefresh:Bool = false) async throws -> [Fixtures]{
        if !forceRefresh,let cached = memoryCache[dateString]{
            return cached
        }
        let decoded:FixturesResponse = try await getData("\(apiRoot)/fixtures/date/\(dateString)",apiKey: apiKey)
        memoryCache[dateString] = decoded.data
        return decoded.data
    }
    
    //2.Single match k events(goals,yellow/red cards,subs) k liye
    func fetchFixtureEvents(fixtureId:Int,apiKey:String) async throws -> [FixtureEvent]{
        let decoded:FixtureEventsResponse = try await getData("\(apiRoot)/fixtures/\(fixtureId)/events", apiKey: apiKey)
        return decoded.data
    }
    
    //3.Single match k team statistics(shots,passes,tackles,saves)
    func fetchFixtureStats(fixtureId:Int,apiKey:String) async throws -> FixtureStatsResponse{
        try await getData("\(apiRoot)/fixtures/\(fixtureId)/stats", apiKey: apiKey)
    }
    
    //4.Single match k playing XI aur benched players fetch krta h
    func fetchFixtureLineups(fixtureId:Int,apiKey:String)async throws -> FixtureLineupsResponse{
        try await getData("\(apiRoot)/fixtures/\(fixtureId)/lineups", apiKey: apiKey)
    }
    
    //5.Dono teams k last head to hed matches fetch krna
    func fetchHeadToHead(team1: Int,team2: Int,apiKey:String) async throws -> [TeamMatch]{
        let decoded:HeadToHeadResponse = try await getData("\(apiRoot)/fixtures/h2h/\(team1)/\(team2)", apiKey: apiKey)
        return decoded.data
    }
    
    //MARK: Leagues
    
    //Duniya bhar ki saari leagues fetch krna h
    func fetchLeagues(apiKey:String) async throws -> [CountryLeagues]{
        let decoded: LeaguesResponse = try await getData("\(apiRoot)/leagues", apiKey: apiKey)
        return decoded.data
    }
    
    // Ek single league ki details (teams list, upcoming fixtures, recent results) fetch karta hai
    func fetchLeagueDetail(id: Int, apiKey: String) async throws -> LeagueDetailResponse {
           try await getData("\(apiRoot)/leagues/\(id)", apiKey: apiKey)
       }

       // MARK: - Standings

       // Kisi league ka points table (regular table ya group stage) fetch karta hai
    func fetchStandings(leagueId: Int, apiKey: String) async throws -> StandingsResponse {
           try await getData("\(apiRoot)/standings/\(leagueId)", apiKey: apiKey)
       }

       // MARK: - League Leaders (Players)

       // League ke top goal scorers fetch karta hai
    func fetchTopScorers(leagueId: Int, limit: Int = 20, apiKey: String) async throws -> [PlayerLeader] {
           let decoded: TopPlayersResponse = try await getData("\(apiRoot)/leagues/\(leagueId)/topscorers?limit=\(limit)", apiKey: apiKey)
           return decoded.data
       }

       // League ke top assist providers fetch karta hai
    func fetchTopAssists(leagueId: Int, limit: Int = 20, apiKey: String) async throws -> [PlayerLeader] {
           let decoded: TopPlayersResponse = try await getData("\(apiRoot)/leagues/\(leagueId)/topassists?limit=\(limit)", apiKey: apiKey)
           return decoded.data
       }

       // League mein sabse zyada yellow/red cards paane wale players fetch karta hai
    func fetchTopCards(leagueId: Int, limit: Int = 20, apiKey: String) async throws -> [PlayerLeader] {
           let decoded: TopPlayersResponse = try await getData("\(apiRoot)/leagues/\(leagueId)/topcards?limit=\(limit)", apiKey: apiKey)
           return decoded.data
       }

       // MARK: - Teams

       // Team ki profile, stadium, coach aur matches fetch karta hai
    func fetchTeam(id: Int, apiKey: String) async throws -> TeamResponse {
           try await getData("\(apiRoot)/teams/\(id)", apiKey: apiKey)
       }

       // Team ke saare players (squad) ki list fetch karta hai
    func fetchTeamSquad(id: Int, apiKey: String) async throws -> [SquadPlayer] {
           let decoded: SquadResponse = try await getData("\(apiRoot)/teams/\(id)/squad", apiKey: apiKey)
           return decoded.squad
       }

       // Team ke jeete hue trophies aur titles fetch karta hai
    func fetchTeamTrophies(id: Int, apiKey: String) async throws -> [Trophy] {
           let decoded: TrophiesResponse = try await getData("\(apiRoot)/teams/\(id)/trophies", apiKey: apiKey)
           return decoded.trophies
       }

       // MARK: - Players

       // Player ke slug (e.g. "bukayo-saka") se uska full profile, next match aur teammates fetch karta hai
    func fetchPlayerProfile(slug: String, apiKey: String) async throws -> PlayerProfileResponse {
           try await getData("\(apiRoot)/players/\(slug)", apiKey: apiKey)
       }

       // Player ke naam (+ optional teamId aur shirtNumber) se season totals aur match-by-match stats fetch karta hai
    func fetchPlayerStats(name: String, teamId: Int?, shirtNumber: Int?, apiKey: String) async throws -> PlayerStatsResponse {
           var components = URLComponents(string: "\(apiRoot)/players/stats")!
           var items = [URLQueryItem(name: "name", value: name)]
           if let teamId {
               items.append(URLQueryItem(name: "team_id", value: "\(teamId)"))
           }
           if let shirtNumber {
               items.append(URLQueryItem(name: "shirt_number", value: "\(shirtNumber)"))
           }
           components.queryItems = items
           guard let urlString = components.url?.absoluteString else {
               throw FixtureAPIErrors.invalidURL
           }
           return try await getData(urlString, apiKey: apiKey)
       }

       // Cache khali karne ke liye (Settings se Refresh dabane par use hota hai)
    func clearCache() {
           memoryCache.removeAll()
       }
}


