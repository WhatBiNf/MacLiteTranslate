import Combine
import Foundation

final class AppSettings: ObservableObject {
    @Published var selectedProvider: ProviderKind {
        didSet { defaults.set(selectedProvider.rawValue, forKey: Keys.selectedProvider) }
    }

    @Published var selectedDirection: LanguageDirection {
        didSet { defaults.set(selectedDirection.rawValue, forKey: Keys.selectedDirection) }
    }

    @Published var deepSeekAPIKey: String {
        didSet { KeychainStore.save(deepSeekAPIKey, account: Keys.deepSeekAPIKey) }
    }

    @Published var dashScopeAPIKey: String {
        didSet { KeychainStore.save(dashScopeAPIKey, account: Keys.dashScopeAPIKey) }
    }

    @Published var customName: String {
        didSet { defaults.set(customName, forKey: Keys.customName) }
    }

    @Published var customBaseURL: String {
        didSet { defaults.set(customBaseURL, forKey: Keys.customBaseURL) }
    }

    @Published var customModel: String {
        didSet { defaults.set(customModel, forKey: Keys.customModel) }
    }

    @Published var customAPIKey: String {
        didSet { KeychainStore.save(customAPIKey, account: Keys.customAPIKey) }
    }

    @Published var customPrompt: String {
        didSet { defaults.set(customPrompt, forKey: Keys.customPrompt) }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let providerRawValue = defaults.string(forKey: Keys.selectedProvider) ?? ProviderKind.deepSeek.rawValue
        selectedProvider = ProviderKind(rawValue: providerRawValue) ?? .deepSeek

        let directionRawValue = defaults.string(forKey: Keys.selectedDirection) ?? LanguageDirection.autoToEnglish.rawValue
        selectedDirection = LanguageDirection(rawValue: directionRawValue) ?? .autoToEnglish

        deepSeekAPIKey = KeychainStore.read(account: Keys.deepSeekAPIKey) ?? ""
        dashScopeAPIKey = KeychainStore.read(account: Keys.dashScopeAPIKey) ?? ""
        customName = defaults.string(forKey: Keys.customName) ?? "自定义接口"
        customBaseURL = defaults.string(forKey: Keys.customBaseURL) ?? ""
        customModel = defaults.string(forKey: Keys.customModel) ?? ""
        customAPIKey = KeychainStore.read(account: Keys.customAPIKey) ?? ""
        customPrompt = defaults.string(forKey: Keys.customPrompt) ?? ""
    }

    func makeProvider() throws -> any TranslationProvider {
        switch selectedProvider {
        case .deepSeek:
            return OpenAICompatibleTranslator(
                displayName: "DeepSeek",
                baseURL: "https://api.deepseek.com",
                apiKey: deepSeekAPIKey,
                model: "deepseek-v4-flash",
                customPrompt: nil
            )
        case .dashScope:
            return DashScopeQwenMTTranslator(apiKey: dashScopeAPIKey)
        case .customOpenAI:
            return OpenAICompatibleTranslator(
                displayName: customName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "自定义接口" : customName,
                baseURL: customBaseURL,
                apiKey: customAPIKey,
                model: customModel,
                customPrompt: customPrompt
            )
        }
    }
}

private enum Keys {
    static let selectedProvider = "selectedProvider"
    static let selectedDirection = "selectedDirection"
    static let deepSeekAPIKey = "apiKey.deepSeek"
    static let dashScopeAPIKey = "apiKey.dashScope"
    static let customAPIKey = "apiKey.customOpenAI"
    static let customName = "custom.name"
    static let customBaseURL = "custom.baseURL"
    static let customModel = "custom.model"
    static let customPrompt = "custom.prompt"
}
