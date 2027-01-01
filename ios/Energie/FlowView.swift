import SwiftUI

/// Who gives and who takes electricity right now. Dots of light run along the
/// lines: the more power, the more and the faster.
struct FlowView: View {
    struct Node: Identifiable {
        let id: String
        let icon: String
        let label: String
        let color: Color
        let place: UnitPoint
        /// W towards the house (+) or away from it (−); nil = not known
        let watts: Double?
        let value: String
        let sub: String
        /// 0 … 1 around the circle (state of charge, share of the installed power)
        var level: Double?
    }

    let nodes: [Node]
    let house: Double?
    /// what the house runs on right now: colour and share
    let mix: [(Color, Double)]
    var open: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var still
    private let hub = UnitPoint(x: 0.5, y: 0.47)

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                TimelineView(.animation(minimumInterval: 1 / 40, paused: still)) { time in
                    Canvas { context, area in
                        draw(&context, area, time.date.timeIntervalSinceReferenceDate)
                    }
                }
                .accessibilityHidden(true)
                houseView.position(x: hub.x * size.width, y: hub.y * size.height)
                ForEach(nodes) { node in
                    Button { open(node.id) } label: { nodeView(node) }
                        .buttonStyle(.plain)
                        .position(x: node.place.x * size.width, y: node.place.y * size.height)
                }
            }
        }
        .aspectRatio(0.94, contentMode: .fit)
    }

    private var houseView: some View {
        ZStack {
            Circle().fill(Ink.card.opacity(0.9))
            Circle().stroke(.white.opacity(0.08), lineWidth: 8).padding(4)
            ForEach(Array(arcs.enumerated()), id: \.offset) { _, arc in
                Circle()
                    .trim(from: arc.from, to: arc.to)
                    .stroke(arc.color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(4)
                    .shadow(color: arc.color.opacity(0.7), radius: 8)
            }
            VStack(spacing: 1) {
                Image(systemName: "house.fill").font(.system(size: 17)).foregroundStyle(Ink.text2)
                Text(house.map { Fmt.watts($0) } ?? "–").number(25, .bold).contentTransition(.numericText())
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text("Haus").font(.caption2).foregroundStyle(Ink.text2)
            }
            .padding(.horizontal, 16)
        }
        .frame(width: 132, height: 132)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Haus verbraucht \(house.map { Fmt.watts($0) } ?? "unbekannt")")
    }

    private struct Arc {
        let from: Double
        let to: Double
        let color: Color
    }

    private var arcs: [Arc] {
        let parts = mix.filter { $0.1 > 0.01 }
        let sum = parts.reduce(0) { $0 + $1.1 }
        guard sum > 0 else { return [] }
        let gap = parts.count > 1 ? 0.035 : 0
        var at = 0.0
        var out: [Arc] = []
        for part in parts {
            let share = part.1 / sum
            out.append(Arc(from: at + gap / 2, to: max(at + gap / 2 + 0.002, at + share - gap / 2), color: part.0))
            at += share
        }
        return out
    }

    private func nodeView(_ node: Node) -> some View {
        let active = abs(node.watts ?? 0) > 15
        return VStack(spacing: 5) {
            ZStack {
                Circle().fill(Ink.card.opacity(0.92))
                Circle().fill(node.color.opacity(active ? 0.2 : 0.06))
                if let level = node.level { Ring(share: level, color: node.color, width: 4).padding(2) }
                else { Circle().strokeBorder(node.color.opacity(active ? 0.7 : 0.25), lineWidth: 1.5) }
                Image(systemName: node.icon).font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(active ? node.color : node.color.opacity(0.6))
            }
            .frame(width: 62, height: 62)
            .shadow(color: node.color.opacity(active ? 0.45 : 0), radius: 14)
            VStack(spacing: 0) {
                Text(node.value).number(17, .bold).contentTransition(.numericText()).lineLimit(1)
                Text(node.sub.isEmpty ? node.label : node.sub).font(.caption2).foregroundStyle(Ink.text2).lineLimit(1).minimumScaleFactor(0.8)
            }
        }
        .frame(width: 112)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(node.label): \(node.value), \(node.sub)")
        .accessibilityAddTraits(.isButton)
    }

    private func draw(_ context: inout GraphicsContext, _ area: CGSize, _ time: Double) {
        let center = CGPoint(x: hub.x * area.width, y: hub.y * area.height)
        for node in nodes {
            // the circle sits above the text, so the line ends a little higher than the node's middle
            let from = CGPoint(x: node.place.x * area.width, y: node.place.y * area.height - 19)
            let middle = CGPoint(x: (from.x + center.x) / 2, y: (from.y + center.y) / 2)
            let dx = center.x - from.x, dy = center.y - from.y
            let bend = abs(dx) < 8 ? 0.0 : (dx > 0 ? 0.16 : -0.16)
            let control = CGPoint(x: middle.x + dy * bend, y: middle.y - dx * bend)
            var line = Path()
            line.move(to: from)
            line.addQuadCurve(to: center, control: control)
            let watts = node.watts ?? 0
            guard abs(watts) > 15 else {
                context.stroke(line, with: .color(.white.opacity(0.1)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [2, 7]))
                continue
            }
            context.stroke(line, with: .linearGradient(Gradient(colors: [node.color.opacity(0.55), node.color.opacity(0.16)]), startPoint: from, endPoint: center), lineWidth: 2.5)
            let strength = min(1, abs(watts) / 7000)
            let count = 2 + Int((strength * 5).rounded())
            let run = time * (0.22 + 0.4 * strength)
            for index in 0 ..< count {
                var t = (run + Double(index) / Double(count)).truncatingRemainder(dividingBy: 1)
                if watts < 0 { t = 1 - t }
                let point = FlowView.curve(from, control, center, t)
                let glow = 7.0 + 4.0 * strength
                context.fill(Path(ellipseIn: CGRect(x: point.x - glow, y: point.y - glow, width: glow * 2, height: glow * 2)),
                             with: .radialGradient(Gradient(colors: [node.color.opacity(0.75), .clear]), center: point, startRadius: 0, endRadius: glow))
                context.fill(Path(ellipseIn: CGRect(x: point.x - 2.2, y: point.y - 2.2, width: 4.4, height: 4.4)), with: .color(.white))
            }
        }
    }

    private static func curve(_ a: CGPoint, _ c: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
        let u = 1 - t
        return CGPoint(x: u * u * a.x + 2 * u * t * c.x + t * t * b.x,
                       y: u * u * a.y + 2 * u * t * c.y + t * t * b.y)
    }
}
