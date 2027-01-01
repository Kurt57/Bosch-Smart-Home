import SwiftUI

// The look: a dark room with coloured light. One colour belongs to one thing on
// every page – sun amber, battery green, grid indigo, heat orange, water blue, car cyan.

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255, green: Double((hex >> 8) & 0xff) / 255, blue: Double(hex & 0xff) / 255)
    }
}

enum Ink {
    // bright: light, icons, rings
    static let sun = Color(hex: 0xFFC145)
    static let battery = Color(hex: 0x2EE6B6)
    static let grid = Color(hex: 0x8A97FF)
    static let heat = Color(hex: 0xFF8152)
    static let water = Color(hex: 0x5FB0FF)
    static let car = Color(hex: 0x4FD8FF)
    static let bad = Color(hex: 0xFF5D6E)
    // calmer: areas in charts (checked for colour blindness on the card colour)
    static let sunFill = Color(hex: 0xCC8C12)
    static let batteryFill = Color(hex: 0x12A594)
    static let gridFill = Color(hex: 0x5B6CF0)
    static let heatFill = Color(hex: 0xF0653A)
    static let waterFill = Color(hex: 0x3E8EF0)
    static let neutral = Color(hex: 0x8793A8)

    static let night = Color(hex: 0x070B14)
    static let card = Color(hex: 0x111827)
    static let text2 = Color.white.opacity(0.66)
    static let line = Color.white.opacity(0.09)

    static func tone(_ name: String?) -> Color {
        switch name {
        case "good": return battery
        case "warn": return sun
        case "bad", "urgent": return bad
        case "cold": return water
        case "heat": return heat
        default: return .white
        }
    }

    /// the colour names of the bridge's charts
    static func series(_ name: String?) -> Color {
        switch name {
        case "sun": return sun
        case "heat", "heating": return heat
        case "hp": return grid
        case "green": return battery
        case "water": return water
        case "defrost": return neutral
        case "heater": return bad
        default: return .white.opacity(0.85)
        }
    }
}

/// Slow coloured light behind the glass.
struct Aurora: View {
    let tint: Color
    var second: Color = Ink.grid
    @State private var drift = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                Ink.night
                blob(tint, w * 1.25).offset(x: drift ? -w * 0.28 : w * 0.1, y: drift ? -w * 0.75 : -w * 0.6)
                blob(second, w * 1.1).offset(x: drift ? w * 0.42 : w * 0.2, y: drift ? w * 0.35 : w * 0.6).opacity(0.55)
            }
            .frame(width: w, height: geo.size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .onAppear {
            guard !still else { return }
            withAnimation(.easeInOut(duration: 14).repeatForever(autoreverses: true)) { drift = true }
        }
    }

    private func blob(_ color: Color, _ size: CGFloat) -> some View {
        Circle()
            .fill(RadialGradient(colors: [color.opacity(0.36), color.opacity(0.1), .clear], center: .center, startRadius: 0, endRadius: size / 2))
            .frame(width: size, height: size)
    }
}

struct Glass: ViewModifier {
    var radius: CGFloat = 24
    var tint: Color = .white

    func body(content: Content) -> some View {
        content
            .background(Ink.card.opacity(0.62), in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [tint.opacity(0.32), .white.opacity(0.06), .white.opacity(0.03)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            )
    }
}

extension View {
    func glass(_ radius: CGFloat = 24, tint: Color = .white) -> some View { modifier(Glass(radius: radius, tint: tint)) }

    func number(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> some View {
        font(.system(size: size, weight: weight, design: .rounded)).monospacedDigit()
    }
}

struct Card<Content: View>: View {
    var title: String?
    var icon: String?
    var tint: Color
    var trailing: String?
    private let content: Content
    @State private var seen = 0

    init(_ title: String? = nil, icon: String? = nil, tint: Color = .white, trailing: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.tint = tint
        self.trailing = trailing
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                HStack(spacing: 8) {
                    if let icon { Image(systemName: icon).foregroundStyle(tint).font(.system(size: 15, weight: .semibold)).symbolEffect(.bounce, value: seen) }
                    Text(title).font(.system(size: 16, weight: .semibold, design: .rounded))
                    Spacer(minLength: 8)
                    if let trailing { Text(trailing).font(.footnote).foregroundStyle(Ink.text2).lineLimit(1) }
                }
                .accessibilityAddTraits(.isHeader)
            }
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(tint: tint)
        .entrance()
        .onAppear { seen += 1 }
    }
}

/// One value: what it is, how much, and a remark.
struct Fact: Identifiable {
    let id: String
    let label: String
    let value: String
    var sub: String?
    var tone: Color = .white

