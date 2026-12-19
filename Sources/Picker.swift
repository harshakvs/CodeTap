import SwiftUI
import LocalAuthentication

@MainActor
final class Session: ObservableObject {
    let destination: String?
    let shortcut: Bool
    private let vault = Vault()
    private let finish: (String?, TimeInterval) throws -> Void
    private var auth: LAContext?
    private var closed = false
    @Published var accounts: [Account] = []
    @Published var error: String?
    @Published var busy = false
    @Published var input = ""
    @Published var adding = false
    @Published var label = ""
    @Published var host = ""
    @Published var setup = ""

    init(destination: String?, shortcut: Bool, finish: @escaping (String?, TimeInterval) throws -> Void) {
        self.destination = destination
        self.shortcut = shortcut
        self.finish = finish
    }

    func load() {
        do { accounts = try vault.list().filter { $0.available(on: destination) } }
        catch { self.error = error.localizedDescription }
    }

    var action: String { destination == nil ? "Copy" : "Fill" }

    func useInput() {
        guard !closed, !busy, let code = Delivered.parse(input) else { return }
        do { try finish(code, 30) } catch { self.error = error.localizedDescription }
    }

    func save() {
        guard destination == nil, !closed else { return }
        do {
            let item = try Authenticator(label: label, host: host, setup: setup)
            guard !accounts.contains(where: { $0.label == item.account.label && $0.host == item.account.host })
            else { throw Issue("That name is already in use. Choose another name.") }
            try vault.add(item)
            reset()
            load()
        } catch { self.error = error.localizedDescription }
    }

    func select(_ account: Account, delete: Bool = false) {
        guard !busy, !closed, account.available(on: destination), !delete || destination == nil else { return }
        let context = LAContext()
        auth = context
        error = nil
        busy = true
        let reason = delete ? "Remove this authenticator from CodeTap" :
            (destination.map { "Fill a verification code on " + $0 } ?? "Copy a verification code")
        Task {
            defer { busy = false; auth = nil }
            do {
                guard try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason),
                      !closed else { return }
                if delete {
                    try vault.delete(account)
                    load()
                } else {
                    let item = try vault.read(account)
                    let now = Date().timeIntervalSince1970
                    let remaining = Double(account.remaining(at: Int(now))) - now.truncatingRemainder(dividingBy: 1)
                    guard remaining >= 3 else { throw Issue("Code changing. Try again in three seconds.") }
                    if !closed { try finish(item.code(at: Int(now)), min(30, remaining)) }
                }
            } catch {
                if !closed { self.error = error.localizedDescription }
            }
        }
    }

    func reset() {
        input = ""; setup = ""; label = ""; host = ""
        adding = false
        error = nil
    }

    func close() {
        closed = true
        auth?.invalidate()
        reset()
        accounts = []
    }
}

struct TapMark: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.13, green: 0.58, blue: 0.41),
                                             Color(red: 0.02, green: 0.32, blue: 0.26)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: "hand.tap.fill").font(.system(size: 19, weight: .medium)).foregroundStyle(.white)
        }.frame(width: 34, height: 34)
    }
}

