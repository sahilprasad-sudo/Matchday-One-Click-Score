//
//  KeysManager.swift
//  Matchday
//
//  Created by Sahil Prasad on 29/12/26.
//

import Foundation

/// Central config to route API requests through your Cloudflare Worker proxy
/// (keeps all API keys off the device) with an automatic local `.env` fallback
/// until you paste your deployed Worker URL below.
enum KeysManager {
    /// Cloudflare Worker deploy hone ke baad apna real `https://...` Worker URL yahan paste karein.
  static let proxyBaseURL = "https://matchday-proxy.matchday-sudo.workers.dev"


    /// True once `proxyBaseURL` is set to a valid HTTPS Worker URL.
    static var isProxyConfigured: Bool {
        let trimmed = proxyBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.hasPrefix("https://")
    }

    // MARK: - SportAPI
    static var sportAPIRoot: String {
        if isProxyConfigured {
            return "\(normalizedProxyBaseURL)/sportapi"
        }
        return "https://sportapi.ai/api"
    }

    static var defaultSportAPIKey: String {
        if isProxyConfigured {
            return "proxy-managed"
        }
        if let envKey = EnvLoader.sportAPIKey, !envKey.isEmpty {
            return envKey
        }
        return "Invalid API Key"
    }

    /// Sends `X-Api-Key` only in local `.env` fallback mode; in proxy mode
    /// the Cloudflare Worker attaches `SPORT_API_KEY` server-side.
    static var shouldSendSportAPIKeyHeader: Bool {
        !isProxyConfigured
    }

    // MARK: - Gemini
    static func geminiEndpointURL(modelName: String) -> URL? {
        if isProxyConfigured {
            return URL(string: "\(normalizedProxyBaseURL)/gemini")
        }
        guard let apiKey = EnvLoader.googleAPIKey, !apiKey.isEmpty else {
            return nil
        }
        return URL(
            string: "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(apiKey)"
        )
    }

    // MARK: - OpenAI
    static var openAIEndpointURL: URL? {
        if isProxyConfigured {
            return URL(string: "\(normalizedProxyBaseURL)/openai")
        }
        return URL(string: "https://api.openai.com/v1/chat/completions")
    }

    static var openAIBearerToken: String? {
        if isProxyConfigured {
            return nil
        }
        guard let key = EnvLoader.openAIKey, !key.isEmpty else {
            return nil
        }
        return key
    }

    // MARK: - Provider Availability
    static func isConfigured(for provider: LLMProvider) -> Bool {
        if isProxyConfigured {
            return true
        }
        switch provider {
        case .gemini:
            return EnvLoader.googleAPIKey != nil
        case .openAI:
            return EnvLoader.openAIKey != nil
        }
    }

    // MARK: - Helper
    private static var normalizedProxyBaseURL: String {
        var url = proxyBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while url.hasSuffix("/") {
            url.removeLast()
        }
        return url
    }
}
