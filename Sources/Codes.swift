import Foundation
import CryptoKit

struct Issue: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

enum Delivered {
    // Only called on text the user enters into the code field.
    static func parse(_ input: String) -> String? {
        guard input.utf8.count <= 4096 else { return nil }
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.range(of: #"^[a-zA-Z0-9]{4,10}$"#, options: .regularExpression) != nil,
           text.contains(where: \.isNumber) { return text }
        if text.range(of: #"^[0-9]{2,5}[ -][0-9]{2,5}$"#, options: .regularExpression) != nil {
            return text.filter(\.isNumber)
        }
        // A whole message must contain a code cue and exactly one candidate.
        guard text.range(of: #"(?i)\b(otp|code|passcode|pin|verification|one.time password)\b"#,
                         options: .regularExpression) != nil else { return nil }
        let pattern = #"(?<![\w])(?:[0-9]{3}[ -][0-9]{3}|[0-9]{4,8})(?![\w])"#
        guard let match = text.range(of: pattern, options: .regularExpression),
              text[match.upperBound...].range(of: pattern, options: .regularExpression) == nil
        else { return nil }
        return text[match].filter(\.isNumber)
    }
}

enum Site {
    // No URLs, wildcards, ports, suffix matching or display-time Unicode conversion.
    static func host(_ input: String) -> String? {
        guard input.utf8.count <= 253, input.utf8.allSatisfy({ $0 < 128 }) else { return nil }
        let value = input.lowercased()
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count >= 2, parts.last?.contains(where: \.isLetter) == true,
              parts.allSatisfy({ label in
                  (1...63).contains(label.count) && label.first != "-" && label.last != "-"
                  && label.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" }
              }) else { return nil }
        return value
    }
}

struct Account: Codable, Identifiable, Equatable {
    let id: UUID
    let label: String
    let host: String?
    let period: Int

    func available(on destination: String?) -> Bool {
        guard let destination else { return true } // Copy mode
        return host == destination && Site.host(destination) == destination
    }

    func remaining(at seconds: Int) -> Int { period - seconds % period }
}

struct Authenticator: Codable {
    enum Algorithm: String, Codable { case sha1 = "SHA1", sha256 = "SHA256", sha512 = "SHA512" }
    let account: Account
    private let key: Data
    private let digits: Int
    private let algorithm: Algorithm

    init(label: String, host: String, setup: String) throws {
        var title = label.trimmingCharacters(in: .whitespacesAndNewlines)
        var secret = setup.trimmingCharacters(in: .whitespacesAndNewlines)
        var period = 30, digits = 6
        var algorithm = Algorithm.sha1
        guard secret.utf8.count <= 4096 else { throw Issue("The setup key is too long.") }
        if secret.contains(":") {
            guard let url = URLComponents(string: secret),
                  url.scheme?.lowercased() == "otpauth", url.host?.lowercased() == "totp",
                  url.user == nil, url.password == nil, url.port == nil, url.fragment == nil,
                  let items = url.queryItems else { throw Issue("Use a TOTP setup key or otpauth://totp/ link.") }
            var params: [String: String] = [:]
            for item in items {
                let name = item.name.lowercased()
                guard params[name] == nil, let value = item.value else {
                    throw Issue("Check the parameters in the setup link.")
                }
                params[name] = value
            }
            guard let parsedKey = params["secret"],
                  let parsedDigits = Int(params["digits"] ?? "6"), [6, 8].contains(parsedDigits),
                  let parsedPeriod = Int(params["period"] ?? "30"), (15...120).contains(parsedPeriod),
                  let parsedAlgorithm = Algorithm(rawValue: (params["algorithm"] ?? "SHA1").uppercased()),
                  params["counter"] == nil else {
                throw Issue("Use TOTP with 6 or 8 digits, SHA1/256/512 and a period of 15–120 seconds.")
            }
            if title.isEmpty {
                title = String(url.path.dropFirst()).trimmingCharacters(in: .whitespacesAndNewlines)
            }
            secret = parsedKey
            digits = parsedDigits
            period = parsedPeriod
            algorithm = parsedAlgorithm
        }
        guard !title.isEmpty, title.count <= 80,
              !title.contains(where: { $0.isNewline }),
              title.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) })
        else { throw Issue("Enter an account name of up to 80 characters.") }
        let domain = host.trimmingCharacters(in: .whitespacesAndNewlines)
        let site = Site.host(domain)
        guard domain.isEmpty || site != nil else { throw Issue("Use a hostname such as login.example.com.") }
        guard let decoded = Self.decodeBase32(secret), (10...128).contains(decoded.count) else {
            throw Issue("Enter a valid Base32 setup key of at least 16 characters.")
        }
        account = Account(id: UUID(), label: title, host: site, period: period)
        self.key = decoded
        self.digits = digits
        self.algorithm = algorithm
    }

    private static func decodeBase32(_ input: String) -> Data? {
        guard input.utf8.allSatisfy({ $0 < 128 }) else { return nil }
        let bytes = Array(input.uppercased().filter { !$0.isWhitespace && $0 != "-" }.utf8)
        let values = bytes.prefix { $0 != 61 }
        let padding = bytes.count - values.count
        guard [0, 2, 4, 5, 7].contains(values.count % 8),
              padding == 0 || (bytes.count % 8 == 0 && padding < 8 && bytes.suffix(padding).allSatisfy { $0 == 61 })
        else { return nil }
        var result = Data(), buffer: UInt16 = 0, bits = 0
        for byte in values {
            let value: UInt8
            switch byte {
            case 65...90: value = byte - 65
            case 50...55: value = byte - 24
            default: return nil
            }
            buffer = (buffer << 5) | UInt16(value)
            bits += 5
            if bits >= 8 {
                bits -= 8
                result.append(UInt8(truncatingIfNeeded: buffer >> bits))
            }
        }
        return (buffer & ((1 << bits) - 1)) == 0 ? result : nil
    }

    func code(at seconds: Int) throws -> String {
        guard seconds >= 0, (15...120).contains(account.period), [6, 8].contains(digits),
              (10...128).contains(key.count) else { throw Issue("Invalid account or system clock.") }
        var counter = UInt64(seconds / account.period).bigEndian
        let message = withUnsafeBytes(of: &counter) { Data($0) }
        let secret = SymmetricKey(data: key)
        let mac: [UInt8]
        switch algorithm {
        case .sha1: mac = Array(HMAC<Insecure.SHA1>.authenticationCode(for: message, using: secret))
        case .sha256: mac = Array(HMAC<SHA256>.authenticationCode(for: message, using: secret))
        case .sha512: mac = Array(HMAC<SHA512>.authenticationCode(for: message, using: secret))
        }
        let offset = Int(mac[mac.count - 1] & 15)
        let value = mac[offset..<(offset + 4)].reduce(UInt32(0)) { ($0 << 8) | UInt32($1) } & 0x7fff_ffff
        return String(format: "%0*d", digits, value % (digits == 6 ? 1_000_000 : 100_000_000))
    }
}
