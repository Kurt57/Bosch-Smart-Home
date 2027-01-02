import Charts
import SwiftUI

// The charts. Every one of them can be touched: the line above it then shows
// the values at that place.

struct Readout: View {
    let title: String
    let values: [(String, String, Color)]

    var body: some View {
        HStack(spacing: 12) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(Ink.text2)
            Spacer(minLength: 4)
            ForEach(Array(values.enumerated()), id: \.offset) { _, item in
                HStack(spacing: 4) {
                    Circle().fill(item.2).frame(width: 7, height: 7)
                    Text(item.1).number(13)
                }
                .accessibilityLabel("\(item.0) \(item.1)")
            }
        }
        .lineLimit(1).minimumScaleFactor(0.65)
        .frame(height: 20)
    }
}

extension View {
    /// quiet grid, small grey labels
    func calmAxes(unit: String, x: some AxisContent) -> some View {
        chartXAxis { x }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6)).foregroundStyle(Color.white.opacity(0.1))
                    AxisValueLabel {
                        if let number = value.as(Double.self) {
                            Text(Fmt.axis(number) + (value.index == value.count - 1 && !unit.isEmpty ? " \(unit)" : ""))
                                .font(.caption2).foregroundStyle(Ink.text2)
                        }
                    }
                }
            }
    }
}

extension Fmt {
    static func axis(_ value: Double) -> String {
        num(value, abs(value.rounded() - value) < 0.001 ? 0 : abs(value * 10 - (value * 10).rounded()) < 0.001 ? 1 : 2)
    }
}

/// Production and use over one day.
struct PowerDayChart: View {
    struct Point: Identifiable {
        let id: Date
        let pv: Double
        let load: Double?
        let battery: Double?
        let grid: Double?
        let soc: Double?
    }

    let points: [Point]
    @State private var touched: Date?

    init(series: [J]) {
        points = series.compactMap { row in
            guard let date = row.t.date else { return nil }
            return Point(id: date, pv: (row.pv_w.double ?? 0) / 1000, load: row.load_w.double.map { $0 / 1000 },
                         battery: row.batt_w.double.map { $0 / 1000 }, grid: row.grid_w.double.map { $0 / 1000 }, soc: row.soc.double)
        }
    }

