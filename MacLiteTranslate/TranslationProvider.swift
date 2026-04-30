import Foundation

protocol TranslationProvider {
    var displayName: String { get }
    var modelName: String { get }

    func translate(text: String, direction: LanguageDirection) async throws -> String
}

enum TranslationError: LocalizedError {
    case emptyInput
    case missingAPIKey(String)
    case missingBaseURL
    case missingModel
    case invalidBaseURL(String)
    case emptyResponse
    case badStatus(Int, String)

    var errorDescription: String? {
        switch self {
        case .emptyInput:
            "请输入需要翻译的文本。"
        case .missingAPIKey(let provider):
            "请先在设置里填写 \(provider) 的 API Key。"
        case .missingBaseURL:
            "请先填写自定义接口的 Base URL。"
        case .missingModel:
            "请先填写自定义接口的模型名。"
        case .invalidBaseURL(let value):
            "Base URL 无效：\(value)"
        case .emptyResponse:
            "接口返回为空。"
        case .badStatus(let status, let body):
            "接口请求失败，HTTP \(status)：\(body)"
        }
    }
}

struct ChatMessage: Codable {
    let role: String
    let content: String
}

struct OpenAICompatibleTranslator: TranslationProvider {
    let displayName: String
    let baseURL: String
    let apiKey: String
    let model: String
    let customPrompt: String?

    var modelName: String { model }

    func translate(text: String, direction: LanguageDirection) async throws -> String {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw TranslationError.missingAPIKey(displayName) }

        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedModel.isEmpty else { throw TranslationError.missingModel }

        let url = try chatCompletionsURL(from: baseURL)
        let requestBody = OpenAIChatCompletionRequest(
            model: trimmedModel,
            messages: makeMessages(text: text, direction: direction),
            temperature: 0.2,
            stream: false
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)

        return try await sendOpenAIRequest(request)
    }

    private func makeMessages(text: String, direction: LanguageDirection) -> [ChatMessage] {
        let prompt = customPrompt?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !prompt.isEmpty {
            let renderedPrompt = prompt
                .replacingOccurrences(of: "{{source}}", with: direction.promptSourceLanguage)
                .replacingOccurrences(of: "{{target}}", with: direction.promptTargetLanguage)
                .replacingOccurrences(of: "{{text}}", with: text)

            if renderedPrompt.contains(text) {
                return [ChatMessage(role: "user", content: renderedPrompt)]
            }

            return [ChatMessage(role: "user", content: "\(renderedPrompt)\n\n\(text)")]
        }

        let instruction = "You are a translation engine. Translate from \(direction.promptSourceLanguage) to \(direction.promptTargetLanguage). Return only the translated text. Do not explain."
        return [
            ChatMessage(role: "system", content: instruction),
            ChatMessage(role: "user", content: text)
        ]
    }
}

struct DashScopeQwenMTTranslator: TranslationProvider {
    let apiKey: String

    let displayName = "阿里百炼 Qwen MT"
    let modelName = "qwen-mt-plus"

    func translate(text: String, direction: LanguageDirection) async throws -> String {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw TranslationError.missingAPIKey(displayName) }

        guard let url = URL(string: "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions") else {
            throw TranslationError.invalidBaseURL("https://dashscope.aliyuncs.com/compatible-mode/v1")
        }

        let requestBody = DashScopeTranslationRequest(
            model: modelName,
            messages: [ChatMessage(role: "user", content: text)],
            translationOptions: DashScopeTranslationOptions(
                sourceLanguage: direction.sourceLanguage,
                targetLanguage: direction.targetLanguage
            ),
            stream: false
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)

        return try await sendOpenAIRequest(request)
    }
}

private struct OpenAIChatCompletionRequest: Encodable {
    let model: String
    let messages: [ChatMessage]
    let temperature: Double
    let stream: Bool
}

private struct DashScopeTranslationRequest: Encodable {
    let model: String
    let messages: [ChatMessage]
    let translationOptions: DashScopeTranslationOptions
    let stream: Bool

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case translationOptions = "translation_options"
        case stream
    }
}

private struct DashScopeTranslationOptions: Encodable {
    let sourceLanguage: String
    let targetLanguage: String

    enum CodingKeys: String, CodingKey {
        case sourceLanguage = "source_lang"
        case targetLanguage = "target_lang"
    }
}

private struct OpenAIChatCompletionResponse: Decodable {
    let choices: [Choice]

    struct Choice: Decodable {
        let message: ChatMessage
    }
}

private func sendOpenAIRequest(_ request: URLRequest) async throws -> String {
    let (data, response) = try await URLSession.shared.data(for: request)
    let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0

    guard (200..<300).contains(statusCode) else {
        let body = String(data: data, encoding: .utf8) ?? ""
        throw TranslationError.badStatus(statusCode, body)
    }

    let decoded = try JSONDecoder().decode(OpenAIChatCompletionResponse.self, from: data)
    let content = decoded.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

    guard !content.isEmpty else {
        throw TranslationError.emptyResponse
    }

    return content
}

private func chatCompletionsURL(from baseURL: String) throws -> URL {
    let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { throw TranslationError.missingBaseURL }

    var rawValue = trimmed
    while rawValue.hasSuffix("/") {
        rawValue.removeLast()
    }

    if !rawValue.hasSuffix("/chat/completions") {
        rawValue += "/chat/completions"
    }

    guard let url = URL(string: rawValue), let scheme = url.scheme, !scheme.isEmpty, url.host != nil else {
        throw TranslationError.invalidBaseURL(baseURL)
    }

    return url
}
