import SwiftUI

/// Everything the heat pump ever reported: hours of a day, days of a month,
/// months of a year, all years (GET /api/heatpump/overview, bridge ab v290.4).
struct HeatDataView: View {
    enum Scale: String, CaseIterable {
        case day, month, year, all

        var name: String { ["day": "Tag", "month": "Monat", "year": "Jahr", "all": "Gesamt"][rawValue] ?? "" }
        var per: String { ["day": "je Stunde", "month": "je Tag", "year": "je Monat", "all": "je Jahr"][rawValue] ?? "" }
        var below: Scale? { self == .all ? .year : self == .year ? .month : self == .month ? .day : nil }
        var above: Scale? { self == .day ? .month : self == .month ? .year : self == .year ? .all : nil }
        var keyLength: Int { ["day": 10, "month": 7, "year": 4, "all": 0][rawValue] ?? 0 }
    }

    enum Group: String, CaseIterable {
        case energy = "Energie"
        case use = "Zweck"
        case work = "Betrieb"
        case heat = "Temperatur"
    }

    enum Kind { case kwh, euro, hours, minutes, count, number, celsius, kelvin, percent, kilowatt, flow, degreeDays }

    struct Column: Identifiable {
        let id: String
        let name: String
        let short: String
        let group: Group
        let kind: Kind
        let color: Color
        /// a mean: a line instead of columns
        var mean = false

        var unit: String {
            switch kind {
            case .kwh: return "kWh"
            case .euro: return "€"
            case .hours: return "h"
            case .minutes: return "min"
            case .count, .number: return ""
            case .celsius: return "°C"
            case .kelvin: return "K"
            case .percent: return "%"
            case .kilowatt: return "kW"
            case .flow: return "l/min"
            case .degreeDays: return "Kd"
            }
        }

        /// the value in the unit of the chart (running times come in minutes)
        func plot(_ value: Double) -> Double { kind == .hours ? value / 60 : value }

        func text(_ value: Double?, unit: Bool = false) -> String {
            guard let value else { return "–" }
            if unit && kind == .minutes && value >= 600 { return Fmt.num(value / 60, value < 6000 ? 1 : 0) + " h" }
            let text: String
            switch kind {
            case .kwh: text = Fmt.short(value)
            case .euro: text = Fmt.num(value, value < 100 ? 2 : 0)
            case .hours: text = Fmt.num(value / 60, value < 6000 ? 1 : 0)
            case .minutes, .count, .percent, .degreeDays: text = Fmt.num(value, 0)
            case .number, .kilowatt: text = Fmt.num(value, 2)
            case .celsius, .kelvin, .flow: text = Fmt.num(value, 1)
            }
            return unit && !self.unit.isEmpty ? text + " " + self.unit : text
        }
    }