    init(_ label: String, _ value: String, _ sub: String? = nil, tone: Color = .white) {
        id = label
        self.label = label
        self.value = value
        self.sub = sub
        self.tone = tone
    }

    init?(_ json: J) {
        guard let label = json.label.string, let value = json.value.string else { return nil }
        id = json.id.string ?? label
        self.label = label
        self.value = value
        sub = json.sub.string
        tone = Ink.tone(json.tone.string)
    }
}

struct FactGrid: View {
    let facts: [Fact]
    var columns = 2

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: columns), spacing: 10) {
            ForEach(facts) { fact in
                VStack(alignment: .leading, spacing: 3) {
                    Text(fact.label).font(.caption).foregroundStyle(Ink.text2).lineLimit(1).minimumScaleFactor(0.8)
                    Value(fact.value).number(columns > 2 ? 17 : 21).foregroundStyle(fact.tone).lineLimit(1).minimumScaleFactor(0.55)
                    if let sub = fact.sub {
                        Text(sub).font(.caption2).foregroundStyle(Ink.text2).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 46, alignment: .topLeading)
                .padding(12)
                .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Rows with a label on the left and the value on the right.
struct FactRows: View {
    let facts: [Fact]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(facts.enumerated()), id: \.element.id) { index, fact in
                if index > 0 { Divider().overlay(Ink.line) }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(fact.label).font(.subheadline).foregroundStyle(Ink.text2)
                        if let sub = fact.sub { Text(sub).font(.caption2).foregroundStyle(Ink.text2.opacity(0.85)) }
                    }
                    Spacer(minLength: 8)
                    Text(fact.value).number(16).foregroundStyle(fact.tone).multilineTextAlignment(.trailing)
                }
                .padding(.vertical, 9)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct Ring: View {
    let share: Double
    let color: Color
    var width: CGFloat = 5
    var start: Double = 0
    var track = true
    @State private var shown = false

    var body: some View {
        ZStack {
            if track { Circle().stroke(.white.opacity(0.08), lineWidth: width) }
            Circle()
                .trim(from: 0, to: shown ? min(1, max(0, share)) : 0)
                .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90 + 360 * start))
        }
        .animation(.smooth(duration: 0.9), value: share)
        .onAppear { withAnimation(.smooth(duration: 1.1).delay(0.2)) { shown = true } }
        .onDisappear { shown = false }
    }
}

struct Bar: View {
    let share: Double
    let color: Color
    var height: CGFloat = 8
    @State private var shown = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.08))
                Capsule().fill(LinearGradient(colors: [color.opacity(0.65), color], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(height, geo.size.width * (shown ? min(1, max(0, share)) : 0)))
                    .opacity(share > 0.001 ? 1 : 0)
            }
        }
        .frame(height: height)
        .animation(.smooth(duration: 0.9), value: share)
        .onAppear { withAnimation(.spring(duration: 0.9, bounce: 0.15).delay(0.25)) { shown = true } }
        .onDisappear { shown = false }
        .accessibilityHidden(true)
    }
}

struct Legend: View {
    let items: [(String, Color)]

