import AppKit
import SwiftUI
import NotchPocketCore

struct AIChatToolView: View {
    @Bindable var appState: AppState
    @State private var showKeyBar = false
    @State private var customModelDraft = ""
    @FocusState private var isPromptFocused: Bool

    var body: some View {
        let ai = appState.aiChat
        VStack(spacing: 7) {
            // Provider + model header bar
            HStack(spacing: 6) {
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
                            .frame(width: 7, height: 7)
                        Text(ai.selectedProvider.displayName)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 7).fill(NotchTheme.cardBackground))
                    .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(NotchTheme.border, lineWidth: 1))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Menu {
                    ForEach(ai.selectedProvider.suggestedModels, id: \.self) { model in
                        Button(model) {
                            ai.currentModel = model
                            customModelDraft = model
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(ai.currentModel)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(NotchTheme.secondaryText)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8.5))
                            .foregroundStyle(NotchTheme.tertiaryText)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 7).fill(NotchTheme.cardBackground))
                }
                .menuStyle(.borderlessButton)

                Spacer(minLength: 4)

                Button {
                    customModelDraft = ai.currentModel
                    withAnimation(.easeOut(duration: 0.16)) {
                        showKeyBar.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 10))
                        Text(ai.hasSavedKey ? "Key ✓" : "API Key")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(ai.hasSavedKey ? Color(hex: "#30D158") : Color(hex: "#FF9F0A"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 7).fill(NotchTheme.cardBackground))
                    .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(ai.hasSavedKey ? Color(hex: "#30D158").opacity(0.35) : Color(hex: "#FF9F0A").opacity(0.45), lineWidth: 1))
                }
                .buttonStyle(.plain)

                if !ai.messages.isEmpty {
                    Button {
                        ai.clearChat()
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 11))
                            .foregroundStyle(NotchTheme.secondaryText)
                            .frame(width: 24, height: 24)
                            .background(RoundedRectangle(cornerRadius: 6).fill(NotchTheme.cardBackground))
                    }
                    .buttonStyle(.plain)
                    .help("New chat")
                }
            }

            // Collapsible Keychain API Key + Base URL + Model editor
            if showKeyBar {
                NotchCard(padding: 9) {
                    VStack(spacing: 6) {
                        if ai.selectedProvider.requiresAPIKey {
                            HStack(spacing: 6) {
                                SecureField("API Key (\(ai.selectedProvider.apiKeyHint))", text: $appState.aiChat.apiKeyDraft)
                                    .textFieldStyle(.plain)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(.white)
                                    .padding(6)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.05)))
                                    .onTapGesture { appState.onRequestFocus?() }
                                Button("Save") {
                                    ai.saveAPIKey()
                                    appState.showToast("Saved in Keychain")
                                    showKeyBar = false
                                }
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: "#30D158").opacity(0.8)))
                                .buttonStyle(.plain)
                            }
                        } else {
                            Text("Ollama runs locally — make sure `ollama serve` is running.")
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
                                .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.05)))
                                .onTapGesture { appState.onRequestFocus?() }
                                .onChange(of: customModelDraft) { _, newValue in
                                    let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !trimmed.isEmpty { ai.currentModel = trimmed }
                                }
                            TextField("Endpoint URL (optional)", text: Binding(
                                get: { ai.currentBaseURL },
                                set: { ai.currentBaseURL = $0 }
                            ))
                            .textFieldStyle(.plain)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.05)))
                            .onTapGesture { appState.onRequestFocus?() }
                        }
                    }
                }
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
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 7).fill(Color(hex: "#FF453A").opacity(0.12)))
            }

            // Messages or empty quick chips
            if ai.messages.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "sparkles")
                        .font(.system(size: 22))
                        .foregroundStyle(Color(hex: ai.selectedProvider.accentHex))
                    Text("Quick AI Chat")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Pick any provider (OpenAI, Anthropic, Gemini, OpenRouter, Groq, Ollama) and ask instantly.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(NotchTheme.tertiaryText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)

                    HStack(spacing: 6) {
                        quickChip("Summarize clipboard") {
                            if let clip = appState.clipboard.latestText() {
                                appState.askAI(prompt: "Summarize this concisely in bullet points:\n\n\(clip)")
                            } else {
                                appState.showToast("Clipboard has no text yet")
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
                        quickChip("Translate to EN") {
                            if let clip = appState.clipboard.latestText() {
                                appState.askAI(prompt: "Translate to natural English:\n\n\(clip)")
                            } else {
                                ai.inputText = "Translate to English: "
                                appState.onRequestFocus?()
                                isPromptFocused = true
                            }
                        }
                    }
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 6) {
                            ForEach(ai.messages) { message in
                                chatBubble(message)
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

            // Input composer
            HStack(spacing: 7) {
                TextField("Ask \(ai.selectedProvider.displayName)…", text: $appState.aiChat.inputText)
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
                            .frame(width: 24, height: 24)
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
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color(hex: ai.selectedProvider.accentHex)))
                    }
                    .buttonStyle(.plain)
                    .disabled(ai.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 10).fill(NotchTheme.cardBackground))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(NotchTheme.borderStrong, lineWidth: 1))
        }
        .padding(.horizontal, 14)
        .onAppear {
            customModelDraft = appState.aiChat.currentModel
            if !appState.aiChat.hasSavedKey {
                showKeyBar = true
            }
        }
    }

    private func quickChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(NotchTheme.primaryText)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(NotchTheme.cardBackground))
                .overlay(Capsule().strokeBorder(NotchTheme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func chatBubble(_ message: AIChatMessage) -> some View {
        let isUser = (message.role == .user)
        return HStack {
            if isUser { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 4) {
                Text(message.content.isEmpty ? "…" : message.content)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white)
                    .textSelection(.enabled)
                if !isUser && !message.content.isEmpty {
                    HStack {
                        Spacer()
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
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isUser ? Color(hex: appState.aiChat.selectedProvider.accentHex).opacity(0.24) : NotchTheme.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(NotchTheme.border, lineWidth: 1)
            )
            if !isUser { Spacer(minLength: 40) }
        }
    }
}
