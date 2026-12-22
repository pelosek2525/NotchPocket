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
    private var deferredRefreshWorkItem: DispatchWorkItem?
    nonisolated(unsafe) private var globalClickMonitor: Any?
    nonisolated(unsafe) private var localKeyMonitor: Any?
    private var isMouseInside = false

    init(appState: AppState) {
        self.appState = appState
        let currentGeo = NotchGeometry.current()
        self.geometry = currentGeo

        // Keep panel permanently sized to the transparent canvasRect — ZERO NSWindow setFrame calls on open/close!
        let canvas = currentGeo.canvasRect
        self.panel = NotchPanel(contentRect: canvas)
        self.trackingView = NotchTrackingView(frame: NSRect(origin: .zero, size: canvas.size))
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
        appState.onSetHiddenForCapture = { [weak self] hidden in
            self?.hideForScreenCapture(hidden)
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

        updateCollapsedTrackingRect()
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
        if !appState.isExpanded {
            appState.isExpanded = true
            trackingView.interactiveRect = geometry.visibleFrameInCanvas(phase: .expanded, tall: appState.isTallMode)
            installExpandedMonitors()

            // Pure GPU scale+opacity spring — zero NSWindow resize, zero main-thread background work during open!
            withAnimation(.spring(response: 0.20, dampingFraction: 0.86)) {
                appState.visualPhase = .expanded
            }

            // Defer non-critical refreshes until AFTER the 200ms open spring completes.
            let refresh = DispatchWorkItem { [weak self] in
                guard let self, self.appState.isExpanded else { return }
                self.appState.onNotchExpanded()
            }
            deferredRefreshWorkItem = refresh
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.24, execute: refresh)
        }

        if focus {
            focusPanelForTyping()
        }
    }

    func collapse(force: Bool = false) {
        cancelTimers()
        if !force && (appState.isPinned || appState.isSearchOpen || appState.showSettings) {
            return
        }
        guard appState.isExpanded else {
            updateCollapsedTrackingRect()
            return
        }

        appState.isExpanded = false
        removeExpandedMonitors()
        appState.onNotchCollapsed()

        let nextPhase: NotchVisualPhase = appState.hasLiveNotchActivity ? .pill : .closed
        withAnimation(.spring(response: 0.16, dampingFraction: 0.94)) {
            appState.visualPhase = nextPhase
        }
        updateCollapsedTrackingRect()
    }

    func hideForScreenCapture(_ hidden: Bool) {
        panel.alphaValue = hidden ? 0.0 : 1.0
        if !hidden && appState.isExpanded {
            panel.orderFrontRegardless()
        }
    }

    func focusPanelForTyping() {
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    func updateScreenGeometry() {
        geometry = NotchGeometry.current()
        syncGeometryMetrics()
        panel.setFrame(geometry.canvasRect, display: true)
        if appState.isExpanded {
            trackingView.interactiveRect = geometry.visibleFrameInCanvas(phase: .expanded, tall: appState.isTallMode)
        } else {
            updateCollapsedTrackingRect()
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
            let targetPhase: NotchVisualPhase = appState.hasLiveNotchActivity ? .pill : .closed
            withAnimation(.spring(response: 0.18, dampingFraction: 0.88)) {
                appState.visualPhase = targetPhase
            }
            updateCollapsedTrackingRect()
        }
    }

    private func updateCollapsedTrackingRect() {
        let phase: NotchVisualPhase = appState.hasLiveNotchActivity ? .pill : .closed
        trackingView.interactiveRect = geometry.visibleFrameInCanvas(phase: phase, tall: false)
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.025, execute: item)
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.20, execute: item)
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
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.appState.isExpanded else { return event }
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            if flags == .command && event.charactersIgnoringModifiers?.lowercased() == "k" {
                let opening = !self.appState.isSearchOpen
                if opening {
                    self.focusPanelForTyping()
                }
                withAnimation(.spring(response: 0.16, dampingFraction: 0.90)) {
                    self.appState.isSearchOpen = opening
                }
                return nil
            }
            if event.keyCode == 53 {
                if self.appState.isSearchOpen {
                    withAnimation(.easeOut(duration: 0.12)) {
                        self.appState.isSearchOpen = false
                    }
                    return nil
                } else if self.appState.showSettings {
                    withAnimation(.easeOut(duration: 0.12)) {
                        self.appState.showSettings = false
                    }
                    return nil
                } else {
                    self.collapse(force: true)
                    return nil
                }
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

    private func cancelTimers() {
        openWorkItem?.cancel()
        openWorkItem = nil
        closeWorkItem?.cancel()
        closeWorkItem = nil
        deferredRefreshWorkItem?.cancel()
        deferredRefreshWorkItem = nil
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
