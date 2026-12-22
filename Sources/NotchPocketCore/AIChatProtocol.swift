import Foundation

public enum AIProviderKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case openai
    case anthropic
    case gemini
    case openrouter
    case groq
    case ollama
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .openai: return "OpenAI"
        case .anthropic: return "Anthropic"
        case .gemini: return "Google Gemini"
        case .openrouter: return "OpenRouter"
        case .groq: return "Groq"
        case .ollama: return "Ollama (Local)"
        case .custom: return "Custom API"
        }
    }

    public var defaultBaseURL: String {
        switch self {
        case .openai: return "https://api.openai.com/v1/chat/completions"
        case .anthropic: return "https://api.anthropic.com/v1/messages"
        case .gemini: return "https://generativelanguage.googleapis.com/v1beta"
        case .openrouter: return "https://openrouter.ai/api/v1/chat/completions"
        case .groq: return "https://api.groq.com/openai/v1/chat/completions"
        case .ollama: return "http://localhost:11434/api/chat"
        case .custom: return "https://api.openai.com/v1/chat/completions"
        }
    }

    public var suggestedModels: [String] {
        switch self {
        case .openai: return ["gpt-4.1-mini", "gpt-4o-mini", "gpt-4o", "o4-mini"]
        case .anthropic: return ["claude-sonnet-4-5", "claude-haiku-4-5", "claude-3-5-haiku-latest"]
        case .gemini: return ["gemini-2.5-flash", "gemini-2.5-pro", "gemini-2.0-flash"]
        case .openrouter: return ["openai/gpt-4.1-mini", "anthropic/claude-sonnet-4-5", "google/gemini-2.5-flash"]
        case .groq: return ["llama-3.3-70b-versatile", "llama-3.1-8b-instant"]
        case .ollama: return ["llama3.2", "qwen2.5:7b", "mistral"]
        case .custom: return ["gpt-4o-mini"]
        }
    }

    public var requiresAPIKey: Bool {
        self != .ollama
    }

    public var isOpenAICompatible: Bool {
        switch self {
        case .openai, .openrouter, .groq, .custom: return true
        default: return false
        }
    }

    public var accentHex: String {
        switch self {
        case .openai: return "#10A37F"
        case .anthropic: return "#D97757"
        case .gemini: return "#4285F4"
        case .openrouter: return "#8B5CF6"
        case .groq: return "#F97316"
        case .ollama: return "#E5E7EB"
        case .custom: return "#64D2FF"
        }
    }

    public var apiKeyHint: String {
        switch self {
        case .openai: return "sk-..."
        case .anthropic: return "sk-ant-..."
        case .gemini: return "AIza..."
        case .openrouter: return "sk-or-..."
        case .groq: return "gsk_..."
        case .ollama: return "No key needed"
        case .custom: return "Bearer token"
        }
    }
}

public struct AIPersona: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let symbolName: String
    public let systemPrompt: String

    public init(id: String, name: String, symbolName: String, systemPrompt: String) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.systemPrompt = systemPrompt
    }

    public static let presets: [AIPersona] = [
        AIPersona(
            id: "concise",
            name: "Concise",
            symbolName: "sparkles",
            systemPrompt: "You are a concise, thoughtful assistant living inside the MacBook notch. Answer clearly and directly without fluff."
        ),
        AIPersona(
            id: "coder",
            name: "Coder",
            symbolName: "chevron.left.forwardslash.chevron.right",
            systemPrompt: "You are a senior software engineer specializing in Swift, macOS, and modern stacks. Give clean, idiomatic code in fenced code blocks with concise explanations."
        ),
        AIPersona(
            id: "translator",
            name: "CZ ↔ EN",
            symbolName: "character.bubble",
            systemPrompt: "You are a natural Czech ↔ English translator. Detect the input language and translate it accurately and idiomatically into the other language without extra commentary."
        ),
        AIPersona(
            id: "writer",
            name: "Editor",
            symbolName: "pencil.and.outline",
            systemPrompt: "You are a crisp editor. Fix grammar, sharpen clarity, and improve tone while preserving the user's original language and intent."
        ),
        AIPersona(
            id: "custom",
            name: "Custom",
            symbolName: "slider.horizontal.3",
            systemPrompt: ""
        )
    ]

    public static func preset(id: String) -> AIPersona {
        presets.first { $0.id == id } ?? presets[0]
    }
}

