//
//  RootView.swift
//  Matchday
//
//  Created by Sahil Prasad on 23/12/26.
//

import SwiftUI

struct RootView: View {
    @State private var store = FixtureStore()
    @State private var selectedTab: MatchdayTab = .fixtures
    @State private var selectedFixture: Fixtures?

    var body: some View {
        ZStack(alignment: .bottom) {
            MatchdayTheme.background.ignoresSafeArea()

            Group {
                switch selectedTab {
                case .fixtures:
                    FixtureView(store: store, selectedFixture: $selectedFixture)
                case .ai:
                    MatchdayAIView(store: store, selectedFixture: $selectedFixture)
                case .saved:
                    WatchlistView(store: store, selectedFixture: $selectedFixture)
                case .leagues:
                    LeaguesView(store: store) { leagueId in
                        store.selectedLeagueId = leagueId
                        selectedTab = .fixtures
                    }
                case .settings:
                    SettingsView(store: store)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            FloatingTabBar(
                selectedTab: $selectedTab,
                savedCount: store.favoriteIds.count
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 10)

            if let fixture = selectedFixture {
                MatchDetailView(
                    fixture: fixture,
                    isFavorite: store.isFavorite(fixture),
                    onToggleFavorite: {
                        store.toggleFavorite(fixture)
                    },
                    onDismiss: {
                        withAnimation(.easeInOut(duration: 0.22)) {
                            selectedFixture = nil
                        }
                    }
                )
                .transition(.move(edge: .trailing))
                .zIndex(2)
            }
        }
        .animation(.easeInOut(duration: 0.22), value: selectedFixture)
        .task {
            if store.fixtures.isEmpty {
                await store.loadFixtures()
            }
        }
    }
}

#Preview {
    RootView()
}
