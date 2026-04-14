import ApplicationServices
import Cocoa

enum SelectionGeometryResolver {
    static func currentSelectionBounds() -> CGRect? {
        guard let focusedElement = focusedElement(),
              let selectedRangeValue = selectedTextRangeValue(for: focusedElement) else {
            return nil
        }

        var boundsRef: CFTypeRef?
        let error = AXUIElementCopyParameterizedAttributeValue(
            focusedElement,
            kAXBoundsForRangeParameterizedAttribute as CFString,
            selectedRangeValue,
            &boundsRef
        )

        guard error == .success,
              let boundsRef,
              CFGetTypeID(boundsRef) == AXValueGetTypeID() else {
            return nil
        }

        let boundsValue = unsafeBitCast(boundsRef, to: AXValue.self)
        guard AXValueGetType(boundsValue) == .cgRect else {
            return nil
        }

        var bounds = CGRect.zero
        guard AXValueGetValue(boundsValue, .cgRect, &bounds),
              !bounds.isNull,
              bounds.width >= 0,
              bounds.height >= 0 else {
            return nil
        }

        return bounds
    }

    private static func focusedElement() -> AXUIElement? {
        let systemWideElement = AXUIElementCreateSystemWide()
        var focusedElementRef: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(
            systemWideElement,
            kAXFocusedUIElementAttribute as CFString,
            &focusedElementRef
        )

        guard error == .success,
              let focusedElementRef,
              CFGetTypeID(focusedElementRef) == AXUIElementGetTypeID() else {
            return nil
        }

        return unsafeBitCast(focusedElementRef, to: AXUIElement.self)
    }

    private static func selectedTextRangeValue(for element: AXUIElement) -> AXValue? {
        var selectedRangeRef: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(
            element,
            kAXSelectedTextRangeAttribute as CFString,
            &selectedRangeRef
        )

        guard error == .success,
              let selectedRangeRef,
              CFGetTypeID(selectedRangeRef) == AXValueGetTypeID() else {
            return nil
        }

        let selectedRangeValue = unsafeBitCast(selectedRangeRef, to: AXValue.self)
        guard AXValueGetType(selectedRangeValue) == .cfRange else {
            return nil
        }

        return selectedRangeValue
    }
}