public enum AIChatRole: String, Codable, Sendable {
    case user
    case assistant
    case system
}

public struct AIChatMessage: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var role: AIChatRole
    public var content: String
    public var createdAt: Date

    public init(id: UUID = UUID(), role: AIChatRole, content: String, createdAt: Date = Date()) {
        self.id = id
        self.role = role
        self.content = content
        self.createdAt = createdAt
    }
}

public struct AIChatThread: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var createdAt: Date
    public var updatedAt: Date
    public var messages: [AIChatMessage]
    public var providerRaw: String?
    public var model: String?
    public var personaID: String?

    public init(
        id: UUID = UUID(),
        title: String = "New Chat",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        messages: [AIChatMessage] = [],
        providerRaw: String? = nil,
        model: String? = nil,
        personaID: String? = nil
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.messages = messages
        self.providerRaw = providerRaw
        self.model = model
        self.personaID = personaID
    }

    public static func autoTitle(from prompt: String) -> String {
        let singleLine = prompt
            .replacingOccurrences(of: "\n", with: " ")
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        guard !singleLine.isEmpty else { return "New Chat" }
        if singleLine.count <= 32 { return singleLine }
        let prefix = singleLine.prefix(31)
        return String(prefix).trimmingCharacters(in: .whitespaces) + "…"
    }
}

public struct AIProviderConfig: Codable, Equatable, Sendable {
    public var provider: AIProviderKind
    public var model: String
    public var customBaseURL: String
    public var systemPrompt: String
    public var temperature: Double
    public var maxTokens: Int

    public init(
        provider: AIProviderKind = .openai,
        model: String? = nil,
        customBaseURL: String = "",
        systemPrompt: String = AIPersona.presets[0].systemPrompt,
        temperature: Double = 0.7,
        maxTokens: Int = 1024
    ) {
        self.provider = provider
        self.model = model ?? provider.suggestedModels.first ?? "gpt-4o-mini"
        self.customBaseURL = customBaseURL
        self.systemPrompt = systemPrompt
        self.temperature = temperature
        self.maxTokens = maxTokens
    }

    public var resolvedEndpointString: String {
        let trimmed = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? provider.defaultBaseURL : trimmed
    }

    public var isReasoningModel: Bool {
        let lower = model.lowercased()
        return lower.hasPrefix("o1") || lower.hasPrefix("o3") || lower.hasPrefix("o4") || lower.contains("/o1") || lower.contains("/o3") || lower.contains("/o4")
    }
}

public enum AIChatError: Error, LocalizedError, Equatable {
    case invalidEndpoint(String)
    case missingAPIKey(String)
    case encodingFailed
    case httpError(statusCode: Int, message: String)

    public var errorDescription: String? {
        switch self {
        case .invalidEndpoint(let raw):
            return "Invalid endpoint URL: \(raw)"
        case .missingAPIKey(let provider):
            return "Missing API key for \(provider). Open settings (key icon) to add it."
        case .encodingFailed:
            return "Failed to encode request payload."
        case .httpError(let code, let message):
            return "HTTP \(code): \(message)"
        }
    }
}

