//
//  SettingsView.swift
//  Matchday
//
//  Created by Sahil Prasad on 23/12/26.
//

import SwiftUI

// MARK: - SettingsView
// API key edit karne, cache clear karke fresh data laane, timezone dekhne aur watchlist clear karne ki screen.
struct SettingsView: View {
    @Bindable var store: FixtureStore
    @State private var showSavedFeedback = false   // Refresh dabane ke baad "Synced" text dikhane ke liye

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Editorial Header
                VStack(alignment: .leading, spacing: -4) {
                    Text("App")
                        .font(.system(size: 22, weight: .regular, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                    Text("SETTINGS")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textPrimary)
                }


                // MARK: - Timezone & Watchlist Management Card
                VStack(spacing: 12) {
                    // Phone ka current local timezone dikhata hai (jisme kickoff times convert hote hain)
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Local Timezone")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.textPrimary)
                            Text(TimeZone.current.identifier)
                                .font(.system(size: 12))
                                .foregroundStyle(MatchdayTheme.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "clock.badge.checkmark.fill")
                            .foregroundStyle(MatchdayTheme.lime)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(MatchdayTheme.surface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                            )
                    )

                    // Saare saved watchlist matches ek click mein delete karne ka button
                    Button {
                        store.clearFavorites()
                    } label: {
                        HStack {
                            Text("Clear Saved Watchlist (\(store.favoriteIds.count))")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(MatchdayTheme.liveRed)
                            Spacer()
                            Image(systemName: "trash")
                                .foregroundStyle(MatchdayTheme.liveRed)
                        }
                        .padding(16)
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
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 110)
        }
        .background(MatchdayTheme.background.ignoresSafeArea())
        
        VStack{
            Text("MADE WITH ❤️ FOR FOOTBALL FANATICS")
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 110)
        .background(MatchdayTheme.background.ignoresSafeArea())
    }
}
