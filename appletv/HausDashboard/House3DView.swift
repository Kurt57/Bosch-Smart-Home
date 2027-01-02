// Zuhause in 3D – das 3D-Haus aus dem Wohn-Dashboard der App, als eigene
// Vollbild-Ansicht auf dem Apple TV.
//
// tvOS kann keine Webseiten anzeigen, deshalb zeichnet die App das Haus selbst:
// Die Web-App gibt der Bridge die Hausform als einfache Flächen
// (/api/tv/house3d/scene – dieselben Flächen wie die 3D-Ansicht in der App),
// die Bridge rechnet den Zustand aus (/api/tv/house3d: welche Fenster leuchten,
// Rollläden, Garagentore, PV je String, Auto, Wetter, Sonnenstand). Gezeichnet
// wird wie in der App: Illustration, parallele Projektion, von hinten nach vorn.
//
// Fernbedienung: ◀︎ ▶︎ drehen, ▲ ▼ neigen, ▶︎❙❙ Drehen an/aus, Klick Kacheln
// an/aus, Menü zurück.

import SwiftUI
import simd

typealias V3 = SIMD3<Double>

// MARK: - Data from the bridge

struct H3Poly: Decodable {
    let v: [[Double]]
    let c: [Double]
    let n: [Double]
    let k: String?          // kind: roof, lawn, paved, pv, gdoor, wbled …
    let t: Int?             // two-sided
    let b: Double?          // depth bias
    let g: Int?             // ground layer
    let w: String?          // window id
    let s: Int?             // has a roller shutter box
    let d: String?          // garage door id (g1/g2)
    let f: String?          // PV field (roof/flat)
    let nb: Int?            // neighbour's half
    let ln: [[[Double]]]?   // lines on the face
    let lc: [Double]?       // their colour (r, g, b, a)
    let lw: Double?
    let dec: [H3Poly]?      // decals (windows, modules) on this face
}

struct H3Sprite: Decodable {
    let k: String
    let p: [Double]
    let r: Double
    let w: String?
    let n: [Double]?
    let big: Int?
    let far: Int?
    let ph: Double?
}

struct H3CarShape: Decodable {
    let P: [H3Poly]
    let S: [H3Sprite]
    let port: [Double]?
}

struct H3Fan: Decodable {
    let c: [Double]
    let u: [Double]
    let n: [Double]
}

struct H3PVShape: Decodable {
    let id: String
    let name: String?
    let mods: Int?
}

/// Where things stand – sent along since v303, when a house can be put together in the app.
struct H3Spots: Decodable {
    let old: Int?
    let target: [Double]?
    let k: Double?
    let car: [Double]?
    let zs: Double?
    let a3: Double?
    let wb: [Double]?
    let hp: H3Fan?
    let flows: [String: [[Double]]]?
    let cards: [String: [Double]]?
    let street: [Double]?
    let entry: [Double]?
    let path: [H3Glow]?
    let garden: [H3Glow]?
    let shadows: [H3Cast]?
    let hi: [String]?
    let cloud: [Double]?
}

/// a light on the ground: [[x, y, z], radius, strength]
struct H3Glow: Decodable {
    let p: [Double], r: Double, a: Double

    init(from decoder: Decoder) throws {
        var list = try decoder.unkeyedContainer()
        p = try list.decode([Double].self)
        r = try list.decode(Double.self)
        a = try list.decode(Double.self)
    }
}

/// corners of a volume that throws a shadow
struct H3Cast: Decodable {
    let p: [[Double]]
    let b: Double?
}

/// The fixed points of the house. A scene without them (or the first model, `old`) uses the numbers below.
struct H3At {
    var old = true
    var target = V3(6.5, 2, -10), k = 1.0
    var car: (x: Double, z: Double)? = (x: 12.9, z: 0.6)
    var zs = 10.5, a3 = 17.2
    var wb: V3? = V3(10.49, 1.0, 1.6)
    var fan: (c: V3, u: V3, n: V3)? = (c: V3(0.812, 0.78, 4.51), u: V3(0, 0, 1), n: V3(1, 0, 0))
    var flows: [String: [V3]] = [
        "roof": [V3(6.5, 6.0, 1.8), V3(7.6, 3.0, 3.85), V3(7.9, 2.7, 3.58), V3(7.9, 0.35, 3.58)],
        "flat": [V3(5.0, 3.6, -6.4), V3(8.4, 3.3, -3.45), V3(8.4, 3.0, 3.58), V3(7.9, 2.7, 3.58)],
        "house": [V3(7.9, 0.35, 3.58), V3(7.9, 0.08, 3.9), V3(3.9, 0.08, 3.9), V3(3.9, 0.6, 3.58)],
        "grid": [V3(7.9, 0.08, 3.9), V3(7.9, 0.05, 4.7), V3(16.9, 0.05, 4.7), V3(16.9, 0.05, 7.9), V3(16.9, 0.9, 8.3)],
        "car": [V3(7.9, 0.08, 3.9), V3(10.25, 0.05, 3.0), V3(10.25, 0.05, 1.6), V3(10.3, 1.2, 1.6)]
    ]
    var cards: [String: V3] = [
        "roof": V3(6.5, 6.4, 1.8), "flat": V3(5.0, 3.9, -6.4), "house": V3(3.9, 2.9, 3.6), "batt": V3(7.9, 0.4, 3.6),
        "grid": V3(16.9, 1.1, 8.3), "hp": V3(0.55, 1.6, 4.5), "temp": V3(-4, 0.3, 7.5)
    ]
    var street: V3 = V3(17.9, 0, 9.4)
    var entry: V3? = V3(9.4, 0, 0.6)
    var path: [(p: V3, r: Double, a: Double)] = [(p: V3(11.5, 0, -27.6), r: 1.6, a: 0.4), (p: V3(10.1, 0, -31.9), r: 1.6, a: 0.4), (p: V3(8.0, 0, -36.5), r: 5, a: 0.45)]
    var garden: [(p: V3, r: Double, a: Double)] = [(p: V3(4.9, 0, -12.2), r: 3.2, a: 0.4), (p: V3(4.9, 0, -15.2), r: 3.5, a: 0.35)]
    var shadows: [(p: [V3], b: Double)] = []
    var high: [String] = ["w3", "w4", "w5"], dormers: [String] = ["w3", "w4"], low: [String] = ["w13", "w14", "w15"]
    var battery = "🔋 Akku (Keller)"
    /// where the clouds drift: x from, x to, z from, z to
    var sky: [Double] = [-12, 22, -36, 16]

    init(_ raw: H3Spots?) {
        guard let raw, (raw.old ?? 0) != 1 else { return }
        func pt(_ l: [Double]?) -> V3? {
            guard let l, l.count == 3 else { return nil }
            return V3(l[0], l[1], l[2])
        }
        func lights(_ l: [H3Glow]?) -> [(p: V3, r: Double, a: Double)] {
            var out: [(p: V3, r: Double, a: Double)] = []
            for x in l ?? [] { if let q = pt(x.p) { out.append((p: q, r: x.r, a: x.a)) } }
            return out
        }
        old = false
        target = pt(raw.target) ?? V3(0, 1.6, -3)
        k = raw.k ?? 1
        car = nil
        if let c = raw.car, c.count == 2 { car = (x: c[0], z: c[1]) }
        zs = raw.zs ?? 10.4
        a3 = raw.a3 ?? 10
        wb = pt(raw.wb)
        fan = nil
        if let h = raw.hp, let c = pt(h.c), let u = pt(h.u), let n = pt(h.n) { fan = (c: c, u: u, n: n) }
        flows = [:]
        for (id, l) in raw.flows ?? [:] { flows[id] = l.compactMap { pt($0) } }
        cards = [:]
        for (id, l) in raw.cards ?? [:] { cards[id] = pt(l) }
        street = pt(raw.street) ?? V3(0, 0, 8)
        entry = pt(raw.entry)
        path = lights(raw.path)
        garden = lights(raw.garden)
        shadows = (raw.shadows ?? []).map { (p: $0.p.compactMap { pt($0) }, b: $0.b ?? 0) }
        high = raw.hi ?? []
        dormers = high
        low = []
        battery = "🔋 Akku"
        if let c = raw.cloud, c.count == 4 { sky = c }
    }
}

struct H3SceneData: Decodable {
    let hash: String
    let at: H3Spots?
    let wins: [[String]]?
    let pv: [H3PVShape]?
    let face: Double?
    let neighbor: Bool?
    let P: [H3Poly]
    let S: [H3Sprite]
    let car: H3CarShape?
}

struct H3Weather: Decodable {
    let code: Double?
    let cloud: Double?
    let temp: Double?
    let wind: Double?
    let dir: Double?
    let rain: Bool?
    let snow: Bool?
    let storm: Bool?
    let fog: Bool?
    let inten: Double?
    let text: String?
    let snow_cover: Bool?
}

struct H3SunPos: Decodable {
    let el: Double
    let az: Double
}

struct H3CarState: Decodable {
    let home: Bool?
    let known: Bool?
    let soc: Double?
    let charging: Bool?
    let wb_w: Double?
    let head: Bool?
    let tail: Bool?
    let cabin: Bool?
}

struct H3PVPart: Decodable {
    let id: String
    let name: String?
    let mods: Int?
    let str: Int?
    let w: Double?
    let src: String?
}

