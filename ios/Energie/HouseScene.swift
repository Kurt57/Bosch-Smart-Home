import SceneKit
import UIKit

/// The house as a living 3D scene. `show` takes the state from the bridge
/// (/api/tv/house3d), `tick` moves what moves.
@MainActor
final class HouseScene {
    /// full on the whole screen, less in the small card; the simulator has to draw without a graphics chip
    enum Quality: String { case full, card, plain }

    let scene = SCNScene()
    let eye = SCNNode()
    let shape: HouseShape
    private let quality: Quality
    var still = false
    var flowsOn = true { didSet { flowRoot.isHidden = !flowsOn } }

    private static let red = UIColor(red: 1, green: 0.36, blue: 0.3, alpha: 1)
    private static let amber = UIColor(red: 1, green: 0.76, blue: 0.27, alpha: 1)
    private static let green = UIColor(red: 0.18, green: 0.9, blue: 0.71, alpha: 1)
    private static let filling = UIColor(red: 0.45, green: 0.82, blue: 1, alpha: 1)
    private static let empty = UIColor(white: 0.2, alpha: 1)
    private static let warm = UIColor(red: 1, green: 0.84, blue: 0.55, alpha: 1)

    // camera
    var yaw: Double = 0.62, pitch: Double = 0.42, distance: Double = 62
    var center = V3.zero
    /// the distance at which the whole house is in the picture
    private var far: Double = 62
    var spin = true
    private var idle = 0.0
    private var drift = SIMD2<Double>.zero
    private var intro = 0.0
    private let camera = SCNCamera()

    // state
    private var state = J.none
    private var first = true
    private var time = 0.0
    private var night = false
    private var look = ""
    private var shutNow: [String: Float] = [:], shutGoal: [String: Float] = [:]
    private var gateNow: Float = 0, gateGoal: Float = 0
    private var carNow = 0.0, carGoal = 0.0
    private var charging = false, heating = false, storm = false
    private var flash = 0.0, nextFlash = 3.0
    private var wind = SIMD2<Float>.zero

    // nodes
    private let sun = SCNNode(), moon = SCNNode()
    private var solidNode = SCNNode(), foliage: [(node: SCNNode, phase: Double)] = []
    private var glass: [String: SCNMaterial] = [:], shutters: [String: [SCNNode]] = [:], frames: [String: SCNNode] = [:]
    private var pools: [String: SCNNode] = [:]
    private let slat = SCNMaterial()
    private var gate: SCNNode?
    private let car = SCNNode(), parked = SCNNode(), cable = SCNNode()
    private let headlight = SCNMaterial(), taillight = SCNMaterial(), boxLight = SCNMaterial(), entryLamp = SCNMaterial()
    private let beam = SCNNode(), cabin = SCNNode()
    private var carGlow: [SCNNode] = [], tailGlow: [SCNNode] = []
    private var bars: [[SCNNode]] = []
    private var barPaint: [SCNMaterial] = []
    private var barOn = 0
    private let fan = SCNNode(), steam = SCNNode()
    private var lamps: [String: [SCNNode]] = [:], bulbs: [String: SCNMaterial] = [:], lights: [String: SCNNode] = [:]
    private var pvPaint: [String: SCNMaterial] = [:], signs: [String: (node: SCNNode, turn: Int)] = [:], signText: [String: String] = [:]
    private let flowRoot = SCNNode()
    private var flows: [String: Flow] = [:]
    private var cableFlow: Flow?
    private let fall = SCNNode()
    private var clouds: [(node: SCNNode, x: Double, z: Double, fade: Double)] = []
    private let sunDisc = SCNNode()

    private static let glowImage = radial([(0, 1), (0.25, 0.55), (0.6, 0.12), (1, 0)])
    private static let puffImage = radial([(0, 0.95), (0.45, 0.7), (0.8, 0.2), (1, 0)])
    private static let slatImage = slats()

    init(_ shape: HouseShape, _ quality: Quality = .full) {
        self.shape = shape
        self.quality = quality
        buildLights()
        buildWindows()
        buildSolar()
        buildCar()
        buildLamps()
        buildHeatPump()
        buildFlows()
        scene.rootNode.addChildNode(solidNode)
        scene.rootNode.addChildNode(fall)
        solids(snow: false, wet: false)
        greens(snow: false)
        place()
    }

    // MARK: building

