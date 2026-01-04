import Foundation
import Combine

struct ChatMessage: Codable {
    let role: String
    let content: String
}

struct OpenAIRequest: Codable {
    let model: String
    let messages: [ChatMessage]
    let temperature: Double?
}

struct OpenAIResponse: Codable {
    struct Choice: Codable {
        let message: ChatMessage
        let finish_reason: String?
    }
    let choices: [Choice]
}

struct GeminiRequest: Codable {
    struct Content: Codable {
        struct Part: Codable {
            let text: String
        }
        let parts: [Part]
        let role: String?
    }
    let contents: [Content]
}

struct GeminiResponse: Codable {
    struct Candidate: Codable {
        struct Content: Codable {
            struct Part: Codable {
                let text: String
            }
            let parts: [Part]
        }
        let content: Content
    }
    let candidates: [Candidate]?
}

class AIService: ObservableObject {
    enum Provider: String, CaseIterable, Identifiable {
        case gemini = "Gemini"
        case custom = "Custom (OpenAI)"
        case openai = "OpenAI" // Treated same as custom but with default URL

        var id: String { self.rawValue }
    }

    @Published var provider: Provider {
        didSet { UserDefaults.standard.set(provider.rawValue, forKey: "ai_provider") }
    }

    @Published var apiKey: String {
        didSet { UserDefaults.standard.set(apiKey, forKey: "ai_api_key") }
    }

    @Published var baseURL: String {
        didSet { UserDefaults.standard.set(baseURL, forKey: "ai_base_url") }
    }

    @Published var model: String {
        didSet { UserDefaults.standard.set(model, forKey: "ai_model") }
    }

    init() {
        let savedProvider = UserDefaults.standard.string(forKey: "ai_provider") ?? Provider.gemini.rawValue
        self.provider = Provider(rawValue: savedProvider) ?? .gemini
        self.apiKey = UserDefaults.standard.string(forKey: "ai_api_key") ?? ""
        self.baseURL = UserDefaults.standard.string(forKey: "ai_base_url") ?? ""
        self.model = UserDefaults.standard.string(forKey: "ai_model") ?? ""

        // Set default model if empty
        if self.model.isEmpty {
            if self.provider == .gemini {
                self.model = "gemini-pro"
            } else {
                self.model = "gpt-4o"
            }
        }
    }

    func generateText(prompt: String, systemPrompt: String = "You are a helpful assistant.") async throws -> String {
        guard !apiKey.isEmpty else {
            throw NSError(domain: "AIService", code: 401, userInfo: [NSLocalizedDescriptionKey: "API Key is missing"])
        }

        switch provider {
        case .gemini:
            return try await generateGemini(prompt: prompt, systemPrompt: systemPrompt)
        case .custom, .openai:
            return try await generateOpenAI(prompt: prompt, systemPrompt: systemPrompt)
        }
    }

    private func generateGemini(prompt: String, systemPrompt: String) async throws -> String {
        // Gemini API URL
        // Using v1beta for now.
        // Docs: https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=YOUR_API_KEY
        let modelName = model.isEmpty ? "gemini-1.5-flash" : model
        let urlString = "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(apiKey)"

        guard let url = URL(string: urlString) else {
            throw NSError(domain: "AIService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }

        // Construct request body
        // Note: Gemini API treats system prompts differently (as separate content or instructions),
        // but for simple text generation, we can prepend it or just send user message.
        // v1beta doesn't support system instructions in the same way as OpenAI 'system' role in 'contents' usually.
        // We will combine them for simplicity or just use user role.

        let fullPrompt = "\(systemPrompt)\n\n\(prompt)"

        let requestBody = GeminiRequest(contents: [
            GeminiRequest.Content(parts: [
                GeminiRequest.Content.Part(text: fullPrompt)
            ], role: "user")
        ])

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorMsg = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw NSError(domain: "AIService", code: (response as? HTTPURLResponse)?.statusCode ?? 500, userInfo: [NSLocalizedDescriptionKey: "Gemini Error: \(errorMsg)"])
        }

        let geminiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        return geminiResponse.candidates?.first?.content.parts.first?.text ?? ""
    }

    private func generateOpenAI(prompt: String, systemPrompt: String) async throws -> String {
        // Default URL for OpenAI if not custom
        let urlStr = baseURL.isEmpty ? "https://api.openai.com/v1/chat/completions" : (baseURL.hasSuffix("/") ? baseURL + "chat/completions" : baseURL + "/chat/completions")

        guard let url = URL(string: urlStr) else {
            throw NSError(domain: "AIService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }

        let messages = [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: prompt)
        ]

        let requestBody = OpenAIRequest(
            model: model.isEmpty ? "gpt-4o" : model,
            messages: messages,
            temperature: 0.7
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorMsg = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw NSError(domain: "AIService", code: (response as? HTTPURLResponse)?.statusCode ?? 500, userInfo: [NSLocalizedDescriptionKey: "OpenAI Error: \(errorMsg)"])
        }

        let openAIResponse = try JSONDecoder().decode(OpenAIResponse.self, from: data)
        return openAIResponse.choices.first?.message.content ?? ""
    }
}
