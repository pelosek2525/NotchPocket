import AppKit
import SwiftUI

@MainActor
final class NotchPanelController {
    private let appState: AppState
    private var panel: NotchPanel
    private var trackingView: NotchTrackingView
    private var hostingView: NSHostingView<AnyView>
    private var geometry: NotchGeometry

    private var openWorkItem: DispatchWorkItem?
    private var closeWorkItem: DispatchWorkItem?
    nonisolated(unsafe) private var globalClickMonitor: Any?
    nonisolated(unsafe) private var localKeyMonitor: Any?
    private var isMouseInside = false

    init(appState: AppState) {
        self.appState = appState
        self.geometry = NotchGeometry.current()
        self.appState.notchWidth = geometry.notchWidth
        self.appState.notchHeight = geometry.notchHeight

        let initialRect = geometry.closedNotchRect
        self.panel = NotchPanel(contentRect: initialRect)
        self.trackingView = NotchTrackingView(frame: NSRect(origin: .zero, size: initialRect.size))
        self.hostingView = NSHostingView(rootView: AnyView(Color.clear))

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
        trackingView.onFilesDropped = { [weak self] urls in
            self?.handleFilesDropped(urls)
        }

        appState.onLayoutChanged = { [weak self] in
            self?.refreshPresentation(animated: true)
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

        refreshPresentation(animated: false)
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
            geometry = NotchGeometry.current()
            appState.notchWidth = geometry.notchWidth
            appState.notchHeight = geometry.notchHeight
            hostingView.rootView = AnyView(NotchShellView(appState: appState))
            setPanelFrame(geometry.expandedRect(tall: appState.isTallMode), animated: true)
            installExpandedMonitors()
            appState.onNotchExpanded()
        } else {
            setPanelFrame(geometry.expandedRect(tall: appState.isTallMode), animated: true)
        }
        panel.orderFrontRegardless()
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
            refreshPresentation(animated: false)
            return
        }
        appState.isExpanded = false
        removeExpandedMonitors()
        appState.onNotchCollapsed()

        // Release expanded SwiftUI graph immediately for minimal RAM footprint.
        let targetRect: NSRect
        if appState.hasLiveNotchActivity {
            hostingView.rootView = AnyView(ClosedNotchPillView(appState: appState))
            targetRect = geometry.closedPillRect
        } else {
            hostingView.rootView = AnyView(Color.clear)
            targetRect = geometry.closedNotchRect
        }
        setPanelFrame(targetRect, animated: true)
    }

    func focusPanelForTyping() {
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKey()
    }

    func updateScreenGeometry() {
        geometry = NotchGeometry.current()
        appState.notchWidth = geometry.notchWidth
        appState.notchHeight = geometry.notchHeight
        refreshPresentation(animated: false)
    }

    private func refreshPresentation(animated: Bool) {
        if appState.isExpanded {
            setPanelFrame(geometry.expandedRect(tall: appState.isTallMode), animated: animated)
        } else if appState.hasLiveNotchActivity {
            hostingView.rootView = AnyView(ClosedNotchPillView(appState: appState))
            setPanelFrame(geometry.closedPillRect, animated: animated)
        } else {
            hostingView.rootView = AnyView(Color.clear)
            setPanelFrame(geometry.closedNotchRect, animated: animated)
        }
    }

    private func setPanelFrame(_ rect: NSRect, animated: Bool) {
        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.22
                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1.0, 0.36, 1.0)
                panel.animator().setFrame(rect, display: true)
            }
        } else {
            panel.setFrame(rect, display: true)
        }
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: item)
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28, execute: item)
    }

    private func handleDragEntered() {
        if !appState.isExpanded {
            appState.openTool(.files)
            expand(focus: false)
        }
    }

    private func handleFilesDropped(_ urls: [URL]) {
        appState.fileConverter.addFiles(urls)
        appState.openTool(.files)
        expand(focus: false)
    }

    private func installExpandedMonitors() {
        removeExpandedMonitors()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.appState.isExpanded, !self.appState.isPinned else { return }
                let mouseLoc = NSEvent.mouseLocation
                if !self.panel.frame.contains(mouseLoc) {
                    self.collapse(force: true)
                }
            }
        }
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.appState.isExpanded else { return event }
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            // Cmd+K toggles command palette
            if flags == .command && event.charactersIgnoringModifiers?.lowercased() == "k" {
                self.appState.isSearchOpen.toggle()
                self.focusPanelForTyping()
                return nil
            }
            // Esc closes overlay or collapses
            if event.keyCode == 53 {
                if self.appState.isSearchOpen {
                    self.appState.isSearchOpen = false
                } else if self.appState.showSettings {
                    self.appState.showSettings = false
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

    private func cancelTimers() {
        openWorkItem?.cancel()
        openWorkItem = nil
        closeWorkItem?.cancel()
        closeWorkItem = nil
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