    private func material(_ rough: CGFloat, _ metal: CGFloat = 0) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor.white
        m.roughness.contents = NSNumber(value: Double(rough))
        m.metalness.contents = NSNumber(value: Double(metal))
        return m
    }

    /// shines by itself
    private func shine(_ color: UIColor) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = color
        return m
    }

    /// adds light to what is behind it
    private func halo(_ color: UIColor, _ image: UIImage? = nil) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = image ?? HouseScene.glowImage
        m.multiply.contents = color
        m.blendMode = .add
        m.writesToDepthBuffer = false
        m.isDoubleSided = true
        return m
    }

    private func geometry(_ mesh: HouseMesh, _ material: SCNMaterial) -> SCNGeometry {
        let points = SCNGeometrySource(vertices: mesh.points.map { SCNVector3($0.x, $0.y, $0.z) })
        let normals = SCNGeometrySource(normals: mesh.normals.map { SCNVector3($0.x, $0.y, $0.z) })
        let flat = mesh.colors.flatMap { [$0.x, $0.y, $0.z] }
        let colors = SCNGeometrySource(data: flat.withUnsafeBufferPointer { Data(buffer: $0) }, semantic: .color, vectorCount: mesh.colors.count,
                                       usesFloatComponents: true, componentsPerVector: 3, bytesPerComponent: 4, dataOffset: 0, dataStride: 12)
        let out = SCNGeometry(sources: [points, normals, colors], elements: [SCNGeometryElement(indices: mesh.index, primitiveType: .triangles)])
        out.materials = [material]
        return out
    }

    private func quad(_ face: HouseFace, lift: Float, _ material: SCNMaterial) -> SCNNode {
        var mesh = HouseMesh()
        mesh.add(face.v.map { $0 + face.n * lift }, face.n, V3(255, 255, 255))
        return SCNNode(geometry: geometry(mesh, material))
    }

    private func glow(_ size: CGFloat, _ color: UIColor) -> SCNNode {
        let node = SCNNode(geometry: SCNPlane(width: size, height: size))
        node.geometry?.materials = [halo(color)]
        node.constraints = [SCNBillboardConstraint()]
        node.castsShadow = false
        node.renderingOrder = 20
        return node
    }

    /// a pool of light on the ground
    private func pool(_ x: Float, _ z: Float, _ radius: CGFloat, _ color: UIColor) -> SCNNode {
        let node = SCNNode(geometry: SCNPlane(width: radius * 2, height: radius * 2))
        let paint = halo(color)
        paint.readsFromDepthBuffer = true
        node.geometry?.materials = [paint]
        node.eulerAngles.x = -.pi / 2
        node.simdPosition = V3(x, shape.ground(x, z) + 0.09, z)
        node.castsShadow = false
        node.renderingOrder = 10
        node.isHidden = true
        return node
    }

    /// what sun and moon shine at
    private var aim: V3 { shape.spots.slope ? V3(4, 0, -12) : V3(shape.spots.middle.x, 0, shape.spots.middle.z) }

    private func add(_ node: SCNNode) { scene.rootNode.addChildNode(node) }

    private func buildLights() {
        camera.zNear = 1
        camera.zFar = 400
        camera.wantsHDR = true
        camera.wantsExposureAdaptation = false
        camera.bloomIntensity = 0.7
        camera.bloomThreshold = 0.9
        camera.bloomBlurRadius = 12
        camera.screenSpaceAmbientOcclusionIntensity = quality == .full ? 0.9 : 0
        camera.screenSpaceAmbientOcclusionRadius = 1.2
        camera.screenSpaceAmbientOcclusionBias = 0.05
        camera.fieldOfView = 28
        eye.camera = camera
        add(eye)

        let map: Double = quality == .full ? 4096 : quality == .card ? 2048 : 1024
        for (node, size) in [(sun, map), (moon, map / 2)] {
            let light = SCNLight()
            light.type = .directional
            light.castsShadow = true
            light.shadowMode = quality == .plain ? .forward : .deferred
            light.shadowMapSize = CGSize(width: size, height: size)
            light.shadowSampleCount = quality == .full ? 12 : quality == .card ? 6 : 1
            light.shadowRadius = 2.5
            light.shadowBias = 2
            light.shadowColor = UIColor(white: 0, alpha: 0.72)
            light.automaticallyAdjustsShadowProjection = true
            light.maximumShadowDistance = 180
            node.light = light
            add(node)
        }
        moon.simdPosition = aim + V3(16, 44, -38)
        moon.simdLook(at: aim)
        moon.light?.color = UIColor(red: 0.62, green: 0.74, blue: 1, alpha: 1)

        sunDisc.geometry = SCNPlane(width: 34, height: 34)
        sunDisc.geometry?.materials = [halo(UIColor(red: 1, green: 0.86, blue: 0.55, alpha: 1))]
        sunDisc.constraints = [SCNBillboardConstraint()]
        sunDisc.castsShadow = false
        add(sunDisc)
    }

    private func solids(snow: Bool, wet: Bool) {
        var wall = HouseMesh(), lawn = HouseMesh()
        for face in shape.faces {
            if face.win != nil || face.gate != nil || (face.kind == "pv") || face.kind == "wbled" || face.kind == "entrylamp" { continue }
            var color = face.c
            switch face.kind {
            case "roof": if snow { color = color + (V3(246, 246, 248) - color) * 0.85 }
            case "lawn": color = snow ? color + (V3(240, 242, 246) - color) * 0.85 : color * (wet ? 0.86 : 1)
            case "paved", "street": color = snow ? simd_min(color * 1.25, V3(repeating: 235)) : color * (wet ? 0.8 : 1)
            default: break
            }
            if face.kind == "lawn" { lawn.lawn(face, color: color, slope: shape.spots.slope) } else { wall.add(face, color: color) }
        }
        solidNode.childNodes.forEach { $0.removeFromParentNode() }
        solidNode.addChildNode(SCNNode(geometry: geometry(wall, material(wet ? 0.55 : 0.86))))
        solidNode.addChildNode(SCNNode(geometry: geometry(lawn, material(0.98))))
    }

    private func greens(snow: Bool) {
        foliage.forEach { $0.node.removeFromParentNode() }
        foliage = []
        for plant in shape.sprites where plant.kind == "bush" || plant.kind == "tree" {
            let tree = plant.kind == "tree"
            let foot = shape.ground(plant.p.x, plant.p.z)
            let node = SCNNode()
            node.simdPosition = V3(plant.p.x, foot, plant.p.z)
            let middle = plant.p.y - foot
            let count = tree ? 12 : 6
            for k in 0 ..< count {
                // spread over a ball, always the same for the same plant
                let t: Float = (Float(k) + 0.5) / Float(count), a: Float = Float(k) * 2.4 + plant.p.x
                let rise: Float = 1 - 2 * t
                let ring: Float = max(0, 1 - rise * rise).squareRoot()
                let vary: Float = 0.88 + 0.2 * abs(sin(Float(k) * 7.1))
                let size: Float = plant.r * (tree ? 0.52 : 0.6) * vary
                let ball = SCNSphere(radius: CGFloat(size))
                ball.isGeodesic = true
                ball.segmentCount = 14
                let top = CGFloat(1 - t) * 0.3, mixed = CGFloat(k % 3) * 0.05
                let light: CGFloat = 0.82 + top + mixed
                let red: CGFloat = tree ? 0.23 : 0.27, green: CGFloat = tree ? 0.42 : 0.47
                let paint = material(0.95)
                paint.diffuse.contents = snow ? UIColor(white: 0.9 * min(1, light), alpha: 1) : UIColor(red: red * light, green: green * light, blue: 0.22 * light, alpha: 1)
                ball.materials = [paint]
                let part = SCNNode(geometry: ball)
                let wide: Float = ring * plant.r * 0.55, tall: Float = rise * plant.r * (tree ? 0.55 : 0.35)
                part.simdPosition = V3(cos(a) * wide, middle + tall, sin(a) * wide)
                node.addChildNode(part)
            }
            if tree {
                let trunk = SCNCylinder(radius: 0.16, height: CGFloat(max(0.5, middle)))
                let bark = material(0.95)
                bark.diffuse.contents = UIColor(red: 0.3, green: 0.22, blue: 0.16, alpha: 1)
                trunk.materials = [bark]
                let part = SCNNode(geometry: trunk)
                part.simdPosition = V3(0, max(0.5, middle) / 2, 0)
                node.addChildNode(part)
            }
            add(node)
            foliage.append((node, Double(plant.p.x + plant.p.z)))
        }
    }

    private func buildWindows() {
        slat.lightingModel = .physicallyBased
        slat.diffuse.contents = HouseScene.slatImage
        slat.diffuse.wrapT = .repeat
        slat.diffuse.wrapS = .repeat
        slat.roughness.contents = NSNumber(value: 0.6)
        slat.metalness.contents = NSNumber(value: 0.1)
        slat.isDoubleSided = true
        for face in shape.faces {
            guard let id = face.win, face.v.count == 4 else { continue }
            let pane = glass[id] ?? {
                let m = material(0.06, 0.55)
                m.diffuse.contents = UIColor(red: 0.16, green: 0.22, blue: 0.3, alpha: 1)
                glass[id] = m
                return m
            }()
            let node = quad(face, lift: 0, pane)
            node.name = "win:" + id
            add(node)

            // the roller shutter hangs at the top edge and grows downwards
            let (a, b, c, d) = (face.v[0], face.v[1], face.v[2], face.v[3])
            let up = simd_length(d - a), wide = simd_length(c - d)
            let holder = SCNNode(), curtain = SCNNode(geometry: unit(UInt(max(2, (up / 0.11).rounded())), slat))
            let along: V3 = (c - d) / wide, upright: V3 = (d - a) / up, corner: V3 = d + face.n * 0.035
            holder.simdTransform = simd_float4x4(SIMD4(along, 0), SIMD4(upright, 0), SIMD4(face.n, 0), SIMD4(corner, 1))
            curtain.simdScale = V3(wide, 0.001, 1)
            curtain.setValue(up, forKey: "up")
            curtain.name = "win:" + id
            curtain.isHidden = true
            holder.addChildNode(curtain)
            add(holder)
            shutters[id, default: []].append(curtain)

            // an open window gets a glowing frame
            let frame = SCNNode(), paint = shine(UIColor(red: 1, green: 0.66, blue: 0.16, alpha: 1))
            let ahead: V3 = face.n * 0.05
            let ring: [V3] = [a + ahead, b + ahead, c + ahead, d + ahead]
            for k in 0 ..< 4 { frame.addChildNode(rod(ring[k], ring[(k + 1) % 4], 0.035, paint)) }
            frame.isHidden = true
            add(frame)
            frames[id] = frame

            let foot: V3 = (a + b) / 2
            let out: V3 = foot + face.n * 1.3
            if pools[id] == nil, a.y < 2 {
                let spot = pool(out.x, out.z, 2.6, UIColor(red: 0.5, green: 0.36, blue: 0.18, alpha: 1))
                pools[id] = spot
                add(spot)
            }
        }
        if let face = shape.faces.first(where: { $0.gate != nil && $0.v.count == 4 }) {
            let (a, b, d) = (face.v[0], face.v[1], face.v[3])
            let holder = SCNNode(), hole = SCNNode(geometry: unit(1, shine(UIColor(white: 0.02, alpha: 1)), upwards: true))
            let along: V3 = b - a, upright: V3 = d - a, corner: V3 = a + face.n * 0.03
            holder.simdTransform = simd_float4x4(SIMD4(along, 0), SIMD4(upright, 0), SIMD4(face.n, 0), SIMD4(corner, 1))
            hole.simdScale = V3(1, 0.001, 1)
            hole.isHidden = true
            holder.addChildNode(hole)
            add(holder)
            gate = hole
            var mesh = HouseMesh()
            mesh.add(face, color: face.c)
            add(SCNNode(geometry: geometry(mesh, material(0.7))))
        }
    }

    /// a unit square; x 0…1, y 0…−1 (or 0…1)
    private func unit(_ slats: UInt, _ paint: SCNMaterial, upwards: Bool = false) -> SCNGeometry {
        let y: Float = upwards ? 1 : -1
        let points = SCNGeometrySource(vertices: [SCNVector3(0, 0, 0), SCNVector3(1, 0, 0), SCNVector3(1, y, 0), SCNVector3(0, y, 0)])
        let normals = SCNGeometrySource(normals: Array(repeating: SCNVector3(0, 0, 1), count: 4))
        let n = CGFloat(slats)
        let uv = SCNGeometrySource(textureCoordinates: [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: n), CGPoint(x: 0, y: n)])
        let index: [Int32] = upwards ? [0, 1, 2, 0, 2, 3] : [0, 2, 1, 0, 3, 2]
        let out = SCNGeometry(sources: [points, normals, uv], elements: [SCNGeometryElement(indices: index, primitiveType: .triangles)])
        paint.isDoubleSided = true
        out.materials = [paint]
        return out
    }

    private func rod(_ a: V3, _ b: V3, _ radius: CGFloat, _ paint: SCNMaterial) -> SCNNode {
        let way = b - a, length = simd_length(way)
        let tube = SCNCapsule(capRadius: radius, height: CGFloat(length) + radius * 2)
        tube.radialSegmentCount = 8
        tube.capSegmentCount = 4
        tube.materials = [paint]
        let node = SCNNode(geometry: tube)
        node.simdPosition = (a + b) / 2
        if length > 0.001 {
            let to = way / length
            node.simdOrientation = to.y < -0.9999 ? simd_quatf(angle: .pi, axis: V3(1, 0, 0)) : simd_quatf(from: V3(0, 1, 0), to: to)
        }
        node.castsShadow = false
        return node
    }

    private func buildSolar() {
        for name in shape.fields.keys.sorted() {
            var mesh = HouseMesh()
            for face in shape.faces where face.kind == "pv" && (face.field ?? "flat") == name { mesh.add(face, color: face.c) }
            guard !mesh.points.isEmpty else { continue }
            let paint = material(0.16, 0.35)
            paint.emission.contents = UIColor(red: 0.2, green: 0.45, blue: 1, alpha: 1)
            paint.emission.intensity = 0
            pvPaint[name] = paint
            let node = SCNNode(geometry: geometry(mesh, paint))
            node.name = "pv:" + name
            add(node)
            let sign = SCNNode(geometry: SCNPlane(width: 1, height: 0.42))
            let ink = SCNMaterial()
            ink.lightingModel = .constant
            ink.writesToDepthBuffer = false
            sign.geometry?.materials = [ink]
            sign.castsShadow = false
            sign.renderingOrder = 15
            sign.isHidden = true
            sign.name = "pv:" + name
            add(sign)
            signs[name] = (sign, 0)
        }
    }

    private func buildCar() {
        var body = HouseMesh(), head = HouseMesh(), tail = HouseMesh()
        guard let home = shape.spots.car else { return }
        let pivot = V3(Float(home.x), 0, Float(home.y))
        func moved(_ face: HouseFace) -> HouseFace {
            var out = face
            out.v = face.v.map { $0 - pivot }
            return HouseFace(v: out.v, n: face.n, c: face.c, kind: face.kind, ground: false, two: face.two, win: nil, gate: nil, field: nil,
                             lines: face.lines.map { ($0.0 - pivot, $0.1 - pivot) }, lineColor: face.lineColor, lineWidth: face.lineWidth * 0.6)
        }
        for face in shape.car.map(moved) {
            switch face.kind {
            case "headl": head.add(face.v, face.n, V3(255, 255, 255))
            case "taill": tail.add(face.v, face.n, V3(255, 255, 255))
            default: body.add(face, color: face.c)
            }
        }
        let paint = material(0.28, 0.45)
        paint.clearCoat.contents = NSNumber(value: 0.9)
        paint.clearCoatRoughness.contents = NSNumber(value: 0.08)
        for (mesh, look) in [(body, paint), (head, headlight), (tail, taillight)] where !mesh.points.isEmpty {
            let node = SCNNode(geometry: geometry(mesh, look))
            node.name = "car"
            car.addChildNode(node)
        }
        headlight.lightingModel = .constant
        taillight.lightingModel = .constant

        let cone = SCNLight()
        cone.type = .spot
        cone.spotInnerAngle = 20
        cone.spotOuterAngle = 70
        cone.attenuationEndDistance = 16
        cone.color = UIColor(red: 1, green: 0.96, blue: 0.86, alpha: 1)
        beam.light = cone
        beam.simdPosition = V3(0, 0.75, 2.3)
        beam.simdLook(at: V3(0, -0.6, 9))
        car.addChildNode(beam)
        for x: Float in [-0.6, 0.6] {
            let front = glow(1.5, UIColor(red: 0.9, green: 0.88, blue: 0.75, alpha: 1)), back = glow(0.9, UIColor(red: 0.8, green: 0.08, blue: 0.08, alpha: 1))
            front.simdPosition = V3(x, 0.73, 2.4)
            back.simdPosition = V3(x, 0.9, -2.35)
            carGlow.append(front)
            tailGlow.append(back)
            car.addChildNode(front)
            car.addChildNode(back)
        }
        let inside = glow(2.4, UIColor(red: 0.3, green: 0.42, blue: 0.55, alpha: 1))
        inside.simdPosition = V3(0, 1.3, -0.5)
        cabin.addChildNode(inside)
        car.addChildNode(cabin)
        add(car)

        // ten fields of light beside the car show its battery
        barPaint = (0 ..< 10).map { _ in shine(.darkGray) }
        for x: Float in [pivot.x - 1.26, pivot.x + 1.26] {
            bars.append((0 ..< 10).map { i in
                let plate = SCNBox(width: 0.28, height: 0.04, length: 0.36, chamferRadius: 0.02)
                plate.materials = [barPaint[i]]
                let node = SCNNode(geometry: plate)
                node.simdPosition = V3(x, 0.06, pivot.z - 2.02 + Float(i) * 0.44)
                node.castsShadow = false
                node.name = "car"
                parked.addChildNode(node)
                return node
            })
        }
        add(parked)

        guard let from = shape.spots.box else { return }
        let to = shape.port
        let rope: [V3] = (0 ... 16).map { k in
            let t = Float(k) / 16
            var p: V3 = simd_mix(from, to, V3(repeating: t))
            p.y -= sin(t * Float.pi) * 0.5
            return p
        }
        let rubber = material(0.5)
        rubber.diffuse.contents = UIColor(white: 0.07, alpha: 1)
        for k in 1 ..< rope.count { cable.addChildNode(rod(rope[k - 1], rope[k], 0.04, rubber)) }
        let flow = Flow(rope, color: UIColor(red: 0.3, green: 0.75, blue: 1, alpha: 1), line: false, bead: 0.07, gap: 0.55, through: false)
        cable.addChildNode(flow.node)
        cableFlow = flow
        add(cable)
    }

    private func buildLamps() {
        for face in shape.faces {
            let paint: SCNMaterial
            switch face.kind {
            case "wbled": paint = boxLight
            case "entrylamp": paint = entryLamp
            default: continue
            }
            paint.lightingModel = .constant
            var mesh = HouseMesh()
            mesh.add(face, color: V3(255, 255, 255))
            add(SCNNode(geometry: geometry(mesh, paint)))
        }
        func light(_ id: String, _ p: V3, _ reach: CGFloat) {
            let node = SCNNode(), lamp = SCNLight()
            lamp.type = .omni
            lamp.color = HouseScene.warm
            lamp.attenuationStartDistance = 0.5
            lamp.attenuationEndDistance = reach
            lamp.attenuationFalloffExponent = 2
            lamp.intensity = 0
            node.light = lamp
            node.simdPosition = p
            lights[id] = node
            add(node)
        }
        for lamp in shape.sprites {
            let id: String
            switch lamp.kind {
            case "pathbulb": id = "path"
            case "gardenbulb": id = "garden"
            case "streetlamp": id = "street"
            case "entryglow": id = "entry"
            default: continue
            }
            let bulb = bulbs[id] ?? shine(.gray)
            bulbs[id] = bulb
            if id != "entry" {
                let ball = SCNNode(geometry: SCNSphere(radius: CGFloat(max(0.07, lamp.r))))
                ball.geometry?.materials = [bulb]
                ball.simdPosition = lamp.p
                add(ball)
            }
            let halo = glow(id == "street" ? 4.5 : id == "entry" ? 2.6 : id == "garden" ? 3.4 : 1.7, UIColor(red: 0.62, green: 0.48, blue: 0.27, alpha: 1))
            halo.simdPosition = lamp.p
            halo.isHidden = true
            add(halo)
            lamps[id, default: []].append(halo)
            if lights[id] == nil || (id == "path" && lamp.p.y > 1) {
                lights[id]?.removeFromParentNode()
                light(id, lamp.p + V3(0, id == "entry" ? 0.2 : 0.1, id == "entry" ? 0.5 : 0), id == "street" ? 16 : 9)
            }
            if id == "path" && lamp.p.y < 1 || id == "street" {
                let spot = pool(lamp.p.x, lamp.p.z, id == "street" ? 5.5 : 1.7, UIColor(red: 0.5, green: 0.39, blue: 0.22, alpha: 1))
                add(spot)
                lamps[id, default: []].append(spot)
            }
        }
    }

    private func buildHeatPump() {
        guard let unit = shape.spots.fan else { return }
        let mount = SCNNode()
        mount.simdPosition = unit.at + unit.to * 0.033
        mount.eulerAngles.y = atan2(-unit.to.z, unit.to.x)
        add(mount)
        let blade = material(0.5)
        blade.diffuse.contents = UIColor(white: 0.28, alpha: 1)
        for k in 0 ..< 3 {
            let a = Float(k) * 2.094
            var mesh = HouseMesh()
            let one: V3 = V3(0, sin(a - 0.34), cos(a - 0.34)) * 0.38, two: V3 = V3(0, sin(a + 0.34), cos(a + 0.34)) * 0.38
            mesh.add([V3.zero, one, two], V3(1, 0, 0), V3(255, 255, 255), two: true)
            fan.addChildNode(SCNNode(geometry: geometry(mesh, blade)))
        }
        mount.addChildNode(fan)
        // a place to tap
        let box = SCNNode(geometry: SCNBox(width: 1.1, height: 1.7, length: 1.7, chamferRadius: 0))
        box.geometry?.materials = [shine(.clear)]
        box.geometry?.firstMaterial?.writesToDepthBuffer = false
        box.opacity = 0.0001
        box.castsShadow = false
        box.simdPosition = V3(-0.395, 0.07, 0)
        box.name = "hp"
        mount.addChildNode(box)

        let mist = SCNParticleSystem()
        mist.birthRate = 9
        mist.particleLifeSpan = 2.6
        mist.particleLifeSpanVariation = 0.8
        mist.particleVelocity = 0.7
        mist.particleVelocityVariation = 0.3
        mist.emittingDirection = SCNVector3(0.8, 0.9, 0)
        mist.spreadingAngle = 18
        mist.particleSize = 0.5
        mist.particleSizeVariation = 0.25
        mist.particleImage = HouseScene.puffImage
        mist.particleColor = UIColor(white: 1, alpha: 0.16)
        mist.blendMode = .alpha
        mist.isLightingEnabled = false
        steam.simdPosition = V3(0.155, 0.22, 0)
        mount.addChildNode(steam)
        steam.setValue(mist, forKey: "mist")
    }

    private func buildFlows() {
        func make(_ id: String, _ path: [V3], _ color: UIColor) {
            let flow = Flow(path, color: color, line: true, bead: 0.15, gap: 2.1, through: true)
            flows[id] = flow
            flowRoot.addChildNode(flow.node)
        }
        let yellow = UIColor(red: 1, green: 0.72, blue: 0.2, alpha: 1)
        let colors: [String: UIColor] = [
            "house": UIColor(red: 0.3, green: 0.75, blue: 1, alpha: 1), "grid": UIColor(red: 0.62, green: 0.5, blue: 1, alpha: 1),
            "car": UIColor(red: 0.3, green: 0.85, blue: 1, alpha: 1), "hp": UIColor(red: 1, green: 0.45, blue: 0.25, alpha: 1)
        ]
        for (id, path) in shape.spots.flows where colors[id] != nil || shape.fields[id] != nil { make(id, path, colors[id] ?? yellow) }
        add(flowRoot)
    }

    // MARK: the state

    func show(_ state: J) {
        guard state.exists else { return }
        self.state = state
        let wx = state.wx, percent: Double = Launch.text("sun") != nil ? 15 : wx.cloud.double ?? 0
        let cloud: Double = min(1, max(0, percent / 100))
        // "-sun 35" or "-sun night": the pictures of a debug build show a clear day or night at any hour
        let day = Launch.text("sun").flatMap { Double($0) }
        let asked = Launch.text("sun") == "night"
        night = asked || (day == nil && state.night.flag)
        let rain = wx.rain.flag, snow = wx.snow.flag, fog = wx.fog.flag, cover = wx.snow_cover.flag
        storm = wx.storm.flag
        let face = state.face.double ?? 180

        // sun and sky
        let el: Double = asked ? -20 : day ?? state.sun.el.double ?? 30
        let north: Double = day == nil ? state.sun.az.double ?? 180 : 145
        let az: Double = (north - face) * Double.pi / 180, high: Double = max(3, el) * Double.pi / 180
        let east: Double = -sin(az) * cos(high), south: Double = cos(az) * cos(high)
        let way = V3(Float(east), Float(sin(high)), Float(south))
        sun.simdPosition = aim + way * 90
        sun.simdLook(at: aim, up: V3(0, 1, 0), localFront: V3(0, 0, -1))
        let clear: Double = min(1, max(0.12, el / 22))
        let power: Double = night ? 0 : clear * (1 - 0.8 * cloud)
        let low: Double = min(1, max(0, (14 - el) / 14))
        sun.light?.color = UIColor(red: 1, green: 0.96 - 0.22 * low, blue: 0.88 - 0.42 * low, alpha: 1)
        sun.light?.intensity = 2100 * power
        sun.light?.castsShadow = power > 0.04
        moon.light?.intensity = night ? 260 * (1 - 0.6 * cloud) : 0
        moon.light?.castsShadow = night
        sunDisc.simdPosition = aim + way * 120
        sunDisc.isHidden = night || cloud > 0.9
        sunDisc.opacity = 1 - cloud * 0.9
        let mood = "\(night)\(Int(cloud * 5))\(Int(low * 5))\(rain)\(snow)\(fog)"
        if mood != look {
            look = mood
            scene.background.contents = HouseScene.sky(night: night, cloud: cloud, low: low, bad: rain || snow || storm)
            scene.lightingEnvironment.contents = HouseScene.surroundings(night: night, cloud: cloud, low: low)
            scene.lightingEnvironment.intensity = night ? 0.5 : 1.25
            weather(rain: rain, snow: snow, fog: fog, amount: wx.inten.double ?? 1, cloud: cloud)
            solids(snow: cover, wet: rain)
            greens(snow: cover)
        }
        let from: Double = wx.dir.double ?? 240, blow: Double = wx.wind.double ?? 0
        let to: Double = (from - face) * Double.pi / 180, speed: Double = blow / 3.6 * 0.25
        wind = SIMD2(Float(sin(to) * speed), Float(-cos(to) * speed))

        // windows, roller shutters, garage
        for id in shape.windows {
            let lit = state.lit[id].flag
            if let pane = glass[id] {
                pane.emission.contents = lit ? UIColor(red: 1, green: 0.76, blue: 0.42, alpha: 1) : UIColor.black
                pane.emission.intensity = lit ? (night ? 1.5 : 0.8) : 0
            }
            frames[id]?.isHidden = !state.open[id].flag
            shutGoal[id] = state.shut[id].double.map { Float($0) } ?? 0
        }
        gateGoal = Float(state.gar.array.first?.double ?? 0)

        // lamps
        let dark = night || cloud > 0.85
        lamp("path", state.path.flag, 700)
        lamp("garden", state.garden.flag, 900)
        lamp("entry", state.entry.flag, 700)
        lamp("street", night || cloud > 0.95, dark ? 650 : 250)
        entryLamp.diffuse.contents = state.entry.flag ? UIColor(red: 1, green: 0.9, blue: 0.66, alpha: 1) : UIColor(white: night ? 0.12 : 0.55, alpha: 1)

        // car
        let auto = state.car
        carGoal = !auto.known.flag || !auto.home.exists || auto.home.flag ? 0 : 1
        if first { carNow = carGoal }
        charging = auto.charging.flag
        cabin.isHidden = !auto.cabin.flag
        let soc = auto.soc.double
        barOn = Int(((soc ?? 0) / 10).rounded())
        bars.flatMap { $0 }.forEach { $0.isHidden = soc == nil || !auto.known.flag }

        // solar fields
        var parts: [String: J] = [:]
        for part in state.pv.fields.array { if let id = part.id.string { parts[id] = part } }
        for name in shape.fields.keys {
            let watts = parts[name]?.w.double ?? state.pv[name].double
            pvPaint[name]?.setValue(watts ?? 0, forKey: "watts")
            guard let sign = signs[name]?.node, let field = shape.fields[name] else { continue }
            sign.isHidden = watts == nil || (night && (watts ?? 0) < 20)
            let text = Fmt.watts(watts ?? 0)
            if signText[name] != text {
                signText[name] = text
                sign.geometry?.firstMaterial?.diffuse.contents = HouseScene.label(text)
            }
            orient(name, field, force: true)
        }

        heating = state.hp.on.flag
        steam.removeAllParticleSystems()
        if heating, !still, (wx.temp.double ?? 20) < 7, let mist = steam.value(forKey: "mist") as? SCNParticleSystem { steam.addParticleSystem(mist) }

        let live = state.live, grid = live.grid_w.double ?? 0
        for name in shape.fields.keys { flows[name]?.power(parts[name]?.w.double ?? state.pv[name].double ?? 0) }
        flows["house"]?.power(live.load_w.double ?? 0)
        flows["grid"]?.power(-grid)
        flows["hp"]?.power(heating ? state.hp.w.double ?? 600 : 0)
        flows["car"]?.power(charging ? max(1500, auto.wb_w.double ?? 0) : 0)
        cableFlow?.power(charging ? max(1500, auto.wb_w.double ?? 0) : 0)
        if first && still {
            for (id, goal) in shutGoal { shutNow[id] = goal }
            gateNow = gateGoal
        }
        first = false
        if still { step(0) }
    }

    private func lamp(_ id: String, _ on: Bool, _ power: CGFloat) {
        lamps[id]?.forEach { $0.isHidden = !on }
        lights[id]?.light?.intensity = on ? (night ? power : power * 0.3) : 0
        bulbs[id]?.diffuse.contents = on ? UIColor(red: 1, green: 0.93, blue: 0.72, alpha: 1) : UIColor(white: night ? 0.16 : 0.6, alpha: 1)
    }

    private func weather(rain: Bool, snow: Bool, fog: Bool, amount: Double, cloud: Double) {
        fall.removeAllParticleSystems()
        fall.simdPosition = V3(5, 24, -16)
        if (rain || snow) && !still {
            let drops = SCNParticleSystem()
            drops.emitterShape = SCNBox(width: 46, height: 0.2, length: 74, chamferRadius: 0)
            drops.birthLocation = .volume
            drops.emittingDirection = SCNVector3(0, -1, 0)
            drops.isLightingEnabled = false
            drops.blendMode = .alpha
            drops.particleImage = HouseScene.puffImage
            if snow {
                drops.birthRate = CGFloat(260 * amount)
                drops.particleLifeSpan = 9
                drops.warmupDuration = 9
                drops.particleVelocity = 2.8
                drops.particleVelocityVariation = 0.9
                drops.spreadingAngle = 14
                drops.particleSize = 0.13
                drops.particleSizeVariation = 0.06
                drops.particleColor = UIColor(white: 1, alpha: 0.95)
            } else {
                drops.birthRate = CGFloat(1500 * amount)
                drops.particleLifeSpan = 1.1
                drops.warmupDuration = 1.1
                drops.particleVelocity = 24
                drops.particleVelocityVariation = 4
                drops.particleSize = 0.028
                drops.stretchFactor = 0.05
                drops.particleColor = UIColor(red: 0.8, green: 0.88, blue: 1, alpha: 0.5)
            }
            fall.addParticleSystem(drops)
        }
        scene.fogStartDistance = fog ? 26 : 0
        scene.fogEndDistance = fog ? 120 : 0
        scene.fogColor = UIColor(white: night ? 0.16 : 0.75, alpha: 1)

        clouds.forEach { $0.node.removeFromParentNode() }
        clouds = []
        for k in 0 ..< (fog ? 0 : Int((cloud * 9).rounded())) {
            let node = SCNNode()
            let tone: CGFloat = night ? 0.2 : storm ? 0.42 : rain || snow ? 0.62 : 0.95
            for j in 0 ..< 6 {
                let size = CGFloat(4.2 + 1.6 * abs(sin(Double(k * 5 + j * 3))))
                let puff = SCNNode(geometry: SCNPlane(width: size, height: size * 0.8))
                let paint = SCNMaterial()
                paint.lightingModel = .constant
                paint.diffuse.contents = HouseScene.puffImage
                paint.multiply.contents = UIColor(white: tone, alpha: 1)
                paint.writesToDepthBuffer = false
                paint.isDoubleSided = true
                puff.geometry?.materials = [paint]
                puff.constraints = [SCNBillboardConstraint()]
                puff.castsShadow = false
                let f = Float(j)
                let px: Float = (f - 2.5) * 1.5, py: Float = sin(f * 1.9 + Float(k)) * 0.8, pz: Float = cos(f * 2.3) * 0.9
                puff.simdPosition = V3(px, py, pz)
                node.addChildNode(puff)
            }
            node.renderingOrder = -5
            add(node)
            let a = Double(k) * 2.4
            let rx: Double = 14 + Double(k % 3) * 7, rz: Double = 20 + Double(k % 2) * 9
            clouds.append((node: node, x: 5 + cos(a) * rx, z: -14 + sin(a) * rz, fade: 0))
        }
    }

    // MARK: movement

    /// The finger turns the house; letting go lets it glide on.
    func turn(_ dx: Double, _ dy: Double) {
        yaw -= dx
        pitch = min(1.35, max(0.06, pitch + dy))
        idle = 7
        drift = .zero
    }

    func glide(_ vx: Double, _ vy: Double) { if !still { drift = SIMD2(-vx, vy) } }

    func zoom(_ factor: Double) {
        distance = min(120, max(13, distance / factor))
        idle = 7
    }

    func move(_ dx: Double, _ dy: Double) {
        let k = distance * 0.0009
        center += eye.simdWorldRight * Float(-dx * k)
        center.y += Float(dy * k)
        center = shape.spots.slope ? simd_clamp(center, V3(-10, -1, -46), V3(20, 9, 14)) : simd_clamp(center, V3(-20, -1, -28), V3(20, 12, 12))
        idle = 7
    }

    func home() {
        withTransaction(0.9) {
            center = shape.spots.middle
            distance = far
            pitch = 0.42
            place()
        }
    }

    /// Fly in from high above.
    func enter() {
        guard !still else { return }
        intro = 1
    }

    private func withTransaction(_ seconds: Double, _ work: () -> Void) {
        SCNTransaction.begin()
        SCNTransaction.animationDuration = still ? 0 : seconds
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        work()
        SCNTransaction.commit()
    }

    private func place() {
        let k = intro * intro * (3 - 2 * intro)
        let y: Double = yaw - k * 1.9, p: Double = pitch + k * 0.75, d = Float(distance + k * 95)
        let wx: Double = cos(p) * sin(y), wz: Double = cos(p) * cos(y)
        let way = V3(Float(wx), Float(sin(p)), Float(wz))
        eye.simdPosition = center + way * d
        // the up is given: without it every turn tips the picture a little further
        eye.simdLook(at: center, up: V3(0, 1, 0), localFront: V3(0, 0, -1))
    }

    /// The view: portrait looks through a narrow window, so the angle counts sideways.
    func fit(_ size: CGSize) {
        camera.projectionDirection = size.width < size.height ? .horizontal : .vertical
        camera.fieldOfView = size.width < size.height ? 27 : 26
        let fitting: Double = (size.width < size.height ? 62 : 50) * (shape.spots.slope ? 1 : max(0.75, shape.spots.scale * 1.15))
        if distance == far { distance = fitting }
        far = fitting
    }

    func tick(_ dt: Double) {
        guard dt > 0 else { return }
        time += dt
        intro = max(0, intro - dt / 2.4)
        idle = max(0, idle - dt)
        if abs(drift.x) + abs(drift.y) > 0.01 {
            yaw += drift.x * dt
            pitch = min(1.35, max(0.06, pitch + drift.y * dt))
            drift *= exp(-dt * 2.6)
        } else if spin && idle <= 0 && !still {
            yaw += dt * 0.09
        }
        place()
        step(dt)
    }

    private func step(_ dt: Double) {
        func toward(_ now: Float, _ goal: Float, _ seconds: Double) -> Float {
            let d = Float(dt / seconds)
            return still ? goal : now + max(-d, min(d, goal - now))
        }
        for id in shape.windows {
            let goal = shutGoal[id] ?? 0, now = toward(shutNow[id] ?? 0, goal, 5)
            shutNow[id] = now
            for curtain in shutters[id] ?? [] {
                curtain.isHidden = now < 0.01
                curtain.simdScale.y = max(0.001, now * ((curtain.value(forKey: "up") as? Float) ?? 1))
            }
            pools[id]?.isHidden = !(state.lit[id].flag && night && now < 0.97)
            pools[id]?.opacity = CGFloat(1 - now)
            if let frame = frames[id], !frame.isHidden { frame.opacity = CGFloat(0.65 + 0.35 * sin(time * 4)) }
        }
        gateNow = toward(gateNow, gateGoal, 6)
        gate?.isHidden = gateNow < 0.01
        gate?.simdScale.y = max(0.001, gateNow)

        // the car drives away or comes home
        carNow = still ? carGoal : carNow + max(-dt / 6.5, min(dt / 6.5, carGoal - carNow))
        let driving = carNow > 0 && carNow < 1
        car.isHidden = carNow >= 1
        parked.isHidden = carNow > 0
        cable.isHidden = carNow > 0 || !charging
        drive(carNow * carNow * (3 - 2 * carNow))
        let front = driving || state.car.head.flag, back = driving || state.car.tail.flag
        headlight.diffuse.contents = front ? UIColor(red: 1, green: 0.98, blue: 0.92, alpha: 1) : UIColor(white: night ? 0.25 : 0.72, alpha: 1)
        taillight.diffuse.contents = back ? UIColor(red: 1, green: 0.12, blue: 0.12, alpha: 1) : UIColor(red: night ? 0.16 : 0.42, green: 0.03, blue: 0.04, alpha: 1)
        beam.light?.intensity = front ? (night ? 2200 : 500) : 0
        carGlow.forEach { $0.isHidden = !front }
        tailGlow.forEach { $0.isHidden = !back }
        boxLight.diffuse.contents = charging ? UIColor(red: 0.2, green: 0.5 + 0.35 * sin(time * 4), blue: 1, alpha: 1) : UIColor(red: 0.25, green: 0.85, blue: 0.5, alpha: 1)

        let run = charging && !still ? barOn + Int(time * 3) % max(1, 11 - barOn) : -1
        let full = barOn < 2 ? HouseScene.red : barOn < 5 ? HouseScene.amber : HouseScene.green
        for (i, paint) in barPaint.enumerated() {
            paint.diffuse.contents = i < max(1, barOn) ? full : i <= run ? HouseScene.filling : HouseScene.empty
        }

        if heating && !still { fan.eulerAngles.x = Float((time * 9).truncatingRemainder(dividingBy: 2 * .pi)) }
        for (name, paint) in pvPaint {
            let watts = (paint.value(forKey: "watts") as? Double) ?? 0
            let beat: Double = 0.5 + 0.5 * sin(time * 1.7 + Double(name.unicodeScalars.first?.value ?? 0))
            paint.emission.intensity = watts > 50 ? CGFloat(0.04 + 0.05 * beat) : 0
        }
        for (name, field) in shape.fields { orient(name, field, force: false) }
        if !still {
            for flow in flows.values { flow.tick(dt) }
            cableFlow?.tick(dt)
            let strong = Double(simd_length(wind))
            let sway = min(0.05, max(0, strong - 0.6) * 0.03)
            for plant in foliage {
                plant.node.eulerAngles.z = Float(sin(time * 1.9 + plant.phase) * sway)
                plant.node.eulerAngles.x = Float(cos(time * 1.5 + plant.phase) * sway * 0.6)
            }
            if storm {
                nextFlash -= dt
                if nextFlash < 0 { flash = 1; nextFlash = .random(in: 3 ... 10) }
                flash = max(0, flash - dt * 3)
                scene.lightingEnvironment.intensity = (night ? 0.5 : 1.25) + CGFloat(flash) * 3
            }
        }
        // clouds drift; only those behind the house are seen
        let seen = eye.simdWorldFront
        for i in clouds.indices {
            clouds[i].x += Double(wind.x) * dt
            clouds[i].z += Double(wind.y) * dt
            if clouds[i].x > 40 { clouds[i].x = -30 }; if clouds[i].x < -30 { clouds[i].x = 40 }
            if clouds[i].z > 30 { clouds[i].z = -58 }; if clouds[i].z < -58 { clouds[i].z = 30 }
            let p = V3(Float(clouds[i].x), 17 + Float(i % 3), Float(clouds[i].z))
            clouds[i].node.simdPosition = p
            let flat: V3 = simd_normalize(V3(seen.x, 0, seen.z)), way: V3 = p - center
            let share: Float = min(1, max(0, (simd_dot(flat, way) - 3) / 9))
            clouds[i].node.opacity = CGFloat(share * 0.62)
        }
    }

    /// Down the driveway, right into the street, along the front (0 at home … 1 gone).
    private func drive(_ u: Double) {
        guard let home = shape.spots.car else { return }
        let r = 3.2, street = shape.spots.street, turn = street - r, a1 = turn - home.y, a2 = r * .pi / 2, a3 = shape.spots.away
        let d: Double = u * (a1 + a2 + a3)
        var x: Double = home.x, z: Double = home.y + d, a: Double = 0
        if d > a1 + a2 {
            x = home.x - r - (d - a1 - a2); z = street; a = -.pi / 2
        } else if d > a1 {
            let w = (d - a1) / r
            x = home.x - r + r * cos(w); z = turn + r * sin(w); a = -w
        }
        car.simdPosition = V3(Float(x), 0, Float(z))
        car.eulerAngles.y = Float(a)
    }

    /// The power on the modules always stands upright for the eye.
    private func orient(_ name: String, _ field: HouseField, force: Bool) {
        guard let sign = signs[name] else { return }
        let axes = [field.v, -field.u, -field.v, field.u]
        let up = eye.simdWorldUp
        let best = axes.indices.max { simd_dot(axes[$0], up) < simd_dot(axes[$1], up) } ?? 0
        guard force || (best != sign.turn && simd_dot(axes[best], up) > simd_dot(axes[sign.turn], up) + 0.12) else { return }
        signs[name] = (sign.node, best)
        let y = axes[best], x = simd_cross(y, field.n)
        let wide = best % 2 == 0 ? field.w : field.h, tall = best % 2 == 0 ? field.h : field.w
        let size = min(wide * 0.82, tall * 0.8 / 0.42)
        let sx: V3 = x * size, sy: V3 = y * size
        sign.node.simdTransform = simd_float4x4(SIMD4(sx, 0), SIMD4(sy, 0), SIMD4(field.n, 0), SIMD4(field.c, 1))
    }

    // MARK: pictures

    private static func draw(_ size: CGSize, _ work: (CGContext, CGRect) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { work($0.cgContext, CGRect(origin: .zero, size: size)) }
    }

    private static func gradient(_ stops: [(CGFloat, UIColor)]) -> CGGradient? {
        CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: stops.map { $0.1.cgColor } as CFArray, locations: stops.map { $0.0 })
    }

    private static func radial(_ stops: [(CGFloat, CGFloat)]) -> UIImage {
        draw(CGSize(width: 128, height: 128)) { context, _ in
            guard let light = gradient(stops.map { ($0.0, UIColor(white: 1, alpha: $0.1)) }) else { return }
            let middle = CGPoint(x: 64, y: 64)
            context.drawRadialGradient(light, startCenter: middle, startRadius: 0, endCenter: middle, endRadius: 63, options: [])
        }
    }

    private static func slats() -> UIImage {
        draw(CGSize(width: 8, height: 32)) { context, rect in
            guard let shade = gradient([(0, UIColor(white: 0.86, alpha: 1)), (0.7, UIColor(white: 0.7, alpha: 1)), (0.88, UIColor(white: 0.34, alpha: 1)), (1, UIColor(white: 0.6, alpha: 1))]) else { return }
            context.drawLinearGradient(shade, start: .zero, end: CGPoint(x: 0, y: rect.height), options: [])
        }
    }

    private static func label(_ text: String) -> UIImage {
        draw(CGSize(width: 512, height: 215)) { context, rect in
            context.setShadow(offset: .zero, blur: 14, color: UIColor(red: 0, green: 0.05, blue: 0.15, alpha: 0.9).cgColor)
            let base = UIFont.systemFont(ofSize: 150, weight: .heavy)
            let font = UIFont(descriptor: base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor, size: 150)
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            let words = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: UIColor.white, .paragraphStyle: style])
            let size = words.size(), k = min(1, 490 / size.width)
            context.translateBy(x: rect.midX, y: rect.midY)
            context.scaleBy(x: k, y: k)
            words.draw(at: CGPoint(x: -size.width / 2, y: -size.height / 2))
        }
    }

    private static func colors(night: Bool, cloud: Double, low: Double, bad: Bool) -> (UIColor, UIColor) {
        func mix(_ a: [Double], _ b: [Double], _ t: Double) -> UIColor {
            let c: [CGFloat] = (0 ..< 3).map { (i: Int) -> CGFloat in CGFloat(a[i] * (1 - t) + b[i] * t) }
            return UIColor(red: c[0], green: c[1], blue: c[2], alpha: 1)
        }
        if night { return (mix([0.02, 0.04, 0.11], [0.05, 0.06, 0.1], cloud), mix([0.08, 0.13, 0.28], [0.1, 0.12, 0.19], cloud)) }
        if bad { return (mix([0.2, 0.26, 0.36], [0.16, 0.2, 0.28], cloud), mix([0.42, 0.48, 0.58], [0.34, 0.39, 0.47], cloud)) }
        let top = mix([0.1, 0.32, 0.68], [0.3, 0.38, 0.5], cloud)
        let clear: [Double] = [0.5 + 0.42 * low, 0.74 - 0.2 * low, 0.94 - 0.5 * low]
        return (top, mix(clear, [0.58, 0.63, 0.7], cloud * 0.85))
    }

    private static func sky(night: Bool, cloud: Double, low: Double, bad: Bool) -> UIImage {
        draw(CGSize(width: 585, height: 1266)) { context, rect in
            let (top, bottom) = colors(night: night, cloud: cloud, low: low, bad: bad)
            if let air = gradient([(0, top), (0.62, bottom), (1, top)]) { context.drawLinearGradient(air, start: .zero, end: CGPoint(x: 0, y: rect.height), options: []) }
            guard night, cloud < 0.85 else { return }
            for _ in 0 ..< 260 {
                let size = CGFloat.random(in: 0.8 ... 2.6)
                let light = CGFloat.random(in: 0.25 ... 1) * CGFloat(1 - cloud)
                let x = CGFloat.random(in: 0 ... rect.width), down = CGFloat.random(in: 0 ... 1)
                context.setFillColor(UIColor(white: 1, alpha: light).cgColor)
                context.fillEllipse(in: CGRect(x: x, y: rect.height * down * down * 0.8, width: size, height: size))
            }
        }
    }

    /// What glass, paint and modules mirror, and the light from all sides.
    private static func surroundings(night: Bool, cloud: Double, low: Double) -> UIImage {
        draw(CGSize(width: 256, height: 128)) { context, rect in
            let (top, bottom) = colors(night: night, cloud: cloud, low: low, bad: false)
            let ground = night ? UIColor(red: 0.03, green: 0.04, blue: 0.07, alpha: 1) : UIColor(red: 0.36, green: 0.38, blue: 0.32, alpha: 1)
            if let air = gradient([(0, top), (0.47, bottom), (0.53, ground), (1, ground)]) {
                context.drawLinearGradient(air, start: .zero, end: CGPoint(x: 0, y: rect.height), options: [])
            }
        }
    }
}

