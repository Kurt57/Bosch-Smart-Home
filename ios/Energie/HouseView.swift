import SceneKit
import SwiftUI

private let path = "tv/house3d"

/// On the first page: the house turns quietly in its card; a tap opens it.
struct HouseCard: View {
    @EnvironmentObject private var store: EnergyStore
    @ObservedObject private var house = HouseStore.shared
    @State private var open = false

    private var state: J { store(path) }

    var body: some View {
        Group {
            if let shape = house.shape, state.exists {
                Button { open = true } label: {
                    ZStack(alignment: .bottom) {
                        HouseStage(shape: shape, state: state, running: !open, touch: false).frame(height: 300)
                        HStack(spacing: 10) {
                            Image(systemName: "house.fill").foregroundStyle(Ink.sun)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Dein Haus in 3D").font(.system(size: 17, weight: .semibold, design: .rounded))
                                Text(HouseText.short(state)).font(.caption).foregroundStyle(Ink.text2).lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.left.and.arrow.down.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Ink.text2)
                        }
                        .padding(14)
                        .background(LinearGradient(colors: [.clear, Ink.night.opacity(0.85)], startPoint: .top, endPoint: .bottom))
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .glass(tint: Ink.sun)
                }
                .buttonStyle(Squish())
                .entrance()
                .accessibilityLabel("Dein Haus in 3D öffnen")
            } else if state.exists && !state.scene.exists {
                Card("Dein Haus in 3D", icon: "house.fill", tint: Ink.sun) {
                    Text("Öffne einmal die Web-App mit dieser Bridge. Sie gibt der Bridge die Form des Hauses, danach steht es hier.")
                        .font(.subheadline).foregroundStyle(Ink.text2)
                }
            }
        }
        .fullScreenCover(isPresented: $open) { HouseScreen { open = false } }
    }
}

/// The house on the whole screen.
struct HouseScreen: View {
    var close: (() -> Void)?
    @EnvironmentObject private var store: EnergyStore
    @ObservedObject private var house = HouseStore.shared
    @ObservedObject private var way = Way.shared
    @AppStorage("houseSpin") private var spin = true
    @AppStorage("houseFlows") private var flows = true
    @State private var picked: String?
    @State private var centre = 0

    private var state: J { store(path) }