public enum AIChatRequestBuilder {
    public static func buildRequest(
        config: AIProviderConfig,
        apiKey: String,
        messages: [AIChatMessage]
    ) throws -> URLRequest {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if config.provider.requiresAPIKey && trimmedKey.isEmpty {
            throw AIChatError.missingAPIKey(config.provider.displayName)
        }

        let endpoint = config.resolvedEndpointString
        let systemPrompt = config.systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let conversation = messages.filter { $0.role == .user || $0.role == .assistant }
        let clampedTemp = max(0.0, min(2.0, config.temperature))
        let clampedMaxTokens = max(64, min(16384, config.maxTokens))

        switch config.provider {
        case .openai, .openrouter, .groq, .custom:
            guard let url = URL(string: endpoint) else {
                throw AIChatError.invalidEndpoint(endpoint)
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 60
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
            if !trimmedKey.isEmpty {
                request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
            }
            if config.provider == .openrouter {
                request.setValue("NotchPocket", forHTTPHeaderField: "X-Title")
            }

            var payloadMessages: [[String: String]] = []
            if !systemPrompt.isEmpty {
                payloadMessages.append(["role": "system", "content": systemPrompt])
            }
            for msg in conversation {
                payloadMessages.append(["role": msg.role.rawValue, "content": msg.content])
            }

            var body: [String: Any] = [
                "model": config.model,
                "messages": payloadMessages,
                "stream": true
            ]
            if config.isReasoningModel {
                body["max_completion_tokens"] = clampedMaxTokens
            } else {
                body["temperature"] = clampedTemp
                body["max_tokens"] = clampedMaxTokens
            }
            request.httpBody = try encodeJSON(body)
            return request

        case .anthropic:
            guard let url = URL(string: endpoint) else {
                throw AIChatError.invalidEndpoint(endpoint)
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 60
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
            request.setValue(trimmedKey, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

            let payloadMessages = conversation.map { ["role": $0.role.rawValue, "content": $0.content] }
            var body: [String: Any] = [
                "model": config.model,
                "max_tokens": clampedMaxTokens,
                "temperature": min(1.0, clampedTemp),
                "messages": payloadMessages,
                "stream": true
            ]
            if !systemPrompt.isEmpty {
                body["system"] = systemPrompt
            }
            request.httpBody = try encodeJSON(body)
            return request

        case .gemini:
            let base = endpoint.hasSuffix("/") ? String(endpoint.dropLast()) : endpoint
            let modelPath = config.model.hasPrefix("models/") ? config.model : "models/\(config.model)"
            let urlString = "\(base)/\(modelPath):streamGenerateContent?alt=sse&key=\(urlQueryEncode(trimmedKey))"
            guard let url = URL(string: urlString) else {
                throw AIChatError.invalidEndpoint(urlString)
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 60
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let contents: [[String: Any]] = conversation.map { msg in
                [
                    "role": msg.role == .assistant ? "model" : "user",
                    "parts": [["text": msg.content]]
                ]
            }
            var body: [String: Any] = [
                "contents": contents,
                "generationConfig": [
                    "temperature": clampedTemp,
                    "maxOutputTokens": clampedMaxTokens
                ]
            ]
            if !systemPrompt.isEmpty {
                body["systemInstruction"] = ["parts": [["text": systemPrompt]]]
            }
            request.httpBody = try encodeJSON(body)
            return request

        case .ollama:
            guard let url = URL(string: endpoint) else {
                throw AIChatError.invalidEndpoint(endpoint)
            }
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 90
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            var payloadMessages: [[String: String]] = []
            if !systemPrompt.isEmpty {
                payloadMessages.append(["role": "system", "content": systemPrompt])
            }
            for msg in conversation {
                payloadMessages.append(["role": msg.role.rawValue, "content": msg.content])
            }
            let body: [String: Any] = [
                "model": config.model,
                "messages": payloadMessages,
                "stream": true,
                "options": [
                    "temperature": clampedTemp,
                    "num_predict": clampedMaxTokens
                ]
            ]
            request.httpBody = try encodeJSON(body)
            return request
        }
    }

    private static func encodeJSON(_ object: [String: Any]) throws -> Data {
        guard JSONSerialization.isValidJSONObject(object) else {
            throw AIChatError.encodingFailed
        }
        return try JSONSerialization.data(withJSONObject: object)
    }

    private static func urlQueryEncode(_ value: String) -> String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?#")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}

public enum AIChatSSEParser {
    /// Extracts an incremental text delta from one SSE or NDJSON line.
    public static func parseDelta(line: String, provider: AIProviderKind) -> String? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix(":"), !trimmed.hasPrefix("event:") else {
            return nil
        }

        let jsonString: String
        if provider == .ollama {
            jsonString = trimmed
        } else {
            guard trimmed.hasPrefix("data:") else { return nil }
            let payload = trimmed.dropFirst(5).trimmingCharacters(in: .whitespaces)
            if payload == "[DONE]" || payload.isEmpty { return nil }
            jsonString = payload
        }

        guard let data = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        switch provider {
        case .openai, .openrouter, .groq, .custom:
            guard let choices = json["choices"] as? [[String: Any]],
                  let first = choices.first,
                  let delta = first["delta"] as? [String: Any],
                  let content = delta["content"] as? String else {
                return nil
            }
            return content

        case .anthropic:
            guard let type = json["type"] as? String, type == "content_block_delta",
                  let delta = json["delta"] as? [String: Any],
                  let text = delta["text"] as? String else {
                return nil
            }
            return text

        case .gemini:
            guard let candidates = json["candidates"] as? [[String: Any]],
                  let first = candidates.first,
                  let content = first["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]],
                  let text = parts.first?["text"] as? String else {
                return nil
            }
            return text

        case .ollama:
            guard let message = json["message"] as? [String: Any],
                  let content = message["content"] as? String,
                  !content.isEmpty else {
                return nil
            }
            return content
        }
    }
}

public enum AIChatErrorParser {
    /// Extracts a clean, human-readable error message from OpenAI, Anthropic, Gemini (object or array), Groq, OpenRouter, or Ollama error responses.
    public static func parse(statusCode: Int, rawBody: String) -> String {
        let trimmed = rawBody.trimmingCharacters(in: .whitespacesAndNewlines)
        if let data = trimmed.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: data) {
            if let dict = obj as? [String: Any], let msg = extractMessage(from: dict) {
                return "HTTP \(statusCode): \(msg)"
            }
            if let arr = obj as? [[String: Any]], let first = arr.first, let msg = extractMessage(from: first) {
                return "HTTP \(statusCode): \(msg)"
            }
        }
        if trimmed.isEmpty {
            return "HTTP \(statusCode): Request failed."
        }
        let collapsed = trimmed
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return "HTTP \(statusCode): \(String(collapsed.prefix(320)))"
    }

    private static func extractMessage(from dict: [String: Any]) -> String? {
        if let errDict = dict["error"] as? [String: Any] {
            if let msg = errDict["message"] as? String, !msg.isEmpty {
                return msg
            }
            if let status = errDict["status"] as? String, !status.isEmpty {
                return status
            }
        }
        if let errStr = dict["error"] as? String, !errStr.isEmpty {
            return errStr
        }
        if let msg = dict["message"] as? String, !msg.isEmpty {
            return msg
        }
        if let detail = dict["detail"] as? String, !detail.isEmpty {
            return detail
        }
        return nil
    }
}

public enum AIModelsEndpointParser {
    public static func parseModelIDs(data: Data, provider: AIProviderKind) -> [String] {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return []
        }
        switch provider {
        case .gemini:
            guard let models = json["models"] as? [[String: Any]] else { return [] }
            return models.compactMap { entry -> String? in
                guard let name = entry["name"] as? String else { return nil }
                if let methods = entry["supportedGenerationMethods"] as? [String],
                   !methods.contains("generateContent") {
                    return nil
                }
                return name.hasPrefix("models/") ? String(name.dropFirst(7)) : name
            }
        case .ollama:
            guard let models = json["models"] as? [[String: Any]] else { return [] }
            return models.compactMap { $0["name"] as? String }
        case .openai, .openrouter, .groq, .anthropic, .custom:
            guard let items = json["data"] as? [[String: Any]] else { return [] }
            return items.compactMap { $0["id"] as? String }
        }
    }
}

