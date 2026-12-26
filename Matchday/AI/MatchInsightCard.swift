//
//  MatchInsightCard.swift
//  Matchday
//
//  Created by Sahil Prasad on 26/12/26.
//

import SwiftUI

struct MatchInsightCard: View {
    let fixture: Fixtures
    let events: [FixtureEvent]
    let stats: FixtureTeamStatsPair?
    let lineups: FixtureLineupsPair?
    let h2h: [TeamMatch]

    @State private var selectedProvider: LLMProvider = .gemini
    @State private var insight: MatchAIInsight?
    @State private var isLoading = false
    @State private var errorMessage: String?

    private let chain = MatchdayAIChain()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: selectedProvider.badgeIcon)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(MatchdayTheme.textDark)
                    Text("AI BRIEF")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textDark)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(MatchdayTheme.lime))

                Spacer()

                Menu {
                    ForEach(LLMProvider.allCases) { provider in
                        Button {
                            selectedProvider = provider
                        } label: {
                            Label(provider.modelDisplayName, systemImage: provider.badgeIcon)
                        }
                    }
                } label: {
                    Text(selectedProvider.rawValue)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(MatchdayTheme.surfaceElevated))
                }

                Button {
                    Task { await runChain() }
                } label: {
                    Text(insight == nil ? "Generate" : "Refresh")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.lime)
                }
                .buttonStyle(.plain)
                .disabled(isLoading)
            }

            if isLoading {
                HStack(spacing: 10) {
                    ProgressView().tint(MatchdayTheme.lime)
                    Text("Thinking...")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                }
                .padding(.vertical, 6)
            } else if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(MatchdayTheme.liveRed)
            } else if let insight {
                VStack(alignment: .leading, spacing: 10) {
                    Text(insight.headline)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textPrimary)

                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(insight.bullets, id: \.self) { bullet in
                            HStack(alignment: .top, spacing: 8) {
                                Circle()
                                    .fill(MatchdayTheme.lime)
                                    .frame(width: 5, height: 5)
                                    .padding(.top, 6)
                                Text(bullet)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(MatchdayTheme.textPrimary)
                            }
                        }
                    }

                    Text(insight.tacticalNote)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(MatchdayTheme.surfaceElevated)
                        )
                }
            } else {
                Text("Generate a quick match brief using your stats, events, lineups, and H2H.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(MatchdayTheme.textSecondary)
            }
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

    private func runChain() async {
        isLoading = true
        errorMessage = nil
        do {
            insight = try await chain.run(
                provider: selectedProvider,
                fixture: fixture,
                events: events,
                stats: stats,
                lineups: lineups,
                h2h: h2h
            )
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}


//#Preview {
//    MatchInsightCard(fixture: <#Fixtures#>, events: <#[FixtureEvent]#>, stats: <#FixtureTeamStatsPair?#>, lineups: <#FixtureLineupsPair?#>, h2h: <#[TeamMatch]#>)
//}
