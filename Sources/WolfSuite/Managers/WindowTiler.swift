import Foundation
import AppKit
import ApplicationServices

enum TilePosition: String, CaseIterable, Identifiable {
    case leftHalf = "Left Half"
    case rightHalf = "Right Half"
    case topHalf = "Top Half"
    case bottomHalf = "Bottom Half"
    case maximize = "Maximize"
    case center = "Center"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .leftHalf: return "rectangle.lefthalf.filled"
        case .rightHalf: return "rectangle.righthalf.filled"
        case .topHalf: return "rectangle.tophalf.filled"
        case .bottomHalf: return "rectangle.bottomhalf.filled"
        case .maximize: return "arrow.up.left.and.arrow.down.right"
        case .center: return "rectangle.center.inset.filled"
        }
    }

    var shortcutHint: String {
        switch self {
        case .leftHalf: return "⌃⌥←"
        case .rightHalf: return "⌃⌥→"
        case .topHalf: return "⌃⌥↑"
        case .bottomHalf: return "⌃⌥↓"
        case .maximize: return "⌃⌥↩"
        case .center: return "⌃⌥C"
        }
    }
}

final class WindowTiler: ObservableObject {
    @Published var hasAccessibilityPermission: Bool = AXIsProcessTrusted()

    func checkPermission(prompt: Bool = false) {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt] as CFDictionary
        hasAccessibilityPermission = AXIsProcessTrustedWithOptions(options)
    }

    func snapFocusedWindow(to position: TilePosition) {
        checkPermission(prompt: false)
        guard hasAccessibilityPermission else {
            checkPermission(prompt: true)
            return
        }
        guard let app = NSWorkspace.shared.frontmostApplication,
              let screen = NSScreen.main else { return }

        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        var focusedWindowRef: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &focusedWindowRef)
        guard status == .success, let window = focusedWindowRef else { return }

        let visible = screen.visibleFrame
        let screenHeight = screen.frame.height
        // Accessibility uses top-left origin
        let topY = screenHeight - (visible.origin.y + visible.height)

        var targetRect: CGRect
        switch position {
        case .leftHalf:
            targetRect = CGRect(x: visible.minX, y: topY, width: visible.width / 2, height: visible.height)
        case .rightHalf:
            targetRect = CGRect(x: visible.minX + visible.width / 2, y: topY, width: visible.width / 2, height: visible.height)
        case .topHalf:
            targetRect = CGRect(x: visible.minX, y: topY, width: visible.width, height: visible.height / 2)
        case .bottomHalf:
            targetRect = CGRect(x: visible.minX, y: topY + visible.height / 2, width: visible.width, height: visible.height / 2)
        case .maximize:
            targetRect = CGRect(x: visible.minX, y: topY, width: visible.width, height: visible.height)
        case .center:
            let w = visible.width * 0.7
            let h = visible.height * 0.75
            targetRect = CGRect(x: visible.minX + (visible.width - w) / 2, y: topY + (visible.height - h) / 2, width: w, height: h)
        }

        var origin = targetRect.origin
        var size = targetRect.size
        if let posValue = AXValueCreate(.cgPoint, &origin) {
            AXUIElementSetAttributeValue(window as! AXUIElement, kAXPositionAttribute as CFString, posValue)
        }
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(window as! AXUIElement, kAXSizeAttribute as CFString, sizeValue)
        }
    }
}
