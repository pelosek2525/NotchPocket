import XCTest
@testable import NotchPocketCore

final class NotchPocketCoreTests: XCTestCase {
    // MARK: - Tools & Themes
    func testFifteenToolsAndThemes() {
        XCTAssertEqual(NotchTool.allCases.count, 15)
        XCTAssertTrue(NotchTool.allCases.contains(.aiChat))
        XCTAssertFalse(NotchTool.home.canBeDisabled)
        XCTAssertTrue(NotchTool.aiChat.canBeDisabled)

        XCTAssertEqual(AppThemeKind.allCases.count, 3)
        XCTAssertEqual(AppThemeKind.navy.displayName, "Midnight Navy")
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

    // MARK: - Quick Math Evaluator
    func testQuickMathEvaluator() {
        XCTAssertEqual(QuickMathEvaluator.evaluate("2 + 3 * 4") ?? 0, 14, accuracy: 0.0001)
        XCTAssertEqual(QuickMathEvaluator.evaluate("(10 + 5) / 3") ?? 0, 5, accuracy: 0.0001)
        XCTAssertEqual(QuickMathEvaluator.evaluate("2490 * 1.21") ?? 0, 3012.9, accuracy: 0.0001)
        XCTAssertEqual(QuickMathEvaluator.evaluate("12,5 * 2") ?? 0, 25, accuracy: 0.0001)
        XCTAssertEqual(QuickMathEvaluator.evaluate("2^8") ?? 0, 256, accuracy: 0.0001)
        XCTAssertEqual(QuickMathEvaluator.evaluate("50% * 200") ?? 0, 100, accuracy: 0.0001)
        XCTAssertNil(QuickMathEvaluator.evaluate("42"))
        XCTAssertNil(QuickMathEvaluator.evaluate("hello world"))
        XCTAssertNil(QuickMathEvaluator.evaluate("10 / 0"))
    }

    // MARK: - Snippets
    func testSnippetSearch() {
        let items = SnippetItem.defaults
        XCTAssertEqual(SnippetSearch.filter(items, query: "").count, 3)
        XCTAssertEqual(SnippetSearch.filter(items, query: "iban").first?.keyword, "iban")
        XCTAssertEqual(SnippetSearch.filter(items, query: "callu").first?.keyword, "call")
        XCTAssertTrue(SnippetSearch.filter(items, query: "nonexistent-xyz").isEmpty)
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

        let pinned = ClipboardItem(kind: .text, text: "keep", isPinned: true)
        let old1 = ClipboardItem(kind: .text, text: "old1")
        let old2 = ClipboardItem(kind: .text, text: "old2")
        let res = ClipboardAnalyzer.insert(old2, into: [pinned, old1], maxItems: 2)
        XCTAssertEqual(res.items.count, 2)
        XCTAssertTrue(res.items.contains(where: { $0.text == "keep" }))
        XCTAssertEqual(res.evicted.first?.text, "old1")
    }

    // MARK: - AI Chat Protocol, Error & Models Parsers
    func testAIChatErrorAndModelsParsers() {
        let openAIErr = #"{"error":{"message":"Incorrect API key provided","type":"invalid_request_error"}}"#
        XCTAssertEqual(AIChatErrorParser.parse(statusCode: 401, rawBody: openAIErr), "HTTP 401: Incorrect API key provided")

        let geminiArrayErr = #"[{"error":{"code":404,"message":"Model gemini-old is not found.","status":"NOT_FOUND"}}]"#
        XCTAssertEqual(AIChatErrorParser.parse(statusCode: 404, rawBody: geminiArrayErr), "HTTP 404: Model gemini-old is not found.")

        let emptyErr = AIChatErrorParser.parse(statusCode: 500, rawBody: "   ")
        XCTAssertEqual(emptyErr, "HTTP 500: Request failed.")

        let openAIModels = Data(#"{"data":[{"id":"gpt-4.1-mini"},{"id":"gpt-4o"}]}"#.utf8)
        XCTAssertEqual(AIModelsEndpointParser.parseModelIDs(data: openAIModels, provider: .openai), ["gpt-4.1-mini", "gpt-4o"])

        let geminiModels = Data(#"{"models":[{"name":"models/gemini-2.5-flash","supportedGenerationMethods":["generateContent"]},{"name":"models/embed-001","supportedGenerationMethods":["embedContent"]}]}"#.utf8)
        XCTAssertEqual(AIModelsEndpointParser.parseModelIDs(data: geminiModels, provider: .gemini), ["gemini-2.5-flash"])

        let ollamaModels = Data(#"{"models":[{"name":"llama3.2"}]}"#.utf8)
        XCTAssertEqual(AIModelsEndpointParser.parseModelIDs(data: ollamaModels, provider: .ollama), ["llama3.2"])
    }

    func testAIChatRequestBuildersAndThreads() throws {
        let messages = [AIChatMessage(role: .user, content: "Hi")]

        let openAIReq = try AIChatRequestBuilder.buildRequest(
            config: AIProviderConfig(provider: .openai, model: "gpt-4.1-mini", temperature: 0.4, maxTokens: 2048),
            apiKey: "sk-test",
            messages: messages
        )
        XCTAssertEqual(openAIReq.value(forHTTPHeaderField: "Authorization"), "Bearer sk-test")
        let openAIJSON = try JSONSerialization.jsonObject(with: openAIReq.httpBody!) as! [String: Any]
        XCTAssertEqual(openAIJSON["max_tokens"] as? Int, 2048)
        XCTAssertEqual(openAIJSON["temperature"] as? Double ?? 0, 0.4, accuracy: 0.001)

        let o4Req = try AIChatRequestBuilder.buildRequest(
            config: AIProviderConfig(provider: .openai, model: "o4-mini", temperature: 0.8, maxTokens: 1024),
            apiKey: "sk-test",
            messages: messages
        )
        let o4JSON = try JSONSerialization.jsonObject(with: o4Req.httpBody!) as! [String: Any]
        XCTAssertNil(o4JSON["temperature"])
        XCTAssertEqual(o4JSON["max_completion_tokens"] as? Int, 1024)

        let anthropicReq = try AIChatRequestBuilder.buildRequest(
            config: AIProviderConfig(provider: .anthropic, model: "claude-haiku-4-5", temperature: 0.5, maxTokens: 512),
            apiKey: "sk-ant-test",
            messages: messages
        )
        XCTAssertEqual(anthropicReq.value(forHTTPHeaderField: "x-api-key"), "sk-ant-test")
        XCTAssertEqual(anthropicReq.value(forHTTPHeaderField: "anthropic-version"), "2023-06-01")

        let geminiReq = try AIChatRequestBuilder.buildRequest(
            config: AIProviderConfig(provider: .gemini, model: "gemini-2.5-flash", temperature: 0.6, maxTokens: 1024),
            apiKey: "AIza-test",
            messages: messages
        )
        XCTAssertTrue(geminiReq.url?.absoluteString.contains("streamGenerateContent?alt=sse&key=AIza-test") == true)

        let ollamaReq = try AIChatRequestBuilder.buildRequest(
            config: AIProviderConfig(provider: .ollama, model: "llama3.2", temperature: 0.3, maxTokens: 768),
            apiKey: "",
            messages: messages
        )
        XCTAssertEqual(ollamaReq.url?.absoluteString, "http://localhost:11434/api/chat")

        XCTAssertThrowsError(
            try AIChatRequestBuilder.buildRequest(
                config: AIProviderConfig(provider: .groq),
                apiKey: "  ",
                messages: messages
            )
        )

        XCTAssertEqual(AIChatThread.autoTitle(from: "  How do I\nbuild  this?  "), "How do I build this?")
        XCTAssertTrue(AIChatThread.autoTitle(from: String(repeating: "a", count: 50)).hasSuffix("…"))
        XCTAssertEqual(AIPersona.presets.count, 5)
        XCTAssertEqual(AIPersona.preset(id: "coder").name, "Coder")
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
