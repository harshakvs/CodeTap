import SwiftUI
import AppKit

@main
@MainActor
struct Render {
    static func main() throws {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        for name in ["picker", "chrome", "add", "empty"] {
            let session = Session(destination: name == "chrome" ? "login.example.com" : nil,
                                  shortcut: name != "chrome") { _, _ in }
            if name != "empty" {
                session.accounts = [Account(id: UUID(), label: "Example · Personal", host: "login.example.com", period: 30)]
                if name == "picker" {
                    session.accounts.append(Account(id: UUID(), label: "Studio · Work", host: "id.example.org", period: 60))
                }
            }
            session.adding = name == "add"
            if name == "chrome" { session.input = "084621" }
            let content = NSHostingView(rootView: PickerView(model: session, dismiss: {}))
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: content.fittingSize),
                                  styleMask: .borderless, backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: name == "chrome" ? .darkAqua : .aqua)
            window.contentView = content
            content.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.15))
            let image = content.bitmapImageRepForCachingDisplay(in: content.bounds)!
            content.cacheDisplay(in: content.bounds, to: image)
            try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: ".build/\(name).png"))
            print(name, image.pixelsWide, image.pixelsHigh)
        }
    }
}
