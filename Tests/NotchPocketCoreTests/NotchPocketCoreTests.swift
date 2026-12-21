import XCTest
@testable import NotchPocketCore

final class NotchPocketCoreTests: XCTestCase {
    // MARK: - Tools
    func testFifteenToolsIncludingAIChat() {
        XCTAssertEqual(NotchTool.allCases.count, 15)
        XCTAssertTrue(NotchTool.allCases.contains(.aiChat))
        XCTAssertFalse(NotchTool.home.canBeDisabled)
        XCTAssertTrue(NotchTool.aiChat.canBeDisabled)
    }

    // MARK: - Unit Converter
    func testUnitConversions() {
        let miles = UnitConverter.convert(value: 1, category: .length, from: "mi", to: "km")
        XCTAssertEqual(miles, 1.609344, accuracy: 0.0001)

        let kg = UnitConverter.convert(value: 10, category: .weight, from: "kg", to: "g")
        XCTAssertEqual(kg, 10_000, accuracy: 0.001)

        let f = UnitConverter.convert(value: 0, category: .temperature, from: "C", to: "F")
        XCTAssertEqual(f, 32, accuracy: 0.001)

        let k = UnitConverter.convert(value: 0, category: .temperature, from: "C", to: "K")
        XCTAssertEqual(k, 273.15, accuracy: 0.001)

        let mib = UnitConverter.convert(value: 1, category: .data, from: "GiB", to: "MiB")
        XCTAssertEqual(mib, 1024, accuracy: 0.001)

        let czk = UnitConverter.convert(
            value: 10,
            category: .currency,
            from: "EUR",
            to: "CZK",
            currencyRates: ["EUR": 1.0, "CZK": 25.0]
        )
        XCTAssertEqual(czk, 250, accuracy: 0.001)
    }

    // MARK: - Clipboard Analyzer
    func testClipboardDetectionAndEviction() {
        let colorShort = ClipboardAnalyzer.detectKind(text: "#0af")
        XCTAssertEqual(colorShort.kind, .color)
        XCTAssertEqual(colorShort.hex, "#00AAFF")

        let url = ClipboardAnalyzer.detectKind(text: "https://github.com/pelosek2525/NotchPocket")
        XCTAssertEqual(url.kind, .url)

        let plain = ClipboardAnalyzer.detectKind(text: "hello world")
        XCTAssertEqual(plain.kind, .text)
        XCTAssertNil(plain.hex)

        let rgb = ClipboardAnalyzer.parseRGB(hex: "#FF8000")
        XCTAssertNotNil(rgb)
        XCTAssertEqual(rgb!.r, 1.0, accuracy: 0.001)
        XCTAssertEqual(rgb!.g, 128.0 / 255.0, accuracy: 0.001)
        XCTAssertEqual(rgb!.b, 0.0, accuracy: 0.001)

        // Eviction preserves pinned entries
        let pinned = ClipboardItem(kind: .text, text: "keep", isPinned: true)
        let old1 = ClipboardItem(kind: .text, text: "old1")
        let old2 = ClipboardItem(kind: .text, text: "old2")
        let res = ClipboardAnalyzer.insert(old2, into: [pinned, old1], maxItems: 2)
        XCTAssertEqual(res.items.count, 2)
        XCTAssertTrue(res.items.contains(where: { $0.text == "keep" }))
        XCTAssertEqual(res.evicted.first?.text, "old1")
    }

