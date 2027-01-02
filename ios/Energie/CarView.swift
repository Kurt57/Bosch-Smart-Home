import Charts
import SwiftUI

/// The electric car: charge and range, when to charge, what it costs, where the
/// electricity came from.
struct CarView: View {
    @EnvironmentObject private var store: EnergyStore
    private let paths = ["bmw", "car/plan", "ext?days=90", "spot", "savings", "ev/bilanz"]

    private var car: J { store("bmw").latest }
    private var plan: J { store("car/plan") }
    private var box: J { store("ext?days=90") }

    private var boxPower: Double? {
        guard let at = box.now.ts.date, Date().timeIntervalSince(at) < 900 else { return nil }
        return box.now.wb_w.double
    }

    private var soc: Double? { car.soc.double ?? plan.soc.double ?? box.now.soc.double }

    var body: some View {
        Page("Auto", sub: subtitle, tint: Ink.car, second: Ink.battery, paths: paths) {
            if let soc {
                CarHero(soc: soc, target: plan.settings.target.double, charging: car.charging.flag || (boxPower ?? 0) > 50,
                        power: boxPower, range: plan.range_now.double ?? car.range_km.double, carRange: car.range_km.double, state: state)
                advice
                BalanceCard(data: store("ev/bilanz"))
                if !facts.isEmpty { FactGrid(facts: facts, columns: 3) }
                outlook
                SpotCard(spot: store("spot"), cheap: plan.cheap)
                driving
                cost
                charging
                health
                saved
            } else {
                EmptyCard(icon: "car", text: "Noch kein Auto verbunden. Das richtest du in der Web-App ein: Setup → BMW CarData oder Home Assistant.", loading: !store.asked.contains("bmw"))
            }
        }
        .polling(["bmw", "car/plan"], every: 60)
        .polling(["ext?days=90"], every: 30)
        .polling(["spot", "savings", "ev/bilanz"], every: 600)
    }

    private var subtitle: String? { car.ts.date.map { "Stand \(Fmt.ago($0))" } }

    private var state: String {
        if car.charging.flag || (boxPower ?? 0) > 50 { return boxPower.map { "lädt mit \(Fmt.watts($0))" } ?? "lädt" }
        if car.extra.moving.flag { return "fährt" }
        let place = car.at_home.exists ? (car.at_home.flag ? "zu Hause" : "unterwegs") : nil
        let plug = car.plugged.exists ? (car.plugged.flag ? "angesteckt" : "nicht angesteckt") : nil
        return [place, plug].compactMap { $0 }.joined(separator: " · ")
    }

    private var facts: [Fact] {
        var out: [Fact] = []
        if let v = car.odo_km.double { out.append(Fact("Kilometerstand", Fmt.num(v, 0) + " km")) }
        if let v = store("bmw").km_per_year.double { out.append(Fact("Im Jahr", "≈ " + Fmt.num((v / 100).rounded() * 100, 0) + " km")) }
        if car.extra.locked.exists { out.append(Fact("Türen", car.extra.locked.flag ? "verriegelt" : "offen", tone: car.extra.locked.flag ? .white : Ink.sun)) }
        if let v = plan.consumption.now.double ?? plan.consumption.kwh100.double { out.append(Fact("Verbrauch", Fmt.num(v, 1), "kWh je 100 km")) }
        if let v = plan.cost.eur100.double { out.append(Fact("Kosten", Fmt.euro(v), "Strom je 100 km")) }
        if let v = plan.need_kwh.double { out.append(Fact("Bis zum Ziel", Fmt.kwh(v), plan.settings.target.double.map { "auf \(Fmt.num($0, 0)) %" })) }
        return out
    }

