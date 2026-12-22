import AppKit
import SwiftUI
import NotchPocketCore

struct AIChatToolView: View {
    @Bindable var appState: AppState
    @Environment(\.notchPalette) private var palette
    @State private var showThreads = false
    @State private var showSetup = false
    @State private var newModelInput = ""
    @State private var renamingID: UUID?
    @State private var renameDraft = ""
    @FocusState private var isPromptFocused: Bool

    var body: some View {
        @Bindable var ai = appState.aiChat

        HStack(spacing: 8) {
            if showThreads {
                threadsSidebar(ai: ai)
                    .frame(width: 148)
                    .transition(.opacity)
            }

            VStack(spacing: 7) {
                headerBar(ai: ai)

                if showSetup {
                    setupDrawer(ai: ai)
                        .transition(.opacity)
                }

                if let error = ai.errorMessage {
                    errorBanner(error, ai: ai)
                }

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
        .padding(.horizontal, 15)
        .animation(.easeOut(duration: 0.14), value: showThreads)
        .animation(.easeOut(duration: 0.14), value: showSetup)
        .onAppear {
            if !ai.hasSavedKey {
                showSetup = true
            }
        }
    }

    // Minimal 3-part header: Threads+New | Single Model Pill (no double chevron!) | Single Settings button
    private func headerBar(ai: AIChatService) -> some View {
        HStack(spacing: 6) {
            Button {
                showThreads.toggle()
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(showThreads ? palette.accent : NotchTheme.secondaryText)
                    .frame(width: 26, height: 24)
                    .background(RoundedRectangle(cornerRadius: 7).fill(showThreads ? palette.accent.opacity(0.20) : Color.clear))
            }
            .buttonStyle(.plain)
            .help("Saved chats")

            Button {
                ai.newThread()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(NotchTheme.secondaryText)
                    .frame(width: 26, height: 24)
            }
            .buttonStyle(.plain)
            .help("New chat")

            Spacer(minLength: 4)

            // Single unified provider + model picker pill with single clean chevron
            Menu {
                Section("Models · \(ai.selectedProvider.displayName)") {
                    ForEach(ai.availableModels(for: ai.selectedProvider), id: \.self) { model in
                        Button {
                            ai.currentModel = model
                        } label: {
                            HStack {
                                Text(model)
                                if ai.currentModel == model {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }
                Divider()
                Section("Switch Provider") {
                    ForEach(AIProviderKind.allCases) { provider in
                        Button {
                            ai.selectedProvider = provider
                            if !ai.hasSavedKey { showSetup = true }
                        } label: {
                            HStack {
                                Text(provider.displayName)
                                if ai.selectedProvider == provider {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }
                Divider()
                Button("Manage Models & API Key…") {
                    showSetup = true
                }
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color(hex: ai.selectedProvider.accentHex))
                        .frame(width: 6.5, height: 6.5)
                    Text("\(ai.selectedProvider.displayName) · \(ai.currentModel)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(NotchTheme.tertiaryText)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4.5)
                .background(Capsule().fill(palette.surfaceTop))
                .overlay(Capsule().strokeBorder(palette.specularStroke, lineWidth: 0.5))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()

            Spacer(minLength: 4)

            Button {
                showSetup.toggle()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: ai.hasSavedKey ? "gearshape" : "key.fill")
                        .font(.system(size: 10.5, weight: .medium))
                    if !ai.hasSavedKey {
                        Text("Setup")
                            .font(.system(size: 10, weight: .semibold))
                    }
                }
                .foregroundStyle(ai.hasSavedKey ? (showSetup ? palette.accent : NotchTheme.secondaryText) : Color(hex: "#FF9F0A"))
                .padding(.horizontal, ai.hasSavedKey ? 7 : 9)
                .padding(.vertical, 4.5)
                .background(
                    Capsule().fill(
                        ai.hasSavedKey
                            ? (showSetup ? palette.accent.opacity(0.20) : Color.clear)
                            : Color(hex: "#FF9F0A").opacity(0.18)
                    )
                )
            }
            .buttonStyle(.plain)
            .help("API key, models & tuning")
        }
    }

    private func errorBanner(_ error: String, ai: AIChatService) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 7) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Color(hex: "#FF5C5C"))
                    .padding(.top, 1)
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.92))
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(6)
                Spacer(minLength: 0)
                Button {
                    ai.errorMessage = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(NotchTheme.tertiaryText)
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 10) {
                Button("Open Setup") {
                    showSetup = true
                }
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.accent)
                .buttonStyle(.plain)

                Button("Copy Error") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(error, forType: .string)
                    appState.showToast("Error copied")
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(NotchTheme.secondaryText)
                .buttonStyle(.plain)
            }
            .padding(.leading, 18)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(hex: "#FF453A").opacity(0.16)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color(hex: "#FF453A").opacity(0.35), lineWidth: 0.6))
    }

    private func setupDrawer(ai: AIChatService) -> some View {
        @Bindable var bindAI = ai
        return CraftedSurface(padding: 10, cornerRadius: 12) {
            VStack(alignment: .leading, spacing: 8) {
                // Provider pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(AIProviderKind.allCases) { provider in
                            let selected = (ai.selectedProvider == provider)
                            Button {
                                ai.selectedProvider = provider
                            } label: {
                                Text(provider.displayName)
                                    .font(.system(size: 10, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? .white : NotchTheme.secondaryText)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(selected ? Color(hex: provider.accentHex).opacity(0.38) : Color.white.opacity(0.06)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // API Key row
                if ai.selectedProvider.requiresAPIKey {
                    HStack(spacing: 6) {
                        SecureField("API Key (\(ai.selectedProvider.apiKeyHint))", text: $bindAI.apiKeyDraft)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.06)))
                            .onTapGesture { appState.onRequestFocus?() }
                        Button("Save") {
                            ai.saveAPIKey()
                            appState.showToast("API key saved in Keychain")
                        }
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color(hex: "#30D158").opacity(0.85)))
                        .buttonStyle(.plain)
                    }
                }

                // Custom model manager (saved permanently per provider!)
                HStack(spacing: 6) {
                    TextField("Add custom model ID…", text: $newModelInput)
                        .textFieldStyle(.plain)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(5.5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.06)))
                        .onTapGesture { appState.onRequestFocus?() }
                        .onSubmit {
                            ai.addCustomModel(newModelInput)
                            newModelInput = ""
                        }
                    Button("Add") {
                        ai.addCustomModel(newModelInput)
                        newModelInput = ""
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(palette.accent.opacity(0.55)))
                    .buttonStyle(.plain)

                    Button {
                        Task { await ai.fetchLiveModels() }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 9))
                            Text(ai.isFetchingModels ? "…" : "Fetch")
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundStyle(NotchTheme.primaryText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .disabled(ai.isFetchingModels)
                }

