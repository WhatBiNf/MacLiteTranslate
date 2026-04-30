import Combine
import Foundation

@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var items: [TranslationHistory] = []

    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        load()
    }

    func add(_ draft: TranslationDraft) {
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
    }

    func delete(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) where items.indices.contains(index) {
            items.remove(at: index)
        }
        save()
    }

    func clear() {
        items.removeAll()
        save()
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
        guard let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }

        let directoryURL = baseURL.appendingPathComponent("MacLiteTranslate", isDirectory: true)
        try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        return directoryURL.appendingPathComponent("history.json")
    }
}
