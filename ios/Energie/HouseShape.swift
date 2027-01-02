import Foundation
import simd

// The shape of the house as the web app hands it to the bridge (/api/tv/house3d/scene):
// flat polygons for a painter's drawing. Here they become triangles for real 3D with
// light and shadow – everything that lies on top of something else gets a hair of height.

typealias V3 = SIMD3<Float>

private struct RawPoly: Decodable {
    let v: [[Float]]
    let c: [Float]
    let n: [Float]
    let k: String?
    let t: Int?
    let g: Int?
    let w: String?
    let d: String?
    let f: String?
    let ln: [[[Float]]]?
    let lc: [Float]?
    let lw: Float?
    let dec: [RawPoly]?
}

private struct RawSprite: Decodable {
    let k: String
    let p: [Float]
    let r: Float
    let w: String?
    let n: [Float]?
}

private struct RawCar: Decodable {
    let P: [RawPoly]
    let port: [Float]?
}

private struct RawFan: Decodable {
    let c: [Float]
    let n: [Float]
}

private struct RawField: Decodable {
    let id: String
    let name: String?
}

/// Where things stand (bridge from v303 on); an older scene has none of it.
private struct RawSpots: Decodable {
    let old: Int?
    let mid: [Float]?
    let k: Double?
    let car: [Double]?
    let zs: Double?
    let a3: Double?
    let wb: [Float]?
    let hp: RawFan?
    let flows: [String: [[Float]]]?
}

private struct RawShape: Decodable {
    let hash: String
    let at: RawSpots?
    let wins: [[String]]?
    let pv: [RawField]?
    let P: [RawPoly]
    let S: [RawSprite]
    let car: RawCar?
}

struct HouseFace {
    var v: [V3]
    let n: V3
    let c: V3
    let kind: String
    let ground: Bool
    let two: Bool
    let win: String?
    let gate: String?
    let field: String?
    let lines: [(V3, V3)]
    let lineColor: SIMD4<Float>
    let lineWidth: Float
}

struct HouseSprite {
    let kind: String
    let p: V3
    let r: Float
    let win: String?
    let n: V3
}

/// A field of PV modules as one rectangle; its power is written on it.
struct HouseField {
    let c: V3, u: V3, v: V3, n: V3
    let w: Float, h: Float
}

/// The fixed points of the house: a built one brings its own, the first model has them here.
struct HouseSpots {
    var middle = V3(1.8, 1.8, -3.6)
    var scale = 1.0
    var car: SIMD2<Double>? = SIMD2(12.9, 0.6)
    var street = 10.5, away = 17.2
    var box: V3? = V3(10.49, 1.0, 1.6)
    var fan: (at: V3, to: V3)? = (at: V3(0.812, 0.78, 4.51), to: V3(1, 0, 0))
    /// the garden of the first model lies lower than the terrace
    var slope = true
    var flows: [String: [V3]] = [
        "roof": [V3(6.5, 6.0, 1.8), V3(7.6, 3.0, 3.85), V3(7.9, 2.7, 3.64), V3(7.9, 0.35, 3.64)],
        "flat": [V3(5.0, 3.6, -6.4), V3(8.45, 3.35, -3.45), V3(8.45, 3.0, 3.64), V3(7.9, 2.7, 3.64)],
        "house": [V3(7.9, 0.35, 3.64), V3(7.9, 0.1, 3.9), V3(3.9, 0.1, 3.9), V3(3.9, 0.7, 3.64)],
        "grid": [V3(7.9, 0.1, 3.9), V3(7.9, 0.1, 4.7), V3(16.9, 0.1, 4.7), V3(16.9, 0.1, 7.9), V3(16.9, 0.9, 8.3)],
        "car": [V3(7.9, 0.1, 3.9), V3(10.25, 0.1, 3.0), V3(10.25, 0.1, 1.6), V3(10.3, 1.2, 1.6)],
        "hp": [V3(7.9, 0.1, 3.9), V3(7.9, 0.1, 5.5), V3(0.45, 0.1, 5.5), V3(0.45, 0.7, 5.2)]
    ]