    var body: some View {
        HStack(spacing: 14) {
            ForEach(items, id: \.0) { item in
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 3).fill(item.1).frame(width: 10, height: 10)
                    Text(item.0).font(.caption).foregroundStyle(Ink.text2).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .minimumScaleFactor(0.7)
    }
}

struct Chips<Value: Hashable>: View {
    let options: [(Value, String)]
    @Binding var selection: Value
    var tint: Color = .white
    @Namespace private var space

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.0) { option in
                let on = option.0 == selection
                Button {
                    withAnimation(.snappy(duration: 0.28)) { selection = option.0 }
                } label: {
                    Text(option.1)
                        .font(.system(size: 14, weight: on ? .semibold : .medium, design: .rounded))
                        .foregroundStyle(on ? Ink.night : Ink.text2)
                        .lineLimit(1).minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background { if on { Capsule().fill(tint).matchedGeometryEffect(id: "on", in: space) } }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(.white.opacity(0.06), in: Capsule())
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// ‹ Title › above a chart.
struct Pager: View {
    let title: String
    var sub: String?
    let back: (() -> Void)?
    let forward: (() -> Void)?

    var body: some View {
        HStack {
            arrow("chevron.left", "Zeitraum davor", back)
            Spacer()
            VStack(spacing: 1) {
                Text(title).font(.system(size: 16, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.8)
                if let sub { Text(sub).font(.caption2).foregroundStyle(Ink.text2) }
            }
            Spacer()
            arrow("chevron.right", "Zeitraum danach", forward)
        }
    }

    private func arrow(_ icon: String, _ name: String, _ action: (() -> Void)?) -> some View {
        Button { action?() } label: {
            Image(systemName: icon).font(.system(size: 15, weight: .bold)).frame(width: 44, height: 44)
                .background(.white.opacity(0.06), in: Circle())
        }
        .buttonStyle(Squish())
        .disabled(action == nil)
        .opacity(action == nil ? 0.3 : 1)
        .accessibilityLabel(name)
    }
}

/// One page: light, title, state of the connection, cards.
struct Page<Content: View>: View {
    let title: String
    let sub: String?
    let tint: Color
    var second: Color = Ink.grid
    let paths: [String]
    @EnvironmentObject private var store: EnergyStore
    @ObservedObject private var way = Way.shared
    private let content: Content

    init(_ title: String, sub: String?, tint: Color, second: Color = Ink.grid, paths: [String], @ViewBuilder content: () -> Content) {
        self.title = title
        self.sub = sub
        self.tint = tint
        self.second = second
        self.paths = paths
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.system(size: 32, weight: .bold, design: .rounded)).accessibilityAddTraits(.isHeader)
                        if let sub { Text(sub).font(.subheadline).foregroundStyle(Ink.text2).lineLimit(2) }
                    }
                    Spacer()
                    LiveDot()
                }
                .padding(.horizontal, 4)
                if let step = way.step {
                    ConnectBar(step: step).transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.9)))
                }
                if let problem = store.problem, way.step == nil || way.step == .failed {
                    ProblemBanner(text: problem).transition(.opacity)
                }
                content
            }
            .padding(.horizontal, 16)
            .padding(.top, 8 - Launch.shift)
            .padding(.bottom, 28)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
            .animation(.spring(duration: 0.55, bounce: 0.2), value: way.step)
        }
        .scrollIndicators(.hidden)
        .refreshable {
            way.forget()
            await store.load(paths)
        }
        .background { Aurora(tint: tint, second: second) }
    }
}

private struct LiveDot: View {
    @EnvironmentObject private var store: EnergyStore
    @ObservedObject private var way = Way.shared

    var body: some View {
        let good = store.problem == nil && store.lastAnswer != nil
        HStack(spacing: 6) {
            Circle().fill(good ? Ink.battery : Ink.sun).frame(width: 7, height: 7).shadow(color: good ? Ink.battery : Ink.sun, radius: 5)
                .phaseAnimator([1.0, 1.8, 1.0], trigger: store.lastAnswer) { dot, size in dot.scaleEffect(size) } animation: { _ in .easeOut(duration: 0.35) }
            if good && way.away { Image(systemName: "globe.europe.africa.fill").font(.caption) }
            Text(good ? (store("health").mode.string == "demo" || store("fronius").demo.flag ? "Demo" : "Live") : "–").font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.white.opacity(0.07), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(good ? (way.away ? "Verbunden über Tailscale" : "Verbunden") : "Nicht verbunden")
    }
}

private struct ProblemBanner: View {
    let text: String
    @EnvironmentObject private var store: EnergyStore

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "wifi.exclamationmark").foregroundStyle(Ink.sun)
            VStack(alignment: .leading, spacing: 2) {
                Text(text).font(.subheadline.weight(.semibold))
                Text(store("tv").ts.date.map { "Du siehst den Stand von \(Fmt.time($0)) Uhr." } ?? (Way.shared.enabled ? "Zieh die Seite nach unten, um es noch einmal zu versuchen." : "Für unterwegs: Setup → Mit Tailscale verbinden."))
                    .font(.caption).foregroundStyle(Ink.text2)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .glass(18, tint: Ink.sun)
    }
}

/// A card without values yet: loading, or not connected.
struct EmptyCard: View {
    let icon: String
    let text: String
    let loading: Bool

    var body: some View {
        HStack(spacing: 14) {
            if loading { ProgressView() } else { Image(systemName: icon).font(.title2).foregroundStyle(Ink.text2) }
            Text(loading ? "Lade …" : text).font(.subheadline).foregroundStyle(Ink.text2)
            Spacer(minLength: 0)
        }
        .padding(18)
        .glass()
        .entrance()
    }
}
