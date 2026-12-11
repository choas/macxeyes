import AppKit
import ServiceManagement

/// Floating, borderless and never active, so it does not take focus from other apps.
private final class EyesPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@main
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private static let shared = AppDelegate()
    private static let sizes: [(String, CGFloat)] = [
        ("Tiny", 40), ("Small", 65), ("Medium", 100), ("Large", 160), ("Huge", 280),
    ]

    private let settings = Settings()
    private let menu = NSMenu()
    private var panel: EyesPanel?
    private var eyesView: EyesView?
    private var statusItem: NSStatusItem?
    private var mouseMonitor: Any?

    static func main() {
        let app = NSApplication.shared
        app.delegate = shared
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        menu.delegate = self
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "eyes", accessibilityDescription: "macxeyes")
        item.menu = menu
        statusItem = item

        showPanel()

        // Mouse events need no Accessibility or Input Monitoring permission, only keyboard events do.
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        ) { [weak self] _ in
            self?.eyesView?.wake()
        }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        layoutPanel()
    }

    // MARK: - Panel

    private func showPanel() {
        panel?.delegate = nil
        panel?.contentView = nil
        panel?.close()

        let panel = EyesPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.level = settings.onTop ? .floating : .normal
        // Only ever set this to true: assigning false makes AppKit catch clicks on the
        // transparent parts as well. Turning it off therefore builds a new panel.
        if settings.clickThrough { panel.ignoresMouseEvents = true }

        let view = EyesView(style: settings.style, blinkEnabled: settings.blink)
        view.menu = menu
        panel.contentView = view
        self.panel = panel
        eyesView = view

        layoutPanel()
        panel.delegate = self
        panel.orderFrontRegardless()
    }

    private func layoutPanel() {
        guard let panel else { return }
        let scale = settings.size / 100
        let canvas = settings.style.canvas
        let size = CGSize(width: (canvas.width * scale).rounded(), height: (canvas.height * scale).rounded())
        let center = settings.center ?? defaultCenter(for: size)
        let wanted = CGRect(x: (center.x - size.width / 2).rounded(), y: (center.y - size.height / 2).rounded(),
                            width: size.width, height: size.height)
        panel.setFrame(onScreen(wanted), display: true)
        eyesView?.wake()
    }

    private func defaultCenter(for size: CGSize) -> CGPoint {
        let area = NSScreen.main?.visibleFrame ?? .zero
        return CGPoint(x: area.maxX - size.width / 2 - 40, y: area.maxY - size.height / 2 - 40)
    }

    /// Pulls the eyes back if their place is gone, for example after unplugging a display.
    private func onScreen(_ frame: CGRect) -> CGRect {
        let center = CGPoint(x: frame.midX, y: frame.midY)
        if NSScreen.screens.contains(where: { $0.frame.contains(center) }) { return frame }
        guard let area = NSScreen.main?.visibleFrame else { return frame }
        var moved = frame
        moved.origin.x = min(max(frame.minX, area.minX), max(area.maxX - frame.width, area.minX))
        moved.origin.y = min(max(frame.minY, area.minY), max(area.maxY - frame.height, area.minY))
        return moved
    }

    func windowDidMove(_ notification: Notification) {
        eyesView?.wake()
        // Only a drag by the user counts as a new position, not our own layout.
        if let panel, NSEvent.pressedMouseButtons & 1 == 1 {
            settings.center = CGPoint(x: panel.frame.midX, y: panel.frame.midY)
        }
    }

    // MARK: - Menu (status item and right click on the eyes)

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        menu.addItem(.sectionHeader(title: "Eyes"))
        for style in EyeStyle.allCases {
            let item = add(style.title, #selector(pickStyle), checked: style == settings.style)
            item.representedObject = style.rawValue
            item.image = style.thumbnail(height: 20)
        }

        menu.addItem(.separator())
        let sizeMenu = NSMenu()
        for (title, size) in Self.sizes {
            let item = add(title, #selector(pickSize), checked: size == settings.size, to: sizeMenu)
            item.representedObject = Double(size)
        }
        let sizeItem = NSMenuItem(title: "Size", action: nil, keyEquivalent: "")
        sizeItem.submenu = sizeMenu
        menu.addItem(sizeItem)

        add("Blink", #selector(toggleBlink), checked: settings.blink)
        add("Always on Top", #selector(toggleOnTop), checked: settings.onTop)
        add("Click Through", #selector(toggleClickThrough), checked: settings.clickThrough)
        add("Reset Position", #selector(resetPosition))

        menu.addItem(.separator())
        add("Launch at Login", #selector(toggleLogin), checked: SMAppService.mainApp.status == .enabled)
        add("Quit macxeyes", #selector(quit))
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, checked: Bool = false, to target: NSMenu? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = checked ? .on : .off
        (target ?? menu).addItem(item)
        return item
    }

    @objc private func pickStyle(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let style = EyeStyle(rawValue: raw) else { return }
        settings.style = style
        eyesView?.style = style
        layoutPanel()
    }

    @objc private func pickSize(_ sender: NSMenuItem) {
        guard let size = sender.representedObject as? Double else { return }
        settings.size = size
        layoutPanel()
    }

    @objc private func toggleBlink() {
        settings.blink.toggle()
        eyesView?.blinkEnabled = settings.blink
    }

    @objc private func toggleOnTop() {
        settings.onTop.toggle()
        panel?.level = settings.onTop ? .floating : .normal
    }

    @objc private func toggleClickThrough() {
        settings.clickThrough.toggle()
        showPanel()
    }

    @objc private func resetPosition() {
        settings.center = nil
        layoutPanel()
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSApp.activate()
            NSAlert(error: error).runModal()
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
