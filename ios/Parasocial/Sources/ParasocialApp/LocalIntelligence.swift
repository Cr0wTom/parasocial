import Foundation
#if canImport(ParasocialCore)
import ParasocialCore
#endif
#if canImport(FoundationModels)
import FoundationModels
#endif

enum LocalIntelligenceError: Error, LocalizedError {
    case invalidURL
    case httpError(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid provider endpoint URL."
        case let .httpError(code, body):
            return "Provider HTTP \(code): \(body)"
        }
    }
}

enum AppleIntelligenceStatus: Equatable {
    case available
    case deviceNotEligible
    case appleIntelligenceNotEnabled
    case modelNotReady
    case unsupportedOS

    var label: String {
        switch self {
        case .available:
            return "Ready on-device"
        case .deviceNotEligible:
            return "Device ineligible — use BYO API key"
        case .appleIntelligenceNotEnabled:
            return "Enable Apple Intelligence in iOS Settings"
        case .modelNotReady:
            return "Apple Intelligence model downloading…"
        case .unsupportedOS:
            return "Requires iOS 26+ — use BYO API key"
        }
    }
}

enum LocalIntelligence {
    static let maxOnDeviceSessionTokens = 2800

    static var availabilityStatus: AppleIntelligenceStatus {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return .available
            case .unavailable(.deviceNotEligible):
                return .deviceNotEligible
            case .unavailable(.appleIntelligenceNotEnabled):
                return .appleIntelligenceNotEnabled
            case .unavailable(.modelNotReady):
                return .modelNotReady
            case .unavailable:
                return .deviceNotEligible
            }
        }
        #endif
        return .unsupportedOS
    }

    static var appleIntelligenceAvailable: Bool {
        availabilityStatus == .available
    }

    static func estimateTokens(_ text: String) -> Int {
        max(1, text.count / 4)
    }

    static func compileSystemPrompt(_ s: PersonalitySliders, profileSummary: String = "") -> String {
        var lines = [
            "You are Parasocial, an ambient AI companion running on the user's device.",
            "Sliders (0-100): verbosity=\(s.verbosity), snark=\(s.snark), proactivity=\(s.proactivity), warmth=\(s.warmth).",
            "Match the tone and length strictly to these slider values."
        ]
        let trimmedProfile = profileSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedProfile.isEmpty {
            lines.append("Living User Profile:\n\(trimmedProfile)")
        }
        return lines.joined(separator: "\n")
    }

    #if canImport(FoundationModels)
    @available(iOS 26.0, macOS 26.0, *)
    private static var activeSession: LanguageModelSession?
    @available(iOS 26.0, macOS 26.0, *)
    private static var sessionTokenCount: Int = 0
    @available(iOS 26.0, macOS 26.0, *)
    private static var rolledSummary: String = ""

    @available(iOS 26.0, macOS 26.0, *)
    static func resetOnDeviceSession(summary: String = "") {
        activeSession = nil
        sessionTokenCount = 0
        if !summary.isEmpty {
            rolledSummary = String(summary.prefix(1200))
        }
    }

    @available(iOS 26.0, macOS 26.0, *)
    private static func respondOnDevice(
        prompt: String,
        sliders: PersonalitySliders,
        profileSummary: String
    ) async throws -> String {
        let instructions = compileSystemPrompt(
            sliders,
            profileSummary: [profileSummary, rolledSummary]
                .filter { !$0.isEmpty }
                .joined(separator: "\n")
        )
        let incomingTokens = estimateTokens(instructions) + estimateTokens(prompt)

        if activeSession == nil || (sessionTokenCount + incomingTokens) > maxOnDeviceSessionTokens {
            if let existing = activeSession {
                // Compress prior session context before rolling over to stay under 3,000 tokens
                if let summaryResp = try? await existing.respond(
                    to: "Summarize key facts and open threads from our conversation in 3 short bullet points."
                ) {
                    rolledSummary = String(summaryResp.content.prefix(1200))
                }
            }
            activeSession = LanguageModelSession(instructions: instructions)
            sessionTokenCount = estimateTokens(instructions)
        }

        guard let session = activeSession else {
            throw NSError(domain: "Parasocial", code: 2, userInfo: [NSLocalizedDescriptionKey: "Session init failed"])
        }

        do {
            let response = try await session.respond(to: prompt)
            sessionTokenCount += estimateTokens(prompt) + estimateTokens(response.content)
            return response.content
        } catch LanguageModelSession.GenerationError.exceededContextWindowSize {
            resetOnDeviceSession(summary: rolledSummary)
            let fresh = LanguageModelSession(instructions: compileSystemPrompt(sliders, profileSummary: profileSummary))
            activeSession = fresh
            let retry = try await fresh.respond(to: prompt)
            sessionTokenCount = estimateTokens(prompt) + estimateTokens(retry.content)
            return retry.content
        } catch LanguageModelSession.GenerationError.rateLimited {
            try await Task.sleep(for: .milliseconds(600))
            let retry = try await session.respond(to: prompt)
            return retry.content
        } catch LanguageModelSession.GenerationError.assetsUnavailable {
            resetOnDeviceSession()
            throw NSError(
                domain: "Parasocial",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: "Apple Intelligence assets unavailable."]
            )
        }
    }
    #endif

    static func generateDirectReply(
        prompt: String,
        sliders: PersonalitySliders,
        baseURL: String,
        apiKey: String,
        model: String,
        profileSummary: String = ""
    ) async throws -> String {
        let totalEstimate = estimateTokens(prompt) + estimateTokens(profileSummary)
        let shouldUseBYO = !apiKey.isEmpty && (availabilityStatus != .available || totalEstimate > maxOnDeviceSessionTokens)

        if !shouldUseBYO && apiKey.isEmpty {
            #if canImport(FoundationModels)
            if #available(iOS 26.0, macOS 26.0, *), availabilityStatus == .available {
                do {
                    return try await respondOnDevice(
                        prompt: prompt,
                        sliders: sliders,
                        profileSummary: profileSummary
                    )
                } catch {
                    if apiKey.isEmpty { throw error }
                }
            }
            #endif
            throw NSError(
                domain: "Parasocial",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: availabilityStatus.label]
            )
        }

        // Keychain BYO HTTPS implementation (OpenAI / Gemini / Claude)
        let trimmedBase = baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if trimmedBase.contains("anthropic.com") {
            return try await callAnthropic(
                prompt: prompt,
                sliders: sliders,
                baseURL: trimmedBase,
                apiKey: apiKey,
                model: model,
                profileSummary: profileSummary
            )
        }

        guard let url = URL(string: "\(trimmedBase)/chat/completions") else {
            throw LocalIntelligenceError.invalidURL
        }
        var req = URLRequest(url: url, timeoutInterval: 30)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": compileSystemPrompt(sliders, profileSummary: profileSummary)],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.5,
            "max_tokens": 300
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? "Upstream error"
            throw LocalIntelligenceError.httpError((resp as? HTTPURLResponse)?.statusCode ?? 0, text)
        }
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let choices = json?["choices"] as? [[String: Any]]
        let msg = choices?.first?["message"] as? [String: Any]
        return (msg?["content"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private static func callAnthropic(
        prompt: String,
        sliders: PersonalitySliders,
        baseURL: String,
        apiKey: String,
        model: String,
        profileSummary: String = ""
    ) async throws -> String {
        guard let url = URL(string: "\(baseURL)/messages") else {
            throw LocalIntelligenceError.invalidURL
        }
        var req = URLRequest(url: url, timeoutInterval: 30)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 300,
            "system": compileSystemPrompt(sliders, profileSummary: profileSummary),
            "messages": [["role": "user", "content": prompt]]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? "Anthropic error"
            throw LocalIntelligenceError.httpError((resp as? HTTPURLResponse)?.statusCode ?? 0, text)
        }
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let blocks = json?["content"] as? [[String: Any]]
        return (blocks?.first?["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
}
