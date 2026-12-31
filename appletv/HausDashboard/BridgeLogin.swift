import SwiftUI
import UIKit

// Sign-in for a bridge with a password (Setup → System → Passwort). Nobody
// wants to type a password with a TV remote: the Apple TV shows a six-digit
// code, a phone that is already signed in confirms it.
//
// The bridge answers with a cookie. URLSession and AVPlayer send it along by
// themselves; tvOS may clear its cookie file, so the app keeps a copy of its own
// and puts it back at every start.

@MainActor
final class BridgeLogin: ObservableObject {
    /// the bridge asks this Apple TV to sign in
    @Published var needed = false
    @Published private(set) var code: String?
    @Published private(set) var problem: String?

    static let shared = BridgeLogin()
    private static let key = "bridgeSignIn"

    private struct Start: Decodable {
        let ok: Bool
        let id: String?
        let code: String?
        let open: Bool?
        let error: String?
    }

    private struct Answer: Decodable {
        struct Cookie: Decodable {
            let name: String
            let value: String
        }
        let state: String?
        let cookie: Cookie?
    }

    private static var address: String {
        UserDefaults.standard.string(forKey: "bridgeURL") ?? ""
    }

    /// Puts the saved sign-in back into the cookie store (only for the bridge it belongs to).
    func restore() {
        guard let host = DashboardModel.endpoint(BridgeLogin.address)?.host,
              let saved = UserDefaults.standard.dictionary(forKey: BridgeLogin.key) as? [String: String],
              saved["host"] == host, let name = saved["name"], let value = saved["value"] else { return }
        store(name: name, value: value, host: host)
    }

    private func store(name: String, value: String, host: String) {
        let properties: [HTTPCookiePropertyKey: Any] = [
            .name: name, .value: value, .domain: host, .path: "/",
            .expires: Date().addingTimeInterval(390 * 86_400)
        ]
        if let cookie = HTTPCookie(properties: properties) {
            HTTPCookieStorage.shared.setCookie(cookie)
        }
    }

    /// Shows a code and waits until it is confirmed; a new one when it runs out.
    func run() async {
        while !Task.isCancelled && needed {
            guard let start = await post(Start.self, "/api/auth/pair/start", ["name": UIDevice.current.name]) else {
                code = nil
                problem = "Die Bridge antwortet gerade nicht."
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                continue
            }
            if start.open == true {             // the password was switched off meanwhile
                needed = false
                return
            }
            guard start.ok, let id = start.id, let digits = start.code else {
                code = nil
                problem = start.error ?? "Die Bridge gibt gerade keinen Code aus."
                try? await Task.sleep(nanoseconds: 20_000_000_000)
                continue
            }
            code = digits
            problem = nil
            await wait(for: id)
        }
    }

    private func wait(for id: String) async {
        while !Task.isCancelled && needed {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard let answer = await post(Answer.self, "/api/auth/pair/poll", ["id": id, "want_cookie": true]) else { continue }
            if answer.state == "wait" { continue }
            if answer.state == "ok", let cookie = answer.cookie,
               let host = DashboardModel.endpoint(BridgeLogin.address)?.host {
                store(name: cookie.name, value: cookie.value, host: host)
                UserDefaults.standard.set(["host": host, "name": cookie.name, "value": cookie.value], forKey: BridgeLogin.key)
                code = nil
                needed = false
            }
            return                              // confirmed – or run out: the caller asks for a new code
        }
    }

    private func post<T: Decodable>(_ type: T.Type, _ path: String, _ body: [String: Any]) async -> T? {
        guard let url = DashboardModel.endpoint(BridgeLogin.address, path: path) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        guard let answer = try? await URLSession.shared.data(for: request) else { return nil }
        return try? JSONDecoder().decode(type, from: answer.0)
    }
}

struct BridgeLoginView: View {
    @ObservedObject var login: BridgeLogin
    var openSettings: () -> Void

    private var spaced: String {
        guard let code = login.code else { return "··· ···" }
        return code.prefix(3) + " " + code.dropFirst(3)
    }

    var body: some View {
        VStack(spacing: 36) {
            Image(systemName: "lock.fill")
                .font(.system(size: 64, weight: .semibold))
            Text("Dieses Apple TV freigeben")
                .font(.system(size: 56, weight: .bold))
            Text("Die Bridge ist mit einem Passwort geschützt. Öffne am iPhone die App: " +
                 "Setup → System → Passwort & Geräte. Gib dort diesen Code ein.")
                .font(.system(size: 30))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 1000)
            Text(spaced)
                .font(.system(size: 130, weight: .bold, design: .monospaced))
            Text(login.problem ?? "Danach geht es hier von selbst weiter.")
                .font(.system(size: 26))
                .foregroundStyle(.secondary)
            Button("Andere Bridge eintragen", action: openSettings)
        }
        .padding(80)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AmbientBackground(warmth: 0).ignoresSafeArea())
        .task { await login.run() }
    }
}
