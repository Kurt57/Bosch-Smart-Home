import Foundation
import SwiftUI
import UIKit

// The connection to the bridge: addresses, requests, a forgiving view of its
// JSON, and the sign-in for a bridge with a password.

/// A JSON value. A missing field is simply "not there" – a bridge that is older or
/// newer than this app never breaks a whole page.
@dynamicMemberLookup
struct J {
    let raw: Any?

    init(_ raw: Any?) { self.raw = raw is NSNull ? nil : raw }

    init(data: Data) { self.init(try? JSONSerialization.jsonObject(with: data)) }

    static let none = J(nil)

    subscript(dynamicMember key: String) -> J { self[key] }
    subscript(key: String) -> J { J((raw as? [String: Any])?[key]) }

    var exists: Bool { raw != nil }
    var double: Double? { raw is String ? nil : (raw as? NSNumber)?.doubleValue }
    var int: Int? { double.map { Int($0.rounded()) } }
    var string: String? {
        guard let text = raw as? String, !text.isEmpty else { return nil }
        return text
    }
    var flag: Bool { (raw as? NSNumber)?.boolValue ?? false }
    var array: [J] { (raw as? [Any] ?? []).map { J($0) } }
    var keys: [String] { ((raw as? [String: Any]) ?? [:]).keys.sorted() }
    /// a Unix time stamp
    var date: Date? { double.map { Date(timeIntervalSince1970: $0) } }
}

enum BridgeError: LocalizedError {
    case noAddress
    case signIn
    case http(Int)
    case notABridge
    /// no way through Tailscale: why
    case away(String)

    var errorDescription: String? {
        switch self {
        case .noAddress: return "Trag zuerst die Adresse deiner Bridge ein."
        case .signIn: return "Die Bridge verlangt eine Freigabe für dieses iPhone."
        case .http(let code): return "Die Bridge antwortet mit Fehler \(code)."
        case .away(let why): return why
        case .notABridge: return "Unter dieser Adresse antwortet etwas anderes als die Bridge."
        }
    }
}

enum Bridge {
    static let addressKey = "bridgeURL"

    static var address: String { UserDefaults.standard.string(forKey: addressKey) ?? "" }

    /// "mein-mac", "mac.local:8090", "https://…/" → the full address of one path
    static func endpoint(_ path: String, at raw: String = Bridge.address) -> URL? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return nil }
        let lower = text.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") { text = "http://" + text }
        while text.hasSuffix("/") { text.removeLast() }
        guard let base = URL(string: text) else { return nil }
        if base.port == nil && base.scheme?.lowercased() == "http" && base.path.isEmpty {
            text += ":8090"                 // the bridge's default port
        }
        return URL(string: text + path)
    }

    /// Without an address: the way the app has chosen (home network or Tailscale).
    static func get(_ path: String, at raw: String? = nil, timeout: TimeInterval = 30) async throws -> Data {
        let way: Way.Target
        if let raw { way = Way.Target(base: raw, session: .shared) } else { way = try await Way.shared.target() }
        guard let url = endpoint(path, at: way.base) else { throw BridgeError.noAddress }
        var request = URLRequest(url: url)
        request.timeoutInterval = timeout
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let data: Data, response: URLResponse
        do {
            (data, response) = try await way.session.data(for: request)
        } catch {
            if raw == nil, let problem = error as? URLError, problem.code != .cancelled { await Way.shared.lost() }
            throw error
        }
        if raw == nil { await Way.shared.arrived() }
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        if code == 401 { throw BridgeError.signIn }
        guard code == 200 else { throw BridgeError.http(code) }
        return data
    }

    static func post(_ path: String, _ body: [String: Any]) async -> J? {
        guard let way = try? await Way.shared.target(), let url = endpoint(path, at: way.base) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        guard let answer = try? await way.session.data(for: request) else { return nil }
        return J(data: answer.0)
    }

    /// Is there a bridge at this address? Returns what to tell the user.
    static func check(_ raw: String) async -> (ok: Bool, text: String) {
        do {
            let health = J(data: try await get("/api/health", at: raw, timeout: 8))
            guard health.ok.flag else { throw BridgeError.notABridge }
            return (true, health.mode.string == "demo" ? "Verbunden – die Bridge läuft im Demo-Modus." : "Verbunden mit deiner Bridge.")
        } catch BridgeError.signIn {
            return (true, "Bridge gefunden. Sie ist mit einem Passwort geschützt – gleich erscheint ein Code.")
        } catch let error as BridgeError {
            return (false, error.errorDescription ?? "Keine Verbindung.")
        } catch {
            return (false, "Keine Verbindung. Ist das iPhone im selben WLAN, und darf die App auf „Lokales Netzwerk“ zugreifen (iOS-Einstellungen → Apps → Energie)?")
        }
    }
}

// MARK: - Sign-in

/// A bridge with a password (Setup → System → Passwort) shows nothing without a
/// sign-in: this iPhone shows a six-digit code, a device that is already signed
/// in confirms it. The bridge answers with a cookie, of which the app keeps a copy.
@MainActor
final class BridgeLogin: ObservableObject {
    static let shared = BridgeLogin()
    private static let key = "bridgeSignIn"

    @Published var needed = false
    @Published private(set) var code: String?
    @Published private(set) var problem: String?

    func restore() {
        guard let host = Bridge.endpoint("/")?.host,
              let saved = UserDefaults.standard.dictionary(forKey: BridgeLogin.key) as? [String: String],
              saved["host"] == host, let name = saved["name"], let value = saved["value"] else { return }
        store(name: name, value: value, host: host)
    }

    private func store(name: String, value: String, host: String, both: Bool = true) {
        let properties: [HTTPCookiePropertyKey: Any] = [
            .name: name, .value: value, .domain: host, .path: "/",
            .expires: Date().addingTimeInterval(390 * 86_400)
        ]
        if let cookie = HTTPCookie(properties: properties) { HTTPCookieStorage.shared.setCookie(cookie) }
        // the same bridge has a second address inside the tailnet
        if both, let other = Bridge.endpoint("/", at: Way.shared.bridge)?.host, other != host { store(name: name, value: value, host: other, both: false) }
    }

    /// Shows a code and waits until it is confirmed; a new one when it runs out.
    func run() async {
        while !Task.isCancelled && needed {
            guard let start = await Bridge.post("/api/auth/pair/start", ["name": UIDevice.current.name]) else {
                code = nil
                problem = "Die Bridge antwortet gerade nicht."
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                continue
            }
            if start.open.flag {                // the password was switched off meanwhile
                needed = false
                return
            }
            guard start.ok.flag, let id = start.id.string, let digits = start.code.string else {
                code = nil
                problem = start.error.string ?? "Die Bridge gibt gerade keinen Code aus."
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
            guard let answer = await Bridge.post("/api/auth/pair/poll", ["id": id, "want_cookie": true]) else { continue }
            if answer.state.string == "wait" { continue }
            if answer.state.string == "ok", let name = answer.cookie.name.string,
               let value = answer.cookie.value.string, let host = Bridge.endpoint("/")?.host {
                store(name: name, value: value, host: host)
                UserDefaults.standard.set(["host": host, "name": name, "value": value], forKey: BridgeLogin.key)
                code = nil
                needed = false
            }
            return                              // confirmed – or run out: the caller asks for a new code
        }
    }
}