                if let status = ai.modelsFetchStatus {
                    Text(status)
                        .font(.system(size: 9.5))
                        .foregroundStyle(NotchTheme.tertiaryText)
                }

                // Saved custom model chips
                let savedCustom = ai.customModels(for: ai.selectedProvider)
                if !savedCustom.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(savedCustom.prefix(12), id: \.self) { m in
                                let active = (ai.currentModel == m)
                                HStack(spacing: 4) {
                                    Text(m)
                                        .font(.system(size: 9.5, design: .monospaced))
                                        .foregroundStyle(active ? .white : NotchTheme.secondaryText)
                                        .onTapGesture { ai.currentModel = m }
                                    Button {
                                        ai.removeCustomModel(m)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 7.5))
                                            .foregroundStyle(NotchTheme.tertiaryText)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(active ? palette.accent.opacity(0.32) : Color.white.opacity(0.06)))
                            }
                        }
                    }
                }

                // Persona + Temperature + Max Tokens
                HStack(spacing: 6) {
                    Menu {
                        ForEach(AIPersona.presets) { persona in
                            Button(persona.name) { ai.selectedPersonaID = persona.id }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: ai.activePersona.symbolName).font(.system(size: 9.5))
                            Text(ai.activePersona.name).font(.system(size: 10, weight: .medium))
                            Image(systemName: "chevron.down").font(.system(size: 8))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()

                    Text(String(format: "Temp %.1f", ai.temperature))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(NotchTheme.secondaryText)
                        .frame(width: 52, alignment: .leading)
                    CraftedSlider(value: $bindAI.temperature, range: 0.0...1.5, tint: palette.accent, height: 6)
                    CraftedSegmentedControl(
                        options: [(512, "512"), (1024, "1K"), (2048, "2K"), (4096, "4K")],
                        selection: $bindAI.maxTokens,
                        accent: palette.accent.opacity(0.45)
                    )
                }

                if ai.selectedPersonaID == "custom" || ai.selectedProvider == .custom {
                    HStack(spacing: 6) {
                        TextField("Custom system prompt…", text: $bindAI.customSystemPrompt)
                            .textFieldStyle(.plain)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white)
                            .padding(5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.05)))
                        if ai.selectedProvider == .custom {
                            TextField("Endpoint URL", text: Binding(
                                get: { ai.currentBaseURL },
                                set: { ai.currentBaseURL = $0 }
                            ))
                            .textFieldStyle(.plain)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.05)))
                        }
                    }
                }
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
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(.plain)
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
                            VStack(alignment: .leading, spacing: 2) {
                                Text(thread.title)
                                    .font(.system(size: 11, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? .white : NotchTheme.secondaryText)
                                    .lineLimit(1)
                                Text("\(thread.messages.count) msgs")
                                    .font(.system(size: 9))
                                    .foregroundStyle(NotchTheme.tertiaryText)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(selected ? palette.accent.opacity(0.24) : Color.white.opacity(0.03)))
                            .contentShape(Rectangle())
                            .onTapGesture { ai.selectThread(thread.id) }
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
        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(palette.surfaceTop))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(palette.specularStroke, lineWidth: 0.5))
    }

    private func emptyState(ai: AIChatService) -> some View {
        VStack(spacing: 9) {
            Spacer()
            Image(systemName: "sparkles")
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(palette.accent)
            Text("Quick AI Chat")
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(.white)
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
                quickChip("OCR → AI") {
                    appState.runScreenOCR(sendToAI: true)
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
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(NotchTheme.secondaryText)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .help("Attach clipboard text")

            Button {
                appState.runScreenOCR(sendToAI: true)
            } label: {
                Image(systemName: "text.viewfinder")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(NotchTheme.secondaryText)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .help("OCR screen area into prompt")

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
                        .font(.system(size: 9.5))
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
                        .background(Circle().fill(palette.accent))
                }
                .buttonStyle(.plain)
                .disabled(ai.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5.5)
        .background(Capsule(style: .continuous).fill(palette.surfaceTop))
        .overlay(Capsule(style: .continuous).strokeBorder(palette.specularStroke, lineWidth: 0.6))
    }

    private func quickChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(NotchTheme.primaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(palette.surfaceTop))
                .overlay(Capsule().strokeBorder(palette.specularStroke, lineWidth: 0.5))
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
                    .fill(isUser ? palette.accent.opacity(0.28) : palette.surfaceTop)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(palette.specularStroke, lineWidth: 0.5)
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
                    .background(Color.black.opacity(0.42))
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
