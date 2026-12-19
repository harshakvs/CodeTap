import AppKit
import Security

enum Browser {
    static let origin = "chrome-extension://dknbeildjobegmpknjcjdblnjpnljjfb/"
    struct Request: Decodable { let host: String }

    // Chrome starts this binary for one request. The origin argument is NOT
    // authentication by itself. Only present a picker for a signed Chrome parent.
    static func verifiedParent() -> Bool {
        var caller: SecCode?
        let attrs = [kSecGuestAttributePid as String: getppid()] as CFDictionary
        let rule = #"anchor apple generic and identifier "com.google.Chrome" and certificate leaf[subject.OU] = "EQHXZ8M8AV""#
        var requirement: SecRequirement?
        guard SecCodeCopyGuestWithAttributes(nil, attrs, [], &caller) == errSecSuccess, let caller,
              SecRequirementCreateWithString(rule as CFString, [], &requirement) == errSecSuccess,
              let requirement else { return false }
        return SecCodeCheckValidity(caller, [], requirement) == errSecSuccess
    }

    static func read(from input: FileHandle) -> String? {
        func exactly(_ count: Int) -> Data? {
            var data = Data()
            while data.count < count {
                guard let fragment = try? input.read(upToCount: count - data.count), !fragment.isEmpty else { return nil }
                data.append(fragment)
            }
            return data
        }
        guard let header = exactly(4) else { return nil }
        let size = Int(header.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) })
        guard (1...1024).contains(size), let data = exactly(size),
              let request = try? JSONDecoder().decode(Request.self, from: data),
              request.host.count <= 96, Site.host(request.host) == request.host else { return nil }
        return request.host
    }

    static func response(_ code: String?) -> Data {
        let json = code.map { ["code": $0] } ?? [:]
        let body = (try? JSONEncoder().encode(json)) ?? Data("{}".utf8)
        var size = UInt32(body.count)
        var data = withUnsafeBytes(of: &size) { Data($0) }
        data.append(body)
        return data
    }
}

@MainActor
final class Clipboard {
    private let board: NSPasteboard
    private var change: Int?
    private var timer: Timer?

    init(_ board: NSPasteboard = .general) { self.board = board }

    func copy(_ code: String, for interval: TimeInterval) throws {
        clear()
        let item = NSPasteboardItem()
        item.setString(code, forType: .string)
        // Hints respected by some clipboard managers.
        for name in ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType"] {
            item.setData(Data(), forType: .init(name))
        }
        board.prepareForNewContents(with: .currentHostOnly)
        guard board.writeObjects([item]) else { throw Issue("Couldn’t copy the code. Try again.") }
        change = board.changeCount
        let task = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.clear() }
        }
        timer = task
        RunLoop.main.add(task, forMode: .common)
    }

    func clear() {
        timer?.invalidate()
        timer = nil
        if change == board.changeCount { board.clearContents() }
        change = nil
    }
}
