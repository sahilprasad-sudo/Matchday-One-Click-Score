//
//  MatchdayAIView.swift
//  Matchday
//
//  Created by Sahil Prasad on 26/12/26.
//

import SwiftUI

struct MatchdayAIView: View {
    let store: FixtureStore
    @Binding var selectedFixture: Fixtures?

    @State private var selectedProvider: LLMProvider = .gemini
    @State private var contextFixtureId: Int? = nil
    @State private var messages: [MatchChatMessage] = [
        MatchChatMessage(
            role: .assistant,
            text: "Hey! Ask me anything about today's matches—win probability, H2H form, lineups, tactics, or injuries. Pick a match chip above for deeper context.",
            suggestedFollowUps: [
                "Win probability kya hai?",
                "Kiske players injured hain?",
                "Key H2H & form analysis",
                "Best match to watch today?"
            ]
        )
    ]
    @State private var inputText = ""
    @State private var isSending = false
    @State private var errorMessage: String?

    @State private var events: [FixtureEvent] = []
    @State private var stats: FixtureTeamStatsPair?
    @State private var lineups: FixtureLineupsPair?
    @State private var h2hMatches: [TeamMatch] = []

    private let chain = MatchdayAIChain()

    private var activeFixture: Fixtures? {
        guard let id = contextFixtureId else { return nil }
        return store.fixtures.first(where: { $0.id == id })
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar
                .padding(.horizontal, 18)
                .padding(.top, 12)

            if !store.fixtures.isEmpty {
                matchContextStrip
                    .padding(.top, 12)
            }

            // Chat messages
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(messages) { message in
                            messageBubble(message)
                                .id(message.id)
                        }

                        if isSending {
                            HStack(spacing: 10) {
                                ProgressView().tint(MatchdayTheme.lime)
                                Text("Thinking ...")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(MatchdayTheme.textSecondary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(MatchdayTheme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                                    )
                            )
                            .id("typing")
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(MatchdayTheme.liveRed)
                                .padding(.horizontal, 4)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                }
                .onChange(of: messages.count) { _, _ in
                    if let lastId = messages.last?.id {
                        withAnimation(.easeOut(duration: 0.25)) {
                            proxy.scrollTo(lastId, anchor: .bottom)
                        }
                    }
                }
            }

            // Input bar above FloatingTabBar
            inputBar
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 92)
        }
        .background(MatchdayTheme.background.ignoresSafeArea())
        .task(id: activeFixture?.id) {
            await loadExtrasForActiveFixture()
        }
    }

    // MARK: - Header
    private var headerBar: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: -2) {
                Text("Matchday")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.lime)
                Text("ASK AI")
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textPrimary)
            }

            Spacer()

            // Provider picker (Gemini / OpenAI)
            Menu {
                ForEach(LLMProvider.allCases) { provider in
                    Button {
                        selectedProvider = provider
                    } label: {
                        Label(provider.modelDisplayName, systemImage: provider.badgeIcon)
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: selectedProvider.badgeIcon)
                        .font(.system(size: 11, weight: .bold))
                    Text(selectedProvider.rawValue)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                }
                .foregroundStyle(MatchdayTheme.textDark)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(MatchdayTheme.lime))
            }

            // Clear chat button
            Button {
                messages = [messages[0]]
                errorMessage = nil
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(MatchdayTheme.textSecondary)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(MatchdayTheme.surfaceElevated))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Match Context Strip
    private var matchContextStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    contextFixtureId = nil
                } label: {
                    Text("All Matches")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(contextFixtureId == nil ? MatchdayTheme.textDark : MatchdayTheme.textSecondary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(contextFixtureId == nil ? MatchdayTheme.lime : MatchdayTheme.surfaceElevated)
                        )
                }
                .buttonStyle(.plain)

                ForEach(store.fixtures.prefix(15)) { match in
                    let isSelected = contextFixtureId == match.id
                    Button {
                        contextFixtureId = match.id
                    } label: {
                        HStack(spacing: 5) {
                            if match.isLive {
                                Circle().fill(MatchdayTheme.liveRed).frame(width: 6, height: 6)
                            }
                            Text("\(match.displayHomeName) vs \(match.displayAwayName)")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .lineLimit(1)
                        }
                        .foregroundStyle(isSelected ? MatchdayTheme.textDark : MatchdayTheme.textPrimary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(isSelected ? MatchdayTheme.lime : MatchdayTheme.surface)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(isSelected ? .clear : MatchdayTheme.border, lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
        }
    }

    // MARK: - Message Bubble
    @ViewBuilder
    private func messageBubble(_ message: MatchChatMessage) -> some View {
        if message.role == .user {
            HStack {
                Spacer(minLength: 48)
                Text(message.text)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textDark)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(MatchdayTheme.lime)
                    )
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text(message.text)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(MatchdayTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                if let prob = message.winProbability {
                    winProbabilityBar(prob)
                }

                if !message.suggestedFollowUps.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(message.suggestedFollowUps, id: \.self) { chip in
                                Button {
                                    send(chip)
                                } label: {
                                    Text(chip)
                                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                                        .foregroundStyle(MatchdayTheme.lime)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(
                                            Capsule()
                                                .fill(MatchdayTheme.surfaceElevated)
                                                .overlay(
                                                    Capsule()
                                                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                                .disabled(isSending)
                            }
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(MatchdayTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - Win Probability Bar
    private func winProbabilityBar(_ prob: WinProbability) -> some View {
        let total = max(prob.homePercent + prob.drawPercent + prob.awayPercent, 1)
        return VStack(alignment: .leading, spacing: 6) {
            Text("ESTIMATED WIN PROBABILITY")
                .font(.system(size: 10, weight: .black, design: .rounded))
                .foregroundStyle(MatchdayTheme.textSecondary)

            GeometryReader { geo in
                HStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(MatchdayTheme.lime)
                        .frame(width: geo.size.width * CGFloat(prob.homePercent) / CGFloat(total))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(MatchdayTheme.textSecondary.opacity(0.45))
                        .frame(width: geo.size.width * CGFloat(prob.drawPercent) / CGFloat(total))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(MatchdayTheme.textPrimary.opacity(0.85))
                }
            }
            .frame(height: 10)

            HStack {
                Text("\(prob.homeLabel) \(prob.homePercent)%")
                    .foregroundStyle(MatchdayTheme.lime)
                Spacer()
                Text("Draw \(prob.drawPercent)%")
                    .foregroundStyle(MatchdayTheme.textSecondary)
                Spacer()
                Text("\(prob.awayLabel) \(prob.awayPercent)%")
                    .foregroundStyle(MatchdayTheme.textPrimary)
            }
            .font(.system(size: 11, weight: .bold, design: .rounded))
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(MatchdayTheme.surfaceElevated)
        )
    }

    // MARK: - Input Bar
    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField(
                activeFixture.map { "Ask about \($0.displayHomeName) vs \($0.displayAwayName)..." } ?? "Ask about any match...",
                text: $inputText,
                axis: .vertical
            )
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(MatchdayTheme.textPrimary)
            .lineLimit(1...3)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(MatchdayTheme.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                    )
            )

            Button {
                send(inputText)
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 15, weight: .black))
                    .foregroundStyle(MatchdayTheme.textDark)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(MatchdayTheme.lime))
            }
            .buttonStyle(.plain)
            .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
            .opacity(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending ? 0.5 : 1)
        }
    }

    // MARK: - Actions
    private func send(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isSending else { return }

        inputText = ""
        errorMessage = nil
        messages.append(MatchChatMessage(role: .user, text: trimmed))
        isSending = true

        Task {
            do {
                let reply = try await chain.ask(
                    provider: selectedProvider,
                    question: trimmed,
                    history: messages,
                    selectedFixture: activeFixture,
                    events: events,
                    stats: stats,
                    lineups: lineups,
                    h2h: h2hMatches,
                    todayFixtures: store.fixtures
                )
                messages.append(
                    MatchChatMessage(
                        role: .assistant,
                        text: reply.answer,
                        winProbability: reply.winProbability,
                        suggestedFollowUps: reply.followUps
                    )
                )
            } catch {
                errorMessage = error.localizedDescription
            }
            isSending = false
        }
    }

    private func loadExtrasForActiveFixture() async {
        guard let fixture = activeFixture else {
            events = []
            stats = nil
            lineups = nil
            h2hMatches = []
            return
        }
        let key = store.apiKey
        async let eventsReq = FixtureService.shared.fetchFixtureEvents(fixtureId: fixture.id, apiKey: key)
        async let statsReq = FixtureService.shared.fetchFixtureStats(fixtureId: fixture.id, apiKey: key)
        async let lineupsReq = FixtureService.shared.fetchFixtureLineups(fixtureId: fixture.id, apiKey: key)

        self.events = (try? await eventsReq) ?? []
        self.stats = (try? await statsReq)?.data
        self.lineups = (try? await lineupsReq)?.data

        if let hId = fixture.homeId, let aId = fixture.awayId {
            self.h2hMatches = (try? await FixtureService.shared.fetchHeadToHead(team1: hId, team2: aId, apiKey: key)) ?? []
        } else {
            self.h2hMatches = []
        }
    }
}