    fileprivate init(_ raw: RawSpots?) {
        guard let raw, raw.old != 1 else { return }
        func point(_ list: [Float]?) -> V3? { list.flatMap { $0.count == 3 ? V3($0) : nil } }
        middle = point(raw.mid) ?? V3(0, 1.8, -3)
        scale = raw.k ?? 1
        car = raw.car.flatMap { $0.count == 2 ? SIMD2($0[0], $0[1]) : nil }
        street = raw.zs ?? 10.4
        away = raw.a3 ?? 10
        box = point(raw.wb)
        fan = nil
        if let unit = raw.hp, let at = point(unit.c), let to = point(unit.n) { fan = (at: at, to: to) }
        slope = false
        flows = (raw.flows ?? [:]).mapValues { path in
            path.compactMap { point($0) }.map { V3($0.x, max(0.1, $0.y), $0.z) }
        }.filter { $0.value.count > 1 }
    }
}

struct HouseShape {
    let hash: String
    let spots: HouseSpots
    let windows: [String]
    let faces: [HouseFace]
    let sprites: [HouseSprite]
    let car: [HouseFace]
    let port: V3
    let fields: [String: HouseField]

    init(data: Data) throws {
        let raw = try JSONDecoder().decode(RawShape.self, from: data)
        hash = raw.hash
        spots = HouseSpots(raw.at)
        windows = raw.wins?.compactMap { $0.first } ?? ["w1", "w2", "w3", "w4", "w5", "w6", "w9", "w13", "w14", "w15", "w8", "w10"]
        faces = HouseShape.layered(HouseShape.flat(raw.P))
        car = HouseShape.layered(HouseShape.flat(raw.car?.P ?? []))
        sprites = raw.S.map { HouseSprite(kind: $0.k, p: V3($0.p), r: $0.r, win: $0.w, n: $0.n.map { V3($0) } ?? V3(0, 0, 1)) }
        port = raw.car?.port.map { V3($0) } ?? V3(11.97, 0.92, -1.02)
        var out: [String: HouseField] = [:]
        for name in raw.pv?.map({ $0.id }) ?? ["roof", "flat"] {
            out[name] = HouseShape.field(faces.filter { $0.kind == "pv" && $0.field == name })
        }
        fields = out
    }

    private static func flat(_ polys: [RawPoly]) -> [HouseFace] {
        var out: [HouseFace] = [], seen = Set<String>()
        func add(_ poly: RawPoly, _ decal: Bool) {
            guard poly.v.count > 2, poly.v.allSatisfy({ $0.count == 3 }), poly.n.count == 3, poly.c.count >= 3 else { return }
            // a window across two strips of a wall is in the list twice
            if decal && !seen.insert("\(poly.v)\(poly.c)").inserted { return }
            let color = poly.lc ?? [0, 0, 0, 0.3]
            out.append(HouseFace(v: poly.v.map { V3($0) }, n: V3(poly.n), c: V3(poly.c[0], poly.c[1], poly.c[2]), kind: poly.k ?? "",
                                 ground: (poly.g ?? 0) != 0, two: (poly.t ?? 0) != 0, win: poly.w, gate: poly.d, field: poly.f,
                                 lines: (poly.ln ?? []).compactMap { $0.count == 2 && $0[0].count == 3 && $0[1].count == 3 ? (V3($0[0]), V3($0[1])) : nil },
                                 lineColor: color.count > 3 ? SIMD4(color[0], color[1], color[2], color[3]) : SIMD4(0, 0, 0, 0.3), lineWidth: poly.lw ?? 1))
            for part in poly.dec ?? [] { add(part, true) }
        }
        for poly in polys { add(poly, false) }
        return out
    }

    /// Faces in the same plane: what comes later in the list lies on top.
    private static func layered(_ faces: [HouseFace]) -> [HouseFace] {
        struct Plate { let i: Int; let d: Float; let lo: V3; let hi: V3; let level: Int }
        var planes: [SIMD3<Int32>: [Plate]] = [:]
        var out = faces
        for (i, face) in faces.enumerated() {
            let key = SIMD3<Int32>(Int32((face.n.x * 25).rounded()), Int32((face.n.y * 25).rounded()), Int32((face.n.z * 25).rounded()))
            let d = simd_dot(face.v[0], face.n)
            let lo = face.v.reduce(face.v[0]) { simd_min($0, $1) }, hi = face.v.reduce(face.v[0]) { simd_max($0, $1) }
            let axes = [0, 1, 2].filter { $0 != largest(face.n) }
            var level = 0
            for plate in planes[key] ?? [] where plate.level >= level && abs(plate.d - d) < 0.02 {
                let over = axes.allSatisfy { (axis: Int) -> Bool in
                    let from: Float = max(lo[axis], plate.lo[axis]), to: Float = min(hi[axis], plate.hi[axis])
                    return to - from > 0.01
                }
                if over { level = plate.level + 1 }
            }
            planes[key, default: []].append(Plate(i: i, d: d, lo: lo, hi: hi, level: level))
            let lift: V3 = face.n * (0.011 * Float(level))
            if level > 0 { out[i].v = face.v.map { $0 + lift } }
        }
        return out
    }

