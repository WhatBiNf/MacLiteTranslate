import Combine
import Foundation

@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var items: [TranslationHistory] = []

    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let storageURLOverride: URL?

    init(storageURL: URL? = nil) {
        storageURLOverride = storageURL
        load()
    }

    @discardableResult
    func add(_ draft: TranslationDraft) -> TranslationHistory {
        let item = TranslationHistory(
            sourceText: draft.sourceText,
            translatedText: draft.translatedText,
            sourceLanguage: draft.sourceLanguage,
            targetLanguage: draft.targetLanguage,
            providerName: draft.providerName,
            modelName: draft.modelName
        )

        items.insert(item, at: 0)
        save()
        return item
    }

    func delete(id: UUID) {
        guard items.contains(where: { $0.id == id }) else { return }
        items.removeAll { $0.id == id }
        save()
    }

    func delete(at offsets: IndexSet) {
        let ids = offsets.compactMap { index -> UUID? in
            items.indices.contains(index) ? items[index].id : nil
        }
        guard !ids.isEmpty else { return }
        items.removeAll { ids.contains($0.id) }
        save()
    }

    func clear() {
        items.removeAll()
        save()
    }

    private func copyContainerHistoryIfNeeded(to destination: URL) {
        guard !FileManager.default.fileExists(atPath: destination.path) else { return }

        let source = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/com.wangbin.MacLiteTranslate/Data/Library/Application Support/MacLiteTranslate/history.json")
        guard FileManager.default.fileExists(atPath: source.path) else { return }

        try? FileManager.default.copyItem(at: source, to: destination)
    }

    private func load() {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else {
            items = []
            return
        }

        items = (try? decoder.decode([TranslationHistory].self, from: data)) ?? []
    }

    private func save() {
        guard let fileURL else { return }

        do {
            let data = try encoder.encode(items)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            assertionFailure("Failed to save translation history: \(error)")
        }
    }

    private var fileURL: URL? {
        if let storageURLOverride {
            let directoryURL = storageURLOverride.deletingLastPathComponent()
            try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            return storageURLOverride
        }

        guard let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }

        let directoryURL = baseURL.appendingPathComponent("MacLiteTranslate", isDirectory: true)
        try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let destination = directoryURL.appendingPathComponent("history.json")
        copyContainerHistoryIfNeeded(to: destination)
        return destination
    }
}
