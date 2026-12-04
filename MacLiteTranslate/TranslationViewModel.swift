import Combine
import Foundation

/// 两个编辑面板的垂直滚动位置。
struct EditorScrollOffsets: Equatable {
    var source: CGFloat = 0
    var translated: CGFloat = 0
}

/// 按内容标识（历史记录 ID 或草稿 ID）分别保存滚动位置。
/// 只在主线程读写，不发布变化，滚动时不会触发整棵视图刷新。
final class EditorScrollStore {
    private var offsets: [UUID: EditorScrollOffsets] = [:]

    func offset(for key: UUID, panel: KeyPath<EditorScrollOffsets, CGFloat>) -> CGFloat {
        offsets[key]?[keyPath: panel] ?? 0
    }

    func record(_ offset: CGFloat, for key: UUID, panel: WritableKeyPath<EditorScrollOffsets, CGFloat>) {
        var current = offsets[key] ?? EditorScrollOffsets()
        guard current[keyPath: panel] != offset else { return }
        current[keyPath: panel] = offset
        offsets[key] = current
    }

    func current(for key: UUID) -> EditorScrollOffsets {
        offsets[key] ?? EditorScrollOffsets()
    }

    func seed(_ value: EditorScrollOffsets, for key: UUID) {
        offsets[key] = value
    }

    func forget(_ key: UUID) {
        offsets.removeValue(forKey: key)
    }

    func forgetAll() {
        offsets.removeAll()
    }
}

@MainActor
final class TranslationViewModel: ObservableObject {
    @Published var sourceText = ""
    @Published var translatedText = ""
    @Published var errorMessage: String?
    @Published var isTranslating = false
    /// 面板当前内容的标识。载入历史记录或产生新译文时会变，面板据此恢复各自的滚动位置。
    @Published private(set) var contentKey = UUID()

    let scrollStore = EditorScrollStore()

    func translate(settings: AppSettings) async -> TranslationDraft? {
        let input = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else {
            errorMessage = TranslationError.emptyInput.localizedDescription
            return nil
        }

        isTranslating = true
        errorMessage = nil

        do {
            let direction = settings.selectedDirection
            let provider = try settings.makeProvider()
            let result = try await provider.translate(text: input, direction: direction)
            translatedText = result
            isTranslating = false

            return TranslationDraft(
                sourceText: input,
                translatedText: result,
                sourceLanguage: direction.sourceLanguage,
                targetLanguage: direction.targetLanguage,
                providerName: provider.displayName,
                modelName: provider.modelName
            )
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            isTranslating = false
            return nil
        }
    }

    func load(history: TranslationHistory) {
        sourceText = history.sourceText
        translatedText = history.translatedText
        errorMessage = nil
        contentKey = history.id
    }

    /// 翻译成功后把当前内容归到新记录名下：原文保持当前滚动位置，译文从顶部开始。
    func adopt(history: TranslationHistory) {
        let current = scrollStore.current(for: contentKey)
        scrollStore.seed(
            EditorScrollOffsets(source: current.source, translated: 0),
            for: history.id
        )
        contentKey = history.id
    }

    func forgetScrollOffsets(for id: UUID) {
        scrollStore.forget(id)
    }

    func forgetAllScrollOffsets() {
        scrollStore.forgetAll()
    }
}