struct H3PVState: Decodable {
    let fields: [H3PVPart]?
    let w: Double?
    let roof: Double?
    let flat: Double?
    let live: Bool?
    let rs: Int?
    let fs: Int?
}

struct H3HPState: Decodable {
    let there: Bool?
    let on: Bool?
    let w: Double?
}

extension H3StateData {
    /// one PV field: power, string and how the value came about (older bridge: only roof and flat)
    func field(_ id: String) -> (w: Double?, str: Int, name: String, src: String) {
        if let p = pv?.fields?.first(where: { $0.id == id }) {
            return (w: p.w, str: p.str ?? 0, name: p.name ?? "Solar", src: p.src ?? "geschätzt")
        }
        let roof = id == "roof", i = roof ? (pv?.rs ?? 0) : (pv?.fs ?? 1)
        return (w: roof ? pv?.roof : pv?.flat, str: i, name: roof ? "Satteldach" : "Flachdach", src: (pv?.live ?? false) ? "String \(i + 1)" : "geschätzt")
    }
}

struct H3LiveState: Decodable {
    let load_w: Double?
    let grid_w: Double?
    let batt_w: Double?
    let soc: Double?
}

struct H3StateData: Decodable {
    let ok: Bool?
    let ts: Int?
    let face: Double?
    let labels: Bool?
    let tags: Bool?
    let auto: Bool?
    let sun: H3SunPos?
    let night: Bool?
    let wx: H3Weather?
    let lit: [String: Bool]?
    let open: [String: Bool]?
    let shut: [String: Double]?
    let shut_text: String?
    let has_shut: Bool?
    let gar: [Double?]?
    let garden: Bool?
    let path: Bool?
    let entry: Bool?
    let rooms: [String: String]?
    let car: H3CarState?
    let pv: H3PVState?
    let hp: H3HPState?
    let live: H3LiveState?
    let demo: Bool?
    let scene: String?
    let errors: [String]?
    let savings: TVSavings?
}

/// Polls /api/tv/house3d every 10 seconds; fetches the house shape when it changed.
@MainActor
final class House3DModel: ObservableObject {
    @Published var scene: H3Scene?
    @Published var state: H3StateData?
    @Published var error: String?

    private var loop: Task<Void, Never>?

    func start() {
        loop?.cancel()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                await self?.load()
                try? await Task.sleep(nanoseconds: 10_000_000_000)
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
    }

    private func get(_ path: String) async throws -> (Data, Int) {
        let raw = UserDefaults.standard.string(forKey: "bridgeURL") ?? ""
        guard let url = DashboardModel.endpoint(raw, path: path) else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    func load() async {
        do {
            let (data, code) = try await get("/api/tv/house3d")
            guard code == 200 else {
                error = code == 404
                    ? "Die Bridge kennt das 3D-Haus noch nicht – bitte die Bridge aktualisieren (ab v282)."
                    : "Die Bridge antwortet mit Fehler \(code)."
                return
            }
            let st = try JSONDecoder().decode(H3StateData.self, from: data)
            state = st
            guard let hash = st.scene else {
                error = "Noch keine Hausform: Öffne einmal die App auf dem iPhone oder iPad (mit dieser Bridge) – " +
                        "sie gibt der Bridge das Haus nach ein paar Sekunden."
                return
            }
            if scene?.hash != hash {
                let (sd, sc) = try await get("/api/tv/house3d/scene")
                guard sc == 200 else {
                    error = "Die Hausform fehlt auf der Bridge (Fehler \(sc))."
                    return
                }
                let raw = try JSONDecoder().decode(H3SceneData.self, from: sd)
                scene = H3Scene(raw)
            }
            error = nil
        } catch is URLError {
            error = "Bridge nicht erreichbar – Adresse unter ⚙︎ prüfen."
        } catch is DecodingError {
            error = "Die Antwort der Bridge passt nicht zu dieser App – bitte Bridge und App auf denselben Stand bringen."
        } catch {
            self.error = "Bridge nicht erreichbar – \(error.localizedDescription)"
        }
    }
}

// MARK: - Prepared scene

struct H3Face {
    let v: [V3]
    let n: V3
    let c: V3
    let kind: String
    let two: Bool
    let bias: Double
    let ground: Bool
    let win: String?
    let shutter: Bool
    let gid: String?
    let field: String?
    let nb: Bool
    let lines: [(V3, V3)]
    let lc: Color
    let lw: Double
    let dec: [H3Face]

    init(_ p: H3Poly) {
        v = p.v.map { V3($0[0], $0[1], $0[2]) }
        n = V3(p.n[0], p.n[1], p.n[2])
        c = V3(p.c[0], p.c[1], p.c[2])
        kind = p.k ?? ""
        two = (p.t ?? 0) != 0
        bias = p.b ?? 0
        ground = (p.g ?? 0) != 0
        win = p.w
        shutter = (p.s ?? 0) != 0
        gid = p.d
        field = p.f
        nb = (p.nb ?? 0) != 0
        lines = (p.ln ?? []).compactMap { l in
            l.count == 2 ? (V3(l[0][0], l[0][1], l[0][2]), V3(l[1][0], l[1][1], l[1][2])) : nil
        }
        let a = p.lc ?? [0, 0, 0, 0.3]
        lc = Color(red: a[0] / 255, green: a[1] / 255, blue: a[2] / 255).opacity(a.count > 3 ? a[3] : 1)
        lw = p.lw ?? 1
        dec = (p.dec ?? []).map { H3Face($0) }
    }

    /// a face built here (fan blades of the heat pump)
    init(v: [V3], c: V3, n: V3) {
        self.v = v; self.n = n; self.c = c
        kind = ""; two = false; bias = 0; ground = false; win = nil; shutter = false; gid = nil
        field = nil; nb = false; lines = []; lc = .clear; lw = 1; dec = []
    }

    /// a light field on the ground (battery level next to the car)
    init(light v: [V3], c: V3) {
        self.v = v; self.n = V3(0, 1, 0); self.c = c
        kind = "socbar"; two = false; bias = 0; ground = true; win = nil; shutter = false; gid = nil
        field = nil; nb = false; lines = []; lc = .clear; lw = 1; dec = []
    }

    /// the same face somewhere else (the car while it drives)
    init(_ f: H3Face, at m: H3Move) {
        v = f.v.map { m.point($0) }
        n = m.turn(f.n)
        c = f.c; kind = f.kind; two = f.two; bias = f.bias; ground = f.ground; win = f.win; shutter = f.shutter
        gid = f.gid; field = f.field; nb = f.nb; lc = f.lc; lw = f.lw
        lines = f.lines.map { (m.point($0.0), m.point($0.1)) }
        dec = f.dec.map { H3Face($0, at: m) }
    }
}

/// Where the car is on its way out: down the driveway, right into the street, along
/// the front (u: 0 at home … 1 gone) – same as h3CarPath in the web app.
struct H3Move {
    let x: Double, z: Double, c: Double, s: Double

    let x0: Double, z0: Double      // where it is parked

    init(u: Double, at: H3At) {
        let home = at.car ?? (x: 12.9, z: 0.6)
        x0 = home.x; z0 = home.z
        let R = 3.2, zt = at.zs - R, a1 = zt - z0, a2 = R * .pi / 2, a3 = at.a3
        let d = u * (a1 + a2 + a3)
        var a = 0.0
        if d <= a1 {
            x = x0; z = z0 + d
        } else if d <= a1 + a2 {
            let w = (d - a1) / R
            x = x0 - R + R * cos(w); z = zt + R * sin(w); a = -w
        } else {
            x = x0 - R - (d - a1 - a2); z = at.zs; a = -.pi / 2
        }
        c = cos(a); s = sin(a)
    }

    func turn(_ p: V3) -> V3 { V3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c) }

    func point(_ p: V3) -> V3 {
        let q = turn(V3(p.x - x0, p.y, p.z - z0))
        return V3(q.x + x, q.y, q.z + z)
    }
}

struct H3Spr {
    let kind: String
    let p: V3
    let r: Double
    let win: String?
    let n: V3?
    let big: Bool
    let far: Bool
    let ph: Double

    init(_ s: H3Sprite) {
        kind = s.k
        p = V3(s.p[0], s.p[1], s.p[2])
        r = s.r
        win = s.w
        n = s.n.map { V3($0[0], $0[1], $0[2]) }
        big = (s.big ?? 0) != 0
        far = (s.far ?? 0) != 0
        ph = s.ph ?? 0
    }

    init(_ s: H3Spr, at m: H3Move) {
        kind = s.kind; p = m.point(s.p); r = s.r; win = s.win; n = s.n; big = s.big; far = s.far; ph = s.ph
    }
}

/// A PV module field as a flat rectangle: the value is written onto it.
struct H3Field {
    let c: V3, u: V3, v: V3, n: V3
    let w: Double, h: Double, mods: Int

