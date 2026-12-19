import AppKit
import Foundation

@main @MainActor
struct Integration {
    static func main() throws {
        // Never read or write the user's general clipboard.
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let clipboard = Clipboard(board)
        try clipboard.copy("012345", for: 0.1)
        precondition(board.string(forType: .string) == "012345")
        RunLoop.main.run(until: Date().addingTimeInterval(0.25))
        precondition(board.string(forType: .string) == nil)
        try clipboard.copy("012345", for: 2)
        board.clearContents()
        board.setString("other", forType: .string)
        clipboard.clear()
        precondition(board.string(forType: .string) == "other")
        print("Clipboard expiry and replacement passed.")

        func message(_ json: String, length: UInt32? = nil) -> String? {
            let pipe = Pipe()
            var size = length ?? UInt32(json.utf8.count)
            pipe.fileHandleForWriting.write(withUnsafeBytes(of: &size) { Data($0) } + Data(json.utf8))
            pipe.fileHandleForWriting.closeFile()
            return Browser.read(from: pipe.fileHandleForReading)
        }
        precondition(message(#"{"host":"login.example.com"}"#) == "login.example.com")
        precondition(message(#"{"host":"evil.example/path"}"#) == nil)
        precondition(message(#"{"host":"evil.example:8080"}"#) == nil)
        precondition(message("{}", length: 1025) == nil)
        precondition(message("{}", length: 30) == nil)
        precondition(message("invalid") == nil)
        precondition(!Browser.verifiedParent())
        let reply = Browser.response("012345")
        precondition(reply.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) } == reply.count - 4)
        let body = try JSONDecoder().decode([String: String].self, from: reply.dropFirst(4))
        precondition(body == ["code": "012345"])
        precondition(String(decoding: Browser.response(nil).dropFirst(4), as: UTF8.self) == "{}")
        print("Native message framing, cancellation, validation and parent rejection passed.")

        guard CommandLine.arguments.contains("--keychain") else { return }
        let vault = Vault(service: "io.github.harshakvs.CodeSprig.tests." + UUID().uuidString)
        let item = try Authenticator(label: "Test fixture", host: "login.example.com",
                                     setup: "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ")
        try vault.add(item)
        defer { try? vault.delete(item.account) }
        let accounts = try vault.list()
        precondition(accounts == [item.account])
        let code = try vault.read(item.account).code(at: 59)
        precondition(code == "287082")
        try vault.delete(item.account)
        let after = try vault.list()
        precondition(after.isEmpty)
        print("Isolated Keychain add, list, read and delete passed.")
    }
}
