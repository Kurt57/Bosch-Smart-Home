import SwiftUI

/// The heat pump: what it does, how well, the day – and the way to every figure.
struct HeatView: View {
    @EnvironmentObject private var store: EnergyStore
    private let paths = ["tv/tech", "savings"]
    @Namespace private var space

    private var hp: J { store("tv/tech").hp }

    var body: some View {
        NavigationStack {
            Page("Wärme", sub: hp.model.string, tint: Ink.heat, second: Ink.water, paths: paths) {
                if hp.exists {
                    Hero(hp: hp)
                    NavigationLink { HeatDataView().zoomTarget("data", space) } label: { allData.zoomSource("data", space) }.buttonStyle(Squish()).entrance()
                    if hp.cop.exists { CopCard(cop: hp.cop) }
                    if hp.chart.exists {
                        Card("Heute", icon: "chart.xyaxis.line", tint: Ink.heat, trailing: hp.stand.string.map { "Stand \($0)" }) {
                            BridgeDayChart(chart: hp.chart)
                            FactGrid(facts: hp.today.array.compactMap { Fact($0) })
                        }
                    }
                    let life = hp.life.array.compactMap { Fact($0) }
                    if !life.isEmpty { Card("Seit Inbetriebnahme", icon: "clock.arrow.circlepath", tint: Ink.water) { FactRows(facts: life) } }
                    saved
                } else {
                    EmptyCard(icon: "flame", text: store("tv/tech").empty.string ?? "Die Wärmepumpe ist noch nicht mit der Bridge verbunden.", loading: !store.asked.contains("tv/tech"))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(.white)
        .polling(["tv/tech"], every: 20)
        .polling(["savings"], every: 300)
    }

    private var allData: some View {
        HStack(spacing: 14) {
            Image(systemName: "tablecells.fill").font(.title3).foregroundStyle(Ink.heat)
                .frame(width: 46, height: 46).background(Ink.heat.opacity(0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("Alle Daten").font(.system(size: 17, weight: .semibold, design: .rounded))
                Text("Jede Zahl je Tag, Monat und Jahr").font(.caption).foregroundStyle(Ink.text2)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Ink.text2)
        }
        .padding(14)
        .glass(tint: Ink.heat)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var saved: some View {
        if let item = store("savings").items.array.first(where: { $0.id.string == "hp" }) {
            Card("Gespart mit der Wärmepumpe", icon: "eurosign.circle.fill", tint: Ink.battery) {
                FactGrid(facts: [Fact("Insgesamt", item.total_txt.string ?? "–", item.since.string, tone: Ink.battery), Fact("Heute", item.today_txt.string ?? "–")])
                ForEach(item.lines.array.compactMap { $0.string }, id: \.self) { line in
                    Text(line).font(.caption).foregroundStyle(Ink.text2).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// The state, the power going in and the heat coming out, and the water temperatures.
private struct Hero: View {
    let hp: J
    @Environment(\.accessibilityReduceMotion) private var still

    private var color: Color {
        switch hp.tone.string {
        case "heat": return Ink.heat
        case "cold": return Ink.water
        case "muted": return Ink.neutral
        default: return Ink.tone(hp.tone.string) == .white ? Ink.heat : Ink.tone(hp.tone.string)
        }
    }

    private var resting: Bool { hp.tone.string == "muted" }

    private func tile(_ id: String) -> J { hp.tiles.array.first { $0.id.string == id } ?? J.none }
    private func temperature(_ id: String) -> String { hp.temps.array.first { $0.id.string == id }?.value.string ?? "–" }

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 18) {
                fan
                VStack(alignment: .leading, spacing: 4) {
                    Text(hp.state.string ?? "–").font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(color)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Text("\(tile("out").value.string ?? "–") draußen").font(.subheadline)
                    if let sub = tile("out").sub.string { Text(sub).font(.caption).foregroundStyle(Ink.text2) }
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 10) {
                power("Strom", tile("p"), Ink.grid)
                Image(systemName: "arrow.right").font(.headline).foregroundStyle(Ink.text2)
                power("Wärme", tile("h"), Ink.heat)
            }
            HStack(spacing: 0) {
                pipe("Vorlauf", temperature("sup"), Ink.heat)
                VStack(spacing: 4) {
                    Text(temperature("dt")).number(14)
                    LinearGradient(colors: [Ink.heat, Ink.water], startPoint: .leading, endPoint: .trailing).frame(height: 4).clipShape(Capsule())
                    Text("Spreizung").font(.caption2).foregroundStyle(Ink.text2)
                }
                .frame(maxWidth: .infinity)
                pipe("Rücklauf", temperature("ret"), Ink.water)
            }
            if let note = hp.note.string { Text(note).font(.caption).foregroundStyle(Ink.text2).frame(maxWidth: .infinity, alignment: .leading) }
        }
        .padding(18)
        .glass(28, tint: color)
        .entrance()
    }

    private var fan: some View {
        TimelineView(.animation(minimumInterval: 1 / 40, paused: still || resting)) { time in
            let turn = time.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2.4) / 2.4
            ZStack {
                Circle().fill(RadialGradient(colors: [color.opacity(0.4), color.opacity(0.06)], center: .center, startRadius: 4, endRadius: 50))
                Circle().strokeBorder(color.opacity(0.5), lineWidth: 2)
                Image(systemName: "fanblades.fill").font(.system(size: 50)).foregroundStyle(color)
                    .rotationEffect(.degrees(still || resting ? 0 : turn * 360))
            }
        }
        .frame(width: 96, height: 96)
        .shadow(color: color.opacity(resting ? 0 : 0.5), radius: 20)
        .accessibilityHidden(true)
    }

    private func power(_ name: String, _ tile: J, _ color: Color) -> some View {
        VStack(spacing: 3) {
            Text(name).font(.caption).foregroundStyle(Ink.text2)
            Value(tile.value.string ?? "–").number(27, .bold).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.6)
            Text(tile.sub.string ?? " ").font(.caption2).foregroundStyle(Ink.text2).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func pipe(_ name: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value).number(20).foregroundStyle(color)
            Text(name).font(.caption2).foregroundStyle(Ink.text2)
        }
        .frame(width: 92)
        .accessibilityElement(children: .combine)
    }
}

/// The measured COP on a scale with the range real systems reach and the datasheet.
private struct CopCard: View {
    let cop: J

    var body: some View {
        let low = cop.lo.double ?? 1, high = max(low + 0.1, cop.hi.double ?? 5)
        let marks = cop.marks.array
        Card("Arbeitszahl jetzt", icon: "gauge.with.needle.fill", tint: Ink.tone(cop.tone.string), trailing: cop.ds.double.map { "Datenblatt \(Fmt.num($0, 2))" }) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(Array(marks.enumerated()), id: \.offset) { _, mark in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(mark.label.string ?? "").font(.caption).foregroundStyle(Ink.text2)
                        Value(mark.value.string ?? "–").number(34, .bold).foregroundStyle(Ink.tone(mark.tone.string))
                        Text(mark.text.string ?? "").font(.caption2).foregroundStyle(Ink.text2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }
            GeometryReader { geo in
                let at = { (value: Double?) -> CGFloat in geo.size.width * CGFloat(min(1, max(0, ((value ?? low) - low) / (high - low)))) }
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.08)).frame(height: 12)
                    Capsule().fill(Ink.battery.opacity(0.4)).frame(width: max(4, at(cop.band_hi.double) - at(cop.band_lo.double)), height: 12).offset(x: at(cop.band_lo.double))
                    Rectangle().fill(.white).frame(width: 2, height: 22).offset(x: at(cop.ds.double) - 1)
                    ForEach(Array(marks.enumerated()), id: \.offset) { index, mark in
                        Circle().fill(index == 0 ? Ink.tone(mark.tone.string) : .clear)
                            .overlay(Circle().strokeBorder(index == 0 ? .white : Ink.tone(mark.tone.string), lineWidth: 2.5))
                            .frame(width: 20, height: 20).offset(x: at(mark.cop.double) - 10)
                            .shadow(color: Ink.tone(mark.tone.string).opacity(0.7), radius: 8)
                    }
                }
                .frame(height: 24)
            }
            .frame(height: 24)
            .accessibilityHidden(true)
            HStack {
                Text(Fmt.num(low, 0)).font(.caption2)
                Spacer()
                Text("grün = üblicher Bereich · Strich = Datenblatt").font(.caption2)
                Spacer()
                Text(Fmt.num(high, 0)).font(.caption2)
            }
            .foregroundStyle(Ink.text2)
            ForEach([cop.head.string, cop.advice.string].compactMap { $0 } + cop.notes.array.compactMap { $0.string }, id: \.self) { line in
                Text(line).font(.caption).foregroundStyle(Ink.text2).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
