import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController!
    private var translationService: TranslationService!
    private var settingsWindowController: SettingsWindowController!
    private var selectionMonitor: SelectionMonitor!
    private var translationOverlayController: TranslationOverlayController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        AccessibilityChecker.checkAndPrompt()

        settingsWindowController = SettingsWindowController()
        translationOverlayController = TranslationOverlayController()

        let apiClient = ClaudeAPIClient()
        let clipboardManager = ClipboardManager()

        // Create status bar with callbacks first
        statusBarController = StatusBarController(
            onSettings: { [weak self] in self?.settingsWindowController.show() },
            onQuit: { NSApp.terminate(nil) },
            onPasteAndTranslate: { [weak self] in
                Task { @MainActor in
                    await self?.translationService.handlePaste(mode: .translate)
                }
            },
            onPasteAndFixGrammar: { [weak self] in
                Task { @MainActor in
                    await self?.translationService.handlePaste(mode: .grammarFix)
                }
            }
        )

        translationService = TranslationService(
            apiClient: apiClient,
            clipboardManager: clipboardManager,
            statusBarController: statusBarController
        )

        selectionMonitor = SelectionMonitor { [weak self] fallbackPoint, selectionBounds in
            Task { @MainActor in
                await self?.handleOverlayTranslationTrigger(fallbackPoint: fallbackPoint, selectionBounds: selectionBounds)
            }
        }
        selectionMonitor.start()

        HotKeyManager.shared.register(
            translateHandler: { [weak self] in
                Task { @MainActor in
                    await self?.translationService.handle(mode: .translate)
                }
            },
            grammarHandler: { [weak self] in
                Task { @MainActor in
                    await self?.translationService.handle(mode: .grammarFix)
                }
            }
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        selectionMonitor?.stop()
        translationOverlayController?.dismiss()
        HotKeyManager.shared.unregister()
    }

    @MainActor
    private func handleOverlayTranslationTrigger(fallbackPoint: CGPoint, selectionBounds: CGRect?) async {
        let targetLanguage = AppSettings.shared.targetLanguage
        translationOverlayController.showLoading(
            anchorRect: selectionBounds,
            fallbackPoint: fallbackPoint,
            targetLanguage: targetLanguage
        )

        do {
            let translatedText = try await translationService.translateSelectionForOverlay(mode: .translate)
            translationOverlayController.showResult(translatedText, targetLanguage: targetLanguage)
        } catch let error as TranslationError {
            translationOverlayController.showError(error.errorDescription ?? "Unknown error")
        } catch {
            translationOverlayController.showError("Error: \(error.localizedDescription)")
        }
    }
}
