//
//  MatchdayTab.swift
//  Matchday
//
//  Created by Sahil Prasad on 20/12/26.
//


import SwiftUI

// MARK: - App Tabs Enum
// Bottom floating tab bar ke 4 tabs aur unke SF Symbol icons.
enum MatchdayTab: String, CaseIterable, Identifiable {
    case fixtures = "Fixtures"
    case ai = "Ask AI"
    case saved = "Saved"
    case leagues = "Leagues"
    case settings = "Settings"

    var id: String { rawValue }

    // Jab tab unselected ho tab dikhne wala outline icon
    var icon: String {
        switch self {
        case .fixtures: return "sportscourt"
        case .ai: return "sparkles"
        case .saved: return "star"
        case .leagues: return "trophy"
        case .settings: return "slider.horizontal.3"
        }
    }

    // Jab tab selected ho tab dikhne wala filled icon
    var activeIcon: String {
        switch self {
        case .fixtures: return "sportscourt.fill"
        case .ai: return "sparkles"
        case .saved: return "star.fill"
        case .leagues: return "trophy.fill"
        case .settings: return "slider.horizontal.3"
        }
    }
}

// MARK: - FloatingTabBar
// Screen ke bottom mein float karne wala capsule-shaped custom navigation bar.
struct FloatingTabBar: View {
    @Binding var selectedTab: MatchdayTab  // Parent (ContentView) ke selectedTab ko read aur update karta hai
    var savedCount: Int                    // Watchlist mein kitne matches saved hain

    var body: some View {
        HStack(spacing: 6) {
            ForEach(MatchdayTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    // Tab badalne par bouncy spring animation
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                        selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isSelected ? tab.activeIcon : tab.icon)
                            .font(.system(size: 16, weight: .bold))

                        // Sirf selected tab ka naam text mein dikhaya jata hai (compact design ke liye)
                        if isSelected {
                            Text(tab.rawValue)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .lineLimit(1)
                        }
                    }
                    // Selected tab par dark text aur lime pill; unselected par grey text aur dark pill
                    .foregroundStyle(isSelected ? MatchdayTheme.textDark : MatchdayTheme.textSecondary)
                    .padding(.horizontal, isSelected ? 18 : 14)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(isSelected ? MatchdayTheme.lime : MatchdayTheme.surfaceElevated)
                    )
                    // Agar "Saved" tab mein matches hain aur wo abhi selected nahi hai, toh chhota lime dot dikhao
                    .overlay(alignment: .topTrailing) {
                        if tab == .saved && savedCount > 0 && !isSelected {
                            Circle()
                                .fill(MatchdayTheme.lime)
                                .frame(width: 7, height: 7)
                                .offset(x: -6, y: 8)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        // Outer floating capsule container with border aur shadow
        .padding(7)
        .background(
            Capsule()
                .fill(MatchdayTheme.surface.opacity(0.95))
                .overlay(
                    Capsule()
                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.55), radius: 20, x: 0, y: 10)
    }
}
