import Cocoa

@MainActor
final class SelectionMonitor {
    typealias TriggerHandler = (_ fallbackPoint: CGPoint, _ selectionBounds: CGRect?) -> Void

    private struct PendingSelection {
        let timestamp: Date
        let mouseLocation: CGPoint
    }

    private let triggerHandler: TriggerHandler
    private var mouseMonitor: Any?
    private var flagsMonitor: Any?
    private var pendingSelection: PendingSelection?
    private var isControlPressed = false

    private let triggerWindow: TimeInterval = 1.0

    init(triggerHandler: @escaping TriggerHandler) {
        self.triggerHandler = triggerHandler
    }

    func start() {
        stop()

        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { [weak self] _ in
            Task { @MainActor in
                self?.recordSelectionCandidate()
            }
        }

        flagsMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            Task { @MainActor in
                self?.handleFlagsChanged(event)
            }
        }
    }

    func stop() {
        if let mouseMonitor {
            NSEvent.removeMonitor(mouseMonitor)
            self.mouseMonitor = nil
        }

        if let flagsMonitor {
            NSEvent.removeMonitor(flagsMonitor)
            self.flagsMonitor = nil
        }

        pendingSelection = nil
        isControlPressed = false
    }

    private func recordSelectionCandidate() {
        guard AppSettings.shared.overlayTriggerEnabled else {
            return
        }

        guard !isInstantTranslatorFrontmost else {
            return
        }

        pendingSelection = PendingSelection(timestamp: Date(), mouseLocation: NSEvent.mouseLocation)
    }

    private func handleFlagsChanged(_ event: NSEvent) {
        let controlIsPressed = event.modifierFlags.contains(.control)
        defer { isControlPressed = controlIsPressed }

        guard AppSettings.shared.overlayTriggerEnabled else {
            return
        }

        guard controlIsPressed, !isControlPressed else {
            return
        }

        guard !isInstantTranslatorFrontmost else {
            return
        }

        guard let pendingSelection,
              Date().timeIntervalSince(pendingSelection.timestamp) <= triggerWindow else {
            return
        }

        self.pendingSelection = nil
        triggerHandler(pendingSelection.mouseLocation, SelectionGeometryResolver.currentSelectionBounds())
    }

    private var isInstantTranslatorFrontmost: Bool {
        NSWorkspace.shared.frontmostApplication?.processIdentifier == ProcessInfo.processInfo.processIdentifier
    }
}
