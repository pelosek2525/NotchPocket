import Foundation
import Observation
import NotchPocketCore

private struct PersistedAIConfig: Codable {
    var provider: AIProviderKind
    var modelsByProvider: [String: String]
    var baseURLsByProvider: [String: String]
    var systemPrompt: String
}

@MainActor
@Observable
final class AIChatService {
    private let configFile = "ai_config.json"
    private let maxMessages = 30

    var selectedProvider: AIProviderKind = .openai {
        didSet {
            apiKeyDraft = KeychainHelper.loadAPIKey(for: selectedProvider.rawValue)
            persistConfig()
        }
    }
    var modelsByProvider: [String: String] = [:] { didSet { persistConfig() } }
    var baseURLsByProvider: [String: String] = [:] { didSet { persistConfig() } }
    var systemPrompt: String = "You are a concise, helpful assistant living inside the MacBook notch. Answer briefly and clearly." {
        didSet { persistConfig() }
    }

    var apiKeyDraft: String = ""
    var messages: [AIChatMessage] = []
    var inputText: String = ""
    var isStreaming = false
    var errorMessage: String?

    private var streamTask: Task<Void, Never>?

    init() {
        if let saved = AppStorageDirectory.load(PersistedAIConfig.self, from: configFile) {
            selectedProvider = saved.provider
            modelsByProvider = saved.modelsByProvider
            baseURLsByProvider = saved.baseURLsByProvider
            systemPrompt = saved.systemPrompt
        }
        apiKeyDraft = KeychainHelper.loadAPIKey(for: selectedProvider.rawValue)
    }

    var currentModel: String {
        get {
            modelsByProvider[selectedProvider.rawValue] ?? selectedProvider.suggestedModels.first ?? "gpt-4o-mini"
        }
        set {
            modelsByProvider[selectedProvider.rawValue] = newValue
        }
    }

    var currentBaseURL: String {
        get {
            baseURLsByProvider[selectedProvider.rawValue] ?? ""
        }
        set {
            baseURLsByProvider[selectedProvider.rawValue] = newValue
        }
    }

    var hasSavedKey: Bool {
        !selectedProvider.requiresAPIKey || !KeychainHelper.loadAPIKey(for: selectedProvider.rawValue).isEmpty
    }

    func saveAPIKey() {
        KeychainHelper.saveAPIKey(apiKeyDraft, for: selectedProvider.rawValue)
        errorMessage = nil
    }

    func clearChat() {
        cancelStreaming()
        messages.removeAll()
        errorMessage = nil
    }

    func cancelStreaming() {
        streamTask?.cancel()
        streamTask = nil
        isStreaming = false
    }

    func sendCurrentMessage() async {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isStreaming else { return }

        errorMessage = nil
        inputText = ""
        let userMessage = AIChatMessage(role: .user, content: prompt)
        messages.append(userMessage)
        trimHistory()

        let assistantID = UUID()
        messages.append(AIChatMessage(id: assistantID, role: .assistant, content: ""))

        let config = AIProviderConfig(
            provider: selectedProvider,
            model: currentModel,
            customBaseURL: currentBaseURL,
            systemPrompt: systemPrompt
        )
        let apiKey = KeychainHelper.loadAPIKey(for: selectedProvider.rawValue)
        let requestMessages = Array(messages.dropLast()) // exclude empty assistant placeholder

        let request: URLRequest
        do {
            request = try AIChatRequestBuilder.buildRequest(config: config, apiKey: apiKey, messages: requestMessages)
        } catch {
            errorMessage = error.localizedDescription
            messages.removeAll { $0.id == assistantID }
            return
        }

        isStreaming = true
        let provider = selectedProvider

        streamTask = Task { @MainActor in
            defer {
                self.isStreaming = false
                self.streamTask = nil
            }
            do {
                let (bytes, response) = try await URLSession.shared.bytes(for: request)
                if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                    var bodyData = Data()
                    for try await byte in bytes {
                        bodyData.append(byte)
                        if bodyData.count > 1024 { break }
                    }
                    let msg = String(data: bodyData, encoding: .utf8) ?? "Request failed"
                    throw AIChatError.httpError(statusCode: http.statusCode, message: String(msg.prefix(240)))
                }

                for try await line in bytes.lines {
                    if Task.isCancelled { break }
                    if let delta = AIChatSSEParser.parseDelta(line: line, provider: provider),
                       let idx = self.messages.firstIndex(where: { $0.id == assistantID }) {
                        self.messages[idx].content.append(delta)
                    }
                }

                if let idx = self.messages.firstIndex(where: { $0.id == assistantID }),
                   self.messages[idx].content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    self.messages.remove(at: idx)
                    if !Task.isCancelled {
                        self.errorMessage = "Empty response received from \(provider.displayName)."
                    }
                }
            } catch is CancellationError {
                // User stopped streaming
            } catch {
                self.errorMessage = error.localizedDescription
                if let idx = self.messages.firstIndex(where: { $0.id == assistantID }),
                   self.messages[idx].content.isEmpty {
                    self.messages.remove(at: idx)
                }
            }
        }
    }

    private func trimHistory() {
        if messages.count > maxMessages {
            messages = Array(messages.suffix(maxMessages))
        }
    }

    private func persistConfig() {
        let payload = PersistedAIConfig(
            provider: selectedProvider,
            modelsByProvider: modelsByProvider,
            baseURLsByProvider: baseURLsByProvider,
            systemPrompt: systemPrompt
        )
        AppStorageDirectory.save(payload, to: configFile)
    }
}
