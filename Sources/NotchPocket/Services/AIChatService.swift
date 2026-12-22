import Foundation
import Observation
import NotchPocketCore

private struct PersistedAIConfig: Codable {
    var provider: AIProviderKind
    var modelsByProvider: [String: String]
    var customModelsByProvider: [String: [String]]?
    var baseURLsByProvider: [String: String]
    var selectedPersonaID: String?
    var customSystemPrompt: String?
    var temperature: Double?
    var maxTokens: Int?
    var systemPrompt: String?
}

@MainActor
@Observable
final class AIChatService {
    private let configFile = "ai_config.json"
    private let threadsFile = "ai_threads.json"
    private let maxThreads = 40
    private let maxMessagesPerThread = 60

    var selectedProvider: AIProviderKind = .openai {
        didSet {
            apiKeyDraft = KeychainHelper.loadAPIKey(for: selectedProvider.rawValue)
            errorMessage = nil
            persistConfig()
        }
    }
    var modelsByProvider: [String: String] = [:] { didSet { persistConfig() } }
    var customModelsByProvider: [String: [String]] = [:] { didSet { persistConfig() } }
    var baseURLsByProvider: [String: String] = [:] { didSet { persistConfig() } }
    var selectedPersonaID: String = "concise" { didSet { persistConfig() } }
    var customSystemPrompt: String = AIPersona.presets[0].systemPrompt { didSet { persistConfig() } }
    var temperature: Double = 0.7 { didSet { persistConfig() } }
    var maxTokens: Int = 1024 { didSet { persistConfig() } }

    var apiKeyDraft: String = ""
    var threads: [AIChatThread] = []
    var activeThreadID: UUID?
    var inputText: String = ""
    var isStreaming = false
    var isFetchingModels = false
    var modelsFetchStatus: String?
    var errorMessage: String?

    private var streamTask: Task<Void, Never>?

    init() {
        if let saved = AppStorageDirectory.load(PersistedAIConfig.self, from: configFile) {
            selectedProvider = saved.provider
            modelsByProvider = saved.modelsByProvider
            customModelsByProvider = saved.customModelsByProvider ?? [:]
            baseURLsByProvider = saved.baseURLsByProvider
            selectedPersonaID = saved.selectedPersonaID ?? "concise"
            customSystemPrompt = saved.customSystemPrompt ?? saved.systemPrompt ?? AIPersona.presets[0].systemPrompt
            temperature = saved.temperature ?? 0.7
            maxTokens = saved.maxTokens ?? 1024
        }
        if let savedThreads = AppStorageDirectory.load([AIChatThread].self, from: threadsFile), !savedThreads.isEmpty {
            threads = savedThreads.sorted { $0.updatedAt > $1.updatedAt }
            activeThreadID = threads.first?.id
        } else {
            let initial = AIChatThread(title: "New Chat", providerRaw: selectedProvider.rawValue, model: currentModel, personaID: selectedPersonaID)
            threads = [initial]
            activeThreadID = initial.id
        }
        apiKeyDraft = KeychainHelper.loadAPIKey(for: selectedProvider.rawValue)
    }

    var activeThreadIndex: Int? {
        guard let id = activeThreadID else { return threads.indices.first }
        return threads.firstIndex { $0.id == id }
    }

    var activeThread: AIChatThread? {
        guard let idx = activeThreadIndex else { return nil }
        return threads[idx]
    }

    var messages: [AIChatMessage] {
        activeThread?.messages ?? []
    }

    var activePersona: AIPersona {
        AIPersona.preset(id: selectedPersonaID)
    }

    var resolvedSystemPrompt: String {
        if selectedPersonaID == "custom" {
            return customSystemPrompt
        }
        return activePersona.systemPrompt
    }

