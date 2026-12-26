//
//  SportsDBSearchResponse.swift
//  Matchday
//
//  Created by Sahil Prasad on 20/12/26.
//


import SwiftUI

// MARK: - TheSportsDB Response Models
// Agar SportAPI se team ka logo fail ho jaye, toh TheSportsDB API se badge fetch karne ke liye models.
private struct SportsDBSearchResponse: Decodable {
    let teams: [SportsDBTeam]?
}

private struct SportsDBTeam: Decodable {
    let strSport: String?
    let strBadge: String?
}

// MARK: - Team Badge Resolver (Fallback Logo Fetcher)
// Ye class team ke naam se TheSportsDB par search karke logo URL dhoondhti hai aur memory mein cache karti hai.
@MainActor
final class TeamBadgeResolver {
    static let shared = TeamBadgeResolver()
    private var cache: [String: URL] = [:]     // Mile hue logos ka cache
    private var misses = Set<String>()         // Jin teams ka logo nahi mila unki list, taaki baar-baar call na ho

    private init() {}

    func resolveBadgeURL(for teamName: String) async -> URL? {
        let key = teamName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let cached = cache[key] { return cached }
        if misses.contains(key) { return nil }

        // Team name ko URL-safe format mein encode karke API endpoint banana
        guard let encoded = teamName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://www.thesportsdb.com/api/v1/json/3/searchteams.php?t=\(encoded)") else {
            misses.insert(key)
            return nil
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                misses.insert(key)
                return nil
            }
            let decoded = try JSONDecoder().decode(SportsDBSearchResponse.self, from: data)
            // Sirf "Soccer" (football) wali team ko priority dena
            let soccerMatch = decoded.teams?.first { ($0.strSport ?? "").lowercased() == "soccer" } ?? decoded.teams?.first
            if let badge = soccerMatch?.strBadge, let badgeURL = URL(string: badge) {
                cache[key] = badgeURL
                return badgeURL
            }
        } catch {
            // Agar network ya decode fail ho toh neeche monogram crest par fallback ho jayega
        }

        misses.insert(key)
        return nil
    }
}

// MARK: - TeamCrestView
// Team ka gol logo dikhane wala component.
// Pehle main logoURL try karta hai -> fail hone par TheSportsDB fallback try karta hai -> wo bhi na mile toh team initials wala gradient circle dikhata hai.
struct TeamCrestView: View {
    let teamName: String
    var teamId: Int? = nil
    var logoURL: URL? = nil
    var size: CGFloat = 46

    @State private var fallbackBadgeURL: URL?   // TheSportsDB se mila fallback URL
    @State private var didTryFallback = false  // Ek hi baar fallback API call karne ke liye flag

    // Agar fallback URL mil gaya hai toh wo use karo, warna primary logoURL
    private var activeURL: URL? {
        fallbackBadgeURL ?? logoURL
    }

    // Team ke naam se 2-3 letters ka short monogram (jaise "River Plate" -> "RP", "Arsenal" -> "ARS")
    private var initials: String {
        // "FC", "CF", "SC" jaise common words ko ignore karke asli club name ke letters nikalna
        let ignored: Set<String> = ["fc", "cf", "sc", "ac", "afc", "club", "de", "la", "the"]
        let parts = teamName
            .split(separator: " ")
            .map(String.init)
            .filter { !ignored.contains($0.lowercased()) }

        let source = parts.isEmpty ? teamName.split(separator: " ").map(String.init) : parts
        if source.count >= 2 {
            let first = source[0].prefix(1)
            let second = source[1].prefix(1)
            return "\(first)\(second)".uppercased()
        } else if let firstWord = source.first {
            return String(firstWord.prefix(3)).uppercased()
        }
        return "FC"
    }

    // Har team ke naam ke hisaab se deterministic (hamesha same) gradient color pair choose karta hai
    private var palette: (Color, Color) {
        let presets: [(Color, Color)] = [
            (Color(hex: "1B4332"), Color(hex: "52B788")),
            (Color(hex: "1D3557"), Color(hex: "457B9D")),
            (Color(hex: "6A040F"), Color(hex: "E85D04")),
            (Color(hex: "3C096C"), Color(hex: "9D4EDD")),
            (Color(hex: "003566"), Color(hex: "FFC300")),
            (Color(hex: "2B2D42"), Color(hex: "EF233C")),
            (Color(hex: "14213D"), Color(hex: "FCA311")),
            (Color(hex: "0F4C5C"), Color(hex: "E36414"))
        ]
        // Team name ke characters ka hash nikal kar ek preset index select karna
        let hash = teamName.unicodeScalars.reduce(0) { ($0 &* 31) &+ Int($1.value) }
        return presets[abs(hash) % presets.count]
    }

    var body: some View {
        Group {
            if let activeURL {
                // AsyncImage internet se image load karta hai
                AsyncImage(url: activeURL) { phase in
                    switch phase {
                    case .success(let image):
                        // Image mil gayi: white circular background ke andar logo dikhao
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.92))
                                .frame(width: size, height: size)

                            image
                                .resizable()
                                .scaledToFit()
                                .frame(width: size * 0.74, height: size * 0.74)
                        }
                        .shadow(color: .black.opacity(0.22), radius: 6, x: 0, y: 3)
                    case .failure:
                        // Primary image load fail hui toh monogram dikhao aur background mein TheSportsDB try karo
                        fallbackCrest
                            .task(id: teamName) {
                                await triggerSportsDBFallback()
                            }
                    case .empty:
                        // Jab tak image download ho rahi hai, monogram placeholder dikhao
                        fallbackCrest
                    @unknown default:
                        fallbackCrest
                    }
                }
            } else {
                // Agar koi URL hi nahi hai toh monogram dikhao aur TheSportsDB try karo
                fallbackCrest
                    .task(id: teamName) {
                        await triggerSportsDBFallback()
                    }
            }
        }
    }

    // TheSportsDB se fallback logo fetch karne wala helper function
    private func triggerSportsDBFallback() async {
        guard !didTryFallback else { return }
        didTryFallback = true
        if let url = await TeamBadgeResolver.shared.resolveBadgeURL(for: teamName) {
            fallbackBadgeURL = url
        }
    }

    // Gol gradient circle aur beech mein team ke initials wala fallback crest
    private var fallbackCrest: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [palette.0, palette.1.opacity(0.85)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)

            Circle()
                .strokeBorder(Color.white.opacity(0.28), lineWidth: 1.5)
                .frame(width: size, height: size)

            Text(initials)
                .font(.system(size: size * 0.34, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .tracking(0.5)
        }
        .shadow(color: .black.opacity(0.22), radius: 6, x: 0, y: 3)
    }
}