    static func make(_ L0: [H3Face], mods: Int) -> H3Field? {
        var L = L0.filter { $0.n.y > 0.3 }
        guard !L.isEmpty else { return nil }
        var n = simd_normalize(L.reduce(V3(0, 0, 0)) { $0 + $1.n })
        L = L.filter { simd_dot($0.n, n) > 0.97 }
        guard !L.isEmpty else { return nil }
        n = simd_normalize(L.reduce(V3(0, 0, 0)) { $0 + $1.n })
        let flat = abs(n.x) + abs(n.z) < 1e-6
        let u = simd_normalize(flat ? V3(1, 0, 0) : V3(n.z, 0, -n.x)), v = simd_cross(n, u)
        let V = L.flatMap { $0.v }
        guard let o = V.first else { return nil }
        var a0 = 1e9, a1 = -1e9, b0 = 1e9, b1 = -1e9, hs = 0.0
        for p in V {
            let d = p - o, a = simd_dot(d, u), b = simd_dot(d, v)
            a0 = min(a0, a); a1 = max(a1, a); b0 = min(b0, b); b1 = max(b1, b); hs = max(hs, simd_dot(d, n))
        }
        let c = o + u * ((a0 + a1) / 2) + v * ((b0 + b1) / 2) + n * (hs + 0.04)
        return H3Field(c: c, u: u, v: v, n: n, w: a1 - a0, h: b1 - b0, mods: mods)
    }
}

struct H3Scene {
    let hash: String
    let at: H3At
    let windows: [String]
    let fields: [String: H3Field]
    let neighbor: Bool
    let faces: [H3Face]
    let sprites: [H3Spr]
    let car: [H3Face]
    let carSprites: [H3Spr]
    let port: V3?

    init(_ d: H3SceneData) {
        hash = d.hash
        at = H3At(d.at)
        windows = d.wins?.compactMap { $0.first } ?? ["w1", "w2", "w3", "w4", "w5", "w6", "w9", "w13", "w14", "w15", "w8", "w10"]
        neighbor = d.neighbor ?? true
        let fcs = d.P.map { H3Face($0) }
        faces = fcs
        sprites = d.S.map { H3Spr($0) }
        car = (d.car?.P ?? []).map { H3Face($0) }
        carSprites = (d.car?.S ?? []).map { H3Spr($0) }
        var fl: [String: H3Field] = [:]
        let solar = (fcs + fcs.flatMap { $0.dec }).filter { $0.kind == "pv" }
        for (id, mods) in d.pv?.map({ ($0.id, $0.mods ?? 1) }) ?? [("roof", 12), ("flat", 22)] {
            if let f = H3Field.make(solar.filter { $0.field == id }, mods: mods) { fl[id] = f }
        }
        fields = fl
        port = d.car?.port.map { V3($0[0], $0[1], $0[2]) }
    }
}

// MARK: - The view

struct House3DView: View {
    var close: () -> Void
    @StateObject private var model = House3DModel()
    @State private var anim = H3Anim()
    @State private var showHint = true
    @State private var valsOn = true

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(red: 0.06, green: 0.1, blue: 0.2).ignoresSafeArea()
            Button {
                anim.labels.toggle()
                valsOn = anim.labels
            } label: {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    Canvas { context, size in
                        if let scene = model.scene, let state = model.state {
                            H3Renderer.draw(&context, size: size, now: timeline.date, scene: scene,
                                            state: state, anim: anim)
                        }
                    }
                }
                .ignoresSafeArea()
            }
            .buttonStyle(H3PlainStyle())
            .focusEffectDisabled()
            .onMoveCommand { dir in
                anim.idleUntil = Date().addingTimeInterval(6)
                switch dir {
                case .left: anim.yawTarget -= 0.4
                case .right: anim.yawTarget += 0.4
                case .up: anim.pitchTarget = min(1.15, anim.pitchTarget + 0.1)
                case .down: anim.pitchTarget = max(0.12, anim.pitchTarget - 0.1)
                default: break
                }
                showHint = false
            }
            .onPlayPauseCommand {
                anim.auto.toggle()
                anim.idleUntil = .distantPast
            }
            .onExitCommand { close() }
            .ignoresSafeArea()

            // the texts move a few points every minute (OLED); the house turns anyway
            TimelineView(.everyMinute) { context in
                overlay.offset(burnInShift(context.date))
            }
            .allowsHitTesting(false)
        }
        .onAppear {
            model.start()
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) { showHint = false }
        }
        .onDisappear { model.stop() }
        .onChange(of: model.state?.ts) { _, _ in
            // the first answer brings the app's choices (cards, turning); the remote decides after that
            if anim.firstState, let st = model.state {
                anim.labels = st.labels ?? true
                valsOn = anim.labels
                anim.auto = st.auto ?? true
                anim.firstState = false
            }
        }
    }

    @ViewBuilder private var overlay: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("🏠 Zuhause in 3D")
                .font(.system(size: 40, weight: .bold))
            if let st = model.state {
                Text(weatherLine(st))
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(.secondary)
                if valsOn && !(st.tags ?? false) { valueBar(st) }
                if valsOn, let s = st.savings, !s.items.isEmpty { savingsBar(s) }
            }
            Spacer()
            if let err = model.error {
                Text("⚠️ " + err)
                    .font(.system(size: 26, weight: .semibold))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.55)))
            } else if model.scene == nil {
                Text("Lade das Haus …")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            if let st = model.state {
                Text(infoLine(st))
                    .font(.system(size: 24, weight: .medium))
                    .lineLimit(2)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.4)))
            }
            if showHint {
                Text("◀︎ ▶︎ drehen · ▲ ▼ neigen · ▶︎❙❙ Drehen an/aus · Klick: Werte an/aus · Menü: zurück" +
                     ((model.state?.demo ?? false) ? " · 🧪 Demo der Bridge" : ""))
                    .font(.system(size: 20))
                    .foregroundStyle(.secondary)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 70)
        .padding(.vertical, 50)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .animation(.easeOut(duration: 0.6), value: showHint)
    }

    // the values as a quiet row of chips (instead of cards on the house), colours as the energy lines
    @ViewBuilder private func valueBar(_ st: H3StateData) -> some View {
        HStack(spacing: 12) {
            ForEach(Array(valueList(st).enumerated()), id: \.offset) { _, v in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(v.0).font(.system(size: 24))
                    Text(v.1).font(.system(size: 26, weight: .bold))
                    Text(v.2).font(.system(size: 20, weight: .medium)).foregroundStyle(.secondary)
                }
                .padding(.leading, 14).padding(.trailing, 18).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.5)))
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2).fill(v.3).frame(width: 5).padding(.vertical, 8)
                }
            }
        }
        .padding(.top, 6)
    }

    // what PV, car and heat pump saved: today and so far
    @ViewBuilder private func savingsBar(_ s: TVSavings) -> some View {
        HStack(spacing: 12) {
            Text("💶 Gespart")
                .font(.system(size: 22, weight: .semibold))
            ForEach(s.items) { item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(item.icon).font(.system(size: 24))
                    Text(item.total_txt).font(.system(size: 26, weight: .bold))
                    Text("heute " + item.today_txt).font(.system(size: 20, weight: .medium)).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.5)))
            }
        }
    }

    private func valueList(_ st: H3StateData) -> [(String, String, String, Color)] {
        func c(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r / 255, green: g / 255, blue: b / 255) }
        var out: [(String, String, String, Color)] = []
        let live = st.live, night = st.night ?? false
        if let pv = st.pv?.w, !(night && pv < 20) { out.append(("☀️", H3Renderer.fmtW(pv), "Solar", c(246, 185, 59))) }
        if let l = live?.load_w { out.append(("🏠", H3Renderer.fmtW(max(0, l)), "Haus", c(90, 200, 255))) }
        if let soc = live?.soc {
            let b = live?.batt_w ?? 0
            out.append(("🔋", "\(Int(soc.rounded())) %" + (abs(b) >= 25 ? " · " + H3Renderer.fmtW(b) : ""), b > 25 ? "liefert" : b < -25 ? "lädt" : "Akku", c(80, 220, 150)))
        }
        if let gr = live?.grid_w { out.append(("⚡", H3Renderer.fmtW(gr), abs(gr) < 20 ? "Netz" : gr > 0 ? "Bezug" : "Einspeisung", c(190, 120, 255))) }
        let hpOn = st.hp?.on ?? false
        if st.hp?.there ?? true {
            out.append(("♨️", hpOn ? (st.hp?.w.map { H3Renderer.fmtW($0) } ?? "an") : "aus", "Wärmepumpe", hpOn ? c(127, 224, 180) : c(150, 160, 175)))
        }
        if let car = st.car, car.known == true, car.home != false {
            let ch = car.charging ?? false
            out.append(("🚗", car.soc.map { "\(Int($0.rounded())) %" } ?? "–", ch ? "lädt" + ((car.wb_w ?? 0) > 300 ? " " + H3Renderer.fmtW(car.wb_w) : "") : "Auto", ch ? c(120, 200, 255) : c(210, 216, 226)))
        }
        if let t = st.wx?.temp { out.append(("🌡️", String(format: "%.1f", t).replacingOccurrences(of: ".", with: ",") + " °C", "außen", c(150, 190, 255))) }
        for (id, on) in (st.open ?? [:]).sorted(by: { $0.key < $1.key }) where on { out.append(("🪟", st.rooms?[id] ?? "Fenster", "offen", c(255, 190, 80))) }
        return out
    }

    private func weatherLine(_ st: H3StateData) -> String {
        var s = st.wx?.text ?? ""
        if let t = st.wx?.temp { s += " · " + String(format: "%.1f", t).replacingOccurrences(of: ".", with: ",") + " °C" }
        if let w = st.wx?.wind { s += " · Wind \(Int(w.rounded())) km/h" }
        return s
    }

    private func infoLine(_ st: H3StateData) -> String {
        var bits: [String] = []
        var on: [String] = []
        for (id, lit) in (st.lit ?? [:]).sorted(by: { $0.key < $1.key }) where lit {
            if let r = st.rooms?[id], !r.isEmpty, !on.contains(r) { on.append(r) }
        }
        bits.append(on.isEmpty ? "💡 kein Fenster beleuchtet" : "💡 Licht an: " + on.joined(separator: ", "))
        if st.garden == true { bits.append("🌿 Gartenlicht an") }
        if st.entry == true { bits.append("🚪 Eingangslicht an") }
        let sh = st.shut ?? [:]
        if let txt = st.shut_text {
            bits.append("🪟 Rollläden: " + txt)
        } else if !sh.isEmpty {
            let closed = sh.values.filter { $0 > 0.95 }.count
            let half = sh.values.filter { $0 > 0.05 && $0 <= 0.95 }.count
            bits.append("🪟 Rollläden: \(closed) zu" + (half > 0 ? ", \(half) halb" : "") + ", \(sh.count - closed - half) offen")
        }
        if let g0 = st.gar?.first, let g = g0 { bits.append("🚗 Garagentor " + (g > 0.95 ? "offen" : g < 0.05 ? "zu" : "halb offen")) }
        if st.car?.known == true && st.car?.home == false { bits.append("🚗 Auto unterwegs") }
        else if st.car?.charging == true { bits.append("⚡ Auto lädt") }
        return bits.joined(separator: " · ")
    }
}

