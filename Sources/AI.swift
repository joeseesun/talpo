import Foundation

enum AIAction: Equatable {
    case polish
    case translate
    case rewrite(selection: String)

    var label: String {
        switch self {
        case .polish: return "Polishing…"
        case .translate: return "Translating…"
        case .rewrite: return "Rewriting…"
        }
    }
}

struct AIConfig {
    let baseURL: String
    let model: String
    let apiKey: String

    static let defaultBaseURL = "https://api.deepseek.com/v1"
    static let defaultModel = "deepseek-chat"

    static func endpoint(from baseURL: String) -> URL? {
        var trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        guard !trimmed.isEmpty else { return nil }
        let full = trimmed.hasSuffix("/chat/completions") ? trimmed : trimmed + "/chat/completions"
        guard let components = URLComponents(string: full),
              let scheme = components.scheme?.lowercased(),
              let host = components.host?.lowercased(),
              components.user == nil,
              components.password == nil else { return nil }
        let isHTTPS = scheme == "https"
        let isLocalHTTP = scheme == "http" && (host == "localhost" || host == "127.0.0.1")
        guard isHTTPS || isLocalHTTP else { return nil }
        return components.url
    }

    static func resolved(defaults: UserDefaults = .standard) -> AIConfig? {
        let rawBase = defaults.string(forKey: "aiBaseURL")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let rawModel = defaults.string(forKey: "aiModel")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let baseURL = rawBase.isEmpty ? defaultBaseURL : rawBase
        let model = rawModel.isEmpty ? defaultModel : rawModel
        guard let url = endpoint(from: baseURL) else { return nil }
        var key = Vault.read("AI")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if key.isEmpty && url.host?.lowercased() == "api.deepseek.com" {
            key = Vault.read("DeepSeek")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }
        guard !key.isEmpty else { return nil }
        return AIConfig(baseURL: baseURL, model: model, apiKey: key)
    }
}

enum AIService {
    struct Failure: Error { let message: String }

    private struct Completion: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String? }
            let message: Message
        }
        let choices: [Choice]
    }

    static func request(config: AIConfig, action: AIAction, transcript: String) throws -> URLRequest {
        guard let url = AIConfig.endpoint(from: config.baseURL) else {
            throw Failure(message: "Invalid AI base URL")
        }
        let system: String
        let user: String
        switch action {
        case .polish:
            system = "Clean up the dictated transcript. Remove filler words (e.g., 嗯, 那个, 就是, um, uh), resolve spoken self-corrections keeping only the final intent, fix punctuation, and format clear paragraphs or list items when appropriate. Preserve the original language and technical terms. Output only the cleaned text."
            user = transcript
        case .translate:
            system = "Translate the text: if it is primarily Chinese, translate it into natural, idiomatic English; if it is primarily English or another language, translate it into natural, idiomatic Simplified Chinese. Preserve technical terms. Output only the translated text."
            user = transcript
        case .rewrite(let selection):
            system = "Apply the user's spoken instruction to the selected text. Output only the replacement text with no surrounding quotes, markdown fences, or commentary."
            user = "Selected text:\n\(selection)\n\nInstruction:\n\(transcript)"
        }
        let body: [String: Any] = [
            "model": config.model,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user]
            ],
            "temperature": 0.2
        ]
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer " + config.apiKey, forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        req.timeoutInterval = 12
        return req
    }

    static func parse(_ data: Data, status: Int) throws -> String {
        switch status {
        case 401, 403: throw Failure(message: "Check AI API key")
        case 402: throw Failure(message: "Insufficient AI balance")
        case 429: throw Failure(message: "AI rate limited")
        case 200: break
        default: throw Failure(message: "AI unavailable")
        }
        guard let decoded = try? JSONDecoder().decode(Completion.self, from: data),
              let content = decoded.choices.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty else {
            throw Failure(message: "Empty AI response")
        }
        return content
    }

    static func transform(_ transcript: String, action: AIAction, config: AIConfig) async throws -> String {
        let req = try request(config: config, action: action, transcript: transcript)
        let sessionConfig = URLSessionConfiguration.ephemeral
        sessionConfig.urlCache = nil
        sessionConfig.httpCookieStorage = nil
        sessionConfig.urlCredentialStorage = nil
        sessionConfig.timeoutIntervalForResource = 15
        let session = URLSession(configuration: sessionConfig, delegate: SpeechService.NoRedirect(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        try Task.checkCancellation()
        let (data, response) = try await session.data(for: req)
        try Task.checkCancellation()
        return try parse(data, status: (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}
