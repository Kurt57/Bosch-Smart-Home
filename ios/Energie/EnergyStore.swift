import Foundation
import SwiftUI

/// Everything the app knows: the latest answer of the bridge per path. Each page
/// asks only for what it shows, and only while it is on the screen. The last
/// answers stay on the iPhone, so the app opens with numbers instead of spinners.
@MainActor
final class EnergyStore: ObservableObject {
    @Published private var feeds: [String: J] = [:]
    @Published private(set) var problem: String?
    @Published private(set) var lastAnswer: Date?
    /// paths that have been answered since the start, or that this bridge does not know.
    /// No answer at all is neither: the card keeps loading instead of saying that something is not connected.
    @Published private(set) var asked: Set<String> = []
    /// paths this bridge does not know: it is older than the app
    @Published private(set) var unknown: Set<String> = []

    private var tried: Set<String> = []

    /// The latest answer for a path such as "tv" or "pv?days=30".
    func callAsFunction(_ path: String) -> J { feeds[path] ?? J.none }

    /// Reads the saved answers of these paths, if there is nothing newer yet.
    func warm(_ paths: [String]) {
        for path in paths where feeds[path] == nil && !tried.contains(path) {
            tried.insert(path)
            if let data = try? Data(contentsOf: EnergyStore.file(path)) { feeds[path] = J(data: data) }
        }
    }

    /// True if the bridge has answered all of them (an unknown path counts: asking again soon would not help).
    @discardableResult
    func load(_ paths: [String]) async -> Bool {
        await withTaskGroup(of: (String, Result<Data, Error>).self, returning: Bool.self) { group in
            for path in paths {
                group.addTask {
                    do { return (path, .success(try await Bridge.get("/api/" + path))) }
                    catch { return (path, .failure(error)) }
                }
            }
            var good = true
            for await (path, result) in group {
                if !take(path, result) { good = false }
            }
            return good
        }
    }

    private func take(_ path: String, _ result: Result<Data, Error>) -> Bool {
        switch result {
        case .success(let data):
            let answer = J(data: data)
            guard answer.exists else {
                problem = BridgeError.notABridge.errorDescription
                return false
            }
            feeds[path] = answer
            unknown.remove(path)
            asked.insert(path)
            problem = nil
            lastAnswer = Date()
            try? data.write(to: EnergyStore.file(path), options: .atomic)
            return true
        case .failure(let error):
            if error is CancellationError || (error as? URLError)?.code == .cancelled { return true }
            Launch.note("no answer for \(path): \(error)")
            switch error {
            case BridgeError.signIn: BridgeLogin.shared.needed = true
            case BridgeError.http(404):             // an older bridge does not know this path: the card stays away
                unknown.insert(path)
                asked.insert(path)
                return true
            case let known as BridgeError: problem = known.errorDescription
            default: problem = "Bridge nicht erreichbar"
            }
            return false
        }
    }

    /// Another bridge: forget everything of the old one.
    func reset() {
        feeds = [:]
        asked = []
        unknown = []
        tried = []
        problem = nil
        lastAnswer = nil
        try? FileManager.default.removeItem(at: EnergyStore.folder)
        HouseStore.shared.forget()
    }

    nonisolated private static var folder: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("bridge", isDirectory: true)
    }

    nonisolated private static func file(_ path: String) -> URL {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = String(path.map { $0.isLetter || $0.isNumber ? $0 : "_" })
        return folder.appendingPathComponent(name + ".json")
    }
}

private struct Polling: ViewModifier {
    @EnvironmentObject private var store: EnergyStore
    @Environment(\.scenePhase) private var phase
    @AppStorage(Bridge.addressKey) private var address = ""
    let paths: [String]
    let seconds: Double

    func body(content: Content) -> some View {
        content.task(id: "\(paths.joined(separator: "|"))#\(phase == .active)#\(address)") {
            store.warm(paths)
            guard phase == .active, !address.isEmpty else { return }
            var failed = 0.0
            while !Task.isCancelled {
                failed = await store.load(paths) ? 0 : failed + 1
                // no answer: again after 3, 6, 9 … seconds instead of a whole round later
                let pause = failed > 0 ? min(seconds, failed * 3) : seconds
                try? await Task.sleep(nanoseconds: UInt64(pause * 1_000_000_000))
            }
        }
    }
}

extension View {
    /// Keeps these answers fresh for as long as the view is on the screen.
    func polling(_ paths: [String], every seconds: Double) -> some View {
        modifier(Polling(paths: paths, seconds: seconds))
    }
}

/// The price of a kWh as set in the web app.
extension EnergyStore {
    var price: Double {
        self("pv?days=1").price.double ?? self("fronius").today.price.double ?? self("health").price_per_kwh.double ?? 0.35
    }
}
