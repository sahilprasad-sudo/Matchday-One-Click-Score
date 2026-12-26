//
//  WatchlistView.swift
//  Matchday
//
//  Created by Sahil Prasad on 23/12/26.
//

import SwiftUI

// MARK: - WatchlistView (Saved Tab)
// User ne jin matches par star tap karke save kiya hai, unki list dikhane wali screen.
struct WatchlistView: View {
    @Bindable var store: FixtureStore
    @Binding var selectedFixture: Fixtures?   // Match card par tap karne par detail screen kholne ke liye

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // Editorial Header
                VStack(alignment: .leading, spacing: -4) {
                    Text("Tracked")
                        .font(.system(size: 22, weight: .regular, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                    Text("WATCHLIST")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textPrimary)
                }

                // Agar koi match save nahi hai toh empty state card dikhao
                if store.favoriteFixtures.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "star.circle.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(MatchdayTheme.lime)

                        Text("No saved matches yet")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(MatchdayTheme.textPrimary)

                        Text("Tap the star on any upcoming fixture ticket to track kickoff times and scores here.")
                            .font(.system(size: 14))
                            .foregroundStyle(MatchdayTheme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(32)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(MatchdayTheme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                            )
                    )
                    .padding(.top, 20)
                } else {
                    // Saved matches ko FixtureTicketCard ke roop mein dikhana
                    LazyVStack(spacing: 14) {
                        ForEach(Array(store.favoriteFixtures.enumerated()), id: \.element.id) { index, fixture in
                            Button {
                                // Card par tap karne par MatchDetailView open karna
                                selectedFixture = fixture
                            } label: {
                                FixtureTicketCard(
                                    fixture: fixture,
                                    isFeatured: index == 0,
                                    isFavorite: true,
                                    onToggleFavorite: {
                                        // Star dabane par watchlist se hatana
                                        store.toggleFavorite(fixture)
                                    }
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 110)
        }
        .background(MatchdayTheme.background.ignoresSafeArea())
    }
}