struct PickerView: View {
    @ObservedObject var model: Session
    let dismiss: () -> Void
    @State private var removing: Account?
    @FocusState private var enterCode: Bool
    @Environment(\.colorScheme) private var scheme
    private var tint: Color {
        scheme == .dark ? Color(red: 0.43, green: 0.89, blue: 0.71) : Color(red: 0.02, green: 0.41, blue: 0.30)
    }
    private var surface: Color { Color(nsColor: .controlBackgroundColor) }
    private var fill: Color { Color(red: 0.03, green: 0.43, blue: 0.31) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                TapMark()
                Text("CodeTap").font(.system(size: 19, weight: .semibold, design: .rounded))
                Spacer()
                if model.shortcut {
                    Text("⌃ ⌥ O").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
                        .padding(.horizontal, 7).padding(.vertical, 4)
                        .background(.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 6))
                }
                Button(action: dismiss) { Image(systemName: "xmark.circle.fill").font(.system(size: 17)) }
                    .buttonStyle(.plain).foregroundStyle(.tertiary).accessibilityLabel("Close")
            }
            if let site = model.destination {
                VStack(alignment: .leading, spacing: 3) {
                    Label("Check the Chrome destination", systemImage: "globe")
                        .font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    Text(verbatim: site).font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                }
            }
            if model.adding { editor } else { delivered; authenticators }
            if let message = model.error {
                Text(message).font(.callout).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Divider()
            HStack {
                Label(model.destination != nil ? "Only the selected code goes to Chrome" :
                        (model.adding ? "Keep a backup of your setup key" : "Clipboard clears within 30 seconds"),
                      systemImage: "lock.shield").font(.caption).foregroundStyle(.secondary)
                Spacer()
                if model.destination == nil {
                    Button("Quit") { NSApp.terminate(nil) }.buttonStyle(.plain).foregroundStyle(.secondary)
                }
            }
        }
        .padding(20).frame(width: 390, height: model.destination == nil ? 454 : 522)
        .background(Color(nsColor: .windowBackgroundColor))
        .tint(tint)
        .disabled(model.busy)
        .onAppear { enterCode = !model.adding }
        .onChange(of: model.adding) { _, editing in enterCode = !editing }
        .onExitCommand {
            if model.adding { model.reset() } else { dismiss() }
        }
        .alert("Remove this authenticator?", isPresented: Binding(get: { removing != nil },
                  set: { if !$0 { removing = nil } }), presenting: removing) { account in
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) { model.select(account, delete: true) }
        } message: { account in
            Text("You’ll need another way to sign in to \(account.label). This removes the setup key from this Mac.")
        }
    }

    private var delivered: some View {
        let result = Delivered.parse(model.input)
        return VStack(alignment: .leading, spacing: 10) {
            Label("Messages & Mail", systemImage: "bubble.left.and.bubble.right")
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(tint)
            HStack(spacing: 8) {
                TextField("Enter or paste a code", text: $model.input)
                    .textContentType(.oneTimeCode).textFieldStyle(.plain).focused($enterCode)
                    .font(.system(size: 15, design: .monospaced))
                    .padding(.horizontal, 10).frame(height: 37)
                    .background(surface, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(tint.opacity(enterCode ? 0.68 : 0.16)))
                    .onSubmit { if model.destination == nil { model.useInput() } }
                    .onChange(of: model.input) { _, value in
                        if value.utf8.count > 4096 { model.input = "" }
                        else if let parsed = Delivered.parse(value), value.count > 10 { model.input = parsed }
                    }
                Button(action: model.useInput) {
                    Label(model.action, systemImage: model.destination == nil ? "doc.on.doc" : "arrow.right")
                        .font(.system(size: 13, weight: .semibold)).frame(width: 82, height: 37)
                        .background(fill.opacity(result == nil ? 0.5 : 1), in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(.white)
                }.buttonStyle(.plain).disabled(result == nil)
            }
            Text(model.input.isEmpty ? "Choose a macOS suggestion or paste a message here." :
                 (result.map { "Ready to " + model.action.lowercased() + "  ·  " + $0 } ?? "Enter one code with 4–10 letters and digits."))
                .font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .padding(14).background(tint.opacity(0.085), in: RoundedRectangle(cornerRadius: 14))
    }

    private var authenticators: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("Authenticator").font(.system(size: 14, weight: .semibold))
                Spacer()
                if model.destination == nil {
                    Button { model.reset(); model.adding = true } label: {
                        Label("Add account", systemImage: "plus").font(.system(size: 12, weight: .medium))
                    }.buttonStyle(.plain).foregroundStyle(tint)
                }
            }
            if model.accounts.isEmpty {
                VStack(spacing: 7) {
                    Image(systemName: "key.horizontal").font(.system(size: 24, weight: .light)).foregroundStyle(tint)
                    Text(model.destination == nil ? "Generate codes on this Mac" : "No matching authenticator")
                        .font(.system(size: 14, weight: .medium))
                    Text(model.destination == nil ? "Add a setup key to save it in Keychain." : "Set the exact login host when adding an account.")
                        .font(.callout).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, minHeight: 121)
                    .background(surface.opacity(0.7), in: RoundedRectangle(cornerRadius: 14))
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { timeline in
                    ScrollView {
                        VStack(spacing: 7) {
                            ForEach(model.accounts) { account in
                                row(account, now: Int(timeline.date.timeIntervalSince1970))
                            }
                        }
                    }.frame(maxHeight: 130)
                }
            }
        }
    }

    private func row(_ account: Account, now: Int) -> some View {
        let seconds = account.remaining(at: now)
        return HStack(spacing: 8) {
            Button { model.select(account) } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().stroke(tint.opacity(0.13), lineWidth: 3)
                        Circle().trim(from: 0, to: Double(seconds) / Double(account.period))
                            .stroke(seconds <= 5 ? Color.orange : tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(seconds)").font(.system(size: 11, weight: .medium, design: .rounded).monospacedDigit())
                    }.frame(width: 31, height: 31).accessibilityLabel("\(seconds) seconds remaining")
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: account.label).font(.system(size: 14, weight: .medium)).lineLimit(1)
                        Text(verbatim: account.host ?? "Copy only").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Label(model.action, systemImage: "lock").font(.system(size: 12, weight: .medium))
                        .foregroundStyle(tint)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).help(account.label + " · " + (account.host ?? "Copy only"))
            if model.destination == nil {
                Button { removing = account } label: { Image(systemName: "trash").padding(4) }
                    .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("Remove " + account.label)
            }
        }.padding(.horizontal, 13).frame(height: 59)
            .background(surface, in: RoundedRectangle(cornerRadius: 12))
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Add authenticator").font(.title3.weight(.semibold))
            Text("Use the manual setup key from your account’s two-factor settings.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 5) {
                Text("Account name").font(.callout.weight(.medium))
                TextField("Example · Work", text: $model.label)
                Text("Setup key").font(.callout.weight(.medium))
                SecureField("Base32 key or otpauth:// link", text: $model.setup)
                Text("Exact login host for Chrome (optional)").font(.callout.weight(.medium))
                TextField("login.example.com", text: $model.host)
            }.textFieldStyle(.roundedBorder).controlSize(.large)
            HStack {
                Button("Cancel") { model.reset() }
                Spacer()
                Button("Save to Keychain") { model.save() }
                    .buttonStyle(.borderedProminent).disabled(model.setup.isEmpty)
            }.controlSize(.large)
        }
    }
}
