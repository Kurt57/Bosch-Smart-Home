import Charts
import SwiftUI

/// "Geht die Rechnung auf?" – the electric car against the old one: what was
/// forecast before the purchase, next to what really happened. The bridge does
/// the sums (/api/ev/bilanz); receipts are entered in the web app.
struct BalanceCard: View {
    let data: J
    @State private var running = false
    @State private var far = false

    private var key: String { running ? "run" : "all" }
    private var say: J { running ? data.say_run : data }

    private var tone: Color {
        switch say.mood.string {
        case "good": return Ink.battery
        case "bad": return Ink.heat
        default: return .white
        }
    }

    private var mark: String {
        switch say.mood.string {
        case "good": return "checkmark.seal.fill"
        case "bad": return "exclamationmark.triangle.fill"
        case "early": return "leaf.fill"
        default: return "hand.thumbsup.fill"
        }
    }

    static func signed(_ value: Double) -> String {
        let text = Fmt.num(abs(value), 0) + " €"
        if text == "0 €" { return text }
        return (value < 0 ? "−" : "+") + text
    }

    var body: some View {
        if data.ready.flag {
            Card("Geht die Rechnung auf?", icon: "flag.checkered", tint: Ink.car, trailing: data.sample.flag ? "Beispiel" : nil) {
                verdict
                FactGrid(facts: facts, columns: 2)
                Picker("Was zählt", selection: $running) {
                    Text("Alles zusammen").tag(false)
                    Text("Laufende Kosten").tag(true)
                }
                .pickerStyle(.segmented)
                BalanceChart(data: data, key: key, far: far)
                Picker("Zeitraum", selection: $far) {
                    Text("Bisher").tag(false)
                    Text("\(Fmt.num((data.months_total.double ?? 60) / 12, 0)) Jahre").tag(true)
                }
                .pickerStyle(.segmented)
                if let end { Text(end).font(.caption).foregroundStyle(Ink.text2).fixedSize(horizontal: false, vertical: true) }
                reasons
                ForEach(data.hints.array.compactMap { $0.string }, id: \.self) { hint in
                    Label(hint, systemImage: "pencil.circle").font(.caption).foregroundStyle(Ink.sun).fixedSize(horizontal: false, vertical: true)
                }
                Text("Belege, Versicherung und Preise trägst du in der Web-App ein: PV → E-Auto. Ohne Gewähr.").font(.caption2).foregroundStyle(Ink.text2)
            }
            .animation(.snappy, value: running)
            .animation(.snappy, value: far)
        }
    }

    private var verdict: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: mark).font(.system(size: 24)).foregroundStyle(tone)
            VStack(alignment: .leading, spacing: 3) {
                Text(say.head.string ?? "").font(.system(size: 18, weight: .semibold, design: .rounded))
                Text(say.text.string ?? "").font(.subheadline).foregroundStyle(Ink.text2).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var facts: [Fact] {
        let real = data.real[key].double ?? 0
        let want = data.want[key].double ?? 0
        var out = [Fact("Vorteil bisher", Self.signed(real), "wirklich", tone: Ink.car), Fact("Erwartet", Self.signed(want), "bis heute")]
        if let fuel = data.per100.fuel.double { out.append(Fact("Sprit je 100 km", Fmt.euro(fuel), "hätte das alte Auto gekostet")) }
        if let power = data.per100.el.double { out.append(Fact("Strom je 100 km", Fmt.euro(power), data.per100.kwh.double.map { Fmt.num($0, 1) + " kWh" }, tone: Ink.battery)) }
        return out
    }

    private var end: String? {
        guard let plan = data.end.plan[key].double else { return nil }
        let years = Fmt.num((data.months_total.double ?? 60) / 12, 0)
        var text = "Nach \(years) Jahren: vorhergesagt \(Self.signed(plan))"
        if let now = data.end.proj[key].double { text += ", so wie es läuft \(Self.signed(now))" }
        return text + "."
    }

    @ViewBuilder private var reasons: some View {
        let list = data.reasons.array.filter { !running || $0.id.string != "deal" }
        if !list.isEmpty {
            let most = list.compactMap { $0.eur.double.map { abs($0) } }.max() ?? 1
            Text("Warum anders als vorhergesagt?").font(.caption.weight(.semibold)).foregroundStyle(Ink.text2).padding(.top, 4)
            ForEach(Array(list.enumerated()), id: \.offset) { _, reason in
                ReasonRow(reason: reason, most: most)
            }
        }
    }
}

private struct ReasonRow: View {
    let reason: J
    let most: Double