/// The whole picture is one button (a click toggles the cards) – without any focus look.
private struct H3PlainStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

// MARK: - Animation state (kept between frames)

final class H3Anim {
    var last: Date?
    var t: Double = 0
    var yaw = 0.62
    var yawTarget = 0.62
    var pitch = 0.4
    var pitchTarget = 0.4
    var auto = true
    var labels = true
    var firstState = true
    var idleUntil = Date.distantPast
    var shCur: [String: Double] = [:]
    var garCur: [Double?] = [nil, nil]
    var carU: Double?          // 0 the car stands at home … 1 it is gone
    var rain: [SIMD3<Double>] = []
    var snow: [SIMD4<Double>] = []
    var stars: [SIMD3<Double>] = []
    var clouds: [SIMD4<Double>] = []        // x, z, y, size
    var flash = 0.0
    var nextFlash = 0.0
}

// MARK: - Renderer (the app's h3Frame, illustration style)

private struct H3Proj {
    let pt: CGPoint
    let z: Double
}

private struct H3Item {
    enum Kind { case poly, sprite, cable }
    let kind: Kind
    let z: Double
    var face: H3Face? = nil
    var pts: [CGPoint] = []
    var fill: Color = .clear
    var spr: H3Spr? = nil
    var q: CGPoint = .zero
    var R: Double = 0
    var pts3: [V3] = []
}

/// Ground height of the garden (lower than the terrace, falling towards the garage) – same as h3TY in the web app.
func h3TY(_ x: Double, _ z: Double) -> Double {
    if z <= -13.6 { return -0.5 - 0.6 * min(1, (-13.6 - z) / 31.9) }
    if x < 0.9 && z < -9.5 { return -0.5 * (-9.5 - z) / 4.1 }
    if x >= 10.75 && z < -2 { return -0.5 * min(1, (-2 - z) / 11.6) }
    return 0
}

