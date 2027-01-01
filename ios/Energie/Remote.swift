import Foundation
import Network
import SafariServices
import SwiftUI
import Tailnet

// The way to the bridge: straight through the home network, or – when the iPhone is
// somewhere else – through Tailscale. The Tailscale node lives inside this app (see
// ios/Tailnet): no VPN profile, no switch in the iOS settings, and no other app uses it.

/// Calls into the library, one after the other and away from the main thread.
private enum Node {
    private static let queue = DispatchQueue(label: "tailnet")

    static func call(_ work: @escaping () -> UnsafeMutablePointer<CChar>?) async -> String {
        await withCheckedContinuation { (next: CheckedContinuation<String, Never>) in
            queue.async {
                guard let text = work() else {
                    next.resume(returning: "")
                    return
                }
                let answer = String(cString: text)
                TailnetFree(text)
                next.resume(returning: answer)
            }
        }
    }

    /// The key of this device stays here; it does not go into backups.
    static let folder: String = {
        var url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("tailnet", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
        return url.path
    }()
}

@MainActor
final class Way: ObservableObject {
    static let shared = Way()

    struct Target {
        let base: String
        let session: URLSession
    }

    /// what the bar shows while the connection is being made
    enum Step: Equatable { case home, tunnel, values, done, failed }

    private static let enabledKey = "tailnet"
    private static let bridgeKey = "tailnetBridge"

    @Published private(set) var step: Step?
    /// the latest word of the library: state, url, user, name, ip, peers …
    @Published private(set) var node = J.none
    /// true = the last answers came through Tailscale
    @Published private(set) var away = false
    @Published private(set) var searching = false
    /// an answer came over the way chosen now
    @Published private(set) var reached = false
    @Published private(set) var note: String?
    @Published private(set) var enabled = UserDefaults.standard.bool(forKey: Way.enabledKey)
    /// the bridge's address inside the tailnet
    @Published private(set) var bridge = UserDefaults.standard.string(forKey: Way.bridgeKey) ?? ""

    private var chosen: Target?
    private var choosing: Task<Target, Error>?
    private var round = 0
    private var failure: (at: Date, error: Error)?
    private var started = false
    private var heard = ""
    private var tunnel: (key: String, session: URLSession)?
    private let monitor = NWPathMonitor()
    private var network: String?
    private var cellular = false

    private init() {
        monitor.pathUpdateHandler = { path in
            let now = "\(path.status) \(path.availableInterfaces.map { $0.name }) \(path.gateways)"
            let mobile = path.usesInterfaceType(.cellular)
            Task { @MainActor in Way.shared.moved(now, mobile) }
        }
        monitor.start(queue: DispatchQueue(label: "network"))
    }

    var state: String { enabled ? node.state.string ?? "start" : "off" }

    private func moved(_ now: String, _ mobile: Bool) {
        cellular = mobile
        if let network, network != now { forget() }
        network = now
    }

    /// Look for the way afresh: another network, back from the background, pulled to refresh.
    func forget() {
        round += 1
        chosen = nil
        choosing = nil
        failure = nil
        if reached { reached = false }
        if step != nil { step = nil }
    }

    // MARK: choosing

    /// Where to send the next request.
    func target() async throws -> Target {
        let home = Bridge.address
        guard enabled else {
            if away { away = false }
            return Target(base: home, session: .shared)
        }
        if let chosen { return chosen }
        if let failure, Date().timeIntervalSince(failure.at) < 20 { throw failure.error }
        if let choosing { return try await choosing.value }
        let mine = round
        let task = Task { try await self.choose(home, mine) }
        choosing = task
        do {
            let found = try await task.value
            if mine == round {
                chosen = found
                choosing = nil
            }
            return found
        } catch {
            if mine == round {
                failure = (Date(), error)
                choosing = nil
                step = .failed
            }
            throw error
        }
    }