    var currentModel: String {
        get {
            modelsByProvider[selectedProvider.rawValue]
                ?? availableModels(for: selectedProvider).first
                ?? "gpt-4.1-mini"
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

    /// Merges permanently saved custom models + built-in suggested models (deduplicated, preserving order).
    func availableModels(for provider: AIProviderKind) -> [String] {
        let custom = customModelsByProvider[provider.rawValue] ?? []
        var seen = Set<String>()
        var combined: [String] = []
        for id in custom + provider.suggestedModels {
            let clean = id.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty && seen.insert(clean).inserted {
                combined.append(clean)
            }
        }
        if let selected = modelsByProvider[provider.rawValue], !selected.isEmpty, seen.insert(selected).inserted {
            combined.insert(selected, at: 0)
        }
        return combined
    }

    func customModels(for provider: AIProviderKind) -> [String] {
        customModelsByProvider[provider.rawValue] ?? []
    }

    func addCustomModel(_ modelID: String) {
        let clean = modelID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        var list = customModelsByProvider[selectedProvider.rawValue] ?? []
        list.removeAll { $0 == clean }
        list.insert(clean, at: 0)
        customModelsByProvider[selectedProvider.rawValue] = list
        currentModel = clean
        modelsFetchStatus = "Saved \(clean)"
    }

    func removeCustomModel(_ modelID: String) {
        var list = customModelsByProvider[selectedProvider.rawValue] ?? []
        list.removeAll { $0 == modelID }
        customModelsByProvider[selectedProvider.rawValue] = list
        if currentModel == modelID {
            currentModel = availableModels(for: selectedProvider).first ?? ""
        }
    }

    func fetchLiveModels() async {
        guard !isFetchingModels else { return }
        let provider = selectedProvider
        let apiKey = KeychainHelper.loadAPIKey(for: provider.rawValue)
        if provider.requiresAPIKey && apiKey.isEmpty {
            modelsFetchStatus = "Save an API key first."
            return
        }

        let urlString: String
        switch provider {
        case .openai: urlString = "https://api.openai.com/v1/models"
        case .openrouter: urlString = "https://openrouter.ai/api/v1/models"
        case .groq: urlString = "https://api.groq.com/openai/v1/models"
        case .anthropic: urlString = "https://api.anthropic.com/v1/models"
        case .gemini:
            let encoded = apiKey.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? apiKey
            urlString = "https://generativelanguage.googleapis.com/v1beta/models?key=\(encoded)"
        case .ollama: urlString = "http://localhost:11434/api/tags"
        case .custom:
            let base = currentBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            if base.hasSuffix("/chat/completions") {
                urlString = String(base.dropLast("/chat/completions".count)) + "/models"
            } else {
                modelsFetchStatus = "Add model ID manually for Custom API."
                return
            }
        }
        guard let url = URL(string: urlString) else {
            modelsFetchStatus = "Invalid models URL."
            return
        }

        isFetchingModels = true
        modelsFetchStatus = "Fetching…"
        defer { isFetchingModels = false }

        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        if provider == .anthropic {
            req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
            req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        } else if provider != .gemini && provider != .ollama && !apiKey.isEmpty {
            req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                let raw = String(data: data, encoding: .utf8) ?? ""
                modelsFetchStatus = AIChatErrorParser.parse(statusCode: http.statusCode, rawBody: raw)
                return
            }
            let parsed = AIModelsEndpointParser.parseModelIDs(data: data, provider: provider)
            guard !parsed.isEmpty else {
                modelsFetchStatus = "No compatible models returned."
                return
            }
            // Merge top fetched models ahead of defaults without losing user's manual entries
            let existing = customModelsByProvider[provider.rawValue] ?? []
            var seen = Set<String>()
            var merged: [String] = []
            for id in existing + parsed.prefix(25) {
                if seen.insert(id).inserted {
                    merged.append(id)
                }
            }
            customModelsByProvider[provider.rawValue] = merged
            modelsFetchStatus = "Loaded \(parsed.count) model(s)"
        } catch {
            modelsFetchStatus = error.localizedDescription
        }
    }

    func saveAPIKey() {
        KeychainHelper.saveAPIKey(apiKeyDraft, for: selectedProvider.rawValue)
        errorMessage = nil
    }

    func newThread() {
        cancelStreaming()
        if let idx = activeThreadIndex, threads[idx].messages.isEmpty {
            errorMessage = nil
            return
        }
        let thread = AIChatThread(
            title: "New Chat",
            providerRaw: selectedProvider.rawValue,
            model: currentModel,
            personaID: selectedPersonaID
        )
        threads.insert(thread, at: 0)
        activeThreadID = thread.id
        trimThreads()
        errorMessage = nil
        persistThreads()
    }

    func selectThread(_ id: UUID) {
        guard let thread = threads.first(where: { $0.id == id }) else { return }
        cancelStreaming()
        activeThreadID = id
        errorMessage = nil
        if let pRaw = thread.personaID {
            selectedPersonaID = pRaw
        }
    }

    func renameThread(_ id: UUID, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = threads.firstIndex(where: { $0.id == id }) else { return }
        threads[idx].title = trimmed
        threads[idx].updatedAt = Date()
        persistThreads()
    }

    func deleteThread(_ id: UUID) {
        if activeThreadID == id {
            cancelStreaming()
        }
        threads.removeAll { $0.id == id }
        if threads.isEmpty {
            let fresh = AIChatThread(title: "New Chat", providerRaw: selectedProvider.rawValue, model: currentModel, personaID: selectedPersonaID)
            threads = [fresh]
        }
        if activeThreadID == id || activeThreadID == nil || !threads.contains(where: { $0.id == activeThreadID }) {
            activeThreadID = threads.first?.id
        }
        persistThreads()
    }

    func cancelStreaming() {
        streamTask?.cancel()
        streamTask = nil
        isStreaming = false
    }

    func sendCurrentMessage() async {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isStreaming else { return }

        ensureActiveThread()
        guard let threadIdx = activeThreadIndex else { return }
        let threadID = threads[threadIdx].id

        errorMessage = nil
        inputText = ""

        if threads[threadIdx].messages.isEmpty && threads[threadIdx].title == "New Chat" {
            threads[threadIdx].title = AIChatThread.autoTitle(from: prompt)
        }
        threads[threadIdx].providerRaw = selectedProvider.rawValue
        threads[threadIdx].model = currentModel
        threads[threadIdx].personaID = selectedPersonaID
        threads[threadIdx].updatedAt = Date()
        threads[threadIdx].messages.append(AIChatMessage(role: .user, content: prompt))
        trimMessages(inThreadAt: threadIdx)

        let moved = threads.remove(at: threadIdx)
        threads.insert(moved, at: 0)
        persistThreads()

        await streamReply(forThreadID: threadID)
    }

    func regenerateLastReply() async {
        guard !isStreaming, let idx = activeThreadIndex else { return }
        let threadID = threads[idx].id
        if threads[idx].messages.last?.role == .assistant {
            threads[idx].messages.removeLast()
        }
        guard threads[idx].messages.last?.role == .user else { return }
        errorMessage = nil
        threads[idx].updatedAt = Date()
        persistThreads()
        await streamReply(forThreadID: threadID)
    }

    private func streamReply(forThreadID threadID: UUID) async {
        guard let tIdx = threads.firstIndex(where: { $0.id == threadID }) else { return }
        let assistantID = UUID()
        let requestMessages = threads[tIdx].messages
        threads[tIdx].messages.append(AIChatMessage(id: assistantID, role: .assistant, content: ""))

        let config = AIProviderConfig(
            provider: selectedProvider,
            model: currentModel,
            customBaseURL: currentBaseURL,
            systemPrompt: resolvedSystemPrompt,
            temperature: temperature,
            maxTokens: maxTokens
        )
        let apiKey = KeychainHelper.loadAPIKey(for: selectedProvider.rawValue)

        let request: URLRequest
        do {
            request = try AIChatRequestBuilder.buildRequest(config: config, apiKey: apiKey, messages: requestMessages)
        } catch {
            errorMessage = error.localizedDescription
            if let idx = threads.firstIndex(where: { $0.id == threadID }) {
                threads[idx].messages.removeAll { $0.id == assistantID }
            }
            return
        }

        isStreaming = true
        let provider = selectedProvider

        streamTask = Task { @MainActor in
            defer {
                self.isStreaming = false
                self.streamTask = nil
                self.persistThreads()
            }
            do {
                let (bytes, response) = try await URLSession.shared.bytes(for: request)
                if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                    var bodyData = Data()
                    for try await byte in bytes {
                        bodyData.append(byte)
                        if bodyData.count > 8192 { break }
                    }
                    let rawBody = String(data: bodyData, encoding: .utf8) ?? ""
                    let cleanMessage = AIChatErrorParser.parse(statusCode: http.statusCode, rawBody: rawBody)
                    self.errorMessage = cleanMessage
                    if let ti = self.threads.firstIndex(where: { $0.id == threadID }),
                       let mi = self.threads[ti].messages.firstIndex(where: { $0.id == assistantID }) {
                        self.threads[ti].messages.remove(at: mi)
                    }
                    return
                }

                for try await line in bytes.lines {
                    if Task.isCancelled { break }
                    if let delta = AIChatSSEParser.parseDelta(line: line, provider: provider),
                       let ti = self.threads.firstIndex(where: { $0.id == threadID }),
                       let mi = self.threads[ti].messages.firstIndex(where: { $0.id == assistantID }) {
                        self.threads[ti].messages[mi].content.append(delta)
                    }
                }

                if let ti = self.threads.firstIndex(where: { $0.id == threadID }),
                   let mi = self.threads[ti].messages.firstIndex(where: { $0.id == assistantID }),
                   self.threads[ti].messages[mi].content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    self.threads[ti].messages.remove(at: mi)
                    if !Task.isCancelled {
                        self.errorMessage = "Empty response from \(provider.displayName) (\(config.model))."
                    }
                }
            } catch is CancellationError {
                // Stopped by user
            } catch {
                self.errorMessage = error.localizedDescription
                if let ti = self.threads.firstIndex(where: { $0.id == threadID }),
                   let mi = self.threads[ti].messages.firstIndex(where: { $0.id == assistantID }),
                   self.threads[ti].messages[mi].content.isEmpty {
                    self.threads[ti].messages.remove(at: mi)
                }
            }
        }
    }

    private func ensureActiveThread() {
        if activeThreadID == nil || !threads.contains(where: { $0.id == activeThreadID }) {
            let fresh = AIChatThread(title: "New Chat", providerRaw: selectedProvider.rawValue, model: currentModel, personaID: selectedPersonaID)
            threads.insert(fresh, at: 0)
            activeThreadID = fresh.id
        }
    }

    private func trimMessages(inThreadAt index: Int) {
        if threads[index].messages.count > maxMessagesPerThread {
            threads[index].messages = Array(threads[index].messages.suffix(maxMessagesPerThread))
        }
    }

    private func trimThreads() {
        if threads.count > maxThreads {
            threads = Array(threads.prefix(maxThreads))
        }
    }

    private func persistConfig() {
        let payload = PersistedAIConfig(
            provider: selectedProvider,
            modelsByProvider: modelsByProvider,
            customModelsByProvider: customModelsByProvider,
            baseURLsByProvider: baseURLsByProvider,
            selectedPersonaID: selectedPersonaID,
            customSystemPrompt: customSystemPrompt,
            temperature: temperature,
            maxTokens: maxTokens,
            systemPrompt: nil
        )
        AppStorageDirectory.save(payload, to: configFile)
    }

    private func persistThreads() {
        AppStorageDirectory.save(threads, to: threadsFile)
    }
}
