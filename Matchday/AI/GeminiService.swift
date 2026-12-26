//
//  GeminiService.swift
//  Matchday
//
//  Created by Sahil Prasad on 26/12/26.
//

import Foundation

struct GeminiService: ChatModel {
    let provider: LLMProvider = .gemini
    private let modelName = "gemini-3.6-flash"

    func invoke(systemPrompt: String, userPrompt: String) async throws -> String {
        guard let apiKey = EnvLoader.googleAPIKey, !apiKey.isEmpty else {
            throw AIError.missingAPIKey(.gemini)
        }
        guard let url = URL(
            string: "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(apiKey)"
        ) else {
            throw AIError.invalidURL
        }

        let requestBody: [String: Any] = [
            "system_instruction": [
                "parts": [["text": systemPrompt]]
            ],
            "contents": [
                ["role": "user", "parts": [["text": userPrompt]]]
            ],
            "generationConfig": [
                "temperature": 0.4,
                "responseMimeType": "application/json"
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw AIError.networkingError("Invalid server response from Gemini.")
        }
        guard (200...299).contains(http.statusCode) else {
            let errorText = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw AIError.networkingError("Gemini API error (\(http.statusCode)): \(errorText)")
        }

        let decoded = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard let text = decoded.candidates.first?.content.parts.first?.text else {
            throw AIError.decodingFailed("No content returned by Gemini.")
        }
        return text
    }
}

private struct GeminiResponse: Decodable {
    struct Candidate: Decodable {
        struct Content: Decodable {
            struct Part: Decodable {
                let text: String?
            }
            let parts: [Part]
        }
        let content: Content
    }
    let candidates: [Candidate]
}

