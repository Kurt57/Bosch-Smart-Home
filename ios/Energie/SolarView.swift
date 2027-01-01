import SwiftUI

/// The PV system: now, the day, weeks and months, and everything the inverter says.
struct SolarView: View {
    @EnvironmentObject private var store: EnergyStore
    @State private var day: String?            // nil = today
    @State private var span = 30
    private let paths = ["fronius", "tv", "tv/tech", "pv?days=1"]

    private var live: J { store("fronius").live }
    private var tech: J { store("tv/tech").pv }
    private var dayPath: String { day.map { "pv?days=1&day=\($0)" } ?? "pv?days=1" }
    private var spanPath: String { "pv?days=\(span)" }

    var body: some View {
        Page("Solar", sub: tech.model.string, tint: Ink.sun, second: Ink.battery, paths: paths + [spanPath]) {
            if live.pv_w.exists || tech.exists {
                SunGauge(watts: live.pv_w.double ?? 0, peak: store("fronius").identity.pv_power_w.double, state: tech.state.string)
                let tiles = tech.tiles.array.filter { $0.id.string != "pv" }.compactMap { Fact($0) }
                if !tiles.isEmpty { FactGrid(facts: tiles, columns: 3) }
                dayCard
                ForecastCard(days: store("tv").weather.days.array, note: store("tv").weather.tip.string)
                spanCard
                strings
                details("Akku", "battery.100", Ink.battery, tech.battery)
                phases
                details("Wechselrichter", "cpu", Ink.grid, tech.inverter)
            } else {
                EmptyCard(icon: "sun.max", text: "Die PV-Anlage ist noch nicht mit der Bridge verbunden.", loading: !store.asked.contains("fronius"))
            }
        }
        .polling(["fronius"], every: 10)
        .polling(["tv", "tv/tech"], every: 30)
        .polling(["pv?days=1"], every: 120)
        .polling([dayPath, spanPath], every: 600)
    }

    private func move(_ step: Int) {
        let today = Fmt.key(Date())
        guard let from = Fmt.day(day ?? today), let to = Fmt.calendar.date(byAdding: .day, value: step, to: from) else { return }
        let key = Fmt.key(to)
        day = key >= today ? nil : key
    }