    static let columns: [Column] = [
        Column(id: "e", name: "Strom", short: "Strom", group: .energy, kind: .kwh, color: Ink.gridFill),
        Column(id: "q", name: "Wärme", short: "Wärme", group: .energy, kind: .kwh, color: Ink.heatFill),
        Column(id: "cop", name: "Arbeitszahl", short: "AZ", group: .energy, kind: .number, color: Ink.battery, mean: true),
        Column(id: "cost", name: "Stromkosten", short: "Kosten", group: .energy, kind: .euro, color: Ink.sunFill),
        Column(id: "pv", name: "davon Solarstrom", short: "Solar", group: .energy, kind: .kwh, color: Ink.sunFill),
        Column(id: "eH", name: "Strom Heizen", short: "Strom Hz", group: .use, kind: .kwh, color: Ink.heatFill),
        Column(id: "eW", name: "Strom Warmwasser", short: "Strom WW", group: .use, kind: .kwh, color: Ink.waterFill),
        Column(id: "eO", name: "Strom ohne Zuordnung", short: "Rest", group: .use, kind: .kwh, color: Ink.neutral),
        Column(id: "rod", name: "davon Heizstab", short: "Heizstab", group: .use, kind: .kwh, color: Ink.bad),
        Column(id: "qH", name: "Wärme Heizen", short: "Wärme Hz", group: .use, kind: .kwh, color: Ink.heatFill),
        Column(id: "qW", name: "Wärme Warmwasser", short: "Wärme WW", group: .use, kind: .kwh, color: Ink.waterFill),
        Column(id: "copH", name: "Arbeitszahl Heizen", short: "AZ Hz", group: .use, kind: .number, color: Ink.heat, mean: true),
        Column(id: "copW", name: "Arbeitszahl Warmwasser", short: "AZ WW", group: .use, kind: .number, color: Ink.water, mean: true),
        Column(id: "run", name: "Laufzeit", short: "Laufzeit", group: .work, kind: .hours, color: Ink.batteryFill),
        Column(id: "tH", name: "Laufzeit Heizen", short: "Heizen", group: .work, kind: .hours, color: Ink.heatFill),
        Column(id: "tW", name: "Laufzeit Warmwasser", short: "WW", group: .work, kind: .hours, color: Ink.waterFill),
        Column(id: "tC", name: "Laufzeit Kühlen", short: "Kühlen", group: .work, kind: .hours, color: Ink.waterFill),
        Column(id: "st", name: "Starts", short: "Starts", group: .work, kind: .count, color: Ink.sunFill),
        Column(id: "mps", name: "Laufzeit je Start", short: "je Start", group: .work, kind: .minutes, color: Ink.sun, mean: true),
        Column(id: "dfn", name: "Abtauungen", short: "Abtauen", group: .work, kind: .count, color: Ink.neutral),
        Column(id: "tD", name: "Abtau-Zeit", short: "Abtau-Zeit", group: .work, kind: .minutes, color: Ink.neutral),
        Column(id: "rodm", name: "Heizstab-Zeit", short: "Heizstab", group: .work, kind: .minutes, color: Ink.bad),
        Column(id: "mod", name: "Modulation", short: "Modul.", group: .work, kind: .percent, color: Ink.battery, mean: true),
        Column(id: "pmax", name: "Höchste Leistung", short: "max.", group: .work, kind: .kilowatt, color: Ink.grid, mean: true),
        Column(id: "flow", name: "Durchfluss", short: "Durchfl.", group: .work, kind: .flow, color: Ink.water, mean: true),
        Column(id: "out", name: "Außen Mittel", short: "Außen", group: .heat, kind: .celsius, color: Ink.water, mean: true),
        Column(id: "outmin", name: "Außen kältestes", short: "min", group: .heat, kind: .celsius, color: Ink.water, mean: true),
        Column(id: "outmax", name: "Außen wärmstes", short: "max", group: .heat, kind: .celsius, color: Ink.water, mean: true),
        Column(id: "hdd", name: "Heizgradtage", short: "Gradtage", group: .heat, kind: .degreeDays, color: Ink.neutral),
        Column(id: "sup", name: "Vorlauf Heizen", short: "Vorlauf", group: .heat, kind: .celsius, color: Ink.heat, mean: true),
        Column(id: "ret", name: "Rücklauf Heizen", short: "Rücklauf", group: .heat, kind: .celsius, color: Ink.water, mean: true),
        Column(id: "spr", name: "Spreizung", short: "Spreiz.", group: .heat, kind: .kelvin, color: Ink.battery, mean: true),
        Column(id: "supW", name: "Vorlauf Warmwasser", short: "Vorl. WW", group: .heat, kind: .celsius, color: Ink.heat, mean: true),
        Column(id: "tank", name: "Speicher Mittel", short: "Speicher", group: .heat, kind: .celsius, color: Ink.water, mean: true),
        Column(id: "tankmin", name: "Speicher kältestes", short: "min", group: .heat, kind: .celsius, color: Ink.water, mean: true),
        Column(id: "tankmax", name: "Speicher wärmstes", short: "max", group: .heat, kind: .celsius, color: Ink.water, mean: true)
    ]