    var body: some View {
        ZStack {
            Ink.night.ignoresSafeArea()
            if let shape = house.shape, state.exists {
                HouseStage(shape: shape, state: state, running: true, touch: true, spin: spin, flows: flows, centre: centre) { id in
                    withAnimation(.spring(duration: 0.4, bounce: 0.25)) { picked = id == picked ? nil : id }
                }
                .ignoresSafeArea()
            } else {
                ProgressView().controlSize(.large)
            }
            VStack(spacing: 12) {
                top
                if let step = way.step { ConnectBar(step: step).transition(.move(edge: .top).combined(with: .opacity)) }
                Spacer()
                if let picked { bubble(picked).transition(.move(edge: .bottom).combined(with: .opacity)) }
                values
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .preferredColorScheme(.dark)
        .polling([path], every: 10)
        .task(id: state.scene.string) { await house.need(state.scene.string) }
        .sensoryFeedback(.selection, trigger: picked)
        .statusBarHidden(false)
    }

    private var top: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Dein Haus").font(.system(size: 30, weight: .bold, design: .rounded))
                Text(HouseText.sky(state)).font(.subheadline).foregroundStyle(.white.opacity(0.8))
            }
            .shadow(color: .black.opacity(0.5), radius: 8)
            Spacer()
            round(flows ? "bolt.fill" : "bolt.slash.fill", "Energieflüsse", flows) { flows.toggle() }
            round(spin ? "pause.fill" : "arrow.triangle.2.circlepath", spin ? "Drehen anhalten" : "Drehen", false) { spin.toggle() }
            if let close { round("xmark", "Schließen", false, close) }
        }
        .padding(.top, 6)
    }

    private func round(_ icon: String, _ name: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 16, weight: .bold)).foregroundStyle(on ? Ink.sun : .white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 44, height: 44).background(.ultraThinMaterial, in: Circle())
        }
        .buttonStyle(Squish())
        .accessibilityLabel(name)
    }

    private var values: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(HouseText.values(state)) { item in
                    VStack(alignment: .leading, spacing: 2) {
                        Label(item.label, systemImage: item.icon).font(.caption2.weight(.semibold)).foregroundStyle(item.color)
                        Value(item.value).number(19, .bold)
                        Text(item.sub).font(.caption2).foregroundStyle(.white.opacity(0.7))
                    }
                    .lineLimit(1)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .frame(minWidth: 104, alignment: .leading)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }

    private func bubble(_ id: String) -> some View {
        let text = HouseText.about(id, state)
        return HStack(spacing: 14) {
            Image(systemName: text.icon).font(.system(size: 22, weight: .semibold)).foregroundStyle(text.color).frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(text.title).font(.system(size: 18, weight: .semibold, design: .rounded))
                Text(text.detail).font(.subheadline).foregroundStyle(.white.opacity(0.8)).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Button { withAnimation(.snappy) { picked = nil } } label: {
                Image(systemName: "xmark").font(.caption.weight(.bold)).frame(width: 36, height: 36)
            }
            .accessibilityLabel("Hinweis schließen")
        }
        .foregroundStyle(.white)
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// What the house says in words.
enum HouseText {
    struct Item: Identifiable {
        let id: String, icon: String, label: String, value: String, sub: String
        let color: Color
    }

    static func sky(_ s: J) -> String {
        let text = (s.wx.text.string ?? "").drop { !$0.isLetter }
        return [text.isEmpty ? nil : text.prefix(1).uppercased() + text.dropFirst(), s.wx.temp.double.map { Fmt.num($0) + " °C" },
                s.wx.wind.double.map { "Wind \(Fmt.num($0, 0)) km/h" }].compactMap { $0 }.joined(separator: " · ")
    }

    static func short(_ s: J) -> String {
        let on = Set(s.lit.keys.filter { s.lit[$0].flag }.compactMap { s.rooms[$0].string }).count
        var out = [on == 0 ? "kein Licht an" : on == 1 ? "Licht in 1 Raum" : "Licht in \(on) Räumen"]
        if let shut = s.shut_text.string { out.append("Rollläden: " + shut) }
        return out.joined(separator: " · ")
    }

    static func values(_ s: J) -> [Item] {
        var out: [Item] = []
        let live = s.live
        if let pv = s.pv.w.double { out.append(Item(id: "pv", icon: "sun.max.fill", label: "Sonne", value: Fmt.watts(pv), sub: pv > 20 ? "vom Dach" : "ruht", color: Ink.sun)) }
        if let load = live.load_w.double { out.append(Item(id: "load", icon: "house.fill", label: "Haus", value: Fmt.watts(max(0, load)), sub: "verbraucht", color: Ink.water)) }
        if let soc = live.soc.double {
            let w = live.batt_w.double ?? 0
            out.append(Item(id: "batt", icon: "battery.75", label: "Akku", value: Fmt.num(soc, 0) + " %", sub: w > 25 ? "liefert \(Fmt.watts(w))" : w < -25 ? "lädt \(Fmt.watts(-w))" : "ruht", color: Ink.battery))
        }
        if let grid = live.grid_w.double { out.append(Item(id: "grid", icon: "bolt.fill", label: "Netz", value: Fmt.watts(abs(grid)), sub: grid > 20 ? "Bezug" : grid < -20 ? "Einspeisung" : "ruht", color: Ink.grid)) }
        if !s.hp.there.exists || s.hp.there.flag { out.append(Item(id: "hp", icon: "flame.fill", label: "Wärmepumpe", value: s.hp.on.flag ? s.hp.w.double.map { Fmt.watts($0) } ?? "an" : "aus", sub: s.hp.on.flag ? "läuft" : "Pause", color: Ink.heat)) }
        if s.car.known.flag {
            out.append(Item(id: "car", icon: "car.fill", label: "Auto", value: s.car.soc.double.map { Fmt.num($0, 0) + " %" } ?? "–",
                            sub: s.car.charging.flag ? "lädt" : s.car.home.exists && !s.car.home.flag ? "unterwegs" : "zu Hause", color: Ink.car))
        }
        return out
    }

    /// what stands in the bubble after a tap
    static func about(_ id: String, _ s: J) -> (icon: String, color: Color, title: String, detail: String) {
        if id.hasPrefix("win:") {
            let key = String(id.dropFirst(4)), lit = s.lit[key].flag
            var out = [lit ? "Licht an" : "Licht aus"]
            if let shut = s.shut[key].double { out.append(shut > 0.95 ? "Rollladen zu" : shut < 0.05 ? "Rollladen offen" : "Rollladen zu \(Fmt.num(shut * 100, 0)) % zu") }
            if s.open[key].flag { out.append("Fenster offen") }
            return (lit ? "lightbulb.fill" : "lightbulb", lit ? Ink.sun : Ink.text2, s.rooms[key].string ?? "Fenster ohne Raum", out.joined(separator: " · "))
        }
        if id.hasPrefix("pv:"), let part = s.pv.fields.array.first(where: { $0.id.string == String(id.dropFirst(3)) }) {
            let source = part.src.string ?? "geschätzt"
            return ("sun.max.fill", Ink.sun, part.name.string ?? "Solar", Fmt.watts(part.w.double ?? 0) + (source == "geschätzt" ? " · nach Modulzahl geschätzt" : source == "gemessen" ? " · gemessen" : " · gemessen, \(source)"))
        }
        switch id {
        case "pv:roof", "pv:flat":
            let roof = id == "pv:roof"
            let number = (roof ? s.pv.rs.int : s.pv.fs.int).map { "String \($0 + 1)" } ?? ""
            return ("sun.max.fill", Ink.sun, roof ? "Satteldach" : "Flachdach",
                    Fmt.watts((roof ? s.pv.roof.double : s.pv.flat.double) ?? 0) + (s.pv.live.flag ? " · gemessen, \(number)" : " · nach Modulzahl geschätzt"))
        case "car":
            let item = values(s).first { $0.id == "car" }
            let wall = s.car.wb_w.double.flatMap { $0 > 50 ? " · Wallbox \(Fmt.watts($0))" : nil } ?? ""
            return ("car.fill", Ink.car, "E-Auto", item.map { "\($0.value) · \($0.sub)\(wall)" } ?? "Keine Werte vom Auto")
        default:
            let item = values(s).first { $0.id == "hp" }
            return ("flame.fill", Ink.heat, "Wärmepumpe", item.map { $0.value + " · " + $0.sub } ?? "")
        }
    }
}

// MARK: - SceneKit inside SwiftUI

struct HouseStage: UIViewRepresentable {
    let shape: HouseShape
    let state: J
    let running: Bool
    let touch: Bool
    var spin = true
    var flows = true
    var centre = 0
    var pick: (String) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var still

    func makeCoordinator() -> Driver { Driver() }

    func makeUIView(context: Context) -> SCNView {
        let view = HouseCanvas(frame: .zero)
        context.coordinator.attach(view, touch: touch)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.update(shape: shape, state: state, running: running, spin: spin, flows: flows, still: still, pick: pick)
    }

    static func dismantleUIView(_ view: SCNView, coordinator: Driver) { coordinator.stop() }

    /// tells when it gets its size
    final class HouseCanvas: SCNView {
        var laid: () -> Void = {}
        override func layoutSubviews() {
            super.layoutSubviews()
            laid()
        }
    }

    @MainActor
    final class Driver: NSObject, UIGestureRecognizerDelegate, SCNSceneRendererDelegate {
        private weak var view: HouseCanvas?
        private var house: HouseScene?
        private var link: CADisplayLink?
        private var last: CFTimeInterval = 0
        private var size = CGSize.zero
        private var stamp = ""
        private var drawn = 0
        private var touch = false
        private var pick: (String) -> Void = { _ in }

        func attach(_ view: HouseCanvas, touch: Bool) {
            view.laid = { [weak self] in self?.still() }
            self.view = view
            self.touch = touch
            view.delegate = self
            view.backgroundColor = UIColor(red: 0.03, green: 0.05, blue: 0.1, alpha: 1)
            view.antialiasingMode = quality == .plain ? .none : .multisampling4X
            view.isJitteringEnabled = false
            view.preferredFramesPerSecond = touch ? 60 : 30
            view.isUserInteractionEnabled = touch
            guard touch else { return }
            let pan = UIPanGestureRecognizer(target: self, action: #selector(turn))
            pan.maximumNumberOfTouches = 1
            let slide = UIPanGestureRecognizer(target: self, action: #selector(move))
            slide.minimumNumberOfTouches = 2
            let pinch = UIPinchGestureRecognizer(target: self, action: #selector(zoom))
            let twice = UITapGestureRecognizer(target: self, action: #selector(reset))
            twice.numberOfTapsRequired = 2
            let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
            tap.require(toFail: twice)
            for gesture in [pan, slide, pinch, twice, tap] {
                gesture.delegate = self
                view.addGestureRecognizer(gesture)
            }
        }

        nonisolated func renderer(_ renderer: SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval) {
            #if DEBUG
            Task { @MainActor in
                drawn += 1
                if [1, 2, 10, 100].contains(drawn) { Launch.note("house: picture \(drawn)") }
            }
            #endif
        }

        func update(shape: HouseShape, state: J, running: Bool, spin: Bool, flows: Bool, still: Bool, pick: @escaping (String) -> Void) {
            self.pick = pick
            if house?.shape.hash != shape.hash {
                let began = Date()
                let fresh = HouseScene(shape, quality)
                Launch.note("house: scene (\(quality.rawValue)) in \(Int(Date().timeIntervalSince(began) * 1000)) ms")
                fresh.still = still
                if touch { fresh.enter() }
                house = fresh
                stamp = ""
                size = .zero
                view?.scene = fresh.scene
                view?.pointOfView = fresh.eye
            }
            house?.still = still
            house?.spin = spin
            if house?.flowsOn != flows { house?.flowsOn = flows }
            let now = "\(state.ts.int ?? 0)\(state.demo.flag)\(still)"
            if now != stamp {
                stamp = now
                house?.show(state)
            }
            // with "Bewegung reduzieren" a picture is drawn only when something changes
            running && !still ? start() : stop()
            self.still()
        }

        private var quality: HouseScene.Quality {
            if let wish = Launch.text("houseQuality").flatMap({ HouseScene.Quality(rawValue: $0) }) { return wish }
            #if targetEnvironment(simulator)
            return .plain
            #else
            return touch ? .full : .card
            #endif
        }

        private func still() {
            guard link == nil, let house, let view, view.bounds.width > 0 else { return }
            house.fit(view.bounds.size)
            house.tick(0.001)
            view.setNeedsDisplay()
        }

        private func start() {
            view?.isPlaying = true
            guard link == nil else { return }
            last = 0
            let link = CADisplayLink(target: self, selector: #selector(tick))
            link.preferredFrameRateRange = touch ? CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60) : CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
            link.add(to: .main, forMode: .common)
            self.link = link
        }

        func stop() {
            link?.invalidate()
            link = nil
            view?.isPlaying = false
        }

        @objc private func tick(_ link: CADisplayLink) {
            guard let view, let house else { return }
            if view.bounds.size != size, view.bounds.width > 0 {
                size = view.bounds.size
                house.fit(size)
            }
            let dt = last == 0 ? 1 / 60 : min(0.1, link.timestamp - last)
            last = link.timestamp
            house.tick(dt)
        }

        @objc private func turn(_ pan: UIPanGestureRecognizer) {
            let way = pan.translation(in: view)
            pan.setTranslation(.zero, in: view)
            house?.turn(Double(way.x) * 0.0085, Double(way.y) * 0.006)
            if pan.state == .ended {
                let speed = pan.velocity(in: view)
                house?.glide(Double(speed.x) * 0.0085, Double(speed.y) * 0.003)
            }
            still()
        }

        @objc private func move(_ pan: UIPanGestureRecognizer) {
            let way = pan.translation(in: view)
            pan.setTranslation(.zero, in: view)
            house?.move(Double(way.x), Double(way.y))
            still()
        }

        @objc private func zoom(_ pinch: UIPinchGestureRecognizer) {
            house?.zoom(Double(pinch.scale))
            pinch.scale = 1
            still()
        }

        @objc private func reset() { house?.home() }

        @objc private func tapped(_ tap: UITapGestureRecognizer) {
            guard let view else { return }
            for hit in view.hitTest(tap.location(in: view), options: [.searchMode: NSNumber(value: SCNHitTestSearchMode.all.rawValue), .ignoreHiddenNodes: true]) {
                if let name = hit.node.name {
                    pick(name)
                    return
                }
                // light and weather let the finger through, walls do not
                if hit.node.castsShadow { return }
            }
        }

        func gestureRecognizer(_ a: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith b: UIGestureRecognizer) -> Bool {
            (a is UIPinchGestureRecognizer || b is UIPinchGestureRecognizer) && !(a is UITapGestureRecognizer) && !(b is UITapGestureRecognizer)
        }
    }
}
