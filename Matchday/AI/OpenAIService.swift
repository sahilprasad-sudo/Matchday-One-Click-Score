//
//  OpenAIService.swift
//  Matchday
//
//  Created by Sahil Prasad on 26/12/26.
//

import Foundation

struct OpenAIService: ChatModel {
    let provider: LLMProvider = .openAI
    private let modelName = "gpt-4o-mini"

    func invoke(systemPrompt: String, userPrompt: String) async throws -> String {
        guard KeysManager.isConfigured(for: .openAI) else {
            throw AIError.missingAPIKey(.openAI)
        }
        guard let url = KeysManager.openAIEndpointURL else {
            throw AIError.invalidURL
        }

        let requestBody: [String: Any] = [
            "model": modelName,
            "temperature": 0.4,
            "response_format": ["type": "json_object"],
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = KeysManager.openAIBearerToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw AIError.networkingError("Invalid server response from OpenAI.")
        }
        guard (200...299).contains(http.statusCode) else {
            let errorText = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw AIError.networkingError("OpenAI API error (\(http.statusCode)): \(errorText)")
        }

        let decoded = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
        guard let text = decoded.choices.first?.message.content else {
            throw AIError.decodingFailed("No content returned by OpenAI.")
        }
        return text
    }
}

private struct OpenAIChatResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let content: String?
        }
        let message: Message
    }
    let choices: [Choice]
}

