//
//  MatchdayAIChain.swift
//  Matchday
//
//  Created by Sahil Prasad on 26/12/26.
//

import Foundation

// Typed DTO parsed by JsonOutputParser for MatchInsightCard (kept intact)
struct MatchAIInsight: Codable, Hashable, Sendable {
    let headline: String
    let bullets: [String]
    let tacticalNote: String
}

// Chat message model for conversational AI tab
struct MatchChatMessage: Identifiable, Hashable, Sendable {
    enum Role: String, Sendable {
        case user
        case assistant
    }

    let id: UUID
    let role: Role
    let text: String
    let winProbability: WinProbability?
    let suggestedFollowUps: [String]

    init(
        id: UUID = UUID(),
        role: Role,
        text: String,
        winProbability: WinProbability? = nil,
        suggestedFollowUps: [String] = []
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.winProbability = winProbability
        self.suggestedFollowUps = suggestedFollowUps
    }
}

struct WinProbability: Codable, Hashable, Sendable {
    let homeLabel: String
    let awayLabel: String
    let homePercent: Int
    let drawPercent: Int
    let awayPercent: Int
}

struct MatchChatReply: Codable, Hashable, Sendable {
    let answer: String
    let winProbability: WinProbability?
    let followUps: [String]
}

// LangChain-style pipeline: PromptTemplate -> ChatModel -> JsonOutputParser<T>
struct MatchdayAIChain: Sendable {
    // MARK: - Structured Match Brief (for MatchInsightCard)
    private let briefSystemPrompt = """
    You are a concise, factual football analyst for an iOS app called Matchday.
    Do NOT give betting tips, odds, or gambling predictions.
    Always reply with valid JSON ONLY using this exact schema:
    {
      "headline": "Short punchy title (max 8 words)",
      "bullets": ["Fact 1 (max 16 words)", "Fact 2 (max 16 words)", "Fact 3 (max 16 words)"],
      "tacticalNote": "1 concise tactical takeaway (max 22 words)"
    }
    """

    private let briefUserTemplate = PromptTemplate(template: """
    Match: {match}
    League: {league}
    Status: {status} | Score: {score}
    Stats: {stats}
    Events: {events}
    Lineups: {lineups}
    Recent H2H: {h2h}

    User request: {query}
    """)

    private let briefParser = JsonOutputParser<MatchAIInsight>()

    // MARK: - Open-Ended Match Chat (for MatchdayAIView)
    private let chatSystemPrompt = """
    You are Matchday AI, a sharp and friendly football analyst inside the Matchday iOS app.
    Answer ANY football or match-related question naturally in the SAME language the user uses (English or Hinglish).
    Rules:
    - Never provide betting odds, wagering tips, or gambling advice.
    - If asked about winning probability, give reasonable analytical percentage estimates (home + draw + away = 100) in "winProbability" AND clearly note it is an analytical estimate. Otherwise set "winProbability" to null.
    - If asked about injured/suspended players and real-time injury data is NOT present in the provided match context, be honest that the live injury feed isn't included in the app's match API right now—never fabricate fake injuries.
    - Keep answers crisp, structured, and easy to scan on mobile.
    Always return valid JSON ONLY matching this exact schema:
    {
      "answer": "Clear, helpful answer",
      "winProbability": { "homeLabel": "Home", "awayLabel": "Away", "homePercent": 45, "drawPercent": 28, "awayPercent": 27 } or null,
      "followUps": ["Short follow-up 1", "Short follow-up 2"]
    }
    """

    private let chatUserTemplate = PromptTemplate(template: """
    Selected Match Context:
    {selectedMatchContext}

    Other Matches Today:
    {todayFixtures}

    Recent Conversation:
    {history}

    User Question: {question}
    """)

    private let chatParser = JsonOutputParser<MatchChatReply>()

    func run(
        provider: LLMProvider,
        fixture: Fixtures,
        events: [FixtureEvent],
        stats: FixtureTeamStatsPair?,
        lineups: FixtureLineupsPair?,
        h2h: [TeamMatch],
        query: String = "Generate a crisp match brief."
    ) async throws -> MatchAIInsight {
        let model: any ChatModel = (provider == .gemini) ? GeminiService() : OpenAIService()
        let renderedPrompt = briefUserTemplate.format([
            "match": "\(fixture.homeTeam) vs \(fixture.awayTeam)",
            "league": "\(fixture.leagueName) (\(fixture.leagueZone ?? "International"))",
            "status": fixture.status,
            "score": fixture.scoreText,
            "stats": formatStats(stats),
            "events": formatEvents(events),
            "lineups": formatLineups(lineups),
            "h2h": formatH2H(h2h),
            "query": query
        ])

        let rawOutput = try await model.invoke(systemPrompt: briefSystemPrompt, userPrompt: renderedPrompt)
        return try briefParser.parse(rawOutput)
    }

