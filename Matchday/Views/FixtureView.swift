//
//  FixtureView.swift
//  Matchday
//
//  Created by Sahil Prasad on 23/12/26.
//

import SwiftUI

// MARK: - FixtureView (Main Matches Screen)
// Ye app ki primary screen hai jahan top bar, search, date strip, league filters, status filters aur saare match cards dikhte hain.
struct FixtureView: View {
    @Bindable var store: FixtureStore          // App ka shared data store
    @Binding var selectedFixture: Fixtures?    // Kisi match par tap karne par detail screen kholne ke liye binding

    @State private var showSearch = false          // Search bar dikhana hai ya chhupana hai
    @State private var showDatePickerSheet = false // Full calendar sheet open karne ke liye flag

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                topBar
                editorialHeader

                // Search icon dabane par animated search field upar se slide hokar aati hai
                if showSearch {
                    searchField
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                dateStripSection      // Horizontal 9-day matchweek calendar strip
                leaguePillsSection    // Horizontal league filter chips ("All Leagues", "Premier League", etc.)
                statusFilterRow       // Status filter pills ("All", "Upcoming", "Live", "Finished")
                fixturesListSection   // Loading / Error / Empty / Match Cards list
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            // Floating tab bar ke peeche cards na chhupein isliye bottom padding
            .padding(.bottom, 110)
        }
        .background(MatchdayTheme.background.ignoresSafeArea())
        // Pull-to-refresh karne par cache bypass karke fresh fixtures fetch karta hai
        .refreshable {
            await store.loadFixtures(forceRefresh: true)
        }
        // Calendar button dabane par neeche se graphical date picker sheet khulti hai
        .sheet(isPresented: $showDatePickerSheet) {
            datePickerSheet
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Top Navigation Bar (Logo + Search + Calendar)
    private var topBar: some View {
        HStack {
            // Left Side: App Brand Emblem aur naam
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [MatchdayTheme.lime, MatchdayTheme.limeMuted],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 38, height: 38)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
                        )

                    Image(systemName: "soccerball.inverse")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(MatchdayTheme.textDark)
                }

