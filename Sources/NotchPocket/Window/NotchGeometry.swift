import AppKit

struct NotchGeometry {
    let screen: NSScreen
    let hasPhysicalNotch: Bool
    let notchWidth: CGFloat
    let notchHeight: CGFloat

    static func current() -> NotchGeometry {
        let screen = preferredScreen()
        let frame = screen.frame
        let safeTop = screen.safeAreaInsets.top

        if safeTop > 0,
           let leftArea = screen.auxiliaryTopLeftArea,
           let rightArea = screen.auxiliaryTopRightArea {
            let computedWidth = max(140, frame.width - leftArea.width - rightArea.width)
            return NotchGeometry(
                screen: screen,
                hasPhysicalNotch: true,
                notchWidth: computedWidth,
                notchHeight: safeTop
            )
        }

        // Fallback pill for external displays or non-notch Macs
        return NotchGeometry(
            screen: screen,
            hasPhysicalNotch: false,
            notchWidth: 186,
            notchHeight: 28
        )
    }

    static func preferredScreen() -> NSScreen {
        // Prefer built-in display with notch if present, else main or first screen
        if let notched = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) {
            return notched
        }
        return NSScreen.main ?? NSScreen.screens[0]
    }

    var closedNotchRect: NSRect {
        let frame = screen.frame
        let width = notchWidth + 16 // slight horizontal cushion for hover hit target
        let height = max(notchHeight, 28)
        let x = frame.midX - width / 2
        let y = frame.maxY - height
        return NSRect(x: x, y: y, width: width, height: height)
    }

    var closedPillRect: NSRect {
        let frame = screen.frame
        let extraWing: CGFloat = 132 // 66pt each side of physical notch
        let width = notchWidth + extraWing
        let height = max(notchHeight, 32)
        let x = frame.midX - width / 2
        let y = frame.maxY - height
        return NSRect(x: x, y: y, width: width, height: height)
    }

    func expandedRect(tall: Bool) -> NSRect {
        let frame = screen.frame
        let width: CGFloat = min(656, frame.width - 32)
        let contentHeight: CGFloat = tall ? 520 : 416
        let height = notchHeight + contentHeight
        let x = frame.midX - width / 2
        let y = frame.maxY - height
        return NSRect(x: x, y: y, width: width, height: height)
    }
}
