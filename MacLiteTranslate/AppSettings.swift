import Combine
import Foundation

final class AppSettings: ObservableObject {
    @Published var selectedProviderID: String {
        didSet { defaults.set(selectedProviderID, forKey: Keys.selectedProvider) }
    }

    @Published var selectedDirection: LanguageDirection {
        didSet { defaults.set(selectedDirection.rawValue, forKey: Keys.selectedDirection) }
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
        Self.importContainerDefaultsIfNeeded(into: defaults)

        let snapshot = ProviderSettingsSnapshot(
            selectedProviderID: defaults.string(forKey: Keys.selectedProvider) ?? ProviderKind.dashScope.rawValue,
            deepSeekAPIKey: defaults.string(forKey: Keys.deepSeekAPIKey) ?? "",
            dashScopeAPIKey: defaults.string(forKey: Keys.dashScopeAPIKey) ?? "",
            customProviders: Self.loadCustomProviders(defaults: defaults),
            deepSeekMigrated: defaults.bool(forKey: Keys.deepSeekMigrated),
            customProvidersMigrationComplete: defaults.bool(forKey: Keys.customProvidersMigrationComplete),
            legacyName: defaults.string(forKey: Keys.legacyCustomName) ?? "",
            legacyBaseURL: defaults.string(forKey: Keys.legacyCustomBaseURL) ?? "",
            legacyModel: defaults.string(forKey: Keys.legacyCustomModel) ?? "",
            legacyPrompt: defaults.string(forKey: Keys.legacyCustomPrompt) ?? "",
            legacyCustomAPIKey: ""
        )
        let migrated = SettingsMigration.migrate(snapshot)

        let directionRawValue = defaults.string(forKey: Keys.selectedDirection) ?? LanguageDirection.autoToEnglish.rawValue
        selectedDirection = LanguageDirection(rawValue: directionRawValue) ?? .autoToEnglish
        dashScopeAPIKey = migrated.dashScopeAPIKey
        customProviders = migrated.customProviders
        selectedProviderID = migrated.selectedProviderID

        persistCustomProviders()
        defaults.set(dashScopeAPIKey, forKey: Keys.dashScopeAPIKey)
        defaults.set(selectedProviderID, forKey: Keys.selectedProvider)
        defaults.set(migrated.deepSeekMigrated, forKey: Keys.deepSeekMigrated)
        defaults.set(migrated.customProvidersMigrationComplete, forKey: Keys.customProvidersMigrationComplete)
        defaults.removeObject(forKey: Keys.deepSeekAPIKey)
    }

    func addCustomProvider() {
        let provider = CustomProviderConfig(name: "自定义接口 \(customProviders.count + 1)")
        customProviders.append(provider)
        selectedProviderID = ProviderSelection.customID(provider.id)
    }

    func deleteCustomProvider(id: UUID) {
        customProviders.removeAll { $0.id == id }
    }

    func customProvider(for selectionID: String) -> CustomProviderConfig? {
        guard let id = ProviderSelection.uuid(from: selectionID) else { return nil }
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

        return DashScopeQwenMTTranslator(apiKey: dashScopeAPIKey)
    }

    private func ensureSelectedProviderExists() {
        if selectedProviderID == ProviderKind.dashScope.rawValue || customProvider(for: selectedProviderID) != nil {
            return
        }

        selectedProviderID = ProviderKind.dashScope.rawValue
    }

    private func persistCustomProviders() {
        if let data = try? JSONEncoder().encode(customProviders) {
            defaults.set(data, forKey: Keys.customProviders)
        }
    }

    private static func importContainerDefaultsIfNeeded(into defaults: UserDefaults) {
        if defaults.bool(forKey: Keys.containerSettingsImported) {
            return
        }

        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/com.wangbin.MacLiteTranslate/Data/Library/Preferences/com.wangbin.MacLiteTranslate.plist")
        defer { defaults.set(true, forKey: Keys.containerSettingsImported) }

        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
        else {
            return
        }

        let keysToCopy = [
            Keys.selectedProvider,
            Keys.selectedDirection,
            Keys.deepSeekAPIKey,
            Keys.dashScopeAPIKey,
            Keys.customProviders,
            Keys.customProvidersMigrationComplete,
            Keys.deepSeekMigrated,
            Keys.legacyCustomName,
            Keys.legacyCustomBaseURL,
            Keys.legacyCustomModel,
            Keys.legacyCustomPrompt
        ]
        for key in keysToCopy where defaults.object(forKey: key) == nil {
            if let value = plist[key] {
                defaults.set(value, forKey: key)
            }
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
}

private enum Keys {
    static let selectedProvider = "selectedProvider"
    static let selectedDirection = "selectedDirection"
    static let deepSeekAPIKey = "apiKey.deepSeek"
    static let dashScopeAPIKey = "apiKey.dashScope"
    static let customProviders = "custom.providers"
    static let customProvidersMigrationComplete = "custom.providers.migrationComplete"
    static let deepSeekMigrated = "custom.deepSeekMigrated"
    static let containerSettingsImported = "settings.containerImported"

    static let legacyCustomName = "custom.name"
    static let legacyCustomBaseURL = "custom.baseURL"
    static let legacyCustomModel = "custom.model"
    static let legacyCustomPrompt = "custom.prompt"
}