/// Light beads that run along a path, as fast and as many as the power is high.
@MainActor
final class Flow {
    let node = SCNNode()
    private let points: [V3]
    private var lengths: [Float] = []
    private let total: Float
    private var beads: [SCNNode] = []
    private let track = SCNNode()
    private var at: Float = 0
    private var speed: Float = 0

    init(_ points: [V3], color: UIColor, line: Bool, bead: CGFloat, gap: Float, through: Bool) {
        self.points = points
        for i in 1 ..< points.count { lengths.append(simd_length(points[i] - points[i - 1])) }
        total = max(0.01, lengths.reduce(0, +))
        func paint(_ contents: Any, add: Bool) -> SCNMaterial {
            let m = SCNMaterial()
            m.lightingModel = .constant
            m.diffuse.contents = contents
            m.readsFromDepthBuffer = !through          // the lines shine through the walls
            m.writesToDepthBuffer = false
            if add { m.blendMode = .add }
            return m
        }
        if line {
            let band = paint(color.withAlphaComponent(0.42), add: false)
            for i in 1 ..< points.count {
                let way = points[i] - points[i - 1], length = simd_length(way)
                let tube = SCNCapsule(capRadius: 0.05, height: CGFloat(length) + 0.1)
                tube.radialSegmentCount = 8
                tube.materials = [band]
                let part = SCNNode(geometry: tube)
                part.simdPosition = (points[i] + points[i - 1]) / 2
                let to = way / max(0.001, length)
                part.simdOrientation = to.y < -0.9999 ? simd_quatf(angle: .pi, axis: V3(1, 0, 0)) : simd_quatf(from: V3(0, 1, 0), to: to)
                part.castsShadow = false
                part.renderingOrder = 50
                track.addChildNode(part)
            }
            node.addChildNode(track)
        }
        let core = paint(UIColor(white: 1, alpha: 1), add: false), halo = paint(Flow.image, add: true)
        halo.multiply.contents = color
        let ball = SCNSphere(radius: bead)
        ball.segmentCount = 12
        ball.materials = [core]
        let light = SCNPlane(width: bead * 8, height: bead * 8)
        light.materials = [halo]
        for _ in 0 ..< max(2, Int((total / gap).rounded())) {
            let one = SCNNode(geometry: ball), around = SCNNode(geometry: light)
            around.constraints = [SCNBillboardConstraint()]
            for part in [one, around] { part.castsShadow = false; part.renderingOrder = 51 }
            one.addChildNode(around)
            node.addChildNode(one)
            beads.append(one)
        }
        power(0)
        spread()
    }