    @EnvironmentObject private var store: EnergyStore
    @State private var scale: Scale = Launch.text("scale").flatMap { Scale(rawValue: $0) } ?? .month
    @State private var at = Launch.text("at") ?? ""
    @State private var group: Group = .energy
    @State private var chosen = "e"

    private var path: String { "heatpump/overview?scale=\(scale.rawValue)&at=\(at)" }
    private var answer: J { store(path) }

    var body: some View {
        Page("Alle Daten", sub: "Wärmepumpe", tint: Ink.heat, second: Ink.water, paths: [path]) {
            Chips(options: Scale.allCases.map { ($0, $0.name) }, selection: Binding(get: { scale }, set: { jump($0) }), tint: Ink.heat)
            if scale != .all { navigator }
            if answer.empty.flag {
                EmptyCard(icon: "tray", text: "Noch keine Daten der Wärmepumpe.", loading: false)
            } else if answer.exists {
                if answer.total.exists { content } else { EmptyCard(icon: "tray", text: "Für diesen Zeitraum gibt es keine Daten.", loading: false) }
            } else if store.unknown.contains(path) {
                EmptyCard(icon: "arrow.up.circle", text: "Dafür braucht die Bridge mindestens Version v290.4.", loading: false)
            } else {
                EmptyCard(icon: "hourglass", text: "Die Bridge rechnet noch …", loading: true)
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .polling([path], every: 120)
        .polling(["pv?days=400"], every: 1800)
    }

    // MARK: where we are

    private func name(_ scale: Scale, _ key: String, long: Bool) -> String {
        switch scale {
        case .all: return "Alle Jahre"
        case .year: return key
        case .month: return Fmt.day(key).map { Fmt.text($0, long ? "MMMM yyyy" : "MMM") } ?? key
        case .day: return Fmt.day(key).map { Fmt.text($0, long ? "EEEE, d. MMMM yyyy" : "EEEEEE d.") } ?? key
        }
    }

    private func rowName(_ key: String, long: Bool = false) -> String {
        guard let below = scale.below else { return long ? "\(key):00 Uhr" : key }
        return name(below, key, long: long)
    }

    private var navigator: some View {
        let here = answer.at.string ?? at
        return VStack(spacing: 6) {
            Pager(title: here.isEmpty ? "…" : name(scale, here, long: true), sub: answer.total.running.flag ? "läuft noch" : nil,
                  back: answer.prev.string.map { key in { go(scale, key) } }, forward: answer.next.string.map { key in { go(scale, key) } })
            if let above = scale.above, !here.isEmpty {
                Button { go(above, String(here.prefix(above.keyLength))) } label: {
                    Label(name(above, String(here.prefix(above.keyLength)), long: true), systemImage: "arrow.up").font(.caption.weight(.semibold))
                }
                .foregroundStyle(Ink.heat).frame(minHeight: 30)
            }
        }
    }

    private func go(_ to: Scale, _ key: String) {
        withAnimation(.snappy) {
            scale = to
            at = key
        }
    }

    /// keeps the place: from a day to its month, from a year to its newest month
    private func jump(_ to: Scale) {
        let here = answer.at.string ?? at
        if to.keyLength <= here.count && scale != .all { go(to, String(here.prefix(to.keyLength))) }
        else if scale.below == to, let last = answer.rows.array.last?.key.string { go(to, last) }
        else { go(to, "") }
    }

    // MARK: the figures

    private func value(_ row: J, _ column: String) -> Double? {
        switch column {
        case "cost": return row.e.double.map { $0 * store.price }
        case "pv": return solar(row)
        default: return row[column].double
        }
    }

    private func solar(_ row: J) -> Double? {
        guard let key = row.key.string, let most = row.e.double else { return nil }
        let pv = store("pv?days=400")
        if key.count == 10 { return pv.daily.array.first { $0.day.string == key }?.hp_sun_kwh.double.map { min($0, most) } }
        if key.count == 7 { return pv.monthly.array.first { $0.month.string == key }?.hp_sun_kwh.double.map { min($0, most) } }
        if key.count == 4 {
            let months = pv.monthly.array.filter { $0.month.string?.hasPrefix(key) ?? false }.compactMap { $0.hp_sun_kwh.double }
            return months.isEmpty ? nil : min(most, months.reduce(0, +))
        }
        return nil
    }

    private var used: [Column] {
        let rows = answer.rows.array, total = answer.total
        return HeatDataView.columns.filter { column in
            let values = ([total] + rows).compactMap { value($0, column.id) }
            if ["eO", "tC", "rodm"].contains(column.id) { return values.contains { $0 > 0.005 } }
            return !values.isEmpty
        }
    }

    @ViewBuilder private var content: some View {
        let columns = used
        let total = answer.total
        Card("Zusammen", icon: "sum", tint: Ink.heat) {
            Chips(options: Group.allCases.map { ($0, $0.rawValue) }, selection: $group, tint: .white)
            FactGrid(facts: columns.filter { $0.group == group && value(total, $0.id) != nil }.map { Fact($0.name, $0.text(value(total, $0.id), unit: true)) })
        }
        if !answer.rows.array.isEmpty {
            chartCard(columns)
            tableCard(columns.filter { $0.group == group })
        }
        Text(notes).font(.caption).foregroundStyle(Ink.text2).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 4)
    }

    private func chartCard(_ columns: [Column]) -> some View {
        let column = columns.first { $0.id == chosen } ?? columns.first ?? HeatDataView.columns[0]
        return Card("Diagramm \(scale.per)", icon: "chart.bar.fill", tint: column.color) {
            Menu {
                ForEach(Group.allCases, id: \.self) { group in
                    Section(group.rawValue) {
                        ForEach(columns.filter { $0.group == group }) { item in
                            Button { chosen = item.id } label: { if item.id == column.id { Label(item.name, systemImage: "checkmark") } else { Text(item.name) } }
                        }
                    }
                }
            } label: {
                HStack {
                    Circle().fill(column.color).frame(width: 9, height: 9)
                    Text(column.name).font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                }
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .foregroundStyle(.white)
            chart(column).id(path + column.id)
        }
    }

    @ViewBuilder private func chart(_ column: Column) -> some View {
        let rows = answer.rows.array
        if column.mean {
            LineChart(points: rows.enumerated().map { index, row in
                LineChart.Point(id: index, short: tick(row.key.string ?? ""), long: rowName(row.key.string ?? "", long: true), value: value(row, column.id).map { column.plot($0) })
            }, color: column.color, unit: column.unit, digits: column.kind == .number || column.kind == .kilowatt ? 2 : 1)
        } else if let split = HeatDataView.split[column.id], rows.contains(where: { $0[split[0].0].exists }) {
            StackChart(parts: split.map { .init(name: $0.1, color: $0.2) }, columns: bars(rows) { row in
                row[split[0].0].exists ? split.map { row[$0.0].double ?? 0 } : [0, 0, row[column.id].double ?? 0]
            })
        } else {
            StackChart(parts: [.init(name: column.name, color: column.color)], columns: bars(rows) { [value($0, column.id).map { column.plot($0) } ?? 0] }, unit: column.unit)
        }
    }

    private static let split: [String: [(String, String, Color)]] = [
        "e": [("eH", "Heizen", Ink.heatFill), ("eW", "Warmwasser", Ink.waterFill), ("eO", "Rest", Ink.neutral)],
        "q": [("qH", "Heizen", Ink.heatFill), ("qW", "Warmwasser", Ink.waterFill), ("qO", "Rest", Ink.neutral)]
    ]

    private func bars(_ rows: [J], _ values: (J) -> [Double]) -> [StackChart.Column] {
        var out: [StackChart.Column] = []
        for (index, row) in rows.enumerated() {
            let key = row.key.string ?? ""
            out.append(StackChart.Column(id: index, short: tick(key), long: rowName(key, long: true), values: values(row), faded: row.running.flag))
        }
        return out
    }

    private func tick(_ key: String) -> String {
        switch scale {
        case .day: return String(Int(key) ?? 0)
        case .month: return String(Int(key.suffix(2)) ?? 0) + "."
        case .year: return name(.month, key, long: false)
        case .all: return key
        }
    }

    // MARK: the table

    private func tableCard(_ columns: [Column]) -> some View {
        let rows = answer.rows.array
        let below = scale.below
        return Card("Tabelle \(scale.per)", icon: "tablecells", tint: Ink.heat) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    cell(" ", head: true, leading: true)
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                        let key = row.key.string ?? ""
                        Button { if let below { go(below, key) } } label: {
                            cell(rowName(key) + (row.running.flag ? "*" : ""), leading: true, color: below == nil ? .white : Ink.heat, shade: index % 2 == 0)
                        }
                        .buttonStyle(.plain)
                        .disabled(below == nil)
                        .accessibilityLabel(spoken(rowName(key, long: true), row, columns))
                        .accessibilityHint(below == nil ? "" : "Öffnet die Einzelheiten")
                    }
                    cell("Gesamt", bold: true, leading: true)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(spoken("Gesamt", answer.total, columns))
                }
                .frame(width: 72)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(columns) { column in
                            VStack(alignment: .trailing, spacing: 0) {
                                cell(column.short, sub: column.unit, head: true)
                                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                                    cell(column.text(value(row, column.id)), shade: index % 2 == 0)
                                }
                                cell(column.text(value(answer.total, column.id)), bold: true)
                            }
                            .frame(width: 76)
                        }
                    }
                }
                .accessibilityHidden(true)      // read out row by row on the left
            }
            if below != nil { Text("Zeile links antippen = eine Stufe tiefer.").font(.caption2).foregroundStyle(Ink.text2) }
        }
    }

    /// One row as VoiceOver reads it: "1. Dezember 2026: Strom 8,1 kWh, …"
    private func spoken(_ name: String, _ row: J, _ columns: [Column]) -> String {
        name + ": " + columns.map { $0.name + " " + $0.text(value(row, $0.id), unit: true) }.joined(separator: ", ")
    }

    private func cell(_ text: String, sub: String? = nil, head: Bool = false, bold: Bool = false, leading: Bool = false, color: Color = .white, shade: Bool = false) -> some View {
        VStack(alignment: leading ? .leading : .trailing, spacing: 0) {
            Text(text).font(.system(size: head ? 12 : 14, weight: bold || head ? .semibold : .regular, design: .rounded)).monospacedDigit()
                .foregroundStyle(head ? Ink.text2 : color)
            if let sub, !sub.isEmpty { Text(sub).font(.system(size: 10)).foregroundStyle(Ink.text2) }
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: head ? 38 : 36, maxHeight: head ? 38 : 36, alignment: leading ? .leading : .trailing)
        .background(.white.opacity(shade ? 0.035 : 0))
        .contentShape(Rectangle())
    }

    private var notes: String {
        let total = answer.total
        let names = ["Bridge": "Messwerte der Bridge", "Import": "HomeCom-Import", "HomeCom": "HomeCom-Monatswerte"]
        var out: [String] = []
        let sources = total.src.array.compactMap { $0.string }.compactMap { names[$0] }
        if !sources.isEmpty { out.append("Quelle der Energie: " + sources.joined(separator: ", ") + ".") }
        if let share = total.cov.double, share < 0.97 { out.append("Nur \(Fmt.percent(share)) dieses Zeitraums sind erfasst.") }
        if let share = total.seen.double, share < 0.97 {
            out.append(share > 0 ? "Laufzeiten, Starts und Abtauungen gibt es nur für \(Fmt.num(share * 100, share < 0.1 ? 1 : 0)) % der Zeit." : "Laufzeiten, Starts und Abtauungen enthält der Import nicht.")
        }
        if answer.rows.array.contains(where: { $0.running.flag }) { out.append("* läuft noch.") }
        out.append("Kosten = Strom × \(Fmt.num(store.price, 2)) €/kWh, ohne Abzug des Solarstroms.")
        return out.joined(separator: " ")
    }
}