enum H3Renderer {
    static func rgb(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> Color {
        Color(red: min(255, max(0, r)) / 255, green: min(255, max(0, g)) / 255, blue: min(255, max(0, b)) / 255).opacity(a)
    }

    static func shade(_ c: V3, _ k: Double, _ tint: V3) -> Color {
        rgb(c.x * k * tint.x, c.y * k * tint.y, c.z * k * tint.z)
    }

    static func hull(_ pts: [CGPoint]) -> [CGPoint] {
        let p = pts.sorted { $0.x < $1.x || ($0.x == $1.x && $0.y < $1.y) }
        if p.count < 3 { return p }
        func cr(_ o: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat { (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x) }
        var lo: [CGPoint] = [], up: [CGPoint] = []
        for x in p {
            while lo.count >= 2 && cr(lo[lo.count - 2], lo[lo.count - 1], x) <= 0 { lo.removeLast() }
            lo.append(x)
        }
        for x in p.reversed() {
            while up.count >= 2 && cr(up[up.count - 2], up[up.count - 1], x) <= 0 { up.removeLast() }
            up.append(x)
        }
        return Array(lo.dropLast()) + Array(up.dropLast())
    }

    static func polyPath(_ pts: [CGPoint]) -> Path {
        var p = Path()
        p.addLines(pts)
        p.closeSubpath()
        return p
    }

    static func glow(_ g: inout GraphicsContext, _ c: CGPoint, _ R: Double, _ col: (Double, Double, Double), _ a: Double) {
        guard R > 0.5, a > 0.005 else { return }
        let inner = rgb(col.0, col.1, col.2, min(1, a)), outer = rgb(col.0, col.1, col.2, 0)
        let rect = CGRect(x: Double(c.x) - R, y: Double(c.y) - R, width: 2 * R, height: 2 * R)
        g.fill(Path(ellipseIn: rect), with: .radialGradient(Gradient(colors: [inner, outer]), center: c, startRadius: 0, endRadius: R))
    }

    /// the colour of a PV string, as in the app
    static func strCol(_ i: Int) -> (Double, Double, Double) {
        switch i {
        case 1: return (56, 189, 216)
        case 2: return (150, 220, 110)
        case 3: return (240, 140, 200)
        default: return (246, 185, 59)
        }
    }

    static func fmtW(_ v: Double?) -> String {
        guard let v else { return "–" }
        let a = abs(v)
        if a >= 1000 { return String(format: "%.1f", a / 1000).replacingOccurrences(of: ".", with: ",") + " kW" }
        return "\(Int(a.rounded())) W"
    }

    // swiftlint:disable:next function_body_length cyclomatic_complexity
    static func draw(_ g: inout GraphicsContext, size: CGSize, now: Date, scene: H3Scene, state st: H3StateData, anim A: H3Anim) {
        let dt = min(0.1, A.last.map { now.timeIntervalSince($0) } ?? 0.033)
        A.last = now
        A.t += dt
        let t = A.t
        let W = Double(size.width), Hh = Double(size.height)
        let wx = st.wx, at = scene.at
        let face = st.face ?? 180
        func height(_ x: Double, _ z: Double) -> Double { at.old ? h3TY(x, z) : 0 }

        // roller shutters and garage doors move like the real ones (≈ 12 s / 10 s full travel)
        func stepTo(_ cur: Double?, _ tgt: Double, _ v: Double) -> Double {
            guard let cur else { return tgt }
            return cur + max(-v * dt, min(v * dt, tgt - cur))
        }
        let shut = st.shut ?? [:]
        for (id, v) in shut { A.shCur[id] = stepTo(A.shCur[id], v, 1.0 / 12) }
        for id in A.shCur.keys where shut[id] == nil { A.shCur[id] = nil }
        let gar = st.gar ?? []
        for i in 0..<2 {
            let tgt: Double? = i < gar.count ? gar[i] : nil
            A.garCur[i] = tgt.map { stepTo(A.garCur[i], $0, 1.0 / 10) }
        }
        func openK(_ id: String) -> Double { 1 - (A.shCur[id] ?? 0) }
        let lit = st.lit ?? [:]

        // camera: slow turn, remote steps ease in
        if A.auto && now > A.idleUntil { A.yawTarget += dt * 0.08 }
        A.yaw += (A.yawTarget - A.yaw) * min(1, dt * 5)
        A.pitch += (A.pitchTarget - A.pitch) * min(1, dt * 5)

        // sun & light
        let night = st.night ?? false
        let sunEl = st.sun?.el ?? 30, sunAz = st.sun?.az ?? 180
        let el = night ? -10 : sunEl
        let d = (sunAz - face) * .pi / 180, er = max(0.05, el) * .pi / 180
        let Ls = simd_normalize(V3(-sin(d) * cos(er), sin(er), cos(d) * cos(er)))
        let cl = min(1, (wx?.cloud ?? 0) / 100)
        let dusk = !night && el < 10
        let rain = wx?.rain ?? false, snow = wx?.snow ?? false, storm = wx?.storm ?? false, fog = wx?.fog ?? false
        let sunI = night ? 0 : min(1, max(0, el / 25)) * (1 - 0.75 * cl)
        let amb = night ? 0.3 : 0.5 + 0.18 * cl
        let tint: V3 = night ? V3(0.5, 0.58, 0.85) : dusk ? V3(1.08, 0.88, 0.74) : (rain || snow) ? V3(0.9, 0.94, 1.0) : V3(1, 1, 1)
        let snowK = (wx?.snow_cover ?? false) ? 0.85 : 0, wet = rain ? 0.86 : 1

        // camera (parallel projection, like the app's illustration)
        let Tg = at.target, dist = 52.0 * at.k
        let cp = cos(A.pitch)
        let cam = Tg + dist * V3(cp * sin(A.yaw), sin(A.pitch), cp * cos(A.yaw))
        let f = simd_normalize(Tg - cam), r = simd_normalize(simd_cross(f, V3(0, 1, 0))), u = simd_cross(r, f)
        let F = min(W * 1.45, Hh * 1.35) * 1.05, cx = W / 2, cy = Hh * 0.54, S0 = F / dist
        func proj(_ p: V3) -> H3Proj? {
            let q = p - cam, z = simd_dot(q, f)
            if z < 0.4 { return nil }
            return H3Proj(pt: CGPoint(x: cx + simd_dot(q, r) * S0, y: cy - simd_dot(q, u) * S0), z: z)
        }

        // sky
        let skyCols: [Color] = night ? [rgb(7, 13, 29), rgb(12, 20, 40)]
            : (rain || snow || storm || cl > 0.8) ? [rgb(38, 48, 74), rgb(18, 26, 44)] : [rgb(31, 53, 96), rgb(15, 26, 51)]
        g.fill(Path(CGRect(origin: .zero, size: size)),
               with: .linearGradient(Gradient(colors: skyCols), startPoint: .zero, endPoint: CGPoint(x: 0, y: Hh)))
        if night && cl <= 0.85 {
            if A.stars.isEmpty { for _ in 0..<120 { A.stars.append(V3(Double.random(in: 0...1), .random(in: 0...0.55), .random(in: 0...6))) } }
            for s in A.stars {
                let a = (0.4 + 0.6 * abs(sin(t * 0.8 + s.z))) * (1 - cl)
                g.fill(Path(CGRect(x: s.x * W, y: s.y * Hh, width: 2.2, height: 2.2)), with: .color(.white.opacity(a)))
            }
        }
        if !night && el > -2, let sp = proj(Tg + Ls * 30)?.pt {
            let R = (22 + 30 * (1 - cl)) * 1.4
            g.fill(Path(ellipseIn: CGRect(x: sp.x - R * 3, y: sp.y - R * 3, width: R * 6, height: R * 6)),
                   with: .radialGradient(Gradient(stops: [
                    .init(color: rgb(255, 250, 220, 0.95 * (1 - cl * 0.8)), location: 0),
                    .init(color: rgb(255, 230, 150, 0.5 * (1 - cl)), location: 0.25),
                    .init(color: rgb(255, 220, 140, 0), location: 1)]), center: sp, startRadius: 2, endRadius: R * 3))
        } else if night, let mp = proj(Tg + simd_normalize(V3(0.3, 0.55, -0.75)) * 30)?.pt {
            g.fill(Path(ellipseIn: CGRect(x: mp.x - 18, y: mp.y - 18, width: 36, height: 36)), with: .color(rgb(240, 240, 225, 1 - cl * 0.8)))
            g.fill(Path(ellipseIn: CGRect(x: mp.x - 7, y: mp.y - 19, width: 30, height: 30)), with: .color(rgb(13, 20, 40)))
        }

        // clouds drift with the wind
        let nCl = fog ? 0 : Int((cl * 16 + ((rain || snow) ? 4 : 0)).rounded())
        while A.clouds.count < nCl { A.clouds.append(SIMD4<Double>(.random(in: -10...20), .random(in: -34...14), .random(in: 15...19), .random(in: 1.6...3.6))) }
        if A.clouds.count > nCl { A.clouds.removeLast(A.clouds.count - nCl) }
        let wd = ((wx?.dir ?? 240) - face) * .pi / 180
        let wsp = (wx?.wind ?? 0) / 3.6 * 0.25
        for i in A.clouds.indices {
            A.clouds[i].x += sin(wd) * wsp * dt
            A.clouds[i].y += -cos(wd) * wsp * dt
            if A.clouds[i].x > at.sky[1] { A.clouds[i].x = at.sky[0] }
            if A.clouds[i].x < at.sky[0] { A.clouds[i].x = at.sky[1] }
            if A.clouds[i].y > at.sky[3] { A.clouds[i].y = at.sky[2] }
            if A.clouds[i].y < at.sky[2] { A.clouds[i].y = at.sky[3] }
        }

        // collect what to draw
        var items: [H3Item] = [], ground: [H3Item] = []
        let pvRoof = st.pv?.roof, pvFlat = st.pv?.flat
        let charging = st.car?.charging ?? false, entry = st.entry ?? false
        // the car drives off and comes back when "zu Hause" changes while the house is on screen
        let carGoal: Double = at.car == nil ? 1 : (!(st.car?.known ?? false) || (st.car?.home ?? true)) ? 0 : 1
        let carU = A.carU.map { $0 + max(-dt / 6.5, min(dt / 6.5, carGoal - $0)) } ?? carGoal
        A.carU = carU
        let carHome = carU <= 0, driving = carU > 0 && carU < 1
        let move = driving ? H3Move(u: carU * carU * (3 - 2 * carU), at: at) : nil
        func sh(_ p: H3Face, z zForced: Double? = nil) {
            if !p.two && simd_dot(p.n, cam - p.v[0]) <= 0 { return }
            var pts: [CGPoint] = []
            var zs = 0.0
            for v in p.v {
                guard let pj = proj(v) else { return }
                pts.append(pj.pt); zs += pj.z
            }
            let lam = max(0, p.two ? abs(simd_dot(p.n, Ls)) : simd_dot(p.n, Ls))
            var base = p.c
            if p.kind == "roof" && snowK > 0 { base = base + (V3(246, 246, 246) - base) * snowK }
            else if p.kind == "lawn" { base = snowK > 0 ? base + (V3(240, 240, 240) - base) * snowK : base * wet }
            else if p.kind == "paved" || p.kind == "street" { base = base * (snowK > 0 ? 1.25 : wet) }
            let k = amb + 0.65 * sunI * lam + 0.08 * max(0, p.n.y)
            let fill: Color
            if let w = p.win {
                if lit[w] == true {
                    let fl = 0.92 + 0.08 * sin(t * 3 + Double(w.count))
                    fill = rgb(255 * fl, 208 * fl, 128 * fl)
                } else {
                    fill = night ? rgb(28, 34, 48) : shade(p.c, 0.75 + 0.35 * sunI, V3(0.9, 1, 1.15))
                }
            } else if p.kind == "pv" {
                let fw = p.field == "flat" ? pvFlat : pvRoof
                let gl = (fw ?? 0) > 50 ? 0.12 * max(0, sin(t * 1.5 + p.v[0].x * 0.8 + p.v[0].y)) : 0
                let h = simd_normalize(Ls + simd_normalize(cam - p.v[0]))
                fill = shade(base, k + gl + 0.25 * sunI * pow(max(0, simd_dot(p.n, h)), 18), tint)
            } else if p.kind == "wbled" {
                fill = charging ? rgb(60, 150 + 80 * sin(t * 4), 255) : rgb(80, 220, 140)
            } else if p.kind == "entrylamp" && entry {
                fill = rgb(255, 226, 160)
            } else if p.kind == "headl" {
                fill = (driving || (st.car?.head ?? false)) ? rgb(255, 252, 236) : rgb(190, 200, 210)
            } else if p.kind == "taill" {
                fill = (driving || (st.car?.tail ?? false)) ? rgb(255, 40, 40) : rgb(120, 20, 24)
            } else if p.kind == "socbar" {
                fill = rgb(p.c.x, p.c.y, p.c.z)
            } else {
                fill = shade(base, k * (p.nb ? 0.97 : 1), tint)
            }
            let z = zForced ?? (zs / Double(pts.count) + p.bias)
            let it = H3Item(kind: .poly, z: z, face: p, pts: pts, fill: fill)
            if p.ground { ground.append(it) } else { items.append(it) }
            for (i, dp) in p.dec.enumerated() { sh(dp, z: z - 0.0001 * Double(i + 1)) }
        }
        for p in scene.faces { sh(p) }
        if let move { for p in scene.car { sh(H3Face(p, at: move)) } } else if carHome { for p in scene.car { sh(p) } }
        // battery level: ten light fields on the ground on both sides of the car
        if carHome, let home = at.car, let soc = st.car?.soc, st.car?.known == true {
            let on = Int((soc / 10).rounded())
            let col = soc < 20 ? V3(239, 108, 77) : soc < 50 ? V3(246, 185, 59) : V3(75, 224, 176)
            let run = charging ? on + Int(t * 3) % max(1, 11 - on) : -1
            for i in 0..<10 {
                let z0 = home.z - 2.2 + Double(i) * 0.44, z1 = z0 + 0.36
                let c = i < max(on, 1) ? col : i <= run ? V3(120, 210, 255) : V3(58, 64, 76)
                for (x0, x1) in [(home.x - 1.4, home.x - 1.12), (home.x + 1.12, home.x + 1.4)] {
                    sh(H3Face(light: [V3(x0, 0.03, z1), V3(x1, 0.03, z1), V3(x1, 0.03, z0), V3(x0, 0.03, z0)], c: c))
                }
            }
        }
        // heat-pump fan (turns while it runs)
        let spin = (st.hp?.on ?? false) ? t * 9 : 0
        if let fan = at.fan {
            func tip(_ w: Double) -> V3 { fan.c + V3(0, sin(w) * 0.38, 0) + fan.u * (cos(w) * 0.38) }
            for b in 0..<3 {
                let a = spin + Double(b) * 2.094
                sh(H3Face(v: [fan.c, tip(a - 0.32), tip(a + 0.32)], c: V3(70, 74, 80), n: fan.n))
            }
        }
        // charging cable wallbox → car
        if carHome && charging, let pP = scene.port, let wbP = at.wb {
            var pts: [V3] = []
            for k in 0...14 {
                let tt = Double(k) / 14, sag = sin(tt * .pi) * 0.45
                pts.append(wbP + (pP - wbP) * tt - V3(0, sag, 0))
            }
            items.append(H3Item(kind: .cable, z: (proj(pts[7])?.z ?? 999) - 0.3, pts3: pts))
        }
        // sprites
        // (the beam stays off on the way – its direction belongs to the parked car)
        let carSpr: [H3Spr] = carHome ? scene.carSprites
            : move.map { m in scene.carSprites.filter { $0.kind != "beam" && $0.kind != "cabin" }.map { H3Spr($0, at: m) } } ?? []
        for s in scene.sprites + carSpr {
            guard let pj = proj(s.p) else { continue }
            items.append(H3Item(kind: .sprite, z: pj.z - (s.kind == "winglow" ? 0.6 : 0), spr: s, q: pj.pt, R: s.r * S0))
        }
        items.sort { $0.z > $1.z }

        // clouds behind everything
        for c in A.clouds {
            guard let q = proj(V3(c.x, c.z, c.y))?.pt else { continue }
            let R = c.w * S0, grey: Double = night ? 70 : storm ? 120 : (rain || snow) ? 175 : 248
            for k in 0..<5 {
                let kk = Double(k)
                let rr = R * (0.5 + 0.18 * Double((k * 7 + Int(c.w * 10)) % 3))
                let cc = CGPoint(x: q.x + (kk - 2) * R * 0.55, y: q.y - sin(kk * 1.3 + c.w * 5) * R * 0.25)
                g.fill(Path(ellipseIn: CGRect(x: cc.x - rr, y: cc.y - rr, width: 2 * rr, height: 2 * rr)),
                       with: .color(rgb(grey, grey, grey + 6, night ? 0.55 : 0.92)))
            }
        }

        let outline = rgb(16, 24, 42, 0.55)
        func drawPoly(_ it: H3Item) {
            guard let p = it.face else { return }
            let path = polyPath(it.pts)
            g.fill(path, with: .color(it.fill))
            g.stroke(path, with: .color(outline), lineWidth: 1.0)
            if !p.lines.isEmpty {
                var lp = Path()
                for (a, b) in p.lines {
                    if let A1 = proj(a)?.pt, let B1 = proj(b)?.pt { lp.move(to: A1); lp.addLine(to: B1) }
                }
                g.stroke(lp, with: .color(p.lc), lineWidth: p.lw * min(1.6, max(0.5, 40 / it.z)) * 1.3)
            }
            if let w = p.win, st.open?[w] == true { g.stroke(path, with: .color(rgb(255, 176, 32)), lineWidth: 3.5 + 2 * sin(t * 4)) }
            func frac(_ f0: Double, _ f1: Double, _ col: Color) -> [CGPoint] {
                guard it.pts.count >= 4 else { return [] }
                let a = it.pts[0], b = it.pts[1], c = it.pts[2], e = it.pts[3]
                func L(_ P: CGPoint, _ Q: CGPoint, _ tt: Double) -> CGPoint { CGPoint(x: P.x + (Q.x - P.x) * tt, y: P.y + (Q.y - P.y) * tt) }
                let q4 = [L(a, e, f0), L(b, c, f0), L(b, c, f1), L(a, e, f1)]
                g.fill(polyPath(q4), with: .color(col))
                return q4
            }
            if let w = p.win, let c = A.shCur[w], c > 0.01 {          // roller shutter from the top
                let q4 = frac(1 - c, 1, night ? rgb(74, 78, 86) : rgb(150, 154, 162))
                if q4.count == 4 {
                    let n = max(2, Int((c * 9).rounded()))
                    var sl = Path()
                    for i in 1..<n {
                        let tt = Double(i) / Double(n)
                        sl.move(to: CGPoint(x: q4[0].x + (q4[3].x - q4[0].x) * tt, y: q4[0].y + (q4[3].y - q4[0].y) * tt))
                        sl.addLine(to: CGPoint(x: q4[1].x + (q4[2].x - q4[1].x) * tt, y: q4[1].y + (q4[2].y - q4[1].y) * tt))
                    }
                    g.stroke(sl, with: .color(rgb(40, 44, 50, 0.45)), lineWidth: 0.9)
                }
            } else if let w = p.win, p.shutter, night, lit[w] != true, shut[w] == nil, st.has_shut != true {
                g.fill(path, with: .color(rgb(120, 124, 130, 0.95)))
            }
            if p.kind == "gdoor", let o = A.garCur[0], o > 0.01 { _ = frac(0, o, rgb(26, 28, 32)) }
        }

        for it in ground { drawPoly(it) }

        // planar shadows of the big volumes
        if !night && sunI > 0.08 && Ls.y > 0.02 {
            let col = rgb(20, 30, 20, 0.22 * min(1, sunI * 1.6))
            func shadow(_ p3: [V3], _ b: Double = 0) {
                let pr = p3.compactMap { p in proj(V3(p.x - Ls.x * p.y / Ls.y, b + 0.03, p.z - Ls.z * p.y / Ls.y))?.pt }
                if pr.count < 3 { return }
                g.fill(polyPath(hull(pr)), with: .color(col))
            }
            func blk(_ x0: Double, _ x1: Double, _ y1: Double, _ z0: Double, _ z1: Double) -> [V3] {
                [V3(x0, 0, z0), V3(x1, 0, z0), V3(x1, 0, z1), V3(x0, 0, z1), V3(x0, y1, z0), V3(x1, y1, z0), V3(x1, y1, z1), V3(x0, y1, z1)]
            }
            if at.old {
                let nx = scene.neighbor ? -8.3 : 0
                shadow(blk(nx, 8.6, 3.3, -3.5, 3.95) + [V3(nx, 7.5, 0), V3(8.6, 7.5, 0)])
                shadow(blk(0.9, 10.8, 3.2, -9.5, -3.5)); shadow(blk(8.3, 10.85, 3.2, -9.5, 0.45)); shadow(blk(0.9, 11, 2.92, -13.5, -9.5))
                if scene.neighbor { shadow(blk(-8.5, 0.9, 3.0, -17.4, -3.5)) }
                shadow(blk(1.92, 8.08, 3.0, -45.3, -38.9), h3TY(5, -42))
            } else {
                for x in at.shadows { shadow(x.p, x.b) }
            }
            let cx0 = at.car?.x ?? 0, cz0 = at.car?.z ?? 0
            let carBlock = blk(cx0 - 0.9, cx0 + 0.9, 1.6, cz0 - 2.3, cz0 + 2.3)
            if carHome { shadow(carBlock) }
            if let move { shadow(carBlock.map { move.point($0) }) }
        }
        // light pools on the ground
        func pool(_ p: V3, _ R: Double, _ col: (Double, Double, Double), _ a: Double, flat: Double = 0.45) {
            guard let q = proj(V3(p.x, p.y + height(p.x, p.z), p.z))?.pt else { return }
            var c2 = g
            c2.translateBy(x: q.x, y: q.y)
            c2.scaleBy(x: 1, y: flat)
            glow(&c2, .zero, R * S0, col, a)
        }
        let warm = (255.0, 226.0, 160.0)
        if night || cl > 0.85 {
            pool(at.street, 6, (255, 214, 150), 0.32)
            if st.path ?? false { for l in at.path { pool(l.p, l.r, warm, l.a) } }
            if st.garden ?? false { for l in at.garden { pool(l.p, l.r, warm, l.a) } }
            if entry, let door = at.entry { pool(door, 3.5, warm, 0.4) }
            for id in scene.windows where lit[id] == true && !at.high.contains(id) {
                if let s = scene.sprites.first(where: { $0.win == id }), openK(id) > 0.03 {
                    let n = s.n ?? V3(0, 0, 1)
                    pool(V3(s.p.x + n.x * 1.4, 0, s.p.z + n.z * 1.4), 2.6, (255, 200, 120), (at.low.contains(id) ? 0.12 : 0.28) * openK(id))
                }
            }
        }
        if carHome, let home = at.car, st.car?.head ?? false { pool(V3(home.x, 0, home.z + 4.8), 5.5, (255, 250, 225), night ? 0.5 : 0.2, flat: 0.4) }

        // PV value written flat onto the module field; hidden when seen from behind or too flat
        func fieldText(_ f: String) {
            let now = st.field(f)
            guard let F = scene.fields[f], let val = now.w else { return }
            if night && val < 20 { return }
            if simd_dot(F.n, simd_normalize(cam - F.c)) < 0.3 { return }
            guard let p0 = proj(F.c)?.pt, let pu = proj(F.c + F.u)?.pt, let pv = proj(F.c + F.v)?.pt else { return }
            var eu = CGPoint(x: pu.x - p0.x, y: pu.y - p0.y), ev = CGPoint(x: pv.x - p0.x, y: pv.y - p0.y)
            var fw = F.w, fh = F.h
            let lu0 = Double(hypot(eu.x, eu.y)), lv0 = Double(hypot(ev.x, ev.y))
            if Double(abs(ev.x)) * lu0 > Double(abs(eu.x)) * lv0 { swap(&eu, &ev); swap(&fw, &fh) }
            let det = Double(eu.x * -ev.y - eu.y * -ev.x)
            let lu = Double(hypot(eu.x, eu.y)), lv = Double(hypot(ev.x, ev.y))
            if abs(det) < 0.22 * lu * lv || lu < 4 { return }
            if det < 0 { eu = CGPoint(x: -eu.x, y: -eu.y) }
            if eu.x < 0 { eu = CGPoint(x: -eu.x, y: -eu.y); ev = CGPoint(x: -ev.x, y: -ev.y) }
            let tone = strCol(now.str), col = rgb(tone.0, tone.1, tone.2)
            let sub = "\(F.mods) Module · " + now.src
            let tV = g.resolve(Text(fmtW(val)).font(.system(size: 100, weight: .heavy)).foregroundColor(.white))
            let tS = g.resolve(Text(sub).font(.system(size: 46, weight: .semibold)).foregroundColor(col))
            let big = CGSize(width: 4000, height: 400)
            let wv = Double(tV.measure(in: big).width), ws = Double(tS.measure(in: big).width)
            let k = min(0.95 / 100, 0.84 * fw / max(wv, ws, 1), 0.8 * fh / 170)
            var c2 = g
            c2.concatenate(CGAffineTransform(a: eu.x * k, b: eu.y * k, c: -ev.x * k, d: -ev.y * k, tx: p0.x, ty: p0.y))
            c2.addFilter(.shadow(color: rgb(8, 14, 28, 0.85), radius: 6))
            c2.opacity = 0.95
            c2.draw(tV, at: CGPoint(x: 0, y: -24), anchor: .center)
            c2.draw(tS, at: CGPoint(x: 0, y: 54), anchor: .center)
        }

        // objects back to front
        let sway = (wx?.wind ?? 0) > 15 ? min(1, ((wx?.wind ?? 0) - 15) / 35) : 0
        var pvLast: [String: Int] = [:]
        let lean = A.labels && !(st.tags ?? false)
        if lean { for (i, it) in items.enumerated() { if let f = it.face, f.kind == "pv", let fld = f.field { pvLast[fld] = i } } }
        for (idx, it) in items.enumerated() {
            switch it.kind {
            case .poly:
                drawPoly(it)
                for (fld, li) in pvLast where li == idx { fieldText(fld) }
            case .cable:
                let pp = it.pts3.compactMap { proj($0)?.pt }
                guard pp.count == it.pts3.count, pp.count > 1 else { continue }
                var cp = Path()
                cp.addLines(pp)
                g.stroke(cp, with: .color(rgb(32, 34, 38)), lineWidth: 4)
                g.stroke(cp, with: .color(rgb(80, 180, 255, 0.55)), lineWidth: 8)
                for k in 0..<4 {
                    let tt = (t * 0.9 + Double(k) / 4).truncatingRemainder(dividingBy: 1) * Double(pp.count - 1)
                    let i = Int(tt), fr = tt - Double(i), a = pp[i], b = pp[min(pp.count - 1, i + 1)]
                    glow(&g, CGPoint(x: a.x + (b.x - a.x) * fr, y: a.y + (b.y - a.y) * fr), 12, (120, 210, 255), 0.95)
                }
            case .sprite:
                guard let s = it.spr else { continue }
                let q = it.q, R = it.R
                let sw = sway * sin(t * 2.2 + s.ph) * R * 0.12
                switch s.kind {
                case "bush", "tree":
                    let base: V3 = s.kind == "tree" ? (s.far ? V3(52, 84, 52) : V3(64, 108, 58)) : V3(72, 122, 62)
                    let kk = amb + 0.5 * sunI
                    let grad = Gradient(colors: [shade(base, kk * 1.35, tint), shade(base, kk * 0.7, tint)])
                    var bp = Path()
                    if s.kind == "tree" {
                        for k in 0..<5 {
                            let kd = Double(k) * 1.26, cc = CGPoint(x: q.x + sw + cos(kd) * R * 0.42, y: q.y + sin(kd) * R * 0.32)
                            bp.addEllipse(in: CGRect(x: cc.x - R * 0.62, y: cc.y - R * 0.62, width: R * 1.24, height: R * 1.24))
                        }
                    } else {
                        bp.addEllipse(in: CGRect(x: q.x + sw * 0.5 - R, y: q.y - R, width: 2 * R, height: 2 * R))
                    }
                    g.fill(bp, with: .radialGradient(grad, center: CGPoint(x: q.x + sw - R * 0.3, y: q.y - R * 0.35), startRadius: R * 0.1, endRadius: R))
                    if snowK > 0 && !s.far {
                        g.fill(Path(ellipseIn: CGRect(x: q.x + sw - R * 0.7, y: q.y - R * 0.85, width: R * 1.4, height: R * 0.6)), with: .color(rgb(250, 250, 255, 0.85)))
                    }
                case "winglow":
                    if let w = s.win, lit[w] == true {
                        let ok = openK(w)
                        if ok > 0.03 && ((night || cl > 0.7) && !at.dormers.contains(w) || night) {
                            glow(&g, q, R * 1.6, (255, 196, 110), (night ? 0.42 : 0.18) * ok)
                        }
                    }
                case "entryglow":
                    if entry { glow(&g, q, R, warm, night ? 0.75 : 0.3) }
                case "gardenbulb", "pathbulb":
                    let on = s.kind == "gardenbulb" ? (st.garden ?? false) : (st.path ?? false)
                    let rr = max(s.kind == "gardenbulb" ? 2.5 : 2, R)
                    g.fill(Path(ellipseIn: CGRect(x: q.x - rr, y: q.y - rr, width: 2 * rr, height: 2 * rr)), with: .color(on ? rgb(255, 243, 196) : rgb(138, 143, 150)))
                    if on {
                        let gr = s.kind == "gardenbulb" ? max(36, R * 30) : max(s.big ? 28 : 18, R * (s.big ? 22 : 16))
                        glow(&g, q, gr, (255, 230, 160), night ? 0.75 : 0.32)
                    }
                case "streetlamp":
                    if night || cl > 0.9 { glow(&g, q, max(30, R * 26), (255, 214, 150), 0.75) }
                case "carglow":
                    if driving || (st.car?.head ?? false) { glow(&g, q, R * 3, (255, 252, 230), 0.85) }
                case "tailglow":
                    if driving || (st.car?.tail ?? false) { glow(&g, q, R * 2.2, (255, 40, 40), 0.6) }
                case "cabin":
                    if st.car?.cabin ?? false { glow(&g, q, R * 1.6, (180, 220, 255), 0.35) }
                case "beam":
                    if st.car?.head ?? false,
                       let a = proj(s.p + V3(-0.7, 0, 0))?.pt, let b = proj(s.p + V3(0.7, 0, 0))?.pt,
                       let c = proj(s.p + V3(2.2, -0.55, s.r))?.pt, let d2 = proj(s.p + V3(-2.2, -0.55, s.r))?.pt {
                        let end = CGPoint(x: (c.x + d2.x) / 2, y: (c.y + d2.y) / 2)
                        g.fill(polyPath([a, b, c, d2]), with: .linearGradient(Gradient(colors: [rgb(255, 250, 225, night ? 0.5 : 0.22), rgb(255, 250, 225, 0)]), startPoint: a, endPoint: end))
                    }
                default:
                    break
                }
            }
        }
        // heat pump: vapour on cold days while it runs (not seen from the garden)
        if let fan = at.fan, st.hp?.on ?? false, (wx?.temp ?? 0) < 6, at.old ? cam.z > 0 : simd_dot(fan.n, cam - fan.c) > 0 {
            for k in 0..<5 {
                let tt = (t * 0.35 + Double(k) / 5).truncatingRemainder(dividingBy: 1)
                let p = fan.c + fan.n * (0.138 + tt * 1.4) + V3(0, 0.12 + tt * 1.3, 0) + fan.u * (sin(Double(k) * 2 + t) * 0.2)
                if let q = proj(p)?.pt {
                    glow(&g, q, (6 + tt * 22) * S0 * 0.032, (255, 255, 255), 0.35 * (1 - tt))
                }
            }
        }

        // rain, snow, fog, lightning (screen space)
        let windX = sin(wd - A.yaw) * min(1, wsp / 2)
        if rain {
            let n = Int(320 * (wx?.inten ?? 1))
            while A.rain.count < n { A.rain.append(V3(Double.random(in: 0...W), .random(in: 0...Hh), .random(in: 0.7...1.3))) }
            if A.rain.count > n { A.rain.removeLast(A.rain.count - n) }
            var rp = Path()
            for i in A.rain.indices {
                var p = A.rain[i]
                p.y += 1300 * p.z * dt; p.x += windX * 560 * dt
                if p.y > Hh { p.y = -20; p.x = .random(in: 0...W) }
                if p.x > W { p.x -= W }
                if p.x < 0 { p.x += W }
                A.rain[i] = p
                rp.move(to: CGPoint(x: p.x, y: p.y)); rp.addLine(to: CGPoint(x: p.x - windX * 16, y: p.y - 22 * p.z))
            }
            g.stroke(rp, with: .color(night ? rgb(170, 190, 220, 0.45) : rgb(225, 232, 245, 0.6)), lineWidth: 1.4)
        } else { A.rain.removeAll() }
        if snow {
            let n = Int(260 * (wx?.inten ?? 1))
            while A.snow.count < n { A.snow.append(SIMD4<Double>(.random(in: 0...W), .random(in: 0...Hh), .random(in: 0.5...1.5), .random(in: 0...6))) }
            if A.snow.count > n { A.snow.removeLast(A.snow.count - n) }
            var sp = Path()
            for i in A.snow.indices {
                var p = A.snow[i]
                p.y += 80 * p.z * dt; p.x += (sin(t + p.w) * 26 + windX * 170) * dt
                if p.y > Hh { p.y = -5; p.x = .random(in: 0...W) }
                if p.x > W { p.x -= W }
                if p.x < 0 { p.x += W }
                A.snow[i] = p
                let rr = 1.6 + p.z * 1.8
                sp.addEllipse(in: CGRect(x: p.x - rr, y: p.y - rr, width: 2 * rr, height: 2 * rr))
            }
            g.fill(sp, with: .color(.white.opacity(0.92)))
        } else { A.snow.removeAll() }
        if fog {
            g.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [rgb(225, 228, 232, 0.55), rgb(225, 228, 232, 0.35)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: Hh)))
        }
        if storm {
            if t > A.nextFlash { A.flash = 1; A.nextFlash = t + 3 + .random(in: 0...7) }
            if A.flash > 0 { g.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white.opacity(0.55 * A.flash))); A.flash -= dt * 3 }
        }

        if A.labels { cards(&g, proj: { proj($0)?.pt }, st: st, scene: scene, night: night, t: t, W: W, carHome: carHome, lean: !(st.tags ?? false)) }
    }

    // value cards and energy-flow lines (PV → technics → house / grid), like the app
    static func cards(_ g: inout GraphicsContext, proj: (V3) -> CGPoint?, st: H3StateData, scene: H3Scene, night: Bool, t: Double, W: Double, carHome: Bool, lean: Bool) {
        let K = 1.7                                  // a TV is far away
        let live = st.live
        let pv = st.pv?.w, load = live?.load_w.map { max(0, $0) }, grid = live?.grid_w
        let batt = live?.batt_w, soc = live?.soc
        let at = scene.at, parts = scene.fields.keys.sorted()
        func flow(_ path: [V3], _ col: (Double, Double, Double), _ on: Bool, _ rev: Bool = false) {
            let pp = path.compactMap(proj)
            guard pp.count == path.count, pp.count > 1 else { return }
            var lp = Path()
            lp.addLines(pp)
            g.stroke(lp, with: .color(rgb(col.0, col.1, col.2, on ? 0.75 : 0.25)), lineWidth: 3)
            guard on else { return }
            var seg: [Double] = [], tot = 0.0
            for i in 1..<pp.count { let l = Double(hypot(pp[i].x - pp[i - 1].x, pp[i].y - pp[i - 1].y)); seg.append(l); tot += l }
            guard tot > 1 else { return }
            let gap = 45 * K * 0.8
            for k in 0..<max(2, Int((tot / gap).rounded())) {
                var dd = (t * 40 * K + Double(k) * gap).truncatingRemainder(dividingBy: tot)
                if rev { dd = tot - dd }
                for i in seg.indices {
                    if dd <= seg[i] {
                        let fr = dd / max(seg[i], 0.001), a = pp[i], b = pp[i + 1]
                        glow(&g, CGPoint(x: a.x + (b.x - a.x) * fr, y: a.y + (b.y - a.y) * fr), 6 * K, col, 0.95)
                        break
                    }
                    dd -= seg[i]
                }
            }
        }
        for id in parts { let f = st.field(id); flow(at.flows[id] ?? [], strCol(f.str), (f.w ?? 0) > 20) }
        flow(at.flows["house"] ?? [], (90, 200, 255), (load ?? 0) > 20)
        flow(at.flows["grid"] ?? [], (190, 120, 255), abs(grid ?? 0) > 20, (grid ?? 0) > 0)
        if at.car != nil { flow(at.flows["car"] ?? [], (120, 200, 255), st.car?.charging ?? false) }

        if lean { return }                            // the values sit in the bar and on the modules
        var placed: [CGRect] = []
        func card(_ p: V3?, _ title: String, _ val: String, _ sub: String?, _ col: (Double, Double, Double)) {
            guard let p, let q = proj(p) else { return }
            let accent = rgb(col.0, col.1, col.2)
            let tT = g.resolve(Text(title).font(.system(size: 11 * K, weight: .semibold)).foregroundColor(accent))
            let tV = g.resolve(Text(val).font(.system(size: 15 * K, weight: .bold)).foregroundColor(.white))
            let tS = sub.map { g.resolve(Text($0).font(.system(size: 11 * K, weight: .medium)).foregroundColor(rgb(185, 195, 214))) }
            let big = CGSize(width: 900, height: 100)
            let wv = Double(tV.measure(in: big).width), wt = Double(tT.measure(in: big).width)
            let ws = Double(tS?.measure(in: big).width ?? 0)
            let w: Double = max(wv, wt, ws) + 20 * K, h: Double = (sub != nil ? 54 : 40) * K
            let qx = Double(q.x), qy = Double(q.y)
            let x: Double = max(6, min(W - w - 6, qx - w / 2))
            var y: Double = qy - h - 16 * K
            for _ in 0..<8 {
                let mine = CGRect(x: x, y: y, width: w, height: h).insetBy(dx: -4, dy: -4)
                guard let hit = placed.first(where: { $0.intersects(mine) }) else { break }
                y = Double(hit.minY) - h - 6
            }
            let rect = CGRect(x: x, y: y, width: w, height: h)
            placed.append(rect)
            var line = Path()
            line.move(to: CGPoint(x: rect.midX, y: rect.maxY)); line.addLine(to: q)
            g.stroke(line, with: .color(rgb(col.0, col.1, col.2, 0.7)), lineWidth: 2)
            let shape = Path(roundedRect: rect, cornerRadius: 8 * K)
            g.drawLayer { l in
                l.addFilter(.shadow(color: rgb(col.0, col.1, col.2, 0.6), radius: 10))
                l.fill(shape, with: .color(rgb(9, 16, 32, 0.92)))
            }
            g.stroke(shape, with: .color(accent), lineWidth: 2.4)
            g.draw(tT, at: CGPoint(x: rect.midX, y: y + 11 * K), anchor: .center)
            g.draw(tV, at: CGPoint(x: rect.midX, y: y + 27 * K), anchor: .center)
            if let tS { g.draw(tS, at: CGPoint(x: rect.midX, y: y + 44 * K), anchor: .center) }
            g.fill(Path(ellipseIn: CGRect(x: q.x - 4, y: q.y - 4, width: 8, height: 8)), with: .color(accent))
        }
        if let pv, !(night && pv < 20) {
            for id in parts {
                let f = st.field(id), note = at.old && id == "flat" ? " · 15° Ost" : ""
                card(at.cards[id], "☀️ \(f.name) · \(scene.fields[id]?.mods ?? 0)", fmtW(f.w), f.src + note, strCol(f.str))
            }
        }
        if let load { card(at.cards["house"], "🏠 Haus", fmtW(load), nil, (90, 200, 255)) }
        if let soc {
            let b = batt ?? 0
            card(at.cards["batt"], at.battery + " \(Int(soc.rounded())) %", batt == nil ? "–" : abs(b) < 25 ? "Ruhe" : fmtW(b),
                 b > 25 ? "liefert" : b < -25 ? "lädt" : nil, (80, 220, 150))
        }
        if let grid { card(at.cards["grid"], "⚡ Netz", fmtW(grid), abs(grid) < 20 ? nil : grid > 0 ? "Bezug" : "Einspeisung", (190, 120, 255)) }
        let hpOn = st.hp?.on ?? false
        if at.fan != nil { card(at.cards["hp"], "♨️ Wärmepumpe", hpOn ? (st.hp?.w.map { fmtW($0) } ?? "läuft") : "aus", nil, hpOn ? (127, 224, 180) : (150, 160, 175)) }
        if let car = st.car, car.known == true, carHome, let home = at.car {
            let ch = car.charging ?? false
            card(V3(home.x, 1.8, home.z), "🚗 Auto", car.soc.map { "\(Int($0.rounded())) %" } ?? "–",
                 ch ? "lädt" + ((car.wb_w ?? 0) > 300 ? " " + fmtW(car.wb_w) : "") : "zu Hause", ch ? (120, 200, 255) : (210, 216, 226))
        }
        if let temp = st.wx?.temp {
            card(at.cards["temp"], "🌡️ außen", String(format: "%.1f", temp).replacingOccurrences(of: ".", with: ",") + " °C", nil, (150, 190, 255))
        }
        for id in scene.windows where st.open?[id] == true {
            if let s = scene.sprites.first(where: { $0.win == id }) { card(s.p, "🪟 offen", st.rooms?[id] ?? "", nil, (255, 190, 80)) }
        }
    }
}
