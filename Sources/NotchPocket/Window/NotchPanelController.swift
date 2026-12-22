import AppKit
import SwiftUI

@MainActor
final class NotchPanelController {
    private let appState: AppState
    private var panel: NotchPanel
    private var trackingView: NotchTrackingView
    private var hostingView: NSHostingView<NotchRootView>
    private var geometry: NotchGeometry

    private var openWorkItem: DispatchWorkItem?
    private var closeWorkItem: DispatchWorkItem?
    private var shrinkWorkItem: DispatchWorkItem?
    nonisolated(unsafe) private var globalClickMonitor: Any?
    nonisolated(unsafe) private var localKeyMonitor: Any?
    private var isMouseInside = false

    init(appState: AppState) {
        self.appState = appState
        let currentGeo = NotchGeometry.current()
        self.geometry = currentGeo

        let initialRect = currentGeo.closedNotchRect
        self.panel = NotchPanel(contentRect: initialRect)
        self.trackingView = NotchTrackingView(frame: NSRect(origin: .zero, size: initialRect.size))
        self.hostingView = NSHostingView(rootView: NotchRootView(appState: appState))
        syncGeometryMetrics()

        hostingView.translatesAutoresizingMaskIntoConstraints = false
        trackingView.addSubview(hostingView)
        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: trackingView.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: trackingView.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: trackingView.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: trackingView.bottomAnchor)
        ])

        panel.contentView = trackingView

        trackingView.onMouseEntered = { [weak self] in
            self?.handleMouseEntered()
        }
        trackingView.onMouseExited = { [weak self] in
            self?.handleMouseExited()
        }
        trackingView.onDragEntered = { [weak self] in
            self?.handleDragEntered()
        }
        trackingView.onDragExited = { [weak self] in
            self?.appState.isDragHoveringNotch = false
        }
        trackingView.onFilesDropped = { [weak self] urls in
            self?.handleFilesDropped(urls)
        }

        appState.onLayoutChanged = { [weak self] in
            self?.handleLayoutChanged()
        }
        appState.onRequestCollapse = { [weak self] in
            self?.collapse(force: true)
        }
        appState.onRequestFocus = { [weak self] in
            self?.focusPanelForTyping()
        }

        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updateScreenGeometry()
            }
        }

        applyClosedState(animated: false)
        panel.orderFrontRegardless()
    }

    func toggle() {
        if appState.isExpanded {
            collapse(force: true)
        } else {
            expand()
        }
    }

    func expand(focus: Bool = false) {
        cancelTimers()
        geometry = NotchGeometry.current()
        syncGeometryMetrics()

        // Move panel to fixed transparent canvas ONCE (non-animated, 0ms) so SwiftUI springs run at full 60/120fps.
        if !appState.isCanvasMode {
            appState.isCanvasMode = true
            panel.setFrame(geometry.canvasRect, display: false)
        }
        trackingView.interactiveRect = geometry.visibleFrameInCanvas(phase: .expanded, tall: appState.isTallMode)

        if !appState.isExpanded {
            appState.isExpanded = true
            installExpandedMonitors()
            appState.onNotchExpanded()
            DispatchQueue.main.async { [weak self] in
                guard let self, self.appState.isExpanded else { return }
                withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                    self.appState.visualPhase = .expanded
                }
            }
        } else {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                appState.visualPhase = .expanded
            }
        }

        panel.orderFrontRegardless()
        if focus {
            focusPanelForTyping()
        }
    }

    func collapse(force: Bool = false) {
        cancelHoverTimers()
        if !force && (appState.isPinned || appState.isSearchOpen || appState.showSettings) {
            return
        }
        guard appState.isExpanded else {
            applyClosedState(animated: false)
            return
        }

        appState.isExpanded = false
        removeExpandedMonitors()
        appState.onNotchCollapsed()

        let nextPhase: NotchVisualPhase = appState.hasLiveNotchActivity ? .pill : .closed
        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
            appState.visualPhase = nextPhase
        }

        // Wait for spring collapse to settle, then shrink window so no large transparent overlay remains.
        shrinkWorkItem?.cancel()
        let shrink = DispatchWorkItem { [weak self] in
            guard let self, !self.appState.isExpanded else { return }
            self.applyClosedState(animated: false)
        }
        shrinkWorkItem = shrink
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32, execute: shrink)
    }

    func focusPanelForTyping() {
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKey()
    }

    func updateScreenGeometry() {
        geometry = NotchGeometry.current()
        syncGeometryMetrics()
        if appState.isExpanded {
            panel.setFrame(geometry.canvasRect, display: false)
            trackingView.interactiveRect = geometry.visibleFrameInCanvas(phase: .expanded, tall: appState.isTallMode)
        } else {
            applyClosedState(animated: false)
        }
    }

    private func syncGeometryMetrics() {
        appState.notchWidth = geometry.notchWidth
        appState.notchHeight = geometry.notchHeight
        appState.expandedWidth = geometry.expandedWidth
        appState.expandedHeight = geometry.expandedHeight(tall: appState.isTallMode)
    }

    private func handleLayoutChanged() {
        syncGeometryMetrics()
        if appState.isExpanded {
            trackingView.interactiveRect = geometry.visibleFrameInCanvas(phase: .expanded, tall: appState.isTallMode)
        } else {
            applyClosedState(animated: true)
        }
    }

    private func applyClosedState(animated: Bool) {
        appState.isCanvasMode = false
        trackingView.interactiveRect = nil
        let targetPhase: NotchVisualPhase = appState.hasLiveNotchActivity ? .pill : .closed
        let targetRect = appState.hasLiveNotchActivity ? geometry.closedPillRect : geometry.closedNotchRect
        if animated {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                appState.visualPhase = targetPhase
            }
        } else {
            appState.visualPhase = targetPhase
        }
        panel.setFrame(targetRect, display: true)
    }

    private func handleMouseEntered() {
        isMouseInside = true
        closeWorkItem?.cancel()
        closeWorkItem = nil

        guard appState.openOnHover, !appState.isExpanded else { return }
        openWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self, self.isMouseInside else { return }
            self.expand(focus: false)
        }
        openWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10, execute: item)
    }

    private func handleMouseExited() {
        isMouseInside = false
        openWorkItem?.cancel()
        openWorkItem = nil

        guard appState.isExpanded, !appState.isPinned, !appState.isSearchOpen, !appState.showSettings else {
            return
        }
        closeWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self, !self.isMouseInside else { return }
            self.collapse(force: false)
        }
        closeWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.26, execute: item)
    }

    private func handleDragEntered() {
        appState.isDragHoveringNotch = true
        appState.openTool(.files)
        if !appState.isExpanded {
            expand(focus: false)
        }
    }

    private func handleFilesDropped(_ urls: [URL]) {
        appState.isDragHoveringNotch = false
        appState.fileShelf.addFiles(urls)
        appState.openTool(.files)
        if !appState.isExpanded {
            expand(focus: false)
        }
    }

    private func installExpandedMonitors() {
        removeExpandedMonitors()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.appState.isExpanded, !self.appState.isPinned else { return }
                let mouseLoc = NSEvent.mouseLocation
                let visibleGlobal = self.geometry.visibleFrameInCanvas(phase: .expanded, tall: self.appState.isTallMode)
                    .offsetBy(dx: self.geometry.canvasRect.minX, dy: self.geometry.canvasRect.minY)
                if !visibleGlobal.contains(mouseLoc) {
                    self.collapse(force: true)
                }
            }
        }
        // Only intercept ⌘K and Esc; never intercept ⌘C, ⌘V, ⌘X, ⌘A, ⌘Z!
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.appState.isExpanded else { return event }
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            if flags == .command && event.charactersIgnoringModifiers?.lowercased() == "k" {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                    self.appState.isSearchOpen.toggle()
                }
                self.focusPanelForTyping()
                return nil
            }
            if event.keyCode == 53 {
                if self.appState.isSearchOpen {
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.88)) {
                        self.appState.isSearchOpen = false
                    }
                } else if self.appState.showSettings {
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.88)) {
                        self.appState.showSettings = false
                    }
                } else {
                    self.collapse(force: true)
                }
                return nil
            }
            return event
        }
    }

    private func removeExpandedMonitors() {
        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
            globalClickMonitor = nil
        }
        if let monitor = localKeyMonitor {
            NSEvent.removeMonitor(monitor)
            localKeyMonitor = nil
        }
    }

    private func cancelHoverTimers() {
        openWorkItem?.cancel()
        openWorkItem = nil
        closeWorkItem?.cancel()
        closeWorkItem = nil
    }

    private func cancelTimers() {
        cancelHoverTimers()
        shrinkWorkItem?.cancel()
        shrinkWorkItem = nil
    }

    deinit {
        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
        }
        if let monitor = localKeyMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}