    private func choose(_ home: String, _ mine: Int) async throws -> Target {
        if step == .failed { step = .home }
        Task {                                       // at home it is so quick that no bar is needed
            try? await Task.sleep(nanoseconds: 400_000_000)
            if mine == self.round, self.choosing != nil, self.step == nil { self.step = .home }
        }
        if cellular { Task { await self.start() } }      // do not lose time with the first try
        let same = !bridge.isEmpty && Bridge.endpoint("/", at: home)?.host == Bridge.endpoint("/", at: bridge)?.host
        if !home.isEmpty, !same, await Way.answers(home, .shared, 1.5) {
            if mine == round {
                step = nil
                away = false
            }
            return Target(base: home, session: .shared)
        }
        if mine == round { step = .tunnel }
        await start()
        let began = Date(), end = began.addingTimeInterval(30)
        while Date() < end {
            await refresh()
            switch state {
            case "on":
                guard let session = self.session() else { break }
                if bridge.isEmpty { await search() }
                guard !bridge.isEmpty else { throw BridgeError.away("Keine Bridge in deinem Tailscale-Netz gefunden") }
                if mine == round {
                    step = .values
                    away = true
                }
                return Target(base: bridge, session: session)
            case "login":
                // without an address yet, a fresh start may still turn out to be signed in
                if node.url.exists || Date().timeIntervalSince(began) > 8 { throw BridgeError.away("Melde dich im Setup bei Tailscale an") }
            case "approve": throw BridgeError.away("Gib dieses iPhone in der Tailscale-Verwaltung frei")
            default: break
            }
            try? await Task.sleep(nanoseconds: 250_000_000)
        }
        throw BridgeError.away("Tailscale kommt gerade nicht durch")
    }

    /// The first answer is there.
    func arrived() {
        if !reached { reached = true }
        guard step == .values else { return }
        step = .done
        let mine = round
        Task {
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            if mine == self.round, self.step == .done { self.step = nil }
        }
    }

    /// A request found nobody: choose again with the next one.
    func lost() {
        guard enabled, chosen != nil else { return }
        forget()
    }

    nonisolated static func answers(_ base: String, _ session: URLSession, _ seconds: TimeInterval) async -> Bool {
        guard let url = Bridge.endpoint("/api/health", at: base) else { return false }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: seconds)
        request.allowsConstrainedNetworkAccess = true
        guard let (data, response) = try? await session.data(for: request) else { return false }
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        return code == 401 || (code == 200 && J(data: data).ok.flag)
    }

    // MARK: the node

    private func start() async {
        if started {
            _ = await Node.call { TailnetWake() }
            return
        }
        started = true
        let folder = Node.folder, control = Launch.text("tailControl") ?? ""
        let problem = await Node.call { TailnetStart(folder, "energie-iphone", control) }
        if !problem.isEmpty {
            started = false
            note = "Tailscale startet nicht: \(problem)"
        }
    }

    private func refresh() async {
        let text = await Node.call { TailnetStatus() }
        guard text != heard else { return }
        heard = text
        node = J(data: Data(text.utf8))
        Launch.note("way: \(node.state.string ?? "?"), \(node.peers.array.count) peers \(node.problem.string ?? "")")
    }

    /// Requests through the node. The proxy is open on this iPhone only and asks for a
    /// password that nobody but this app knows.
    private func session() -> URLSession? {
        guard let number = node.port.int, number > 0, number < 65_536, let secret = node.secret.string,
              let port = NWEndpoint.Port(rawValue: UInt16(number)) else { return nil }
        let key = "\(number) \(secret)"
        if let tunnel, tunnel.key == key { return tunnel.session }
        let proxy = ProxyConfiguration(socksv5Proxy: NWEndpoint.hostPort(host: "127.0.0.1", port: port))
        proxy.applyCredential(username: "tsnet", password: secret)
        let configuration = URLSessionConfiguration.default
        configuration.proxyConfigurations = [proxy]
        let session = URLSession(configuration: configuration)
        tunnel = (key, session)
        return session
    }