    private var dayCard: some View {
        let answer = store(dayPath)
        let values = answer.daily.array.last ?? answer.today
        let first = answer.since.date ?? store("pv?days=1").since.date
        let shown = day ?? Fmt.key(Date())
        let title = Fmt.day(shown).map { Fmt.text($0, "EEEE, d. MMMM") } ?? shown
        return Card {
            Pager(title: day == nil ? "Heute" : title, sub: day == nil ? title : nil,
                  back: first.map { shown > Fmt.key($0) } ?? true ? { move(-1) } : nil, forward: day == nil ? nil : { move(1) })
            if answer.exists {
                PowerDayChart(series: answer.series.array).id(dayPath)
                FactGrid(facts: dayFacts(values), columns: 3)
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 200)
            }
        }
    }

    private func dayFacts(_ d: J) -> [Fact] {
        var out: [Fact] = []
        if let v = d.pv_kwh.double { out.append(Fact("Erzeugt", Fmt.kwh(v), d.peak_pv_w.double.map { "Spitze \(Fmt.watts($0))" }, tone: Ink.sun)) }
        if let v = d.load_kwh.double { out.append(Fact("Verbraucht", Fmt.kwh(v))) }
        if let v = d.saved_eur.double { out.append(Fact("Gespart", Fmt.euro(v), tone: Ink.battery)) }
        if let v = d.autarky.double { out.append(Fact("Autarkie", Fmt.percent(v), "ohne Netz")) }
        if let v = d.self_rate.double { out.append(Fact("Eigenanteil", Fmt.percent(v), "selbst genutzt")) }
        if let v = d.hp_sun_kwh.double { out.append(Fact("Für die Wärme", Fmt.kwh(v), "Sonne → Pumpe", tone: Ink.heat)) }
        if let v = d.imp_kwh.double { out.append(Fact("Netzbezug", Fmt.kwh(v), tone: Ink.grid)) }
        if let v = d.exp_kwh.double { out.append(Fact("Eingespeist", Fmt.kwh(v))) }
        if let v = d.ch_kwh.double { out.append(Fact("Akku geladen", Fmt.kwh(v), d.dis_kwh.double.map { "entladen \(Fmt.num($0, 1))" })) }
        return out
    }

    private static func sources(_ row: J) -> [Double] {
        let load = row.load_kwh.double ?? 0, grid = min(load, row.imp_kwh.double ?? 0)
        let battery = min(load - grid, row.dis_kwh.double ?? 0)
        return [max(0, load - grid - battery), battery, grid]
    }

    private static func uses(_ row: J) -> [Double] {
        let made = row.pv_kwh.double ?? 0, out = min(made, row.exp_kwh.double ?? 0)
        return [made - out, out]
    }

    private func columns(_ answer: J, _ values: (J) -> [Double]) -> [StackChart.Column] {
        let months = span > 60
        let rows = months ? answer.monthly.array : answer.daily.array
        var out: [StackChart.Column] = []
        for (index, row) in rows.enumerated() {
            let date = Fmt.day((months ? row.month.string : row.day.string) ?? "") ?? Date()
            out.append(StackChart.Column(id: index, short: Fmt.text(date, months ? "MMM" : span == 7 ? "EEEEEE" : "d."),
                                         long: Fmt.text(date, months ? "MMMM yyyy" : "EEE, d. MMM"), values: values(row), faded: index == rows.count - 1))
        }
        return out
    }

    private var spanCard: some View {
        let answer = store(spanPath)
        let sum = answer.totals
        return Card("Verlauf", icon: "chart.bar.fill", tint: Ink.sun) {
            Chips(options: [(7, "7 Tage"), (30, "30 Tage"), (400, "Monate")], selection: $span, tint: Ink.sun)
            if answer.exists {
                Text("Woher der Strom kam").font(.caption.weight(.semibold)).foregroundStyle(Ink.text2)
                StackChart(parts: [.init(name: "Sonne", color: Ink.sunFill), .init(name: "Akku", color: Ink.batteryFill), .init(name: "Netz", color: Ink.gridFill)],
                           columns: columns(answer, SolarView.sources)).id("use\(span)")
                Text("Was mit der Sonne geschah").font(.caption.weight(.semibold)).foregroundStyle(Ink.text2).padding(.top, 4)
                StackChart(parts: [.init(name: "selbst genutzt", color: Ink.sunFill), .init(name: "eingespeist", color: Ink.gridFill)],
                           columns: columns(answer, SolarView.uses), height: 140).id("sun\(span)")
                FactGrid(facts: dayFacts(sum), columns: 3)
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 200)
            }
        }
    }

    @ViewBuilder private var strings: some View {
        let list = tech.strings.array
        if !list.isEmpty {
            Card("Module", icon: "square.grid.3x3.fill", tint: Ink.sun) {
                ForEach(Array(list.enumerated()), id: \.offset) { _, item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(item.label.string ?? "").font(.subheadline.weight(.medium))
                            Spacer()
                            Text(item.value.string ?? "–").number(17)
                        }
                        Bar(share: item.frac.double ?? 0, color: Ink.sun)
                        if let sub = item.sub.string { Text(sub).font(.caption2).foregroundStyle(Ink.text2) }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    @ViewBuilder private var phases: some View {
        let list = store("fronius").details.meters.array.first?.phases.array ?? []
        if list.count > 1 {
            Card("Netzphasen", icon: "waveform.path", tint: Ink.grid, trailing: store("fronius").details.meters.array.first?.freq_hz.double.map { Fmt.num($0, 2) + " Hz" }) {
                HStack(spacing: 10) {
                    ForEach(Array(list.enumerated()), id: \.offset) { index, phase in
                        let watts = phase.p_w.double ?? 0
                        VStack(spacing: 4) {
                            Text("L\(phase.n.int ?? index + 1)").font(.caption.weight(.bold)).foregroundStyle(Ink.grid)
                            Text(Fmt.watts(watts)).number(17).lineLimit(1).minimumScaleFactor(0.6)
                            Text(phase.u_v.double.map { Fmt.num($0, 0) + " V" } ?? "–").font(.caption2).foregroundStyle(Ink.text2)
                            Text(phase.i_a.double.map { Fmt.num($0, 1) + " A" } ?? "–").font(.caption2).foregroundStyle(Ink.text2)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .accessibilityElement(children: .combine)
                    }
                }
                Text("Plus = Bezug aus dem Netz, Minus = Einspeisung.").font(.caption2).foregroundStyle(Ink.text2)
            }
        }
    }

    @ViewBuilder private func details(_ title: String, _ icon: String, _ tint: Color, _ list: J) -> some View {
        let facts = list.array.compactMap { Fact($0) }
        if !facts.isEmpty { Card(title, icon: icon, tint: tint) { FactRows(facts: facts) } }
    }
}

/// The big dial: what the roof delivers against what it could.
private struct SunGauge: View {
    let watts: Double
    let peak: Double?
    let state: String?

    private var share: Double { peak.map { $0 > 0 ? min(1, watts / $0) : 0 } ?? 0 }
    private let sweep = 0.72
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        ZStack {
            if watts > 30 { rays }
            arc(1).stroke(.white.opacity(0.08), style: StrokeStyle(lineWidth: 18, lineCap: .round)).padding(12)
            arc(shown || still ? max(0.001, share) : 0.001)
                .stroke(LinearGradient(colors: [Ink.heat, Ink.sun, Color(hex: 0xFFE9A8)], startPoint: .leading, endPoint: .trailing), style: StrokeStyle(lineWidth: 18, lineCap: .round))
                .padding(12)
                .shadow(color: Ink.sun.opacity(0.6 * min(1, share * 3)), radius: 18)
                .opacity(watts > 1 ? 1 : 0)
            VStack(spacing: 2) {
                Image(systemName: watts > 1 ? "sun.max.fill" : "moon.stars.fill").font(.system(size: 28)).foregroundStyle(watts > 1 ? Ink.sun : Ink.water)
                    .symbolEffect(.pulse, options: .repeating, isActive: watts > 100)
                Value(Fmt.watts(watts)).number(50, .bold).lineLimit(1).minimumScaleFactor(0.6)
                if let peak, peak > 0 { Text("\(Fmt.percent(share)) von \(Fmt.num(peak / 1000, 1)) kWp").font(.subheadline).foregroundStyle(Ink.text2) }
                if let state { Text(state).font(.caption).foregroundStyle(Ink.text2) }
            }
            .padding(.horizontal, 40)
        }
        .frame(width: 250, height: 250)
        .padding(.top, 6)
        .padding(.bottom, -26)
        .animation(.smooth(duration: 0.9), value: watts)
        .onAppear { withAnimation(.smooth(duration: 1.3).delay(0.1)) { shown = true } }
        .onDisappear { shown = false }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Die Sonne liefert \(Fmt.watts(watts))")
    }

    /// light around the dial: the more sun, the longer and brighter
    private var rays: some View {
        TimelineView(.animation(minimumInterval: 1 / 40, paused: still)) { time in
            Canvas { context, size in
                let now = time.date.timeIntervalSinceReferenceDate
                let middle = CGPoint(x: size.width / 2, y: size.height / 2)
                let inner: Double = 82
                for index in 0 ..< 48 {
                    let angle: Double = Double(index) / 48 * 2 * Double.pi + now * 0.05
                    let wave: Double = 0.5 + 0.5 * Foundation.sin(now * 1.6 + Double(index) * 1.9)
                    let reach: Double = inner + 5 + (6 + 16 * share) * wave
                    var ray = Path()
                    ray.move(to: CGPoint(x: Double(middle.x) + Foundation.cos(angle) * inner, y: Double(middle.y) + Foundation.sin(angle) * inner))
                    ray.addLine(to: CGPoint(x: Double(middle.x) + Foundation.cos(angle) * reach, y: Double(middle.y) + Foundation.sin(angle) * reach))
                    context.stroke(ray, with: .color(Ink.sun.opacity((0.12 + 0.5 * share) * (0.35 + 0.65 * wave))), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                }
            }
        }
        .opacity(shown || still ? 1 : 0)
        .accessibilityHidden(true)
    }

    private func arc(_ part: Double) -> some Shape {
        Circle().trim(from: 0, to: sweep * part).rotation(.degrees(90 + 360 * (1 - sweep) / 2))
    }
}