    private var euro: Double { reason.eur.double ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(reason.icon.string ?? "") \(reason.label.string ?? "")").font(.subheadline)
                Spacer(minLength: 8)
                Text(BalanceCard.signed(euro)).number(15)
            }
            // from the middle: right saves, left costs
            GeometryReader { space in
                let half = space.size.width / 2
                let wide = max(2, half * abs(euro) / max(1, most))
                Capsule().fill(Ink.line).frame(height: 1).offset(y: 3)
                RoundedRectangle(cornerRadius: 3).fill(euro < 0 ? Ink.heat : Ink.battery)
                    .frame(width: wide, height: 7)
                    .offset(x: euro < 0 ? half - wide : half)
            }
            .frame(height: 7)
            if let note = reason.note.string { Text(note).font(.caption2).foregroundStyle(Ink.text2) }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct BalanceChart: View {
    let data: J
    let key: String
    let far: Bool
    @State private var touched: Double?

    private struct Spot: Identifiable {
        let id: Int
        let x: Double
        let y: Double
    }

    private var now: Double { data.x.double ?? 1 }
    private var months: Double { data.months_total.double ?? 60 }
    private var last: Double { far ? months : min(months, max(1, now * 1.15)) }

    private var plan: [Spot] {
        cut(data.plan[key].array.enumerated().map { Spot(id: $0.offset, x: Double($0.offset), y: $0.element.double ?? 0) })
    }

    private var real: [Spot] {
        cut(data.pts.array.enumerated().map { Spot(id: $0.offset, x: $0.element.x.double ?? 0, y: $0.element[key].double ?? 0) })
    }

    private var ahead: [Spot] {
        guard far else { return [] }
        return data.proj[key].array.enumerated().compactMap { item in
            let pair = item.element.array
            guard pair.count == 2, let x = pair[0].double, let y = pair[1].double else { return nil }
            return Spot(id: item.offset, x: x, y: y)
        }
    }

    /// up to the right edge, with a point exactly there
    private func cut(_ spots: [Spot]) -> [Spot] {
        var out = spots.filter { $0.x <= last }
        if let edge = out.last, edge.x < last, let y = value(spots, last) { out.append(Spot(id: spots.count, x: last, y: y)) }
        return out
    }

    private func value(_ spots: [Spot], _ x: Double) -> Double? {
        guard let first = spots.first, let end = spots.last, x >= first.x - 0.001, x <= end.x + 0.001 else { return nil }
        guard let next = spots.firstIndex(where: { $0.x >= x }), next > 0 else { return x <= first.x ? first.y : end.y }
        let a = spots[next - 1], b = spots[next]
        let share = b.x > a.x ? (x - a.x) / (b.x - a.x) : 0
        return a.y + (b.y - a.y) * share
    }

    private func day(_ x: Double) -> Date {
        let start = Fmt.day(data.start.string ?? "") ?? Date()
        return start.addingTimeInterval(x * 30.4375 * 86_400)
    }

    private var readout: Readout {
        guard let touched else {
            return Readout(title: "Vorteil in €", values: [("wirklich", "wirklich", Ink.car), ("vorhergesagt", "vorhergesagt", Ink.neutral)])
        }
        let x = min(max(0, touched), last)
        var values: [(String, String, Color)] = []
        if let y = value(real, x) ?? value(ahead, x) { values.append((x <= now ? "wirklich" : "wenn es so weitergeht", BalanceCard.signed(y), Ink.car)) }
        if let y = value(plan, x) { values.append(("vorhergesagt", BalanceCard.signed(y), Ink.neutral)) }
        return Readout(title: Fmt.text(day(x), "d. MMM yy"), values: values)
    }

    private var xAxis: some AxisContent {
        AxisMarks(values: [0, last / 3, last * 2 / 3]) { mark in
            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6)).foregroundStyle(Color.white.opacity(0.06))
            AxisValueLabel(anchor: .topLeading) {
                if let x = mark.as(Double.self) {
                    Text(Fmt.text(day(x), far ? "MMM yy" : "d. MMM")).font(.caption2).foregroundStyle(Ink.text2)
                }
            }
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            readout
            Chart {
                RuleMark(y: .value("€", 0)).foregroundStyle(Color.white.opacity(0.35)).lineStyle(StrokeStyle(lineWidth: 1))
                ForEach(plan) { spot in
                    LineMark(x: .value("Monat", spot.x), y: .value("€", spot.y), series: .value("Reihe", "vorhergesagt"))
                        .foregroundStyle(Ink.neutral).lineStyle(StrokeStyle(lineWidth: 2, dash: [7, 4]))
                }
                ForEach(ahead) { spot in
                    LineMark(x: .value("Monat", spot.x), y: .value("€", spot.y), series: .value("Reihe", "weiter"))
                        .foregroundStyle(Ink.car).lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2, 5]))
                }
                ForEach(real) { spot in
                    LineMark(x: .value("Monat", spot.x), y: .value("€", spot.y), series: .value("Reihe", "wirklich"))
                        .foregroundStyle(Ink.car).lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                }
                if let end = real.last {
                    PointMark(x: .value("Monat", end.x), y: .value("€", end.y)).foregroundStyle(Ink.car).symbolSize(70)
                }
                if let touched { RuleMark(x: .value("Monat", min(max(0, touched), last))).foregroundStyle(Color.white.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1)) }
            }
            .chartXScale(domain: 0 ... last)
            .chartXSelection(value: $touched)
            .calmAxes(unit: "€", x: xAxis)
            .sweep()
            .frame(height: 200)
            .accessibilityLabel("Vorteil des E-Autos in Euro seit der Übernahme, wirklich und vorhergesagt")
        }
        .sensoryFeedback(.selection, trigger: touched.map { Int($0 * 2) })
    }
}
