import AppKit
import SwiftUI
import Carbon.HIToolbox

private class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@main
@MainActor
final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var status: NSStatusItem?
    private var hotkey: EventHotKeyRef?
    private var panel: NSPanel?
    private var session: Session?
    private var previous: NSRunningApplication?
    private var destination: String?
    private var timeout: Timer?
    private let clipboard = Clipboard()
    private var responded = false

    static func main() {
        let app = NSApplication.shared
        let delegate = App()
        if let argument = CommandLine.arguments.dropFirst().first(where: { $0.hasPrefix("chrome-extension:") }) {
            guard argument == Browser.origin, Browser.verifiedParent(),
                  let host = Browser.read(from: .standardInput) else { exit(1) }
            delegate.destination = host
        }
        app.setActivationPolicy(.accessory)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Standard Edit menu enables paste and keyboard editing in an accessory app.
        let bar = NSMenu()
        let entry = bar.addItem(withTitle: "Edit", action: nil, keyEquivalent: "")
        let edit = NSMenu(title: "Edit")
        entry.submenu = edit
        for (name, key, selector) in [("Cut", "x", #selector(NSText.cut(_:))), ("Copy", "c", #selector(NSText.copy(_:))),
                                      ("Paste", "v", #selector(NSText.paste(_:))), ("Select All", "a", #selector(NSText.selectAll(_:)))] {
            edit.addItem(withTitle: name, action: selector, keyEquivalent: key)
        }
        NSApp.mainMenu = bar
        if destination == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            item.button?.image = NSImage(systemSymbolName: "ellipsis.rectangle", accessibilityDescription: "CodeTap")
            item.button?.target = self
            item.button?.action = #selector(toggle)
            item.button?.toolTip = "CodeTap"
            status = item
            registerShortcut()
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(secureClose), name: NSWorkspace.willSleepNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(secureClose), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        show()
    }

    private func registerShortcut() {
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { (NSApp.delegate as? App)?.toggle() }
            return noErr
        }, 1, &event, nil, nil)
        guard installed == noErr else { return }
        let id = EventHotKeyID(signature: 0x53505247, id: 1)
        if RegisterEventHotKey(UInt32(kVK_ANSI_O), UInt32(controlKey | optionKey), id,
                               GetApplicationEventTarget(), 0, &hotkey) == noErr {
            status?.button?.toolTip = "CodeTap  ⌃⌥O"
        }
    }

    @objc private func toggle() {
        if panel == nil { show() } else { close(restore: true) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if panel == nil { show() }
        return true
    }

    private func show() {
        previous = NSWorkspace.shared.frontmostApplication
        let state = Session(destination: destination, shortcut: hotkey != nil) { [weak self] code, lifetime in
            guard let self else { return }
            if self.destination != nil {
                self.reply(code)
            } else if let code {
                try self.clipboard.copy(code, for: lifetime)
                self.status?.button?.image = NSImage(systemSymbolName: "checkmark.circle.fill", accessibilityDescription: "Copied")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
                    self?.status?.button?.image = NSImage(systemSymbolName: "ellipsis.rectangle", accessibilityDescription: "CodeTap")
                }
            }
            self.close(restore: true)
        }
        state.load()
        session = state
        let root = PickerView(model: state) { [weak self] in self?.close(restore: true) }
        let content = NSHostingView(rootView: root)
        let size = content.fittingSize
        let window = KeyPanel(contentRect: .init(origin: .zero, size: size), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.hidesOnDeactivate = false
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.level = .floating
        content.wantsLayer = true
        content.layer?.cornerRadius = 18
        content.layer?.masksToBounds = true
        window.contentView = content
        window.delegate = self
        panel = window
        window.center()
        if let button = status?.button, let anchor = button.window, let screen = anchor.screen {
            let frame = screen.visibleFrame
            let left = max(frame.minX + 10, min(frame.maxX - size.width - 10, anchor.frame.midX - size.width / 2))
            window.setFrameTopLeftPoint(NSPoint(x: left, y: frame.maxY - 6))
        }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        timeout = Timer.scheduledTimer(withTimeInterval: destination == nil ? 180 : 55, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.close(restore: false) }
        }
    }

    private func reply(_ code: String?) {
        guard !responded else { return }
        responded = true
        try? FileHandle.standardOutput.write(contentsOf: Browser.response(code))
    }

    private func close(restore: Bool) {
        timeout?.invalidate()
        session?.close()
        session = nil
        panel?.delegate = nil
        panel?.orderOut(nil)
        panel = nil
        if restore, previous?.processIdentifier != getpid() { previous?.activate(options: []) }
        previous = nil
        if destination != nil {
            reply(nil)
            NSApp.terminate(nil)
        }
    }

    @objc private func secureClose() {
        clipboard.clear()
        close(restore: false)
    }

    func windowDidResignKey(_ notification: Notification) {
        guard session?.busy == false, panel?.attachedSheet == nil else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.panel?.isKeyWindow == false,
                  self.panel?.attachedSheet == nil, self.session?.busy == false else { return }
            self.close(restore: false)
        }
    }

    func applicationWillTerminate(_ notification: Notification) { clipboard.clear() }
}