    /// The button on the setup page.
    func find() async {
        if await search() { forget() }
    }

    /// Asks the computers in the tailnet which of them is the bridge. Right after the start
    /// the way to them may not be open yet, so it asks up to three times.
    @discardableResult
    private func search() async -> Bool {
        if searching {
            while searching { try? await Task.sleep(nanoseconds: 200_000_000) }
            return !bridge.isEmpty
        }
        searching = true
        defer { searching = false }
        note = nil
        // at home it may be reached by another port (a name, a router) than on the computer itself
        let ports = Set([Bridge.endpoint("/")?.port ?? 8090, 8090])
        let phones = ["iOS", "android", "tvOS"]
        var count = 0
        for attempt in 0 ..< 3 {
            if attempt > 0 {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                await refresh()
            }
            guard let session = self.session() else { continue }
            let places = node.peers.array.filter { !phones.contains($0.os.string ?? "") }.compactMap { $0.ip.string }
            count = places.count
            let began = Date()
            let hit = await Way.first(places.flatMap { place in ports.map { "http://\(place):\($0)" } }, session)
            Launch.note("way: asked \(count), \(hit == nil ? "nobody" : "found") after \(Int(Date().timeIntervalSince(began) * 1000)) ms")
            guard let hit else { continue }
            bridge = hit
            UserDefaults.standard.set(hit, forKey: Way.bridgeKey)
            if Bridge.address.isEmpty { UserDefaults.standard.set(hit, forKey: Bridge.addressKey) }
            BridgeLogin.shared.restore()
            return true
        }
        note = count == 0 ? "In deinem Tailscale-Netz ist noch kein Computer. Installiere Tailscale auf dem Computer mit der Bridge und melde dich dort mit demselben Konto an."
            : (count == 1 ? "Dein Computer antwortet" : "Keiner deiner \(count) Computer antwortet") + (count == 1 ? " nicht als Bridge." : " als Bridge.") + " Läuft dort Tailscale, und läuft die Bridge?"
        return false
    }

    /// Whoever answers first as a bridge.
    nonisolated private static func first(_ places: [String], _ session: URLSession) async -> String? {
        await withTaskGroup(of: String?.self) { group in
            for place in places {
                group.addTask { await Way.answers(place, session, 8) ? place : nil }
            }
            for await hit in group {
                if let hit {
                    group.cancelAll()
                    return hit
                }
            }
            return nil
        }
    }

    // MARK: the setup page

    func turnOn() {
        enabled = true
        UserDefaults.standard.set(true, forKey: Way.enabledKey)
        forget()
    }

    /// Keeps the card on the setup page up to date; runs while the card is visible.
    func follow() async {
        guard enabled else { return }
        await start()
        var searched = false
        while !Task.isCancelled && enabled {
            await refresh()
            if state == "on" && bridge.isEmpty && !searched {
                searched = true
                await find()
            }
            try? await Task.sleep(nanoseconds: state == "on" ? 3_000_000_000 : 700_000_000)
        }
    }

    /// Asks for a new sign-in page if the old one has run out.
    func renew() async { _ = await Node.call { TailnetLogin() } }

    func signOut() async {
        enabled = false
        bridge = ""
        note = nil
        UserDefaults.standard.set(false, forKey: Way.enabledKey)
        UserDefaults.standard.removeObject(forKey: Way.bridgeKey)
        forget()
        away = false
        let folder = Node.folder
        _ = await Node.call { TailnetForget(folder) }
        started = false
        heard = ""
        node = J.none
        tunnel = nil
    }
}

// MARK: - The bar while connecting

/// iPhone ––•––•––> house: light runs along the line until the first values are there.
struct ConnectBar: View {
    let step: Way.Step
    @EnvironmentObject private var store: EnergyStore

