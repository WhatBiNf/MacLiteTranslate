import Foundation

enum ProviderKind: String, CaseIterable, Identifiable {
    case deepSeek
    case dashScope
    case customOpenAI

    var id: String { rawValue }

    var title: String {
        switch self {
        case .deepSeek:
            "DeepSeek"
        case .dashScope:
            "阿里百炼 Qwen MT"
        case .customOpenAI:
            "自定义 OpenAI 兼容"
        }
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