    @ViewBuilder private var advice: some View {
        if let title = plan.advice.title.string {
            HStack(alignment: .top, spacing: 14) {
                Text(plan.advice.icon.string ?? "🔌").font(.system(size: 30))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 18, weight: .semibold, design: .rounded))
                    if let text = plan.advice.text.string { Text(text).font(.subheadline).foregroundStyle(Ink.text2).fixedSize(horizontal: false, vertical: true) }
                }
                Spacer(minLength: 0)
            }
            .padding(18)
            .glass(tint: Ink.car)
            .entrance()
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder private var outlook: some View {
        let sun = plan.sun.array, days = plan.outlook.days.array
        if !days.isEmpty || !sun.isEmpty {
            Card("Die nächsten Tage", icon: "calendar.badge.clock", tint: Ink.car) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    let light = sun.first { $0.day.string == day.day.string }
                    HStack(spacing: 12) {
                        Text(day.label.string ?? "").font(.subheadline.weight(.medium)).frame(width: 62, alignment: .leading)
                        VStack(alignment: .leading, spacing: 3) {
                            Bar(share: (day.soc.double ?? 0) / 100, color: day.ok.flag ? Ink.battery : Ink.bad)
                            Text(dayText(day, light)).font(.caption2).foregroundStyle(Ink.text2).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        Text(day.soc.double.map { Fmt.num($0, 0) + " %" } ?? "–").number(16).frame(width: 54, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
                if let fail = plan.outlook.fail.string { Text(fail).font(.caption).foregroundStyle(Ink.sun) }
                Text("Ladestand am Abend, wenn du nicht lädst – aus deinen üblichen Strecken und Terminen geschätzt.").font(.caption2).foregroundStyle(Ink.text2)
            }
        }
    }

    private func dayText(_ day: J, _ sun: J?) -> String {
        var out: [String] = []
        if let km = day.km.double, km > 0 { out.append("≈ \(Fmt.num(km, 0)) km") }
        if let temperature = day.temp.double { out.append("\(Fmt.num(temperature, 0))°") }
        if let spare = sun?.sun_kwh.double, spare > 0.05 {
            let hours = [sun?.from.date, sun?.to.date].compactMap { $0 }.map { Fmt.time($0) }.joined(separator: "–")
            out.append("☀️ \(Fmt.kwh(spare)) übrig" + (hours.isEmpty ? "" : " (\(hours))"))
        }
        return out.isEmpty ? "keine Fahrt erwartet" : out.joined(separator: " · ")
    }

    @ViewBuilder private var driving: some View {
        let days = store("bmw").daily_km.array
        let rows = store("bmw").rows.array
        if days.count > 2 || rows.count > 10 {
            Card("Fahren", icon: "road.lanes", tint: Ink.car, trailing: store("bmw").km.double.map { Fmt.num($0, 0) + " km in 30 Tagen" }) {
                if days.count > 2 {
                    StackChart(parts: [.init(name: "km am Tag", color: Ink.waterFill)], columns: days.enumerated().map { index, day in
                        let date = Fmt.day(day.day.string ?? "") ?? Date()
                        return StackChart.Column(id: index, short: Fmt.text(date, "d."), long: Fmt.text(date, "EEE, d. MMM"), values: [day.km.double ?? 0])
                    }, unit: "km", height: 130)
                }
                if rows.count > 10 {
                    Text("Ladestand").font(.caption.weight(.semibold)).foregroundStyle(Ink.text2).padding(.top, 4)
                    SocChart(rows: rows)
                }
            }
        }
        let bins = plan.consumption.bins.array
        if !bins.isEmpty {
            let most = bins.compactMap { $0.kwh100.double }.max() ?? 1
            Card("Verbrauch nach Temperatur", icon: "thermometer.medium", tint: Ink.water, trailing: "kWh je 100 km") {
                ForEach(Array(bins.enumerated()), id: \.offset) { _, bin in
                    HStack(spacing: 12) {
                        Text(bin.label.string ?? "").font(.subheadline).frame(width: 64, alignment: .leading)
                        Bar(share: (bin.kwh100.double ?? 0) / most, color: Ink.water, height: 10)
                        Text(bin.kwh100.double.map { Fmt.num($0, 1) } ?? "–").number(15).frame(width: 46, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    @ViewBuilder private var cost: some View {
        let c = plan.cost
        if c.eur100.exists {
            Card("Was 100 km kosten", icon: "eurosign.circle", tint: Ink.battery) {
                FactGrid(facts: [
                    Fact("Dein Mix", c.eur100.double.map { Fmt.euro($0) } ?? "–", c.pv_share.double.map { "\(Fmt.percent($0)) Sonne" }, tone: Ink.battery),
                    Fact("Nur Sonne", c.eur100_pv.double.map { Fmt.euro($0) } ?? "–", tone: Ink.sun),
                    Fact("Nur Netz", c.eur100_grid.double.map { Fmt.euro($0) } ?? "–", tone: Ink.grid)
                ], columns: 3)
                FactRows(facts: [
                    c.home_kwh.double.map { Fact("Zu Hause geladen", Fmt.kwh($0), c.pv_kwh.double.map { "davon Sonne \(Fmt.kwh($0))" }) },
                    c.away_kwh.double.map { Fact("Unterwegs geladen", Fmt.kwh($0)) },
                    c.ct_kwh.double.map { Fact("Preis im Mittel", Fmt.num($0, 1) + " ct/kWh") },
                    c.wall100.double.map { Fact("Ab Steckdose", Fmt.num($0, 1) + " kWh", "je 100 km, mit Ladeverlust") }
                ].compactMap { $0 })
            }
        }
    }

    @ViewBuilder private var charging: some View {
        let months = box.months.array.filter { ($0.kwh.double ?? 0) > 0 }
        let sessions = Array(box.sessions.array.sorted { ($0.start.double ?? 0) > ($1.start.double ?? 0) }.prefix(6))
        if !months.isEmpty || !sessions.isEmpty {
            Card("Laden an der Wallbox", icon: "ev.charger.fill", tint: Ink.battery, trailing: box.year_kwh.double.map { "≈ \(Fmt.num($0, 0)) kWh/Jahr" }) {
                if !months.isEmpty {
                    StackChart(parts: [.init(name: "Sonne", color: Ink.sunFill), .init(name: "Netz", color: Ink.gridFill), .init(name: "unbekannt", color: Ink.neutral)],
                               columns: months.enumerated().map { index, month in
                                   let date = Fmt.day(month.m.string ?? "") ?? Date()
                                   return StackChart.Column(id: index, short: Fmt.text(date, "MMM"), long: Fmt.text(date, "MMMM yyyy"),
                                                            values: [month.pv.double ?? 0, month.grid.double ?? 0, month.unk.double ?? 0])
                               }, height: 130)
                }
                ForEach(Array(sessions.enumerated()), id: \.offset) { index, item in
                    if index > 0 { Divider().overlay(Ink.line) }
                    SessionRow(item: item)
                }
            }
        }
    }

    @ViewBuilder private var health: some View {
        let months = plan.health.months.array
        if plan.health.soh.exists || months.count > 1 {
            Card("Gesundheit des Akkus", icon: "heart.fill", tint: Ink.bad) {
                HStack(spacing: 18) {
                    if let soh = plan.health.soh.double {
                        ZStack {
                            Ring(share: soh / 100, color: Ink.battery, width: 9)
                            Text(Fmt.num(soh, 0) + " %").number(19, .bold)
                        }
                        .frame(width: 88, height: 88)
                    }
                    FactRows(facts: [
                        (months.last?.kwh.double ?? plan.cap.double).map { Fact("Nutzbar", Fmt.kwh($0)) },
                        plan.health.change_pct.double.map { Fact("Veränderung", Fmt.num($0, 1) + " %", months.first?.m.string.flatMap { Fmt.day($0) }.map { "seit \(Fmt.text($0, "MMMM yyyy"))" }) }
                    ].compactMap { $0 })
                }
                if months.count > 2 {
                    LineChart(points: months.enumerated().map { index, month in
                        let date = Fmt.day(month.m.string ?? "") ?? Date()
                        return LineChart.Point(id: index, short: Fmt.text(date, "MMM"), long: Fmt.text(date, "MMMM yyyy"), value: month.kwh.double)
                    }, color: Ink.battery, unit: "kWh", height: 110)
                }
            }
        }
    }

    @ViewBuilder private var saved: some View {
        if let item = store("savings").items.array.first(where: { $0.id.string == "car" }) {
            Card("Gespart gegenüber dem Verbrenner", icon: "fuelpump.slash.fill", tint: Ink.battery) {
                FactGrid(facts: [Fact("Insgesamt", item.total_txt.string ?? "–", item.since.string, tone: Ink.battery), Fact("Heute", item.today_txt.string ?? "–")])
                ForEach(item.lines.array.compactMap { $0.string }, id: \.self) { line in
                    Text(line).font(.caption).foregroundStyle(Ink.text2).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct SessionRow: View {
    let item: J

    private var when: String {
        guard let start = item.start.date else { return "–" }
        return Fmt.text(start, "EEE, d. MMM · HH:mm") + (item.end.date.map { "–" + Fmt.time($0) } ?? "")
    }

    private var what: String {
        var out: [String] = []
        if let a = item.soc0.double, let b = item.soc1.double { out.append("\(Fmt.num(a, 0)) → \(Fmt.num(b, 0)) %") }
        if let kw = item.max_kw.double { out.append("bis \(Fmt.num(kw, 1)) kW") }
        if let pv = item.pv.double, let all = item.kwh.double, all > 0 { out.append("\(Fmt.percent(pv / all)) Sonne") }
        return out.joined(separator: " · ")
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(when).font(.subheadline)
                Text(what).font(.caption2).foregroundStyle(Ink.text2)
            }
            Spacer()
            Text(item.kwh.double.map { Fmt.kwh($0) } ?? "–").number(16)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - The car itself

private struct CarHero: View {
    let soc: Double
    let target: Double?
    let charging: Bool
    let power: Double?
    let range: Double?
    let carRange: Double?
    let state: String
    @Environment(\.accessibilityReduceMotion) private var still
    /// the moment the page opened: the car rolls in
    @State private var opened = Date()

    private var color: Color { soc < 15 ? Ink.bad : soc < 30 ? Ink.sun : Ink.battery }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Ellipse().fill(color.opacity(0.28)).frame(height: 34).blur(radius: 20).offset(y: 62)
                TimelineView(.animation(minimumInterval: 1 / 60, paused: still)) { time in
                    Canvas { context, size in
                        let t = still ? 1 : min(1, max(0, time.date.timeIntervalSince(opened) / 1.5))
                        let left = (1 - t) * (1 - t) * (1 - t) * Double(size.width) * 1.05
                        context.translateBy(x: left, y: 0)
                        draw(&context, size, time.date.timeIntervalSinceReferenceDate, left)
                    }
                }
                .aspectRatio(2.45, contentMode: .fit)
            }
            .padding(.horizontal, 2)
            .accessibilityHidden(true)
            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    Value(Fmt.num(soc, 0) + " %").number(52, .bold).foregroundStyle(color)
                    Text(state).font(.subheadline).foregroundStyle(charging ? color : Ink.text2)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Value(range.map { Fmt.num($0, 0) + " km" } ?? "–").number(30, .bold)
                    Text(remark).font(.caption).foregroundStyle(Ink.text2)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .padding(18)
        .glass(28, tint: Ink.car)
        .entrance()
        .onAppear { opened = Date().addingTimeInterval(0.25) }
    }

    private var remark: String {
        guard let range, let carRange, abs(range - carRange) > 5 else { return "Reichweite" }
        return "realistisch · Auto sagt \(Fmt.num(carRange, 0))"
    }

    /// A compact electric SUV from the side; the battery in its floor shows the charge.
    private func draw(_ context: inout GraphicsContext, _ size: CGSize, _ time: Double, _ left: Double) {
        let w = size.width, h = size.height
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * w, y: y * h) }

        var body = Path()
        body.move(to: at(0.035, 0.72))
        body.addCurve(to: at(0.06, 0.47), control1: at(0.02, 0.62), control2: at(0.03, 0.50))
        body.addCurve(to: at(0.285, 0.375), control1: at(0.11, 0.42), control2: at(0.21, 0.39))
        body.addCurve(to: at(0.47, 0.115), control1: at(0.34, 0.27), control2: at(0.40, 0.135))
        body.addCurve(to: at(0.83, 0.135), control1: at(0.58, 0.085), control2: at(0.74, 0.085))
        body.addCurve(to: at(0.945, 0.385), control1: at(0.885, 0.17), control2: at(0.92, 0.28))
        body.addCurve(to: at(0.972, 0.70), control1: at(0.972, 0.45), control2: at(0.985, 0.60))
        body.addCurve(to: at(0.93, 0.79), control1: at(0.97, 0.76), control2: at(0.955, 0.79))
        body.addLine(to: at(0.08, 0.79))
        body.addCurve(to: at(0.035, 0.72), control1: at(0.055, 0.79), control2: at(0.04, 0.77))
        body.closeSubpath()

        let wheel = 0.105 * w
        let wheels = [at(0.205, 0.79), at(0.79, 0.79)]
        context.fill(body, with: .linearGradient(Gradient(colors: [Color(hex: 0x3A4A66), Color(hex: 0x1B2537), Color(hex: 0x101828)]), startPoint: at(0.5, 0.05), endPoint: at(0.5, 0.8)))
        context.stroke(body, with: .linearGradient(Gradient(colors: [.white.opacity(0.65), Ink.car.opacity(0.25)]), startPoint: at(0.5, 0.05), endPoint: at(0.5, 0.8)), lineWidth: 1.6)

        // windows
        for glass in [[at(0.335, 0.365), at(0.405, 0.245), at(0.475, 0.175), at(0.585, 0.165), at(0.585, 0.36)],
                      [at(0.605, 0.36), at(0.605, 0.165), at(0.745, 0.17), at(0.765, 0.355)],
                      [at(0.785, 0.353), at(0.768, 0.173), at(0.82, 0.185), at(0.885, 0.335)]] {
            var pane = Path()
            pane.addLines(glass)
            pane.closeSubpath()
            context.fill(pane, with: .linearGradient(Gradient(colors: [Color(hex: 0x9FD8FF).opacity(0.5), Color(hex: 0x23405C).opacity(0.6)]), startPoint: at(0.4, 0.15), endPoint: at(0.8, 0.4)))
        }
        // lights, a line along the side
        var side = Path()
        side.move(to: at(0.1, 0.5))
        side.addCurve(to: at(0.93, 0.47), control1: at(0.35, 0.44), control2: at(0.7, 0.45))
        context.stroke(side, with: .color(.white.opacity(0.16)), lineWidth: 1.2)
        context.fill(Path(roundedRect: CGRect(x: 0.052 * w, y: 0.5 * h, width: 0.062 * w, height: 0.045 * h), cornerRadius: 4), with: .color(Color(hex: 0xEAF7FF)))
        context.fill(Path(roundedRect: CGRect(x: 0.925 * w, y: 0.45 * h, width: 0.045 * w, height: 0.05 * h), cornerRadius: 4), with: .color(Ink.bad))

        // the battery, filled like a tank with a slow wave
        let tank = CGRect(x: 0.315 * w, y: 0.565 * h, width: 0.37 * w, height: 0.165 * h)
        let shell = Path(roundedRect: tank, cornerRadius: 9)
        context.fill(shell, with: .color(.black.opacity(0.45)))
        var level = Path()
        let edge = tank.minX + tank.width * min(1, max(0.02, soc / 100))
        level.move(to: CGPoint(x: tank.minX, y: tank.minY))
        for step in 0 ... 12 {
            let y = tank.minY + tank.height * Double(step) / 12
            level.addLine(to: CGPoint(x: edge + (soc > 97 ? 0 : sin(Double(step) * 0.55 + time * 2.2) * 2.4), y: y))
        }
        level.addLine(to: CGPoint(x: tank.minX, y: tank.maxY))
        level.closeSubpath()
        var inner = context
        inner.clip(to: shell)
        inner.fill(level, with: .linearGradient(Gradient(colors: [color.opacity(0.65), color]), startPoint: CGPoint(x: tank.minX, y: 0), endPoint: CGPoint(x: edge, y: 0)))
        if charging {
            let x = tank.minX + tank.width * (time * 0.45).truncatingRemainder(dividingBy: 1)
            inner.fill(Path(CGRect(x: x - 22, y: tank.minY, width: 44, height: tank.height)),
                       with: .linearGradient(Gradient(colors: [.clear, .white.opacity(0.6), .clear]), startPoint: CGPoint(x: x - 22, y: 0), endPoint: CGPoint(x: x + 22, y: 0)))
        }
        context.stroke(shell, with: .color(color.opacity(0.9)), lineWidth: 1.4)
        if let target {
            let x = tank.minX + tank.width * min(1, max(0, target / 100))
            var mark = Path()
            mark.move(to: CGPoint(x: x, y: tank.minY - 4))
            mark.addLine(to: CGPoint(x: x, y: tank.maxY + 4))
            context.stroke(mark, with: .color(.white.opacity(0.85)), lineWidth: 1.6)
        }

        for middle in wheels {
            let arch = CGRect(x: middle.x - wheel * 0.58, y: middle.y - wheel * 0.58, width: wheel * 1.16, height: wheel * 1.16)
            context.fill(Path(ellipseIn: arch), with: .color(Color(hex: 0x05080F)))
            let tyre = arch.insetBy(dx: wheel * 0.07, dy: wheel * 0.07)
            context.fill(Path(ellipseIn: tyre), with: .color(Color(hex: 0x161C28)))
            context.stroke(Path(ellipseIn: tyre.insetBy(dx: wheel * 0.1, dy: wheel * 0.1)), with: .color(.white.opacity(0.55)), lineWidth: 1.5)
            for spoke in 0 ..< 5 {
                let angle: Double = Double(spoke) * 2 * Double.pi / 5 - Double.pi / 2 + left / (Double(wheel) * 0.5)
                let reach: Double = Double(wheel) * 0.4
                let tip = CGPoint(x: Double(middle.x) + Foundation.cos(angle) * reach, y: Double(middle.y) + Foundation.sin(angle) * reach)
                var line = Path()
                line.move(to: middle)
                line.addLine(to: tip)
                context.stroke(line, with: .color(.white.opacity(0.4)), lineWidth: 2)
            }
        }
    }
}

/// The state of charge over the last days.
private struct SocChart: View {
    struct Point: Identifiable {
        let id: Date
        let soc: Double
    }

    private let points: [Point]
    @State private var touched: Date?

    init(rows: [J]) {
        points = rows.compactMap { row in
            guard let date = row.ts.date, let soc = row.soc.double else { return nil }
            return Point(id: date, soc: soc)
        }
    }

    private var chosen: Point? {
        guard let touched else { return nil }
        return points.min { abs($0.id.timeIntervalSince(touched)) < abs($1.id.timeIntervalSince(touched)) }
    }

    private var days: some AxisContent {
        AxisMarks(values: .automatic(desiredCount: 5)) { value in
            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6)).foregroundStyle(Color.white.opacity(0.06))
            AxisValueLabel { if let date = value.as(Date.self) { Text(Fmt.text(date, "d.M.")).font(.caption2).foregroundStyle(Ink.text2) } }
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            Readout(title: chosen.map { Fmt.text($0.id, "EEE, d. MMM · HH:mm") } ?? "%", values: chosen.map { [("Ladestand", Fmt.num($0.soc, 0) + " %", Ink.battery)] } ?? [])
            Chart {
                ForEach(points) { p in
                    AreaMark(x: .value("Zeit", p.id), y: .value("%", p.soc))
                        .foregroundStyle(LinearGradient(colors: [Ink.battery.opacity(0.5), Ink.battery.opacity(0.03)], startPoint: .top, endPoint: .bottom))
                }
                if let p = chosen { RuleMark(x: .value("Zeit", p.id)).foregroundStyle(Color.white.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1)) }
            }
            .chartYScale(domain: 0 ... 100)
            .chartXSelection(value: $touched)
            .calmAxes(unit: "%", x: days)
            .frame(height: 110)
            .accessibilityLabel("Ladestand des Autos in den letzten Tagen")
        }
    }
}

/// The exchange price of the next hours (only with a dynamic tariff).
private struct SpotCard: View {
    let spot: J
    let cheap: J

    private struct Hour {
        let date: Date
        let price: Double
    }

    private var hours: [Hour] {
        let now = Date().timeIntervalSince1970 - 3600
        return spot.prices.array.compactMap { item in
            guard let ts = item.ts.double, ts > now, let price = item.consumer_ct.double else { return nil }
            return Hour(date: Date(timeIntervalSince1970: ts), price: price)
        }
    }

    var body: some View {
        let list = hours
        if spot.enabled.flag, list.count > 2 {
            let limit = list.map { $0.price }.sorted()[list.count / 4]
            Card("Strompreis", icon: "chart.bar.xaxis", tint: Ink.grid, trailing: list.first.map { "jetzt \(Fmt.num($0.price, 1)) ct" }) {
                StackChart(parts: [.init(name: "günstigstes Viertel", color: Ink.batteryFill), .init(name: "ct je kWh", color: Ink.gridFill)],
                           columns: list.enumerated().map { index, hour in
                               let low = hour.price <= limit
                               return StackChart.Column(id: index, short: Fmt.text(hour.date, "H"), long: Fmt.text(hour.date, "EEE HH:mm"), values: low ? [hour.price, 0] : [0, hour.price])
                           }, unit: "ct", height: 130)
                if let from = cheap.from.date, let to = cheap.to.date {
                    Text("Am günstigsten lädst du \(Fmt.text(from, "EEEE")) von \(Fmt.time(from)) bis \(Fmt.time(to)) Uhr" + (cheap.ct.double.map { " (\(Fmt.num($0, 1)) ct)" } ?? "") + ".")
                        .font(.caption).foregroundStyle(Ink.text2)
                }
            }
        }
    }
}