    private var progress: Double {
        switch step {
        case .home: return 0.2
        case .tunnel: return 0.58
        case .values: return 0.86
        case .done: return 1
        case .failed: return 0.58
        }
    }

    private var text: String {
        switch step {
        case .home: return "Suche dein Zuhause …"
        case .tunnel: return "Baue den sicheren Tunnel …"
        case .values: return "Hole frische Werte …"
        case .done: return "Verbunden"
        case .failed: return "Gerade kein Weg nach Hause"
        }
    }

    private var tint: Color { step == .done ? Ink.battery : step == .failed ? Ink.sun : Ink.car }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: "iphone").font(.system(size: 20, weight: .semibold)).foregroundStyle(Ink.car)
                ConnectTrack(progress: progress, running: step != .failed, done: step == .done)
                    .frame(height: 26)
                Image(systemName: step == .failed ? "house.slash.fill" : "house.fill").font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(step == .done ? Ink.battery : Ink.text2)
                    .symbolEffect(.bounce, value: step == .done)
                    .shadow(color: Ink.battery.opacity(step == .done ? 0.9 : 0), radius: 10)
            }
            HStack {
                Text(text).font(.subheadline.weight(.semibold)).contentTransition(.opacity)
                Spacer(minLength: 8)
                if step != .done, let date = store("tv").ts.date {
                    Text("Stand \(Fmt.time(date))").font(.caption).foregroundStyle(Ink.text2)
                }
            }
        }
        .padding(14)
        .glass(20, tint: tint)
        .animation(.spring(duration: 0.8, bounce: 0.1), value: step)
        .sensoryFeedback(.success, trigger: step) { _, now in now == .done }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

