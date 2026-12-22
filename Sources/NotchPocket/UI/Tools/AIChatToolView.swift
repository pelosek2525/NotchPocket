import AppKit
import SwiftUI
import NotchPocketCore

struct AIChatToolView: View {
    @Bindable var appState: AppState
    @State private var showThreads = false
    @State private var showCustomize = false
    @State private var customModelDraft = ""
    @State private var renamingID: UUID?
    @State private var renameDraft = ""
    @FocusState private var isPromptFocused: Bool

    var body: some View {
        @Bindable var ai = appState.aiChat

        HStack(spacing: 8) {
            if showThreads {
                threadsSidebar(ai: ai)
                    .frame(width: 152)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            VStack(spacing: 7) {
                headerBar(ai: ai)

                if showCustomize {
                    customizeDrawer(ai: ai)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                if let error = ai.errorMessage {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10.5))
                            .foregroundStyle(Color(hex: "#FF453A"))
                        Text(error)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Color(hex: "#FF453A"))
                            .lineLimit(2)
                        Spacer()
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: "#FF453A").opacity(0.12)))
                }

                // Messages area
                if ai.messages.isEmpty {
                    emptyState(ai: ai)
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 8) {
                                ForEach(ai.messages) { message in
                                    let isLastAssistant = (message.id == ai.messages.last?.id && message.role == .assistant)
                                    chatBubble(message, ai: ai, showRegenerate: isLastAssistant && !ai.isStreaming)
                                        .id(message.id)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .onChange(of: ai.messages.last?.content) { _, _ in
                            if let lastID = ai.messages.last?.id {
                                proxy.scrollTo(lastID, anchor: .bottom)
                            }
                        }
                    }
                }

                composerBar(ai: ai)
            }
        }
        .padding(.horizontal, 14)
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: showThreads)
        .animation(.spring(response: 0.26, dampingFraction: 0.86), value: showCustomize)
        .onAppear {
            customModelDraft = ai.currentModel
            if !ai.hasSavedKey {
                showCustomize = true
            }
        }
    }

    private func threadsSidebar(ai: AIChatService) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text("Chats")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    ai.newThread()
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(.plain)
                .help("New chat")
            }

            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(ai.threads) { thread in
                        let selected = (thread.id == ai.activeThreadID)
                        if renamingID == thread.id {
                            TextField("Chat title", text: $renameDraft)
                                .textFieldStyle(.plain)
                                .font(.system(size: 11))
                                .foregroundStyle(.white)
                                .padding(6)
                                .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.12)))
                                .onSubmit {
                                    ai.renameThread(thread.id, title: renameDraft)
                                    renamingID = nil
                                }
                        } else {
                            HStack(spacing: 5) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(thread.title)
                                        .font(.system(size: 11, weight: selected ? .semibold : .medium))
                                        .foregroundStyle(selected ? .white : NotchTheme.secondaryText)
                                        .lineLimit(1)
                                    Text("\(thread.messages.count) msgs")
                                        .font(.system(size: 9))
                                        .foregroundStyle(NotchTheme.tertiaryText)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(selected ? Color(hex: ai.selectedProvider.accentHex).opacity(0.20) : Color.white.opacity(0.03))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(selected ? Color(hex: ai.selectedProvider.accentHex).opacity(0.42) : Color.clear, lineWidth: 0.6)
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                ai.selectThread(thread.id)
                            }
                            .contextMenu {
                                Button("Rename") {
                                    renameDraft = thread.title
                                    renamingID = thread.id
                                }
                                Button("Delete", role: .destructive) {
                                    ai.deleteThread(thread.id)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.white.opacity(0.038)))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(NotchTheme.specularStroke, lineWidth: 0.6))
    }

    private func headerBar(ai: AIChatService) -> some View {
        HStack(spacing: 5) {
            Button {
                showThreads.toggle()
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(showThreads ? .white : NotchTheme.secondaryText)
                    .frame(width: 26, height: 24)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(showThreads ? 0.14 : 0.06)))
            }
            .buttonStyle(.plain)
            .help("Toggle chat threads")

            // Provider picker
            Menu {
                ForEach(AIProviderKind.allCases) { provider in
                    Button {
                        ai.selectedProvider = provider
                        customModelDraft = ai.currentModel
                    } label: {
                        HStack {
                            Text(provider.displayName)
                            if ai.selectedProvider == provider {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 5) {
                    Circle()
                        .fill(Color(hex: ai.selectedProvider.accentHex))
                        .frame(width: 6.5, height: 6.5)
                    Text(ai.selectedProvider.displayName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5))
                        .foregroundStyle(NotchTheme.tertiaryText)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(Color.white.opacity(0.065)))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            // Model picker
            Menu {
                ForEach(ai.selectedProvider.suggestedModels, id: \.self) { model in
                    Button(model) {
                        ai.currentModel = model
                        customModelDraft = model
                    }
                }
            } label: {
                HStack(spacing: 3) {
                    Text(ai.currentModel)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(NotchTheme.secondaryText)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8))
                        .foregroundStyle(NotchTheme.tertiaryText)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(Color.white.opacity(0.05)))
            }
            .menuStyle(.borderlessButton)

            // Persona picker
            Menu {
                ForEach(AIPersona.presets) { persona in
                    Button {
                        ai.selectedPersonaID = persona.id
                        if persona.id == "custom" { showCustomize = true }
                    } label: {
                        HStack {
                            Image(systemName: persona.symbolName)
                            Text(persona.name)
                            if ai.selectedPersonaID == persona.id {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: ai.activePersona.symbolName)
                        .font(.system(size: 9.5))
                    Text(ai.activePersona.name)
                        .font(.system(size: 10, weight: .medium))
                }
                .foregroundStyle(NotchTheme.primaryText)
                .padding(.horizontal, 7)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(Color.white.opacity(0.06)))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Spacer(minLength: 2)

            Button {
                customModelDraft = ai.currentModel
                showCustomize.toggle()
            } label: {
                HStack(spacing: 3.5) {
                    Image(systemName: ai.hasSavedKey ? "slider.horizontal.3" : "key.fill")
                        .font(.system(size: 9.5))
                    Text(ai.hasSavedKey ? "Tune" : "Key")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(ai.hasSavedKey ? NotchTheme.primaryText : Color(hex: "#FF9F0A"))
                .padding(.horizontal, 8)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(ai.hasSavedKey ? Color.white.opacity(showCustomize ? 0.16 : 0.06) : Color(hex: "#FF9F0A").opacity(0.16)))
            }
            .buttonStyle(.plain)

            Button {
                ai.newThread()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(Color.white.opacity(0.07)))
            }
            .buttonStyle(.plain)
            .help("New chat thread")
        }
    }

    private func customizeDrawer(ai: AIChatService) -> some View {
        @Bindable var bindAI = ai
        return CraftedSurface(padding: 10, cornerRadius: 12) {
            VStack(spacing: 7) {
                if ai.selectedProvider.requiresAPIKey {
                    HStack(spacing: 6) {
                        SecureField("API Key (\(ai.selectedProvider.apiKeyHint))", text: $bindAI.apiKeyDraft)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.06)))
                            .onTapGesture { appState.onRequestFocus?() }
                        Button("Save Key") {
                            ai.saveAPIKey()
                            appState.showToast("Saved in Keychain")
                        }
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color(hex: "#30D158").opacity(0.8)))
                        .buttonStyle(.plain)
                    }
                } else {
                    Text("Ollama runs locally — ensure `ollama serve` is active.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(NotchTheme.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack(spacing: 6) {
                    TextField("Custom model ID", text: $customModelDraft)
                        .textFieldStyle(.plain)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.06)))
                        .onChange(of: customModelDraft) { _, newValue in
                            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty { ai.currentModel = trimmed }
                        }
                    TextField("Custom Endpoint URL (optional)", text: Binding(
                        get: { ai.currentBaseURL },
                        set: { ai.currentBaseURL = $0 }
                    ))
                    .textFieldStyle(.plain)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(5)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.06)))
                }

                HStack(spacing: 10) {
                    Text(String(format: "Temp %.1f", ai.temperature))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(NotchTheme.secondaryText)
                        .frame(width: 58, alignment: .leading)
                    CraftedSlider(value: $bindAI.temperature, range: 0.0...1.5, tint: Color(hex: ai.selectedProvider.accentHex), height: 7)
                    CraftedSegmentedControl(
                        options: [(512, "512"), (1024, "1K"), (2048, "2K"), (4096, "4K")],
                        selection: $bindAI.maxTokens,
                        accent: Color.white.opacity(0.20)
                    )
                }

                TextField("Custom system prompt (active when Persona = Custom)…", text: $bindAI.customSystemPrompt)
                    .textFieldStyle(.plain)
                    .font(.system(size: 10.5))
                    .foregroundStyle(NotchTheme.primaryText)
                    .padding(5)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.05)))
                    .onChange(of: bindAI.customSystemPrompt) { _, _ in
                        if ai.selectedPersonaID != "custom" {
                            ai.selectedPersonaID = "custom"
                        }
                    }
            }
        }
    }

    private func emptyState(ai: AIChatService) -> some View {
        VStack(spacing: 9) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Color(hex: ai.selectedProvider.accentHex).opacity(0.16))
                    .frame(width: 44, height: 44)
                Image(systemName: ai.activePersona.symbolName)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Color(hex: ai.selectedProvider.accentHex))
            }
            Text("\(ai.selectedProvider.displayName) · \(ai.activePersona.name)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
            Text("Fast streaming chat with saved threads, personas, and full ⌘C / ⌘V support.")
                .font(.system(size: 10.5))
                .foregroundStyle(NotchTheme.tertiaryText)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 340)

            HStack(spacing: 6) {
                quickChip("Summarize clipboard") {
                    if let clip = appState.clipboard.latestText() {
                        appState.askAI(prompt: "Summarize this concisely in bullet points:\n\n\(clip)")
                    } else {
                        appState.showToast("Clipboard has no text")
                    }
                }
                quickChip("Fix grammar") {
                    if let clip = appState.clipboard.latestText() {
                        appState.askAI(prompt: "Fix grammar and keep the same language:\n\n\(clip)")
                    } else {
                        ai.inputText = "Fix grammar: "
                        appState.onRequestFocus?()
                        isPromptFocused = true
                    }
                }
                quickChip("CZ ↔ EN") {
                    if let clip = appState.clipboard.latestText() {
                        ai.selectedPersonaID = "translator"
                        appState.askAI(prompt: clip)
                    } else {
                        ai.selectedPersonaID = "translator"
                        appState.onRequestFocus?()
                        isPromptFocused = true
                    }
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func composerBar(ai: AIChatService) -> some View {
        @Bindable var bindAI = ai
        return HStack(spacing: 6) {
            Button {
                if let clip = appState.clipboard.latestText() {
                    let sep = ai.inputText.isEmpty ? "" : "\n\n"
                    ai.inputText += sep + clip
                    appState.showToast("Clipboard attached")
                } else {
                    appState.showToast("Clipboard empty")
                }
            } label: {
                Image(systemName: "paperclip")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(NotchTheme.secondaryText)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(Color.white.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("Attach latest clipboard text")

            TextField("Ask \(ai.selectedProvider.displayName)…", text: $bindAI.inputText)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(.white)
                .focused($isPromptFocused)
                .onTapGesture { appState.onRequestFocus?() }
                .onSubmit {
                    Task { await ai.sendCurrentMessage() }
                }

            if ai.isStreaming {
                Button {
                    ai.cancelStreaming()
                } label: {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(Color(hex: "#FF453A")))
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    Task { await ai.sendCurrentMessage() }
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(Color(hex: ai.selectedProvider.accentHex)))
                }
                .buttonStyle(.plain)
                .disabled(ai.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5.5)
        .background(Capsule(style: .continuous).fill(Color.white.opacity(0.06)))
        .overlay(Capsule(style: .continuous).strokeBorder(NotchTheme.specularStroke, lineWidth: 0.6))
    }

    private func quickChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(NotchTheme.primaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.white.opacity(0.06)))
                .overlay(Capsule().strokeBorder(NotchTheme.specularStroke, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }

    private func chatBubble(_ message: AIChatMessage, ai: AIChatService, showRegenerate: Bool) -> some View {
        let isUser = (message.role == .user)
        return HStack {
            if isUser { Spacer(minLength: 44) }
            VStack(alignment: .leading, spacing: 6) {
                if isUser {
                    Text(message.content)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white)
                        .textSelection(.enabled)
                } else if message.content.isEmpty {
                    Text("Thinking…")
                        .font(.system(size: 11.5))
                        .foregroundStyle(NotchTheme.tertiaryText)
                } else {
                    MarkdownMessageView(text: message.content) { code in
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(code, forType: .string)
                        appState.showToast("Code copied")
                    }
                }

                if !isUser && !message.content.isEmpty {
                    HStack(spacing: 10) {
                        Spacer()
                        if showRegenerate {
                            Button {
                                Task { await ai.regenerateLastReply() }
                            } label: {
                                Label("Retry", systemImage: "arrow.clockwise")
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(NotchTheme.tertiaryText)
                            }
                            .buttonStyle(.plain)
                        }
                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(message.content, forType: .string)
                            appState.showToast("Copied reply")
                        } label: {
                            Label("Copy", systemImage: "doc.on.doc")
                                .font(.system(size: 9.5))
                                .foregroundStyle(NotchTheme.tertiaryText)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(isUser ? Color(hex: ai.selectedProvider.accentHex).opacity(0.24) : Color.white.opacity(0.055))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(NotchTheme.specularStroke, lineWidth: 0.5)
            )
            if !isUser { Spacer(minLength: 36) }
        }
    }
}

private struct MarkdownMessageView: View {
    let text: String
    let onCopyCode: (String) -> Void

    var body: some View {
        let blocks = Self.parseBlocks(text)
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case .prose(let content):
                    if let attr = try? AttributedString(
                        markdown: content,
                        options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
                    ) {
                        Text(attr)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.94))
                            .textSelection(.enabled)
                    } else {
                        Text(content)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.white.opacity(0.94))
                            .textSelection(.enabled)
                    }
                case .code(let language, let code):
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text(language.isEmpty ? "code" : language)
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .foregroundStyle(NotchTheme.tertiaryText)
                            Spacer()
                            Button {
                                onCopyCode(code)
                            } label: {
                                Label("Copy", systemImage: "doc.on.doc")
                                    .font(.system(size: 9, weight: .medium))
                                    .foregroundStyle(NotchTheme.secondaryText)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.06))

                        ScrollView(.horizontal, showsIndicators: false) {
                            Text(code)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(Color(hex: "#E5E7EB"))
                                .textSelection(.enabled)
                                .padding(8)
                        }
                    }
                    .background(Color.black.opacity(0.55))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 0.5))
                }
            }
        }
    }

    private enum Block {
        case prose(String)
        case code(language: String, content: String)
    }

    private static func parseBlocks(_ raw: String) -> [Block] {
        var blocks: [Block] = []
        let lines = raw.components(separatedBy: "\n")
        var inCode = false
        var codeLang = ""
        var buffer: [String] = []

        for line in lines {
            if line.hasPrefix("```") {
                if inCode {
                    blocks.append(.code(language: codeLang, content: buffer.joined(separator: "\n")))
                    buffer.removeAll()
                    codeLang = ""
                    inCode = false
                } else {
                    let proseText = buffer.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                    if !proseText.isEmpty { blocks.append(.prose(proseText)) }
                    buffer.removeAll()
                    codeLang = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                    inCode = true
                }
            } else {
                buffer.append(line)
            }
        }

        let remaining = buffer.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        if !remaining.isEmpty {
            blocks.append(inCode ? .code(language: codeLang, content: remaining) : .prose(remaining))
        }
        return blocks
    }
}
