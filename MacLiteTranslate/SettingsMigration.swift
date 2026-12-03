import Foundation

struct ProviderSettingsSnapshot: Equatable {
    var selectedProviderID: String
    var deepSeekAPIKey: String
    var dashScopeAPIKey: String
    var customProviders: [CustomProviderConfig]
    var deepSeekMigrated: Bool
    var customProvidersMigrationComplete: Bool
    var legacyName: String
    var legacyBaseURL: String
    var legacyModel: String
    var legacyPrompt: String
    var legacyCustomAPIKey: String
}

struct ProviderSettingsState: Equatable {
    var selectedProviderID: String
    var dashScopeAPIKey: String
    var customProviders: [CustomProviderConfig]
    var deepSeekMigrated: Bool
    var customProvidersMigrationComplete: Bool
}

enum ProviderSelection {
    static let customPrefix = "custom:"
    static let legacyCustom = "customOpenAI"
    static let legacyDeepSeek = "deepSeek"

    static func customID(_ id: UUID) -> String {
        "\(customPrefix)\(id.uuidString)"
    }

    static func uuid(from selectionID: String) -> UUID? {
        guard selectionID.hasPrefix(customPrefix) else { return nil }
        return UUID(uuidString: String(selectionID.dropFirst(customPrefix.count)))
    }
}

enum SettingsMigration {
    static func migrate(_ snapshot: ProviderSettingsSnapshot) -> ProviderSettingsState {
        var providers = snapshot.customProviders
        var customMigrationComplete = snapshot.customProvidersMigrationComplete

        if !customMigrationComplete, providers.isEmpty, let legacy = legacyProvider(from: snapshot) {
            providers = [legacy]
        }
        customMigrationComplete = true

        var selected = snapshot.selectedProviderID
        var deepSeekMigrated = snapshot.deepSeekMigrated

        if !deepSeekMigrated {
            let deepSeekKey = snapshot.deepSeekAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
            if let existingIndex = providers.firstIndex(where: { isDeepSeekEndpoint($0) }) {
                if providers[existingIndex].apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    providers[existingIndex].apiKey = deepSeekKey
                }
                if selected == ProviderSelection.legacyDeepSeek {
                    selected = ProviderSelection.customID(providers[existingIndex].id)
                }
            } else if !deepSeekKey.isEmpty {
                let provider = CustomProviderConfig(
                    name: "DeepSeek",
                    baseURL: "https://api.deepseek.com",
                    model: "deepseek-v4-flash",
                    apiKey: deepSeekKey
                )
                providers.append(provider)
                if selected == ProviderSelection.legacyDeepSeek {
                    selected = ProviderSelection.customID(provider.id)
                }
            } else if selected == ProviderSelection.legacyDeepSeek {
                selected = ProviderKind.dashScope.rawValue
            }
            deepSeekMigrated = true
        }

        return ProviderSettingsState(
            selectedProviderID: validSelection(selected, providers: providers),
            dashScopeAPIKey: snapshot.dashScopeAPIKey.trimmingCharacters(in: .whitespacesAndNewlines),
            customProviders: providers,
            deepSeekMigrated: deepSeekMigrated,
            customProvidersMigrationComplete: customMigrationComplete
        )
    }

    private static func isDeepSeekEndpoint(_ provider: CustomProviderConfig) -> Bool {
        let baseURL = provider.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        return baseURL == "https://api.deepseek.com" || baseURL == "https://api.deepseek.com/v1"
    }

    private static func legacyProvider(from snapshot: ProviderSettingsSnapshot) -> CustomProviderConfig? {
        let name = snapshot.legacyName
        let baseURL = snapshot.legacyBaseURL
        let model = snapshot.legacyModel
        let prompt = snapshot.legacyPrompt
        let values = [name, baseURL, model, prompt, snapshot.legacyCustomAPIKey]

        guard values.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            return nil
        }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return CustomProviderConfig(
            name: trimmedName.isEmpty ? "自定义接口" : trimmedName,
            baseURL: baseURL,
            model: model,
            apiKey: snapshot.legacyCustomAPIKey,
            prompt: prompt
        )
    }

    private static func validSelection(_ selectionID: String, providers: [CustomProviderConfig]) -> String {
        if selectionID == ProviderKind.dashScope.rawValue {
            return selectionID
        }

        if let id = ProviderSelection.uuid(from: selectionID), providers.contains(where: { $0.id == id }) {
            return selectionID
        }

        if selectionID == ProviderSelection.legacyCustom || selectionID == ProviderSelection.legacyDeepSeek,
           let first = providers.first {
            return ProviderSelection.customID(first.id)
        }

        if selectionID == ProviderSelection.legacyDeepSeek {
            return ProviderKind.dashScope.rawValue
        }

        return ProviderKind.dashScope.rawValue
    }
}
