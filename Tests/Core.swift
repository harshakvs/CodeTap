import Foundation

@main
struct Checks {
    static func main() throws {
        var count = 0
        func check(_ result: Bool, line: UInt = #line) {
            precondition(result, "Failed at line \(line)")
            count += 1
        }
        // Public RFC 6238 Appendix B fixtures. Never use these keys for an account.
        let sha1 = "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ"
        let fixtures = [
            ("SHA1", sha1, ["94287082","07081804","14050471","89005924","69279037","65353130"]),
            ("SHA256", sha1 + "GEZDGNBVGY3TQOJQGEZA====", ["46119246","68084774","67062674","91819424","90698825","77737706"]),
            ("SHA512", sha1 + sha1 + sha1 + "GEZDGNA=", ["90693936","25091201","99943326","93441116","38618901","47863826"])
        ]
        let times = [59, 1111111109, 1111111111, 1234567890, 2000000000, 20000000000]
        for (name, key, codes) in fixtures {
            let setup = "otpauth://totp/Example%20Co?secret=\(key)&digits=8&algorithm=\(name)"
            let item = try Authenticator(label: "", host: "EXAMPLE.com", setup: setup)
            check(item.account.label == "Example Co")
            check(item.account.host == "example.com")
            for (time, code) in zip(times, codes) {
                check(try item.code(at: time) == code)
            }
        }
        let item = try Authenticator(label: "Demo", host: "", setup: sha1.lowercased())
        check(try item.code(at: 59) == "287082")
        check(item.account.remaining(at: 60) == 30)
        check(item.account.remaining(at: 59) == 1)
        check(item.account.available(on: nil))
        check(!item.account.available(on: "a.example"))
        let long = try Authenticator(label: "Demo", host: "login.example", setup: "otpauth://totp/a?secret=\(sha1)&period=60")
        check(try long.code(at: 119) == "287082")
        check(long.account.available(on: "login.example"))
        check(!long.account.available(on: "sub.login.example"))
        check(!long.account.available(on: "login.example.evil.test"))
        for host in ["login", "https://login.example", "a..b", ".example", "a.b:8443", "-a.b",
                     "a-.b", "a.b/", "*.test", "a.b@c.d", "a.b.", "а.test", "127.0.0.1"] {
            check(Site.host(host) == nil)
        }
        for raw in ["0", "AAAAAAAAAAAAA88A", sha1 + "=X", "123456", sha1 + "B", sha1 + "AB",
                    "otpauth://hotp/a?secret=" + sha1, "https://a.b/a?secret=" + sha1] +
            ["&digits=7","&period=0","&algorithm=MD5","&secret=X","&counter=1"].map({ "otpauth://totp/a?secret=" + sha1 + $0 }) {
            check((try? Authenticator(label: "Demo", host: "", setup: raw)) == nil)
        }
        for (text, expected) in [("004012","004012"), ("401 200","401200"),("AB-321",""),
                                 ("code: 012345","012345"),("Use 876-901 as your OTP.","876901"),
                                 ("code: 012345 or 678901",""), ("Code: 99999999999",""), ("total $1200",""),
                                 ("OTP is abc009847sd",""), ("3b7A","3b7A"), ("code: 12345678.","12345678")] {
            check((Delivered.parse(text) ?? "") == expected)
        }
        print("Passed \(count) Swift checks, including all 18 RFC 6238 vectors.")
    }
}