    func ask(
        provider: LLMProvider,
        question: String,
        history: [MatchChatMessage],
        selectedFixture: Fixtures?,
        events: [FixtureEvent],
        stats: FixtureTeamStatsPair?,
        lineups: FixtureLineupsPair?,
        h2h: [TeamMatch],
        todayFixtures: [Fixtures]
    ) async throws -> MatchChatReply {
        let model: any ChatModel = (provider == .gemini) ? GeminiService() : OpenAIService()

        let matchContext: String
        if let fixture = selectedFixture {
            matchContext = """
            Match: \(fixture.homeTeam) vs \(fixture.awayTeam)
            League: \(fixture.leagueName) (\(fixture.leagueZone ?? "International"))
            Status: \(fixture.status) | Score: \(fixture.scoreText) | Kickoff (Local): \(fixture.localKickoffTimeText) \(fixture.localKickoffDateText)
            Stats: \(formatStats(stats))
            Events: \(formatEvents(events))
            Lineups: \(formatLineups(lineups))
            Recent H2H: \(formatH2H(h2h))
            Live Injury Feed: Not provided by current SportAPI match endpoints.
            """
        } else {
            matchContext = "No specific match selected (general question across today's fixtures or football)."
        }

        let todayText = todayFixtures.isEmpty
            ? "No fixtures loaded."
            : todayFixtures.prefix(15).map { m in
                "\(m.displayHomeName) vs \(m.displayAwayName) [\(m.leagueName)] - \(m.status) \(m.scoreText)"
            }.joined(separator: "\n")

        let historyText = history.suffix(6).map { msg in
            "\(msg.role == .user ? "User" : "Assistant"): \(msg.text)"
        }.joined(separator: "\n")

        let renderedPrompt = chatUserTemplate.format([
            "selectedMatchContext": matchContext,
            "todayFixtures": todayText,
            "history": historyText.isEmpty ? "None" : historyText,
            "question": question
        ])

        let rawOutput = try await model.invoke(systemPrompt: chatSystemPrompt, userPrompt: renderedPrompt)
        return try chatParser.parse(rawOutput)
    }

    // MARK: - Formatting Helpers
    private func formatStats(_ stats: FixtureTeamStatsPair?) -> String {
        guard let h = stats?.home, let a = stats?.away else { return "Unavailable" }
        return "Shots \(h.shots ?? 0)-\(a.shots ?? 0), On Target \(h.shotsOnTarget ?? 0)-\(a.shotsOnTarget ?? 0), Passes \(h.totalPasses ?? 0)-\(a.totalPasses ?? 0), Tackles \(h.tackles ?? 0)-\(a.tackles ?? 0), Saves \(h.saves ?? 0)-\(a.saves ?? 0)"
    }

    private func formatEvents(_ events: [FixtureEvent]) -> String {
        events.isEmpty
            ? "None"
            : events.prefix(10).map { "\($0.minute ?? "-") \($0.eventType) (\($0.teamSide ?? "")) \($0.playerName ?? "")" }.joined(separator: "; ")
    }

    private func formatLineups(_ lineups: FixtureLineupsPair?) -> String {
        let h = lineups?.home?.starters?.prefix(11).map(\.name).joined(separator: ", ") ?? ""
        let a = lineups?.away?.starters?.prefix(11).map(\.name).joined(separator: ", ") ?? ""
        if h.isEmpty && a.isEmpty { return "Unavailable" }
        return "Home: \(h) | Away: \(a)"
    }

    private func formatH2H(_ h2h: [TeamMatch]) -> String {
        h2h.isEmpty
            ? "No recent H2H"
            : h2h.prefix(5).map { "\($0.date): \($0.homeTeam) \($0.homeScore ?? 0)-\($0.awayScore ?? 0) \($0.awayTeam)" }.joined(separator: "; ")
    }
}