    private var range: ClosedRange<Date> {
        let first = points.first?.id ?? Date()
        let start = Fmt.calendar.startOfDay(for: first)
        return start ... (Fmt.calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400))
    }

    private var chosen: Point? {
        guard let touched else { return nil }
        return points.min { abs($0.id.timeIntervalSince(touched)) < abs($1.id.timeIntervalSince(touched)) }
    }

    private var readout: Readout {
        if let p = chosen {
            var values = [("Sonne", Fmt.watts(p.pv * 1000), Ink.sun)]
            if let load = p.load { values.append(("Haus", Fmt.watts(load * 1000), .white)) }
            if let grid = p.grid { values.append((grid >= 0 ? "Netzbezug" : "Einspeisung", (grid < 0 ? "→ " : "") + Fmt.watts(abs(grid) * 1000), Ink.grid)) }
            if let soc = p.soc { values.append(("Akku", Fmt.num(soc, 0) + " %", Ink.battery)) }
            return Readout(title: Fmt.time(p.id), values: values)
        }
        return Readout(title: "Leistung", values: [("Sonne", "Sonne", Ink.sun), ("Haus", "Haus", .white)])
    }

    private var hours: some AxisContent {
        AxisMarks(values: .stride(by: .hour, count: 6)) { value in
            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6)).foregroundStyle(Color.white.opacity(0.06))
            AxisValueLabel {
                if let date = value.as(Date.self) { Text(Fmt.text(date, "H")).font(.caption2).foregroundStyle(Ink.text2) }
            }
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            readout
            power
            if points.contains(where: { $0.soc != nil }) { charge }
        }
        .sensoryFeedback(.selection, trigger: chosen?.id)
    }

    private var power: some View {
        Chart {
            ForEach(points) { p in
                AreaMark(x: .value("Zeit", p.id), y: .value("Sonne", p.pv))
                    .foregroundStyle(LinearGradient(colors: [Ink.sun.opacity(0.6), Ink.sun.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.monotone)
            }
            ForEach(points) { p in
                LineMark(x: .value("Zeit", p.id), y: .value("kW", p.pv), series: .value("Reihe", "Sonne"))
                    .foregroundStyle(Ink.sun).lineStyle(StrokeStyle(lineWidth: 2)).interpolationMethod(.monotone)
            }
            ForEach(points) { p in
                if let load = p.load {
                    LineMark(x: .value("Zeit", p.id), y: .value("kW", load), series: .value("Reihe", "Haus"))
                        .foregroundStyle(Color.white.opacity(0.85)).lineStyle(StrokeStyle(lineWidth: 1.6)).interpolationMethod(.monotone)
                }
            }
            if let p = chosen { RuleMark(x: .value("Zeit", p.id)).foregroundStyle(Color.white.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1)) }
        }
        .chartXScale(domain: range)
        .chartXSelection(value: $touched)
        .calmAxes(unit: "kW", x: hours)
        .sweep()
        .frame(height: 190)
        .accessibilityLabel("Leistung von Sonne und Haus über den Tag")
    }

    private var charge: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Ladestand des Akkus").font(.caption2).foregroundStyle(Ink.text2)
            Chart {
                ForEach(points) { p in
                    if let soc = p.soc {
                        AreaMark(x: .value("Zeit", p.id), y: .value("%", soc))
                            .foregroundStyle(LinearGradient(colors: [Ink.battery.opacity(0.55), Ink.battery.opacity(0.06)], startPoint: .top, endPoint: .bottom))
                    }
                }
                if let p = chosen { RuleMark(x: .value("Zeit", p.id)).foregroundStyle(Color.white.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1)) }
            }
            .chartXScale(domain: range)
            .chartYScale(domain: 0 ... 100)
            .chartXSelection(value: $touched)
            .calmAxes(unit: "%", x: hours)
            .sweep()
            .frame(height: 76)
            .accessibilityLabel("Ladestand des Akkus über den Tag")
        }
    }
}

/// Stacked columns: one per day, month or hour.
struct StackChart: View {
    struct Part {
        let name: String
        let color: Color
    }

    struct Column: Identifiable {
        let id: Int
        let short: String
        let long: String
        let values: [Double]
        var faded = false

        var sum: Double { values.reduce(0, +) }
    }

    let parts: [Part]
    let columns: [Column]
    var unit = "kWh"
    var height: CGFloat = 180
    @State private var touched: Double?

    private var chosen: Column? { touched.flatMap { t in columns.first { $0.id == Int(t.rounded()) } } }

    private struct Piece: Identifiable {
        let id: Int
        let column: Column
        let from: Double
        let to: Double
        let color: Color
    }

    private var pieces: [Piece] {
        var out: [Piece] = []
        for column in columns {
            var base = 0.0
            for (index, part) in parts.enumerated() where column.values.indices.contains(index) && column.values[index] > 0 {
                let top = base + column.values[index]
                out.append(Piece(id: column.id * 10 + index, column: column, from: base, to: top, color: part.color))
                base = top
            }
        }
        return out
    }

    private func strength(_ column: Column) -> Double {
        if let chosen { return chosen.id == column.id ? 1 : 0.3 }
        return column.faded ? 0.5 : 1
    }

    private var every: Int { max(1, Int((Double(columns.count) / 8).rounded(.up))) }

    private var xAxis: some AxisContent {
        AxisMarks(values: columns.map { $0.id }.filter { $0 % every == 0 }.map { Double($0) }) { value in
            AxisValueLabel(anchor: .top) {
                if let x = value.as(Double.self), columns.indices.contains(Int(x)) {
                    Text(columns[Int(x)].short).font(.caption2).foregroundStyle(Ink.text2).lineLimit(1).fixedSize()
                }
            }
        }
    }

    private var readout: Readout {
        if let c = chosen {
            var values: [(String, String, Color)] = []
            if parts.count > 1 { values.append(("Summe", Fmt.short(c.sum) + " " + unit, .white)) }
            for (index, part) in parts.enumerated() where c.values.indices.contains(index) {
                values.append((part.name, Fmt.short(c.values[index]) + (parts.count > 1 ? "" : " " + unit), part.color))
            }
            return Readout(title: c.long, values: values)
        }
        return Readout(title: unit, values: parts.map { ($0.name, $0.name, $0.color) })
    }

