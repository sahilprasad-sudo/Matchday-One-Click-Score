# Matchday

A SwiftUI iOS football companion app for browsing fixtures, exploring leagues, viewing match details and pitch tactics, saving matches to a watchlist, and getting AI-powered match analysis.

## Overview

- **Platform:** iOS (SwiftUI, Swift 5.0, deployment target iOS 18.6)
- **Current Version:** 1.1 (Build 1)
- **Navigation Tabs:** Fixtures · Ask AI · Saved · Leagues · Settings
- **App Entry:** `MyApp.swift` → `ContentView.swift` → `RootView.swift`

## What Was Added Initially (Project Setup & v1.0)

### Base Project Setup
- Xcode project configuration (`Matchday.xcodeproj`), `Assets.xcassets`, app icon (`AppIcon.appiconset`), and accent color.
- Core app shell (`MyApp.swift`, `ContentView.swift`) and shared design system (`Extensions/Theme.swift`, including `MatchdayTheme` and `TicketShape`).

### Core Features (v1.0)
- **Data Models (`Models/Models.swift`):** Codable, `Sendable` models for fixtures, responses, leagues, teams, and match states (`MatchState`, `Fixtures`, `FixturesResponse`, `SportAPILogo`).
- **Networking & Environment (`Services/`):**
  - `EnvLoader.swift` for reading runtime configuration from a local `.env` file.
  - `FixtureService.swift` for fetching football fixtures and handling API errors (`FixtureAPIErrors`).
- **State Management (`Store/FixtureStore.swift`):** Centralized `FixtureStore` and `LeagueSummary` models powering the UI.
- **Reusable Components (`Components/`):**
  - `FixtureTicketCard.swift` — ticket-styled match card UI.
  - `SportsDBSearchResponse.swift` — `TeamBadgeResolver` and `TeamCrestView` for team crests.
  - `MatchdayTab.swift` — `MatchdayTab` enum and custom `FloatingTabBar`.
- **Navigation & Screens (`RootView/`, `Views/`):**
  - `RootView.swift` — main tab navigation shell.
  - `FixtureView.swift` — browse upcoming, live, and finished fixtures.
  - `LeaguesView.swift` — explore leagues with `LeagueDetailSheetView`.
  - `MatchDetailView.swift` — detailed match view and `TeamDetailView` sheets.
  - `PitchTacticsView.swift` — interactive formation layouts (`FormationLayout`).
  - `WatchlistView.swift` — saved/starred matches.
  - `SettingsView.swift` — app settings.

## Further Update (v1.1 — AI Match Analyst)

A subsequent update introduced a built-in AI analyst powered by a lightweight Swift prompt-chaining layer with support for both **Google Gemini** and **OpenAI**.

- **Multi-Provider AI Core (`AI/LangchainCore.swift`):**
  - `LLMProvider` enum (`Gemini` and `OpenAI`) with live configuration detection via `EnvLoader`.
  - `ChatModel` protocol, `PromptTemplate`, `JsonOutputParser`, and `AIError`.
- **LLM Service Integrations:**
  - `AI/GeminiService.swift` — integrates the Gemini API (`gemini-3.6-flash`).
  - `AI/OpenAIService.swift` — integrates the OpenAI Chat Completions API (`gpt-4o-mini`).
- **AI Match Chain & Structured Insights (`AI/MatchdayAIChain.swift`):**
  - Structured `MatchAIInsight` and `WinProbability` outputs, plus conversational match chat (`MatchChatMessage`, `MatchChatReply`).
- **AI User Interface:**
  - `AI/MatchInsightCard.swift` — card component for displaying AI match insights.
  - `Views/MatchdayAIView.swift` — dedicated **Ask AI** screen for match analysis and chat.
- **App Integration:**
  - Extended `Services/EnvLoader.swift` to support `GEMINI_API_KEY` and `OPENAI_API_KEY`.
  - Added the **Ask AI** tab (`sparkles`) to `Components/MatchdayTab.swift` and wired `MatchdayAIView` into `RootView/RootView.swift`.

## Project Structure

```text
Matchday/
├── AI/
│   ├── GeminiService.swift
│   ├── LangchainCore.swift
│   ├── MatchdayAIChain.swift
│   ├── MatchInsightCard.swift
│   └── OpenAIService.swift
├── Assets.xcassets/
├── Components/
│   ├── FixtureTicketCard.swift
│   ├── MatchdayTab.swift
│   └── SportsDBSearchResponse.swift
├── Extensions/
│   └── Theme.swift
├── Models/
│   └── Models.swift
├── RootView/
│   └── RootView.swift
├── Services/
│   ├── EnvLoader.swift
│   └── FixtureService.swift
├── Store/
│   └── FixtureStore.swift
├── Views/
│   ├── FixtureView.swift
│   ├── LeaguesView.swift
│   ├── MatchDetailView.swift
│   ├── MatchdayAIView.swift
│   ├── PitchTacticsView.swift
│   ├── SettingsView.swift
│   └── WatchlistView.swift
├── ContentView.swift
└── MyApp.swift
```

## Setup & Environment Variables

1. Clone the repository and open `Matchday.xcodeproj` in Xcode.
2. Create a local `Matchday/.env` file (this file is excluded by `.gitignore` and should never be committed):

```env
SPORT_API_KEY=your_sport_api_key
GEMINI_API_KEY=your_gemini_api_key
OPENAI_API_KEY=your_openai_api_key
```

> You only need to configure the AI provider key(s) you plan to use (`GEMINI_API_KEY` and/or `OPENAI_API_KEY`).

3. Select an iOS 18.6+ simulator or device and run the `Matchday` scheme.

## Security Note

`.env` files, macOS `.DS_Store` files, and Xcode `xcuserdata/`/`DerivedData/` directories are ignored via `.gitignore` so API keys and local user state are not committed to GitHub.