    private static let image: UIImage = {
        UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64)).image { context in
            let colors = [UIColor(white: 1, alpha: 0.9).cgColor, UIColor(white: 1, alpha: 0.25).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray
            guard let light = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors, locations: [0, 0.35, 1]) else { return }
            context.cgContext.drawRadialGradient(light, startCenter: CGPoint(x: 32, y: 32), startRadius: 0, endCenter: CGPoint(x: 32, y: 32), endRadius: 31, options: [])
        }
    }()

    /// negative = the other way round
    func power(_ watts: Double) {
        let on = abs(watts) > 20
        node.isHidden = !on
        let pace = Float(1.1 + min(3.4, sqrt(abs(watts)) / 22))
        speed = on ? (watts < 0 ? -pace : pace) : 0
    }

    func tick(_ dt: Double) {
        guard speed != 0 else { return }
        at = (at + speed * Float(dt)).truncatingRemainder(dividingBy: total)
        if at < 0 { at += total }
        spread()
    }

    private func spread() {
        for (k, bead) in beads.enumerated() {
            var d = (at + total * Float(k) / Float(beads.count)).truncatingRemainder(dividingBy: total)
            let edge = min(d, total - d)
            for (i, length) in lengths.enumerated() {
                if d <= length || i == lengths.count - 1 {
                    let share: Float = min(1, d / max(0.001, length))
                    bead.simdPosition = simd_mix(points[i], points[i + 1], V3(repeating: share))
                    break
                }
                d -= length
            }
            bead.opacity = CGFloat(min(1, edge / 0.4))
        }
    }
}
