import Combine
import Foundation

@MainActor
final class TranslationViewModel: ObservableObject {
    @Published var sourceText = ""
    @Published var translatedText = ""
    @Published var errorMessage: String?
    @Published var isTranslating = false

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
    }
}
