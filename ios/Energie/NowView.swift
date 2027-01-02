import SwiftUI

/// The first page: what happens in the house right now, and what today brought.
struct NowView: View {
    @EnvironmentObject private var store: EnergyStore
    var open: (String) -> Void
    private let paths = ["tv", "fronius", "ext", "bmw"]

    private var tv: J { store("tv") }

    var body: some View {
        Page("Jetzt", sub: subtitle, tint: tint, second: (tv.live.hp_w.double ?? 0) > 60 ? Ink.heat : Ink.grid, paths: paths) {
            if tv.exists {
                Hints(items: tv.alerts.array)
                FlowView(nodes: nodes, house: tv.live.load_w.double, mix: mix, open: open)
                HouseCard()
                let today = tv.today.array.compactMap { Fact($0) }
                if !today.isEmpty {
                    Card("Heute", icon: "calendar", tint: Ink.sun) { FactGrid(facts: today.map { plain($0) }, columns: 3) }
                }
                SavingsCard(savings: tv.savings)
                ForecastCard(days: tv.weather.days.array, note: tv.weather.tip.string)
                ConsumersCard(items: tv.consumers.array)
            } else {
                EmptyCard(icon: "bolt.slash", text: "Noch keine Werte von der Bridge.", loading: !store.asked.contains("tv"))
            }
        }
        .polling(["tv", "tv/house3d"], every: 10)
        // not in the card: as long as it has nothing to show, it is not there and nothing in it runs
        .task(id: store("tv/house3d").scene.string) { await HouseStore.shared.need(store("tv/house3d").scene.string) }
        .polling(["fronius", "ext", "bmw"], every: 60)
    }

    private func plain(_ fact: Fact) -> Fact {
        Fact(fact.label, fact.value, nil, tone: fact.id == "eur" ? Ink.battery : .white)
    }

    private var subtitle: String? {
        let parts = [tv.header.sky.string, tv.header.outdoor.string.map { "\($0) draußen" }, tv.stand.string.map { "Stand \($0) Uhr" }]
        let text = parts.compactMap { $0 }.joined(separator: " · ")
        return text.isEmpty ? nil : text
    }

    private var tint: Color { (tv.live.pv_w.double ?? 0) > 100 ? Ink.sun : Ink.water }

    /// sun, battery and grid as shares of what the house uses
    private var mix: [(Color, Double)] {
        let live = tv.live
        guard let load = live.load_w.double, load > 0 else { return [] }
        let grid = min(load, max(0, live.grid_w.double ?? 0))
        let battery = min(load - grid, max(0, live.batt_w.double ?? 0))
        return [(Ink.sun, max(0, load - grid - battery)), (Ink.battery, battery), (Ink.grid, grid)]
    }

    private var nodes: [FlowView.Node] {
        let live = tv.live
        var out: [FlowView.Node] = []
        if let pv = live.pv_w.double {
            let peak = store("fronius").identity.pv_power_w.double ?? 0
            out.append(.init(id: "solar", icon: "sun.max.fill", label: "Sonne", color: Ink.sun, place: UnitPoint(x: 0.5, y: 0.115), watts: pv,
                             value: Fmt.watts(pv), sub: "Sonne", level: peak > 0 ? pv / peak : nil))
        }
        if let grid = live.grid_w.double {
            out.append(.init(id: "grid", icon: "bolt.fill", label: "Netz", color: Ink.grid, place: UnitPoint(x: 0.155, y: 0.33), watts: grid,
                             value: Fmt.watts(abs(grid)), sub: grid > 15 ? "aus dem Netz" : grid < -15 ? "ins Netz" : "Netz ruht"))
        }
        if let soc = live.soc.double {
            let power = live.batt_w.double ?? 0
            let state = power > 15 ? "liefert \(Fmt.watts(power))" : power < -15 ? "lädt \(Fmt.watts(-power))" : "Akku ruht"
            out.append(.init(id: "battery", icon: batteryIcon(soc), label: "Akku", color: Ink.battery, place: UnitPoint(x: 0.845, y: 0.33), watts: power,
                             value: Fmt.num(soc, 0) + " %", sub: state, level: soc / 100))
        }
        if let hp = live.hp_w.double {
            let state = tv.flow.array.first { $0.id.string == "hp" }?.sub.string ?? "Wärmepumpe"
            out.append(.init(id: "heat", icon: "flame.fill", label: "Wärmepumpe", color: Ink.heat, place: UnitPoint(x: 0.2, y: 0.84), watts: -hp,
                             value: Fmt.watts(hp), sub: state))
        }
        if let car = car { out.append(car) }
        return out
    }

    private var car: FlowView.Node? {
        let bmw = store("bmw").latest, box = store("ext").now
        let fresh = box.ts.date.map { Date().timeIntervalSince($0) < 900 } ?? false
        let power = fresh ? box.wb_w.double : nil
        guard let soc = bmw.soc.double ?? box.soc.double else { return nil }
        let charging = (power ?? 0) > 50
        let state = charging ? "lädt \(Fmt.watts(power ?? 0))" : bmw.charging.flag ? "lädt" : bmw.plugged.flag ? "angesteckt"
            : bmw.at_home.exists ? (bmw.at_home.flag ? "zu Hause" : "unterwegs") : "Auto"
        return .init(id: "car", icon: "car.fill", label: "Auto", color: Ink.car, place: UnitPoint(x: 0.8, y: 0.84), watts: -(power ?? 0),
                     value: Fmt.num(soc, 0) + " %", sub: state, level: soc / 100)
    }

