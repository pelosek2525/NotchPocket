import AppKit
import Carbon
import SwiftUI

private var globalHotKeyCallback: (() -> Void)?

private func carbonHotKeyHandler(
    nextHandler: EventHandlerCallRef?,
    event: EventRef?,
    userData: UnsafeMutableRawPointer?
) -> OSStatus {
    globalHotKeyCallback?()
    return noErr
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var appState: AppState!
    private var panelController: NotchPanelController!
    private var statusItem: NSStatusItem?
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        // Essential for accessory/menu-bar apps so ⌘C, ⌘V, ⌘X, ⌘A, ⌘Z work in all TextFields & NSTextViews!
        NSApp.mainMenu = buildMainMenu()

        appState = AppState()
        panelController = NotchPanelController(appState: appState)

        setupStatusItem()
        registerGlobalHotKey()
    }

    func applicationWillTerminate(_ notification: Notification) {
        appState?.shutdown()
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
        }
        globalHotKeyCallback = nil
    }

    private func buildMainMenu() -> NSMenu {
        let mainMenu = NSMenu()

        // App menu
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit NotchPocket", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // Edit menu — routed through Responder Chain (target = nil) so every input receives native shortcuts
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(redoItem)
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        return mainMenu
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "rectangle.topthird.inset.filled", accessibilityDescription: "NotchPocket")
            image?.isTemplate = true
            button.image = image
            button.toolTip = "NotchPocket (⌥Space)"
        }

        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    private func registerGlobalHotKey() {
        globalHotKeyCallback = { [weak self] in
            Task { @MainActor in
                self?.panelController.toggle()
            }
        }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            carbonHotKeyHandler,
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )

        // Option + Space (keyCode 49 = Space, optionKey)
        let hotKeyID = EventHotKeyID(signature: OSType(0x4E504B54), id: 1) // 'NPKT'
        RegisterEventHotKey(
            UInt32(kVK_Space),
            UInt32(optionKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    @objc private func toggleNotchAction() {
        panelController.toggle()
    }

    @objc private func openAIChatAction() {
        appState.openTool(.aiChat)
        panelController.expand(focus: true)
    }

    @objc private func openFileShelfAction() {
        appState.openTool(.files)
        panelController.expand(focus: false)
    }

    @objc private func togglePinAction() {
        appState.isPinned.toggle()
    }

    @objc private func toggleClipboardAction() {
        appState.clipboardEnabled.toggle()
    }

    @objc private func openSettingsAction() {
        appState.showSettings = true
        panelController.expand(focus: true)
    }

    @objc private func quitAction() {
        NSApp.terminate(nil)
    }
}

extension AppDelegate: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let ram = String(format: "%.1f MB", MemoryMonitor.currentFootprintMB())
        let header = NSMenuItem(title: "NotchPocket · RAM \(ram)", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        let toggle = NSMenuItem(title: appState.isExpanded ? "Collapse Notch" : "Open Notch (⌥Space)", action: #selector(toggleNotchAction), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)

        let ai = NSMenuItem(title: "Quick AI Chat", action: #selector(openAIChatAction), keyEquivalent: "")
        ai.target = self
        menu.addItem(ai)

        let shelf = NSMenuItem(title: "File Shelf", action: #selector(openFileShelfAction), keyEquivalent: "")
        shelf.target = self
        menu.addItem(shelf)

        let pin = NSMenuItem(title: appState.isPinned ? "Unpin Panel" : "Keep Panel Open", action: #selector(togglePinAction), keyEquivalent: "")
        pin.state = appState.isPinned ? .on : .off
        pin.target = self
        menu.addItem(pin)

        let clip = NSMenuItem(title: "Track Clipboard", action: #selector(toggleClipboardAction), keyEquivalent: "")
        clip.state = appState.clipboardEnabled ? .on : .off
        clip.target = self
        menu.addItem(clip)

        menu.addItem(.separator())

        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettingsAction), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let quit = NSMenuItem(title: "Quit NotchPocket", action: #selector(quitAction), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
    }
}
