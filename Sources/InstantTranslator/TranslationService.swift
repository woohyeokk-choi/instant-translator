import Foundation

@MainActor
class TranslationService {
    private let apiClient: ClaudeAPIClient
    private let clipboardManager: ClipboardManager
    private let statusBarController: StatusBarController
    private var isProcessing = false

    init(apiClient: ClaudeAPIClient, clipboardManager: ClipboardManager, statusBarController: StatusBarController) {
        self.apiClient = apiClient
        self.clipboardManager = clipboardManager
        self.statusBarController = statusBarController
    }

    func handle(mode: TranslationMode) async {
        guard !isProcessing else { return }
        isProcessing = true

        defer {
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                self.isProcessing = false
            }
        }

        statusBarController.setIcon(.loading)

        do {
            let selectedText = try await captureSelectedText(preservingClipboard: false)
            let result = try await translate(text: selectedText, mode: mode)

            clipboardManager.writeText(result)
            try? await Task.sleep(nanoseconds: 50_000_000) // 50ms
            await clipboardManager.simulatePaste()

            statusBarController.setIcon(.idle)
        } catch let error as TranslationError {
            statusBarController.showError(error.errorDescription ?? "Unknown error")
        } catch {
            statusBarController.showError("Error: \(error.localizedDescription)")
        }
    }

    func translateSelectionForOverlay(mode: TranslationMode) async throws -> String {
        guard !isProcessing else {
            throw TranslationError.busy
        }

        isProcessing = true
        statusBarController.setIcon(.loading)

        defer {
            isProcessing = false
        }

        do {
            let selectedText = try await captureSelectedText(preservingClipboard: true)
            let result = try await translate(text: selectedText, mode: mode)
            statusBarController.setIcon(.idle)
            return result
        } catch {
            statusBarController.setIcon(.idle)
            throw error
        }
    }

    func handlePaste(mode: TranslationMode) async {
        guard !isProcessing else { return }
        isProcessing = true

        defer {
            isProcessing = false
        }

        statusBarController.setIcon(.loading)

        guard let clipboardText = clipboardManager.readText(), !clipboardText.isEmpty else {
            statusBarController.showError("Clipboard is empty")
            statusBarController.setIcon(.idle)
            return
        }

        do {
            let result = try await translate(text: clipboardText, mode: mode)

            clipboardManager.writeText(result)

            statusBarController.setIcon(.idle)
        } catch let error as TranslationError {
            statusBarController.showError(error.errorDescription ?? "Unknown error")
        } catch {
            statusBarController.showError("Error: \(error.localizedDescription)")
        }
    }

    private func captureSelectedText(preservingClipboard: Bool) async throws -> String {
        let previousChangeCount = clipboardManager.currentChangeCount()
        let clipboardSnapshot = preservingClipboard ? clipboardManager.saveClipboard() : []

        await clipboardManager.simulateCopy()
        let changed = await clipboardManager.waitForClipboardChange(previousChangeCount: previousChangeCount)

        defer {
            if preservingClipboard {
                clipboardManager.restoreClipboard(clipboardSnapshot)
            }
        }

        guard changed,
              let selectedText = clipboardManager.readText(),
              !selectedText.isEmpty else {
            throw TranslationError.noTextSelected
        }

        return selectedText
    }

    private func translate(text: String, mode: TranslationMode) async throws -> String {
        let targetLanguage = AppSettings.shared.targetLanguage
        return try await apiClient.send(text: text, mode: mode, targetLanguage: targetLanguage)
    }
}