private struct ConnectTrack: View, Animatable {
    var progress: Double
    let running: Bool
    let done: Bool
    @Environment(\.accessibilityReduceMotion) private var still

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: still || !running)) { time in
            Canvas { context, size in
                draw(&context, size, time.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func draw(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double) {
        let y = size.height / 2, end = size.width * progress
        func line(_ from: Double, _ to: Double) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: from, y: y))
            path.addLine(to: CGPoint(x: to, y: y))
            return path
        }
        context.stroke(line(3, size.width - 3), with: .color(.white.opacity(0.14)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        let colors: [Color] = running ? [Ink.grid, Ink.car, Ink.battery] : [Ink.neutral, Ink.sun]
        let paint = GraphicsContext.Shading.linearGradient(Gradient(colors: colors), startPoint: .zero, endPoint: CGPoint(x: max(1, end), y: 0))
        var glow = context
        glow.addFilter(.blur(radius: 6))
        glow.opacity = 0.8
        glow.stroke(line(3, max(3, end - 3)), with: paint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
        context.stroke(line(3, max(3, end - 3)), with: paint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
        guard running, !still, !done else { return }
        // three comets, each with a tail of light
        for index in 0 ..< 3 {
            let t = (time * 0.75 + Double(index) / 3).truncatingRemainder(dividingBy: 1)
            let eased = t * t * (3 - 2 * t)
            let x = eased * end
            let light = min(1, min(t, 1 - t) * 6)
            let tail = min(x, 46)
            context.stroke(line(x - tail, x), with: .linearGradient(Gradient(colors: [.clear, .white.opacity(0.9 * light)]), startPoint: CGPoint(x: x - tail, y: y), endPoint: CGPoint(x: x, y: y)),
                           style: StrokeStyle(lineWidth: 4, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: x - 11, y: y - 11, width: 22, height: 22)),
                         with: .radialGradient(Gradient(colors: [Ink.car.opacity(0.9 * light), .clear]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: 11))
            context.fill(Path(ellipseIn: CGRect(x: x - 3.5, y: y - 3.5, width: 7, height: 7)), with: .color(.white.opacity(light)))
        }
    }
}

// MARK: - The card on the setup page

struct AwayCard: View {
    @ObservedObject private var way = Way.shared
    @State private var signIn = false
    @State private var leaving = false
    @Environment(\.scenePhase) private var phase

    private var page: URL? {
        guard let text = way.node.url.string, let url = URL(string: text), ["https", "http"].contains(url.scheme ?? "") else { return nil }
        return url
    }

    var body: some View {
        Card("Unterwegs", icon: "globe.europe.africa.fill", tint: Ink.car, trailing: way.state == "on" ? "bereit" : nil) {
            switch way.state {
            case "off":
                Text("Mit Tailscale erreicht die App deine Bridge auch im Mobilfunk – verschlüsselt und nur in dieser App. Den VPN-Schalter in den iPhone-Einstellungen brauchst du dafür nicht.")
                    .font(.subheadline).foregroundStyle(Ink.text2)
                Text("Auf dem Computer mit der Bridge muss Tailscale laufen, angemeldet mit demselben Konto.").font(.caption).foregroundStyle(Ink.text2)
                BigButton(title: "Mit Tailscale verbinden") { way.turnOn() }
            case "login":
                Text("Melde dich einmal bei Tailscale an. Danach merkt sich die App dieses iPhone.").font(.subheadline).foregroundStyle(Ink.text2)
                BigButton(title: page == nil ? "Einen Moment …" : "Bei Tailscale anmelden", busy: page == nil) { signIn = true }
            case "approve":
                Text("Fast fertig: Gib das Gerät „energie-iphone“ in der Tailscale-Verwaltung frei (Machines).").font(.subheadline).foregroundStyle(Ink.sun)
            case "on":
                FactRows(facts: facts)
                if way.searching { Label("Suche die Bridge in deinem Tailscale-Netz …", systemImage: "magnifyingglass").font(.subheadline).foregroundStyle(Ink.text2) }
                else if way.bridge.isEmpty { BigButton(title: "Bridge noch einmal suchen") { Task { await way.find() } } }
            default:
                HStack(spacing: 12) {
                    ProgressView()
                    Text("Tailscale startet …").font(.subheadline).foregroundStyle(Ink.text2)
                }
            }
            if let note = way.note { Text(note).font(.subheadline).foregroundStyle(Ink.sun).fixedSize(horizontal: false, vertical: true) }
            if way.enabled {
                Button("Tailscale aus der App entfernen", role: .destructive) { leaving = true }
                    .font(.caption.weight(.semibold)).tint(Ink.bad).frame(minHeight: 34)
            }
        }
        .animation(.snappy, value: way.state)
        .task(id: "\(way.enabled)\(phase == .active)") {
            guard phase == .active else { return }
            await way.follow()
        }
        .onChange(of: way.state) { _, now in if now != "login" { signIn = false } }
        .sheet(isPresented: $signIn) { if let page { Browser(url: page).ignoresSafeArea() } }
        .confirmationDialog("Dieses iPhone von Tailscale abmelden?", isPresented: $leaving, titleVisibility: .visible) {
            Button("Abmelden", role: .destructive) { Task { await way.signOut() } }
        } message: { Text("Unterwegs siehst du dann keine frischen Werte mehr. Zu Hause ändert sich nichts.") }
    }

    private var facts: [Fact] {
        var out: [Fact] = []
        if let user = way.node.user.string { out.append(Fact("Konto", user)) }
        if let ip = way.node.ip.string { out.append(Fact("Dieses iPhone", ip, way.node.name.string)) }
        if !way.bridge.isEmpty { out.append(Fact("Bridge", way.bridge.replacingOccurrences(of: "http://", with: ""), tone: Ink.battery)) }
        out.append(Fact("Weg gerade", way.reached ? (way.away ? "über Tailscale" : "direkt im WLAN") : way.step == .failed ? "keiner" : "wird gesucht …"))
        return out
    }
}

private struct Browser: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
