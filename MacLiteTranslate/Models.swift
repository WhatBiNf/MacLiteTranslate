import Foundation

enum ProviderKind: String, CaseIterable, Identifiable {
    case deepSeek
    case dashScope

    var id: String { rawValue }

    var title: String {
        switch self {
        case .deepSeek:
            "DeepSeek"
        case .dashScope:
            "阿里百炼 Qwen MT"
        }
    }
}

struct CustomProviderConfig: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var baseURL: String
    var model: String
    var apiKey: String
    var prompt: String

    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "自定义接口" : trimmed
    }

    init(
        id: UUID = UUID(),
        name: String = "自定义接口",
        baseURL: String = "",
        model: String = "",
        apiKey: String = "",
        prompt: String = ""
    ) {
        self.id = id
        self.name = name
        self.baseURL = baseURL
        self.model = model
        self.apiKey = apiKey
        self.prompt = prompt
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case baseURL
        case model
        case apiKey
        case prompt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        baseURL = try container.decode(String.self, forKey: .baseURL)
        model = try container.decode(String.self, forKey: .model)
        apiKey = try container.decodeIfPresent(String.self, forKey: .apiKey) ?? ""
        prompt = try container.decode(String.self, forKey: .prompt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(baseURL, forKey: .baseURL)
        try container.encode(model, forKey: .model)
        try container.encode(apiKey, forKey: .apiKey)
        try container.encode(prompt, forKey: .prompt)
    }
}

enum LanguageDirection: String, CaseIterable, Identifiable {
    case autoToChinese
    case autoToEnglish
    case chineseToEnglish
    case englishToChinese

    var id: String { rawValue }

    var title: String {
        switch self {
        case .autoToChinese:
            "自动 -> 中文"
        case .autoToEnglish:
            "自动 -> English"
        case .chineseToEnglish:
            "中文 -> English"
        case .englishToChinese:
            "English -> 中文"
        }
    }

    var sourceLanguage: String {
        switch self {
        case .autoToChinese, .autoToEnglish:
            "auto"
        case .chineseToEnglish:
            "Chinese"
        case .englishToChinese:
            "English"
        }
    }

    var targetLanguage: String {
        switch self {
        case .autoToChinese, .englishToChinese:
            "Chinese"
        case .autoToEnglish, .chineseToEnglish:
            "English"
        }
    }

    var promptTargetLanguage: String {
        targetLanguage == "Chinese" ? "Simplified Chinese" : "English"
    }

    var promptSourceLanguage: String {
        sourceLanguage == "auto" ? "the detected source language" : sourceLanguage
    }
}

struct TranslationDraft {
    let sourceText: String
    let translatedText: String
    let sourceLanguage: String
    let targetLanguage: String
    let providerName: String
    let modelName: String
}

struct TranslationHistory: Identifiable, Codable, Equatable {
    var id: UUID
    var sourceText: String
    var translatedText: String
    var sourceLanguage: String
    var targetLanguage: String
    var providerName: String
    var modelName: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        sourceText: String,
        translatedText: String,
        sourceLanguage: String,
        targetLanguage: String,
        providerName: String,
        modelName: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.sourceText = sourceText
        self.translatedText = translatedText
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.providerName = providerName
        self.modelName = modelName
        self.createdAt = createdAt
    }
}
