import Charts
import SwiftUI

// Movement: cards spring in, numbers count up, charts grow, buttons give way.
// With "Bewegung reduzieren" in the iOS settings everything simply stands there.

extension View {
    /// Cards come in from below, one after the other, and tilt away at the edges while scrolling.
    func entrance() -> some View { modifier(Entrance()) }
    /// Columns rise from the ground.
    func rise() -> some View { modifier(Growing(sweep: false)) }
    /// A curve is drawn from left to right.
    func sweep() -> some View { modifier(Growing(sweep: true)) }
}

private struct Entrance: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = false

    func body(content: Content) -> some View {
        let here = shown || still
        content
            .opacity(here ? 1 : 0)
            .scaleEffect(here ? 1 : 0.92)
            .offset(y: here ? 0 : 44)
            .background {
                GeometryReader { geo in
                    Color.clear
                        .onAppear {
                            let top = max(0, geo.frame(in: .global).minY)
                            withAnimation(.spring(duration: 0.65, bounce: 0.24).delay(min(0.45, top / 1500))) { shown = true }
                        }
                        .onDisappear { shown = false }
                }
            }
            .scrollTransition(.interactive.threshold(.visible(0.1))) { [still] view, phase in
                view
                    .opacity(phase.isIdentity || still ? 1 : 0.3)
                    .scaleEffect(phase.isIdentity || still ? 1 : 0.93)
                    .rotation3DEffect(.degrees(still ? 0 : phase.value * 9), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
            }
    }
}

private struct Growing: ViewModifier {
    let sweep: Bool
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var share = 0.0

    func body(content: Content) -> some View {
        let now = still ? 1 : share
        content
            .chartPlotStyle { plot in
                plot
                    .scaleEffect(x: 1, y: sweep ? 1 : max(0.001, now), anchor: .bottom)
                    .mask(alignment: .topLeading) {
                        GeometryReader { geo in
                            Rectangle()
                                .frame(width: (geo.size.width + 24) * (sweep ? now : 1), height: geo.size.height + 24)
                                .offset(x: -12, y: -12)
                        }
                    }
            }
            .onAppear { withAnimation(sweep ? .easeInOut(duration: 1.1).delay(0.15) : .spring(duration: 0.85, bounce: 0.2).delay(0.15)) { share = 1 } }
            .onDisappear { share = 0 }
    }
}

/// A text with a number in it: counts up when it appears, rolls when it changes.
struct Value: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var share = 0.0

    init(_ text: String) { self.text = text }

    var body: some View {
        Counting(share: still ? 1 : share, text: text)
            .animation(.snappy(duration: 0.5), value: text)
            .onAppear { withAnimation(.easeOut(duration: 1)) { share = 1 } }
            .onDisappear { share = 0 }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
            .accessibilityAddTraits(.isStaticText)
    }
}

private struct Counting: View, Animatable {
    var share: Double
    let text: String

    var animatableData: Double {
        get { share }
        set { share = newValue }
    }

    var body: some View {
        Text(Counting.part(text, share)).contentTransition(share >= 1 ? .numericText() : .identity)
    }

    /// "12.345,6 kWh" at a half → "6.172,8 kWh"; texts that are no plain number stay as they are
    static func part(_ text: String, _ share: Double) -> String {
        guard share < 1, !text.contains(":"), let range = text.range(of: #"\d[\d.]*(,\d+)?"#, options: .regularExpression) else { return text }
        let number = String(text[range])
        let pieces = number.split(separator: ",")
        let digits = pieces.count == 2 ? pieces[1].count : 0
        let plain = number.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        guard let value = Double(plain), Fmt.num(value, digits) == number else { return text }
        return text.replacingCharacters(in: range, with: Fmt.num(value * max(0, share), digits))
    }
}

/// Buttons give way under the finger.
struct Squish: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .brightness(configuration.isPressed ? 0.06 : 0)
            .animation(.spring(duration: 0.3, bounce: 0.5), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, now in now }
    }
}

struct BigButton: View {
    let title: String
    var busy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                if busy { ProgressView().tint(Ink.night) }
                Text(title).font(.system(size: 17, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(Ink.night).frame(maxWidth: .infinity, minHeight: 50)
            .background(LinearGradient(colors: [Ink.battery, Ink.car], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(Squish())
        .disabled(busy)
    }
}

/// Opens a page out of the card that was tapped (iOS 18 and later).
extension View {
    @ViewBuilder func zoomSource(_ id: String, _ space: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) { matchedTransitionSource(id: id, in: space) } else { self }
    }

    @ViewBuilder func zoomTarget(_ id: String, _ space: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) { navigationTransition(.zoom(sourceID: id, in: space)) } else { self }
    }
}
