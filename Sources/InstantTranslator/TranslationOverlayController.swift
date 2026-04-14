import Cocoa
import SwiftUI

enum TranslationOverlayState {
    case loading
    case result
    case error
}

@MainActor
final class TranslationOverlayViewModel: ObservableObject {
    @Published var state: TranslationOverlayState = .loading
    @Published var message: String = ""
    @Published var targetLanguage: String = LanguageCatalog.defaultTargetLanguage

    var title: String {
        switch state {
        case .loading:
            return "Translating"
        case .result:
            return targetLanguage
        case .error:
            return "Translation Failed"
        }
    }

    var subtitle: String {
        switch state {
        case .loading:
            return "Preparing preview"
        case .result:
            return "Click to copy"
        case .error:
            return "Press Esc or click elsewhere"
        }
    }
}

@MainActor
final class TranslationOverlayController {
    private final class OverlayPanel: NSPanel {
        override var canBecomeKey: Bool { false }
        override var canBecomeMain: Bool { false }
    }

    private let panelSize = NSSize(width: 340, height: 176)
    private let viewModel = TranslationOverlayViewModel()

    private var panel: OverlayPanel?
    private var dismissalTask: Task<Void, Never>?
    private var globalMouseMonitor: Any?
    private var globalKeyMonitor: Any?
    private var currentAnchorRect: CGRect?
    private var currentFallbackPoint: CGPoint = .zero

    func showLoading(anchorRect: CGRect?, fallbackPoint: CGPoint, targetLanguage: String) {
        currentAnchorRect = anchorRect
        currentFallbackPoint = fallbackPoint
        viewModel.targetLanguage = targetLanguage
        viewModel.message = "Looking up translation..."
        viewModel.state = .loading

        presentPanel()
        installDismissMonitors()
        cancelDismissal()
    }

    func showResult(_ text: String, targetLanguage: String) {
        viewModel.targetLanguage = targetLanguage
        viewModel.message = text
        viewModel.state = .result

        presentPanel()
        scheduleDismiss(after: AppSettings.shared.overlayDismissDelay)
    }

    func showError(_ message: String) {
        viewModel.message = message
        viewModel.state = .error

        presentPanel()
        scheduleDismiss(after: max(4.0, AppSettings.shared.overlayDismissDelay / 2.0))
    }

    func dismiss() {
        cancelDismissal()
        removeDismissMonitors()
        panel?.orderOut(nil)
    }

    private func presentPanel() {
        let panel = ensurePanel()
        position(panel, anchorRect: currentAnchorRect, fallbackPoint: currentFallbackPoint)
        panel.orderFrontRegardless()
    }

    private func ensurePanel() -> OverlayPanel {
        if let panel {
            return panel
        }

        let rootView = TranslationOverlayView(
            viewModel: viewModel,
            onCopy: { [weak self] in
                self?.copyCurrentMessage()
            }
        )

        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = NSRect(origin: .zero, size: panelSize)

        let panel = OverlayPanel(
            contentRect: NSRect(origin: .zero, size: panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient]
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = false
        panel.isMovableByWindowBackground = false
        panel.isReleasedWhenClosed = false
        panel.contentView = hostingView

        self.panel = panel
        return panel
    }

    private func position(_ panel: NSPanel, anchorRect: CGRect?, fallbackPoint: CGPoint) {
        let referencePoint = anchorRect.map { CGPoint(x: $0.midX, y: $0.midY) } ?? fallbackPoint
        let screen = NSScreen.screens.first { $0.frame.contains(referencePoint) } ?? NSScreen.main
        let visibleFrame = screen?.visibleFrame ?? NSScreen.screens.first?.visibleFrame ?? CGRect(origin: .zero, size: panelSize)

        var origin = CGPoint(
            x: referencePoint.x - panelSize.width / 2.0,
            y: fallbackPoint.y + 18.0
        )

        if let anchorRect {
            let aboveOriginY = anchorRect.maxY + 18.0
            let belowOriginY = anchorRect.minY - panelSize.height - 18.0
            origin.y = aboveOriginY + panelSize.height <= visibleFrame.maxY ? aboveOriginY : belowOriginY
        }

        let horizontalPadding: CGFloat = 8.0
        let verticalPadding: CGFloat = 8.0
        origin.x = min(max(origin.x, visibleFrame.minX + horizontalPadding), visibleFrame.maxX - panelSize.width - horizontalPadding)
        origin.y = min(max(origin.y, visibleFrame.minY + verticalPadding), visibleFrame.maxY - panelSize.height - verticalPadding)

        panel.setFrame(NSRect(origin: origin, size: panelSize), display: true)
    }

    private func copyCurrentMessage() {
        guard viewModel.state == .result else {
            return
        }

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(viewModel.message, forType: .string)
        dismiss()
    }

    private func installDismissMonitors() {
        removeDismissMonitors()

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            Task { @MainActor in
                self?.dismiss()
            }
        }

        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 53 else {
                return
            }

            Task { @MainActor in
                self?.dismiss()
            }
        }
    }

    private func removeDismissMonitors() {
        if let globalMouseMonitor {
            NSEvent.removeMonitor(globalMouseMonitor)
            self.globalMouseMonitor = nil
        }

        if let globalKeyMonitor {
            NSEvent.removeMonitor(globalKeyMonitor)
            self.globalKeyMonitor = nil
        }
    }

    private func scheduleDismiss(after delay: TimeInterval) {
        cancelDismissal()
        dismissalTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            self?.dismiss()
        }
    }

    private func cancelDismissal() {
        dismissalTask?.cancel()
        dismissalTask = nil
    }
}