    private func batteryIcon(_ soc: Double) -> String {
        soc > 87 ? "battery.100" : soc > 62 ? "battery.75" : soc > 37 ? "battery.50" : soc > 12 ? "battery.25" : "battery.0"
    }
}

/// The bridge's hints: open windows, a cheap hour, a full battery …
private struct Hints: View {
    let items: [J]
    @State private var all = false

    var body: some View {
        if !items.isEmpty {
            VStack(spacing: 8) {
                ForEach(Array((all ? items : Array(items.prefix(2))).enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .top, spacing: 12) {
                        Text(item.icon.string ?? "ℹ️").font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title.string ?? "").font(.subheadline.weight(.semibold))
                            if let detail = item.detail.string { Text(detail).font(.caption).foregroundStyle(Ink.text2) }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(13)
                    .glass(18, tint: item.level.string == "urgent" ? Ink.bad : item.level.string == "warn" ? Ink.sun : .white)
                    .entrance()
                    .accessibilityElement(children: .combine)
                }
                if items.count > 2 {
                    Button(all ? "Weniger" : items.count == 3 ? "1 weiterer Hinweis" : "\(items.count - 2) weitere Hinweise") { withAnimation(.snappy) { all.toggle() } }
                        .font(.caption.weight(.semibold)).foregroundStyle(Ink.text2).frame(minHeight: 30)
                }
            }
        }
    }
}

struct SavingsCard: View {
    let savings: J
    @State private var open: String?

    private func style(_ id: String?) -> (String, Color) {
        switch id {
        case "pv": return ("sun.max.fill", Ink.sun)
        case "car": return ("car.fill", Ink.car)
        default: return ("flame.fill", Ink.heat)
        }
    }

    var body: some View {
        let items = savings.items.array
        if !items.isEmpty {
            Card("Gespart", icon: "eurosign.circle.fill", tint: Ink.battery) {
                HStack(alignment: .lastTextBaseline) {
                    VStack(alignment: .leading, spacing: 0) {
                        Value(savings.sum.total_txt.string ?? "–").number(40, .bold)
                            .foregroundStyle(LinearGradient(colors: [Ink.battery, Ink.car], startPoint: .leading, endPoint: .trailing))
                        Text("bis heute insgesamt").font(.caption).foregroundStyle(Ink.text2)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Value(savings.sum.today_txt.string ?? "–").number(22)
                        Text("heute").font(.caption).foregroundStyle(Ink.text2)
                    }
                }
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in row(item) }
                if let note = savings.note.string { Text(note).font(.caption2).foregroundStyle(Ink.text2) }
            }
        }
    }

    @ViewBuilder private func row(_ item: J) -> some View {
        let id = item.id.string ?? ""
        let look = style(id)
        let lines = item.lines.array.compactMap { $0.string }
        VStack(alignment: .leading, spacing: 8) {
            Button { withAnimation(.snappy) { open = open == id ? nil : id } } label: {
                HStack(spacing: 12) {
                    Image(systemName: look.0).foregroundStyle(look.1).frame(width: 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.label.string ?? "").font(.subheadline.weight(.medium))
                        if let since = item.since.string { Text(since).font(.caption2).foregroundStyle(Ink.text2) }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(item.total_txt.string ?? "–").number(17)
                        Text("heute \(item.today_txt.string ?? "–")").font(.caption2).foregroundStyle(Ink.text2)
                    }
                    if !lines.isEmpty {
                        Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(Ink.text2)
                            .rotationEffect(.degrees(open == id ? 180 : 0))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(lines.isEmpty)
            if open == id {
                ForEach(lines, id: \.self) { line in
                    Text(line).font(.caption).foregroundStyle(Ink.text2).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.leading, 36)
            }
        }
        .padding(.vertical, 2)
    }
}

struct ForecastCard: View {
    let days: [J]
    var note: String?

    var body: some View {
        if !days.isEmpty {
            Card("Sonne der nächsten Tage", icon: "cloud.sun.fill", tint: Ink.sun) {
                HStack(spacing: 10) {
                    ForEach(Array(days.prefix(3).enumerated()), id: \.offset) { _, day in
                        VStack(spacing: 6) {
                            Text(day.label.string ?? "").font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                            ZStack {
                                Ring(share: day.pv_frac.double ?? 0, color: Ink.sun, width: 6)
                                Text(day.icon.string ?? "").font(.title2)
                            }
                            .frame(width: 62, height: 62)
                            Text(day.pv.string ?? "–").number(15).lineLimit(1).minimumScaleFactor(0.6)
                            Text(day.temp.string ?? "").font(.caption2).foregroundStyle(Ink.text2)
                            Text(day.sun.string ?? "").font(.caption2).foregroundStyle(Ink.text2).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12).padding(.horizontal, 6)
                        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .accessibilityElement(children: .combine)
                    }
                }
                if let note { Text(note).font(.caption).foregroundStyle(Ink.text2) }
            }
        }
    }
}

private struct ConsumersCard: View {
    let items: [J]

    var body: some View {
        let top = Array(items.filter { ($0.w.double ?? 0) > 0 }.prefix(6))
        let most = top.compactMap { $0.w.double }.max() ?? 1
        if top.count > 1 {
            Card("Was gerade läuft", icon: "powerplug.fill", tint: Ink.grid) {
                ForEach(Array(top.enumerated()), id: \.offset) { _, item in
                    VStack(spacing: 5) {
                        HStack {
                            Text("\(item.icon.string ?? "") \(item.name.string ?? "")").font(.subheadline).lineLimit(1)
                            Spacer()
                            Text(item.value.string ?? "").number(15)
                        }
                        Bar(share: (item.w.double ?? 0) / most, color: Ink.grid, height: 5)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