    static func largest(_ n: V3) -> Int {
        let a = simd_abs(n)
        return a.x >= a.y && a.x >= a.z ? 0 : a.y >= a.z ? 1 : 2
    }

    private static func field(_ all: [HouseFace]) -> HouseField? {
        var list = all.filter { $0.n.y > 0.3 }
        guard !list.isEmpty else { return nil }
        var n = simd_normalize(list.reduce(V3.zero) { $0 + $1.n })
        list = list.filter { simd_dot($0.n, n) > 0.97 }
        guard !list.isEmpty else { return nil }
        n = simd_normalize(list.reduce(V3.zero) { $0 + $1.n })
        let level = abs(n.x) + abs(n.z) < 1e-4
        let u = simd_normalize(level ? V3(1, 0, 0) : V3(n.z, 0, -n.x)), v = simd_cross(n, u)
        let points = list.flatMap { $0.v }, o = points[0]
        var lo = V3(repeating: 1e9), hi = V3(repeating: -1e9)
        for p in points {
            let q = V3(simd_dot(p - o, u), simd_dot(p - o, v), simd_dot(p - o, n))
            lo = simd_min(lo, q)
            hi = simd_max(hi, q)
        }
        let mid: V3 = (lo + hi) / 2
        var c: V3 = o + u * mid.x
        c += v * mid.y
        c += n * (hi.z + 0.06)
        return HouseField(c: c, u: u, v: v, n: n, w: hi.x - lo.x, h: hi.y - lo.y)
    }

    /// Height of the garden: lower than the terrace, falling towards the garage (as in the web app).
    func ground(_ x: Float, _ z: Float) -> Float { spots.slope ? HouseShape.slope(x, z) : 0 }

    static func slope(_ x: Float, _ z: Float) -> Float {
        if z <= -13.6 { return -0.5 - 0.6 * min(1, (-13.6 - z) / 31.9) }
        if x < 0.9 && z < -9.5 { return -0.5 * (-9.5 - z) / 4.1 }
        if x >= 10.75 && z < -2 { return -0.5 * min(1, (-2 - z) / 11.6) }
        return 0
    }
}

/// Triangles with a colour per corner.
struct HouseMesh {
    var points: [V3] = []
    var normals: [V3] = []
    var colors: [V3] = []
    var index: [Int32] = []

    /// sRGB 0…255 → the linear numbers the renderer reckons with
    static func linear(_ c: V3) -> V3 {
        let s = simd_clamp(c / 255, V3.zero, V3.one)
        return V3(pow(s.x, 2.2), pow(s.y, 2.2), pow(s.z, 2.2))
    }

    mutating func add(_ v: [V3], _ n: V3, _ color: V3, two: Bool = false) {
        side(v, n, color)
        if two { side(v.map { $0 - n * 0.004 }, -n, color) }
    }

    private mutating func side(_ v: [V3], _ n: V3, _ color: V3) {
        // counter-clockwise seen from where the normal points to
        var area = V3.zero
        for i in v.indices { area += simd_cross(v[i], v[(i + 1) % v.count]) }
        let ring = simd_dot(area, n) < 0 ? Array(v.reversed()) : v
        let base = Int32(points.count), c = HouseMesh.linear(color)
        points += ring
        normals += Array(repeating: n, count: ring.count)
        colors += Array(repeating: c, count: ring.count)
        for t in HouseMesh.triangles(ring, n) { index.append(base + Int32(t)) }
    }

