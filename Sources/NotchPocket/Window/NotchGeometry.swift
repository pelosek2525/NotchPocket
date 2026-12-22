import AppKit

enum NotchVisualPhase: Equatable {
    case closed
    case pill
    case expanded
}

struct NotchGeometry {
    let screen: NSScreen
    let hasPhysicalNotch: Bool
    let notchWidth: CGFloat
    let notchHeight: CGFloat

    static let shadowMarginX: CGFloat = 28
    static let shadowMarginBottom: CGFloat = 44
    static let pillExtraWing: CGFloat = 148
    static let standardContentHeight: CGFloat = 444
    static let tallContentHeight: CGFloat = 540

    static func current() -> NotchGeometry {
        let screen = preferredScreen()
        let frame = screen.frame
        let safeTop = screen.safeAreaInsets.top

        if safeTop > 0,
           let leftArea = screen.auxiliaryTopLeftArea,
           let rightArea = screen.auxiliaryTopRightArea {
            let computedWidth = max(144, frame.width - leftArea.width - rightArea.width)
            return NotchGeometry(
                screen: screen,
                hasPhysicalNotch: true,
                notchWidth: computedWidth,
                notchHeight: safeTop
            )
        }

        return NotchGeometry(
            screen: screen,
            hasPhysicalNotch: false,
            notchWidth: 186,
            notchHeight: 28
        )
    }

    static func preferredScreen() -> NSScreen {
        if let notched = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) {
            return notched
        }
        return NSScreen.main ?? NSScreen.screens[0]
    }

    var expandedWidth: CGFloat {
        min(676, screen.frame.width - 40)
    }

    func expandedHeight(tall: Bool) -> CGFloat {
        notchHeight + (tall ? Self.tallContentHeight : Self.standardContentHeight)
    }

    var closedWidth: CGFloat {
        notchWidth + 16
    }

    var closedHeight: CGFloat {
        max(notchHeight, 28)
    }

    var pillWidth: CGFloat {
        notchWidth + Self.pillExtraWing
    }

    var pillHeight: CGFloat {
        max(notchHeight, 34)
    }

    var closedNotchRect: NSRect {
        let frame = screen.frame
        let x = frame.midX - closedWidth / 2
        let y = frame.maxY - closedHeight
        return NSRect(x: x, y: y, width: closedWidth, height: closedHeight)
    }

    var closedPillRect: NSRect {
        let frame = screen.frame
        let x = frame.midX - pillWidth / 2
        let y = frame.maxY - pillHeight
        return NSRect(x: x, y: y, width: pillWidth, height: pillHeight)
    }

    /// Fixed transparent canvas used while animating/expanded so SwiftUI animates at 60/120fps with zero NSWindow resize jitter.
    var canvasRect: NSRect {
        let frame = screen.frame
        let width = expandedWidth + Self.shadowMarginX * 2
        let height = expandedHeight(tall: true) + Self.shadowMarginBottom
        let x = frame.midX - width / 2
        let y = frame.maxY - height
        return NSRect(x: x, y: y, width: width, height: height)
    }

    /// Returns the interactive visible frame in canvas-local AppKit coordinates (bottom-left origin).
    func visibleFrameInCanvas(phase: NotchVisualPhase, tall: Bool) -> NSRect {
        let canvas = canvasRect
        let w: CGFloat
        let h: CGFloat
        switch phase {
        case .closed:
            w = closedWidth
            h = closedHeight
        case .pill:
            w = pillWidth
            h = pillHeight
        case .expanded:
            w = expandedWidth
            h = expandedHeight(tall: tall)
        }
        return NSRect(
            x: (canvas.width - w) / 2,
            y: canvas.height - h,
            width: w,
            height: h
        )
    }
}