    var body: some View {
        VStack(spacing: 8) {
            readout
            Chart {
                ForEach(pieces) { piece in
                    RectangleMark(xStart: .value("von", Double(piece.column.id) - 0.34), xEnd: .value("bis", Double(piece.column.id) + 0.34),
                                  yStart: .value(unit, piece.from), yEnd: .value(unit, piece.to))
                        .foregroundStyle(piece.color)
                        .opacity(strength(piece.column))
                        .cornerRadius(2.5)
                }
            }
            .chartXScale(domain: -0.6 ... Double(max(1, columns.count)) - 0.4)
            .chartXSelection(value: $touched)
            .calmAxes(unit: "", x: xAxis)
            .rise()
            .frame(height: height)
            .accessibilityLabel(parts.map { $0.name }.joined(separator: ", ") + " in " + unit)
        }
        .sensoryFeedback(.selection, trigger: chosen?.id)
    }
}

/// A mean over time (temperatures, the COP): a line that may have holes.
struct LineChart: View {
    struct Point: Identifiable {
        let id: Int
        let short: String
        let long: String
        let value: Double?
        /// pieces between two holes
        var piece = 0
    }

    let points: [Point]
    let color: Color
    var unit = ""
    var digits = 1
    var height: CGFloat = 180
    @State private var touched: Double?

    init(points: [Point], color: Color, unit: String = "", digits: Int = 1, height: CGFloat = 180) {
        var piece = 0
        self.points = points.map { p in
            if p.value == nil { piece += 1 }
            var q = p
            q.piece = piece
            return q
        }
        self.color = color
        self.unit = unit
        self.digits = digits
        self.height = height
    }

    private var chosen: Point? { touched.flatMap { t in points.first { $0.id == Int(t.rounded()) } } }

    private var every: Int { max(1, Int((Double(points.count) / 8).rounded(.up))) }

    private var domain: ClosedRange<Double> {
        let values = points.compactMap { $0.value }
        guard let low = values.min(), let high = values.max() else { return 0 ... 1 }
        let room = max(0.25, (high - low) * 0.12)
        return (low - room) ... (high + room)
    }

    private var xAxis: some AxisContent {
        AxisMarks(values: points.map { $0.id }.filter { $0 % every == 0 }.map { Double($0) }) { value in
            AxisValueLabel(anchor: .top) {
                if let x = value.as(Double.self), points.indices.contains(Int(x)) {
                    Text(points[Int(x)].short).font(.caption2).foregroundStyle(Ink.text2).lineLimit(1).fixedSize()
                }
            }
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            Readout(title: chosen?.long ?? unit,
                    values: chosen.map { [("Wert", $0.value.map { Fmt.num($0, digits) + (unit.isEmpty ? "" : " " + unit) } ?? "keine Daten", color)] } ?? [])
            Chart {
                ForEach(points) { p in
                    if let value = p.value {
                        LineMark(x: .value("Zeit", Double(p.id)), y: .value(unit, value), series: .value("Stück", p.piece))
                            .foregroundStyle(color).lineStyle(StrokeStyle(lineWidth: 2.2, lineJoin: .round)).interpolationMethod(.monotone)
                        PointMark(x: .value("Zeit", Double(p.id)), y: .value(unit, value))
                            .foregroundStyle(color).symbolSize(chosen?.id == p.id ? 90 : points.count > 40 ? 0 : 22)
                    }
                }
            }
            .chartXScale(domain: -0.6 ... Double(max(1, points.count)) - 0.4)
            .chartYScale(domain: domain)
            .chartXSelection(value: $touched)
            .calmAxes(unit: "", x: xAxis)
            .sweep()
            .frame(height: height)
        }
        .sensoryFeedback(.selection, trigger: chosen?.id)
    }
}

/// A day curve as the bridge prepares it for its dashboards (x = 0 … 1 of the day),
/// with the working states of the heat pump as coloured stretches below.
struct BridgeDayChart: View {
    private struct Point: Identifiable {
        let id: Int
        let x: Double
        let y: Double
        let piece: String
    }

