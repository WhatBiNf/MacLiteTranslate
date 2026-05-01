import Combine
import Foundation

final class AppSettings: ObservableObject {
    @Published var selectedProviderID: String {
        didSet { defaults.set(selectedProviderID, forKey: Keys.selectedProvider) }
    }

    @Published var selectedDirection: LanguageDirection {
        didSet { defaults.set(selectedDirection.rawValue, forKey: Keys.selectedDirection) }
    }

    @Published var deepSeekAPIKey: String {
        didSet { defaults.set(deepSeekAPIKey, forKey: Keys.deepSeekAPIKey) }
    }

    @Published var dashScopeAPIKey: String {
        didSet { defaults.set(dashScopeAPIKey, forKey: Keys.dashScopeAPIKey) }
    }

    @Published var customProviders: [CustomProviderConfig] {
        didSet {
            persistCustomProviders()
            ensureSelectedProviderExists()
        }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let migrationComplete = defaults.bool(forKey: Keys.customProvidersMigrationComplete)
        var loadedCustomProviders = Self.loadCustomProviders(defaults: defaults)
        if !migrationComplete, loadedCustomProviders.isEmpty, let legacyProvider = Self.loadLegacyCustomProvider(defaults: defaults) {
            loadedCustomProviders = [legacyProvider]
        }

        let providerRawValue = defaults.string(forKey: Keys.selectedProvider) ?? ProviderKind.deepSeek.rawValue
        selectedProviderID = Self.validSelectedProviderID(providerRawValue, customProviders: loadedCustomProviders)

        let directionRawValue = defaults.string(forKey: Keys.selectedDirection) ?? LanguageDirection.autoToEnglish.rawValue
        selectedDirection = LanguageDirection(rawValue: directionRawValue) ?? .autoToEnglish

        deepSeekAPIKey = defaults.string(forKey: Keys.deepSeekAPIKey) ?? ""
        dashScopeAPIKey = defaults.string(forKey: Keys.dashScopeAPIKey) ?? ""
        customProviders = loadedCustomProviders

        if !migrationComplete {
            persistCustomProviders()
            defaults.set(true, forKey: Keys.customProvidersMigrationComplete)
        }
    }

    static func customProviderSelectionID(_ id: UUID) -> String {
        "\(Keys.customProviderSelectionPrefix)\(id.uuidString)"
    }

    func addCustomProvider() {
        let provider = CustomProviderConfig(name: "自定义接口 \(customProviders.count + 1)")
        customProviders.append(provider)
        selectedProviderID = Self.customProviderSelectionID(provider.id)
    }

    func deleteCustomProvider(id: UUID) {
        customProviders.removeAll { $0.id == id }
    }

    func customProvider(for selectionID: String) -> CustomProviderConfig? {
        guard let id = Self.customProviderID(from: selectionID) else { return nil }
        return customProviders.first { $0.id == id }
    }

    func makeProvider() throws -> any TranslationProvider {
        if let customProvider = customProvider(for: selectedProviderID) {
            return OpenAICompatibleTranslator(
                displayName: customProvider.displayName,
                baseURL: customProvider.baseURL,
                apiKey: customProvider.apiKey,
                model: customProvider.model,
                customPrompt: customProvider.prompt
            )
        }

        switch ProviderKind(rawValue: selectedProviderID) ?? .deepSeek {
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
        }
    }

    private func ensureSelectedProviderExists() {
        if ProviderKind(rawValue: selectedProviderID) != nil || customProvider(for: selectedProviderID) != nil {
            return
        }

        selectedProviderID = ProviderKind.deepSeek.rawValue
    }

    private func persistCustomProviders() {
        if let data = try? JSONEncoder().encode(customProviders) {
            defaults.set(data, forKey: Keys.customProviders)
        }
    }

    private static func loadCustomProviders(defaults: UserDefaults) -> [CustomProviderConfig] {
        guard let data = defaults.data(forKey: Keys.customProviders),
              let providers = try? JSONDecoder().decode([CustomProviderConfig].self, from: data)
        else {
            return []
        }

        return providers
    }

    private static func loadLegacyCustomProvider(defaults: UserDefaults) -> CustomProviderConfig? {
        let name = defaults.string(forKey: Keys.legacyCustomName) ?? ""
        let baseURL = defaults.string(forKey: Keys.legacyCustomBaseURL) ?? ""
        let model = defaults.string(forKey: Keys.legacyCustomModel) ?? ""
        let prompt = defaults.string(forKey: Keys.legacyCustomPrompt) ?? ""
        let values = [name, baseURL, model, prompt]

        guard values.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            return nil
        }

        return CustomProviderConfig(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "自定义接口" : name,
            baseURL: baseURL,
            model: model,
            apiKey: "",
            prompt: prompt
        )
    }

    private static func validSelectedProviderID(_ selectionID: String, customProviders: [CustomProviderConfig]) -> String {
        if ProviderKind(rawValue: selectionID) != nil {
            return selectionID
        }

        if let id = customProviderID(from: selectionID), customProviders.contains(where: { $0.id == id }) {
            return selectionID
        }

        if selectionID == Keys.legacyCustomProviderSelection, let firstCustomProvider = customProviders.first {
            return customProviderSelectionID(firstCustomProvider.id)
        }

        return ProviderKind.deepSeek.rawValue
    }

    private static func customProviderID(from selectionID: String) -> UUID? {
        guard selectionID.hasPrefix(Keys.customProviderSelectionPrefix) else { return nil }

        let rawID = String(selectionID.dropFirst(Keys.customProviderSelectionPrefix.count))
        return UUID(uuidString: rawID)
    }

}

private enum Keys {
    static let selectedProvider = "selectedProvider"
    static let selectedDirection = "selectedDirection"
    static let deepSeekAPIKey = "apiKey.deepSeek"
    static let dashScopeAPIKey = "apiKey.dashScope"
    static let customProviders = "custom.providers"
    static let customProvidersMigrationComplete = "custom.providers.migrationComplete"
    static let customProviderSelectionPrefix = "custom:"

    static let legacyCustomProviderSelection = "customOpenAI"
    static let legacyCustomName = "custom.name"
    static let legacyCustomBaseURL = "custom.baseURL"
    static let legacyCustomModel = "custom.model"
    static let legacyCustomPrompt = "custom.prompt"
}