    /// Cuts off one ear after the other; works for L-shaped walls too.
    static func triangles(_ v: [V3], _ n: V3) -> [Int] {
        if v.count == 3 { return [0, 1, 2] }
        var rest = Array(v.indices), out: [Int] = []
        func turn(_ a: Int, _ b: Int, _ c: Int) -> Float { simd_dot(simd_cross(v[b] - v[a], v[c] - v[b]), n) }
        while rest.count > 3 {
            var cut: Int?
            for i in rest.indices {
                let a = rest[(i + rest.count - 1) % rest.count], b = rest[i], c = rest[(i + 1) % rest.count]
                if turn(a, b, c) <= 1e-7 { continue }
                let free = rest.allSatisfy { (p: Int) -> Bool in
                    if p == a || p == b || p == c { return true }
                    let inside = turn(a, b, p) > 1e-6 && turn(b, c, p) > 1e-6 && turn(c, a, p) > 1e-6
                    return !inside
                }
                if free { cut = i; break }
            }
            let i = cut ?? 1                       // a corner without width
            out += [rest[(i + rest.count - 1) % rest.count], rest[i], rest[(i + 1) % rest.count]]
            rest.remove(at: i)
        }
        return out + rest
    }

    /// A thin band on a face (joints, seams, slats).
    mutating func line(_ a: V3, _ b: V3, _ n: V3, width: Float, color: V3) {
        let way = b - a
        guard simd_length(way) > 0.01 else { return }
        let side = simd_normalize(simd_cross(n, way)) * width / 2, up = n * 0.005
        let p: V3 = a - side + up, q: V3 = b - side + up, r: V3 = b + side + up, s: V3 = a + side + up
        add([p, q, r, s], n, color)
    }

    mutating func add(_ face: HouseFace, color: V3) {
        add(face.v, face.n, color, two: face.two)
        let a = face.lineColor.w, ink = V3(face.lineColor.x, face.lineColor.y, face.lineColor.z)
        let mixed: V3 = simd_mix(color, ink, V3(repeating: a))
        for (from, to) in face.lines { line(from, to, face.n, width: 0.03 * face.lineWidth, color: mixed) }
    }

    /// Lawn: fine enough to follow the slope, and always a little below the paving.
    mutating func lawn(_ face: HouseFace, color: V3, slope: Bool) {
        guard face.v.count == 4 else { return add(face, color: color) }
        let n = 6, v = face.v
        func at(_ i: Int, _ j: Int) -> V3 {
            let s = Float(i) / Float(n), t = Float(j) / Float(n)
            let near: V3 = simd_mix(v[0], v[1], V3(repeating: s)), far: V3 = simd_mix(v[3], v[2], V3(repeating: s))
            var p: V3 = simd_mix(near, far, V3(repeating: t))
            p.y = min(p.y, slope ? HouseShape.slope(p.x, p.z) : 0) - 0.03
            return p
        }
        for i in 0 ..< n {
            for j in 0 ..< n {
                // a hint of mown stripes
                let shade: Float = (i + j) % 2 == 0 ? 1.03 : 0.97
                add([at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)], V3(0, 1, 0), color * shade)
            }
        }
    }
}

/// The shape, fetched once and kept on the iPhone.
@MainActor
final class HouseStore: ObservableObject {
    static let shared = HouseStore()
    @Published private(set) var shape: HouseShape?
    private var wanted: String?
    private var loading: Task<Void, Never>?

    private static var file: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("house.json")
    }

    /// hash: what the bridge has at the moment
    func need(_ hash: String?) async {
        if let hash { wanted = hash }
        if loading == nil {
            // on its own: a page that closes meanwhile must not stop it
            loading = Task {
                await load()
                loading = nil
            }
        }
        await loading?.value
    }

    private func load() async {
        if shape == nil, let data = try? Data(contentsOf: HouseStore.file) { shape = await HouseStore.build(data) }
        for _ in 0 ..< 10 {
            guard let hash = wanted, shape?.hash != hash else { return }
            if let data = try? await Bridge.get("/api/tv/house3d/scene"), let fresh = await HouseStore.build(data) {
                shape = fresh
                try? data.write(to: HouseStore.file, options: .atomic)
                if fresh.hash != hash { return }        // newer than what was asked for
            } else {
                try? await Task.sleep(nanoseconds: 4_000_000_000)
            }
        }
    }

    func forget() {
        shape = nil
        wanted = nil
        try? FileManager.default.removeItem(at: HouseStore.file)
    }

    nonisolated private static func build(_ data: Data) async -> HouseShape? {
        await Task.detached(priority: .userInitiated) { () -> HouseShape? in
            let began = Date()
            do {
                let shape = try HouseShape(data: data)
                Launch.note("house: \(shape.faces.count) faces in \(Int(Date().timeIntervalSince(began) * 1000)) ms")
                return shape
            } catch {
                Launch.note("house: \(error)")
                return nil
            }
        }.value
    }
}