    private struct Line: Identifiable {
        let id: String
        let label: String
        let color: Color
        let fill: Bool
        let points: [Point]
        let raw: [Double?]
    }

    private let lines: [Line]
    private let bands: [(Double, Double, String)]
    private let legend: [(String, Color)]
    private let xs: [Double]
    @State private var touched: Double?

    init(chart: J) {
        let xs = chart.x.array.compactMap { $0.double }
        self.xs = xs
        lines = chart.series.array.filter { $0.axis.string != "pct" }.map { series in
            let raw = series.v.array.map { $0.double }
            let id = series.id.string ?? UUID().uuidString
            var piece = 0
            var points: [Point] = []
            for (index, value) in raw.enumerated() where index < xs.count {
                if let value { points.append(Point(id: index, x: xs[index], y: value, piece: "\(id)\(piece)")) } else { piece += 1 }
            }
            return Line(id: id, label: series.label.string ?? "", color: Ink.series(series.color.string), fill: series.fill.flag, points: points, raw: raw)
        }
        bands = chart.bands.array.compactMap { band in
            guard let a = band.a.double, let b = band.b.double, let kind = band.k.string else { return nil }
            return (a, b, kind)
        }
        legend = chart.legend.array.compactMap { item in item.label.string.map { ($0, Ink.series(item.color.string)) } }
    }

    private var index: Int? {
        guard let touched, !xs.isEmpty else { return nil }
        return xs.indices.min { abs(xs[$0] - touched) < abs(xs[$1] - touched) }
    }

    private static func clock(_ x: Double) -> String {
        let minutes = Int((x * 1440).rounded())
        return String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    private var readout: Readout {
        if let index {
            let values: [(String, String, Color)] = lines.map { line in
                let value = line.raw.indices.contains(index) ? line.raw[index] : nil
                return (line.label, value.map { Fmt.watts($0 * 1000) } ?? "–", line.color)
            }
            return Readout(title: BridgeDayChart.clock(xs[index]), values: values)
        }
        return Readout(title: "Leistung", values: lines.map { ($0.label, $0.label, $0.color) })
    }

    private var xAxis: some AxisContent {
        AxisMarks(values: [0, 0.25, 0.5, 0.75, 1]) { value in
            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6)).foregroundStyle(Color.white.opacity(0.06))
            AxisValueLabel {
                if let x = value.as(Double.self) { Text("\(Int((x * 24).rounded()))").font(.caption2).foregroundStyle(Ink.text2) }
            }
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            readout
            Chart {
                ForEach(lines) { line in
                    if line.fill {
                        ForEach(line.points) { p in
                            AreaMark(x: .value("Zeit", p.x), y: .value("kW", p.y), series: .value("Fläche", "f" + p.piece), stacking: .unstacked)
                                .foregroundStyle(LinearGradient(colors: [line.color.opacity(0.45), line.color.opacity(0.03)], startPoint: .top, endPoint: .bottom))
                        }
                    }
                    ForEach(line.points) { p in
                        LineMark(x: .value("Zeit", p.x), y: .value("kW", p.y), series: .value("Reihe", p.piece))
                            .foregroundStyle(line.color).lineStyle(StrokeStyle(lineWidth: 1.8))
                    }
                }
                if let index { RuleMark(x: .value("Zeit", xs[index])).foregroundStyle(Color.white.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1)) }
            }
            .chartXScale(domain: 0 ... 1)
            .chartXSelection(value: $touched)
            .calmAxes(unit: "kW", x: xAxis)
            .sweep()
            .frame(height: 190)
            if !bands.isEmpty {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.06))
                        ForEach(Array(bands.enumerated()), id: \.offset) { _, band in
                            Rectangle().fill(Ink.series(band.2))
                                .frame(width: max(1, (band.1 - band.0) * geo.size.width))
                                .offset(x: band.0 * geo.size.width)
                        }
                    }
                    .clipShape(Capsule())
                }
                .frame(height: 9)
                .accessibilityHidden(true)
                Legend(items: legend)
            }
        }
        .sensoryFeedback(.selection, trigger: index)
    }
}