                Text("MATCHDAY")
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(MatchdayTheme.textPrimary)
            }

            Spacer()

            // Right Side: Search toggle aur Calendar picker buttons
            HStack(spacing: 10) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showSearch.toggle()
                        // Search band karne par search text bhi clear kar do
                        if !showSearch {
                            store.searchQuery = ""
                        }
                    }
                } label: {
                    Image(systemName: showSearch ? "xmark" : "magnifyingglass")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(showSearch ? MatchdayTheme.textDark : MatchdayTheme.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(showSearch ? MatchdayTheme.lime : MatchdayTheme.surfaceElevated)
                        )
                }

                Button {
                    showDatePickerSheet = true
                } label: {
                    Image(systemName: "calendar")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(MatchdayTheme.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(MatchdayTheme.surfaceElevated)
                        )
                }
            }
        }
    }

    // MARK: - Editorial Header (Title + Live/Match Count)
    private var editorialHeader: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: -4) {
                Text("Upcoming")
                    .font(.system(size: 22, weight: .regular, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textSecondary)
                Text("FIXTURES")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textPrimary)
                    .tracking(0.5)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                // Agar koi match abhi LIVE chal raha hai toh red dot badge dikhao
                if store.liveCount > 0 {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(MatchdayTheme.liveRed)
                            .frame(width: 7, height: 7)
                        Text("\(store.liveCount) LIVE")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundStyle(MatchdayTheme.textPrimary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(MatchdayTheme.surfaceElevated))
                }

                // Filtered matches ka total count
                Text("\(store.filteredFixtures.count) matches")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textSecondary)
            }
        }
    }

    // MARK: - Search Input Bar
    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(MatchdayTheme.textSecondary)
            TextField("Search club, league, or country...", text: $store.searchQuery)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(MatchdayTheme.textPrimary)
                .autocorrectionDisabled()

            // Clear search button
            if !store.searchQuery.isEmpty {
                Button {
                    store.searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(MatchdayTheme.textSecondary)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(MatchdayTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                )
        )
    }

    // MARK: - Matchweek Horizontal Date Strip
    private var dateStripSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Matchweek Label + Month/Year + "TODAY" jump button
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "soccerball")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(MatchdayTheme.lime)
                    Text("MATCHWEEK")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .tracking(1.1)
                        .foregroundStyle(MatchdayTheme.textPrimary)
                    Text("• \(monthYearLabel(for: store.selectedDate))")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textSecondary)
                }

                Spacer()

                // Agar user kisi aur date par hai toh wapas aaj ki date par aane ke liye "TODAY" button
                if !Calendar.current.isDateInToday(store.selectedDate) {
                    Button {
                        Task {
                            await store.selectDate(Date())
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(MatchdayTheme.lime)
                                .frame(width: 5, height: 5)
                            Text("TODAY")
                                .font(.system(size: 10, weight: .black, design: .rounded))
                                .tracking(0.6)
                        }
                        .foregroundStyle(MatchdayTheme.lime)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(MatchdayTheme.surfaceElevated)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(MatchdayTheme.lime.opacity(0.4), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Scrollable 9-day calendar strip (Yesterday se +7 days tak)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(store.dateStrip, id: \.self) { date in
                        let isSelected = Calendar.current.isDate(date, inSameDayAs: store.selectedDate)
                        let isToday = Calendar.current.isDateInToday(date)
                        Button {
                            Task {
                                await store.selectDate(date)
                            }
                        } label: {
                            VStack(spacing: 4) {
                                HStack(spacing: 3) {
                                    if isToday && !isSelected {
                                        Circle()
                                            .fill(MatchdayTheme.lime)
                                            .frame(width: 4, height: 4)
                                    }
                                    Text(dayLabel(for: date))
                                        .font(.system(size: 8, weight: .black, design: .rounded))
                                        .tracking(0.5)
                                        .textCase(.uppercase)
                                }

                                Text(dayNumber(for: date))
                                    .font(.system(size: 19, weight: .black, design: .rounded))
                                    .monospacedDigit()

                                // Neeche chhoti pitch-line indicator bar
                                Capsule()
                                    .fill(
                                        isSelected
                                            ? MatchdayTheme.textDark.opacity(0.85)
                                            : (isToday ? MatchdayTheme.lime.opacity(0.6) : Color.white.opacity(0.10))
                                    )
                                    .frame(width: isSelected ? 22 : 12, height: 3)
                            }
                            .foregroundStyle(
                                isSelected
                                    ? MatchdayTheme.textDark
                                    : (isToday ? MatchdayTheme.textPrimary : MatchdayTheme.textSecondary)
                            )
                            .frame(width: 58, height: 68)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(
                                        isSelected
                                            ? LinearGradient(
                                                colors: [MatchdayTheme.lime, MatchdayTheme.limeMuted],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                            : LinearGradient(
                                                colors: [MatchdayTheme.surfaceElevated, MatchdayTheme.surface],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .strokeBorder(
                                                isSelected
                                                    ? Color.clear
                                                    : (isToday ? MatchdayTheme.lime.opacity(0.45) : MatchdayTheme.border),
                                                lineWidth: 1
                                            )
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(6)
            }
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(MatchdayTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - League Filter Pills
    private var leaguePillsSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // "All Leagues" reset chip
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        store.selectedLeagueId = nil
                    }
                } label: {
                    Text("All Leagues")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(store.selectedLeagueId == nil ? MatchdayTheme.textDark : MatchdayTheme.textPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(
                            Capsule()
                                .fill(store.selectedLeagueId == nil ? MatchdayTheme.lime : MatchdayTheme.surface)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(store.selectedLeagueId == nil ? Color.clear : MatchdayTheme.border, lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)

                // Har available league ke liye chip + match count
                ForEach(store.availableLeagues) { league in
                    let isSelected = store.selectedLeagueId == league.id
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            // Dobara tap karne par filter hatakar "All Leagues" par wapas aata hai
                            store.selectedLeagueId = isSelected ? nil : league.id
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(league.name)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .lineLimit(1)
                            Text("\(league.matchCount)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .opacity(0.75)
                        }
                        .foregroundStyle(isSelected ? MatchdayTheme.textDark : MatchdayTheme.textSecondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(
                            Capsule()
                                .fill(isSelected ? MatchdayTheme.lime : MatchdayTheme.surface)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(isSelected ? Color.clear : MatchdayTheme.border, lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Match Status Filter Row (All / Upcoming / Live / Finished)
    private var statusFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(MatchState.allCases) { state in
                    let isSelected = store.selectedState == state
                    let count = countForState(state)
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            store.selectedState = state
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(state.rawValue)
                            if !store.fixtures.isEmpty {
                                Text("\(count)")
                                    .opacity(0.7)
                            }
                        }
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(isSelected ? MatchdayTheme.lime : MatchdayTheme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(isSelected ? MatchdayTheme.surfaceElevated : Color.clear)
                                .overlay(
                                    Capsule()
                                        .strokeBorder(isSelected ? MatchdayTheme.lime.opacity(0.45) : MatchdayTheme.border, lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // Selected league ke hisaab se har status (Upcoming/Live/Finished) mein kitne matches hain
    private func countForState(_ state: MatchState) -> Int {
        let base = store.fixtures.filter { fixture in
            if let leagueId = store.selectedLeagueId, fixture.leagueId != leagueId {
                return false
            }
            return true
        }
        if state == .all { return base.count }
        return base.filter { $0.matchState == state }.count
    }

    // MARK: - Fixtures List (Loading, Error, Empty, aur Ticket Cards)
    @ViewBuilder
    private var fixturesListSection: some View {
        if store.isLoading && store.fixtures.isEmpty {
            // Case 1: Pehli baar data load ho raha hai -> Spinner dikhao
            VStack(spacing: 14) {
                ProgressView()
                    .tint(MatchdayTheme.lime)
                    .scaleEffect(1.2)
                Text("Loading fixtures...")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 60)
        } else if let error = store.errorMessage, store.fixtures.isEmpty {
            // Case 2: Network ya API error aayi -> Error message aur Retry button dikhao
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(MatchdayTheme.lime)
                Text("Unable to load fixtures")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textPrimary)
                Text(error)
                    .font(.system(size: 13))
                    .foregroundStyle(MatchdayTheme.textSecondary)
                    .multilineTextAlignment(.center)
                Button {
                    Task {
                        await store.loadFixtures(forceRefresh: true)
                    }
                } label: {
                    Text("Retry")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(MatchdayTheme.textDark)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(MatchdayTheme.lime))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(28)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(MatchdayTheme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(MatchdayTheme.border, lineWidth: 1)
                    )
            )
        } else if store.filteredFixtures.isEmpty {
            // Case 3: Filter/Search ke baad koi match nahi mila -> Empty state + helpful suggestion
            VStack(spacing: 12) {
                Image(systemName: "sportscourt")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(MatchdayTheme.textSecondary)
                Text(store.selectedState == .finished ? "No finished matches on \(store.selectedDateString)" : "No matches found")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(MatchdayTheme.textPrimary)
                Text("Try selecting another date, league, or clearing your search.")
                    .font(.system(size: 13))
                    .foregroundStyle(MatchdayTheme.textSecondary)
                    .multilineTextAlignment(.center)

                // Agar user "Finished" filter par hai aur aaj koi finished match nahi hai, toh kal ke results dekhne ka shortcut do
                if store.selectedState == .finished,
                   let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()),
                   !Calendar.current.isDate(store.selectedDate, inSameDayAs: yesterday) {
                    Button {
                        Task {
                            await store.selectDate(yesterday)
                        }
                    } label: {
                        Text("View Yesterday's Results")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(MatchdayTheme.textDark)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(MatchdayTheme.lime))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        } else {
            // Case 4: Matches mil gaye -> LazyVStack mein Ticket Cards render karo (memory efficient scrolling)
            LazyVStack(spacing: 14) {
                ForEach(Array(store.filteredFixtures.enumerated()), id: \.element.id) { index, fixture in
                    Button {
                        // Tap karne par MatchDetailView open hoti hai
                        selectedFixture = fixture
                    } label: {
                        FixtureTicketCard(
                            fixture: fixture,
                            isFeatured: index == 0, // Pehla card lime color mein featured hota hai
                            isFavorite: store.isFavorite(fixture),
                            onToggleFavorite: {
                                store.toggleFavorite(fixture)
                            }
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Graphical Date Picker Sheet
    // Calendar icon dabane par khulne wala full month calendar modal
    private var datePickerSheet: some View {
        NavigationStack {
            VStack(spacing: 16) {
                DatePicker(
                    "Select Matchday",
                    selection: Binding(
                        get: { store.selectedDate },
                        set: { newDate in
                            showDatePickerSheet = false
                            Task {
                                await store.selectDate(newDate)
                            }
                        }
                    ),
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .tint(MatchdayTheme.lime)
                .padding()
            }
            .background(MatchdayTheme.background.ignoresSafeArea())
            .navigationTitle("Pick a Date")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        showDatePickerSheet = false
                    }
                    .foregroundStyle(MatchdayTheme.lime)
                }
            }
        }
    }

    // MARK: - Date Formatting Helpers
    // Date strip mein din ka label: Aaj -> "MATCHDAY", Kal -> "NEXT", Beeta kal -> "FT", baaki -> "MON", "TUE"
    private func dayLabel(for date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "TODAY" }
        if cal.isDateInTomorrow(date) { return "TOMORROW" }
        if cal.isDateInYesterday(date) { return "YESTERDAY" }
        let df = DateFormatter()
        df.dateFormat = "EEE"
        return df.string(from: date)
    }

    // Date ka sirf number ("12", "13")
    private func dayNumber(for date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "d"
        return df.string(from: date)
    }

    // Header mein month aur year ("DEC 2026")
    private func monthYearLabel(for date: Date) -> String {
        let df = DateFormatter()
        df.dateFormat = "MMM yyyy"
        return df.string(from: date).uppercased()
    }
}