    // MARK: - AI Chat Protocol & SSE Parsing
    func testAIChatRequestBuilders() throws {
        let messages = [AIChatMessage(role: .user, content: "Hi")]

        // OpenAI
        let openAIReq = try AIChatRequestBuilder.buildRequest(
            config: AIProviderConfig(provider: .openai, model: "gpt-4o-mini"),
            apiKey: "sk-test",
            messages: messages
        )
        XCTAssertEqual(openAIReq.value(forHTTPHeaderField: "Authorization"), "Bearer sk-test")
        XCTAssertEqual(openAIReq.url?.absoluteString, "https://api.openai.com/v1/chat/completions")

        // Anthropic
        let anthropicReq = try AIChatRequestBuilder.buildRequest(
            config: AIProviderConfig(provider: .anthropic, model: "claude-3-5-haiku-latest"),
            apiKey: "sk-ant-test",
            messages: messages
        )
        XCTAssertEqual(anthropicReq.value(forHTTPHeaderField: "x-api-key"), "sk-ant-test")
        XCTAssertEqual(anthropicReq.value(forHTTPHeaderField: "anthropic-version"), "2023-06-01")

        // Gemini
        let geminiReq = try AIChatRequestBuilder.buildRequest(
            config: AIProviderConfig(provider: .gemini, model: "gemini-2.5-flash"),
            apiKey: "AIza-test",
            messages: messages
        )
        XCTAssertTrue(geminiReq.url?.absoluteString.contains("streamGenerateContent?alt=sse&key=AIza-test") == true)

        // Ollama (no key needed)
        let ollamaReq = try AIChatRequestBuilder.buildRequest(
            config: AIProviderConfig(provider: .ollama, model: "llama3.2"),
            apiKey: "",
            messages: messages
        )
        XCTAssertEqual(ollamaReq.url?.absoluteString, "http://localhost:11434/api/chat")

        // Missing key error on cloud provider
        XCTAssertThrowsError(
            try AIChatRequestBuilder.buildRequest(
                config: AIProviderConfig(provider: .groq),
                apiKey: "  ",
                messages: messages
            )
        )
    }

    func testAIChatSSEParsers() {
        let openAILine = #"data: {"choices":[{"delta":{"content":"Hello"}}]}"#
        XCTAssertEqual(AIChatSSEParser.parseDelta(line: openAILine, provider: .openai), "Hello")
        XCTAssertNil(AIChatSSEParser.parseDelta(line: "data: [DONE]", provider: .openai))

        let anthropicLine = #"data: {"type":"content_block_delta","delta":{"text":"Ahoj"}}"#
        XCTAssertEqual(AIChatSSEParser.parseDelta(line: anthropicLine, provider: .anthropic), "Ahoj")

        let geminiLine = #"data: {"candidates":[{"content":{"parts":[{"text":"World"}]}}]}"#
        XCTAssertEqual(AIChatSSEParser.parseDelta(line: geminiLine, provider: .gemini), "World")

        let ollamaLine = #"{"message":{"content":"Local"}}"#
        XCTAssertEqual(AIChatSSEParser.parseDelta(line: ollamaLine, provider: .ollama), "Local")
    }

    // MARK: - Tasks, Notes & Timers
    func testTasksNotesTimersAndEmoji() {
        let tasks = [
            TaskItem(title: "One", isDone: false),
            TaskItem(title: "Two", isDone: true),
            TaskItem(title: "Three", isDone: true)
        ]
        XCTAssertEqual(TaskAnalytics.todoCount(in: tasks), 1)
        XCTAssertEqual(TaskAnalytics.doneCount(in: tasks), 2)

        let note = NoteItem(title: "Test", body: "One two\nthree four")
        XCTAssertEqual(note.wordCount, 4)

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = Date(timeIntervalSince1970: 1_766_300_000)
        let d0 = WritingStreakCalculator.dayKey(for: today, calendar: cal)
        let d1 = WritingStreakCalculator.dayKey(for: cal.date(byAdding: .day, value: -1, to: today)!, calendar: cal)
        let d2 = WritingStreakCalculator.dayKey(for: cal.date(byAdding: .day, value: -2, to: today)!, calendar: cal)
        XCTAssertEqual(WritingStreakCalculator.streak(activeDayKeys: [d0, d1, d2], today: today, calendar: cal), 3)

        let timer = CountdownTimer(label: "Focus", totalSeconds: 100, remainingSeconds: 25)
        XCTAssertEqual(timer.progress, 0.75, accuracy: 0.001)
        XCTAssertEqual(CountdownTimer.format(seconds: 3661), "1:01:01")
        XCTAssertEqual(CountdownTimer.format(seconds: 125), "02:05")

        XCTAssertTrue(EmojiCatalog.filter(query: "kava").contains(where: { $0.char == "☕️" }))
        XCTAssertTrue(EmojiCatalog.filter(query: "rocket").contains(where: { $0.char == "🚀" }))
    }
}
