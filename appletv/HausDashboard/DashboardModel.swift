import AVFoundation
import Foundation
import SwiftUI
import UIKit

// What /api/tv delivers – every value is already a display text (German).
// All fields optional where the bridge may leave them out, so an older or
// newer bridge never breaks the decoding.

struct TVHeader: Decodable {
    let outdoor: String?
    let status: String?
    let hp: String?
    let sky: String?            // today's weather as an emoji, next to the outdoor temperature
}

struct TVAlert: Decodable, Identifiable {
    let id: String
    let level: String
    let icon: String
    let title: String
    let detail: String?
    let blink: Bool?
}

struct TVTile: Decodable, Identifiable {
    let id: String
    let icon: String?
    let label: String
    let value: String
    let sub: String?
    let tone: String?
    let pct: Double?            // 0 … 1 for shares (autark, Eigenverbrauch) – drawn as a ring
    let bar: Double?            // 0 … 1 progress (sun made today against the forecast) – a bar
}

struct TVRoom: Decodable, Identifiable {
    let id: String
    let name: String
    let temp: String
    let soll: String?
    let info: String?
    let tone: String?
    let t: Double?              // °C, for the thermometer bar
    let ref: Double?            // the wish (or a real setpoint) – marker on the bar
    let hum: Double?
}

/// Power right now in W, for the animated flow picture. Fronius signs:
/// battery > 0 discharging, < 0 charging; grid > 0 import, < 0 export.
struct TVLive: Decodable {
    let pv_w: Double?
    let load_w: Double?
    let batt_w: Double?
    let grid_w: Double?
    let soc: Double?
    let hp_w: Double?
}

struct TVEvent: Decodable, Identifiable {
    let id: String
    let day: String
    let time: String
    let title: String
    let loc: String?
    let now: Bool?
}

/// Feier-Modus: a birthday or anniversary (set in the app's Setup, or an
/// all-day calendar entry today) – a greeting in the header and confetti.
struct TVParty: Decodable, Equatable {
    let title: String
    let sub: String?
    let emoji: String?
}

/// Kinder-Routine: one task of one child.
struct TVRoutineItem: Decodable, Identifiable {
    let id: String
    let text: String
    let emoji: String?
    let done: Bool
}

struct TVRoutineKid: Decodable, Identifiable {
    let id: String
    let name: String
    let emoji: String?
    let items: [TVRoutineItem]
    let done: Int
    let total: Int
    let complete: Bool
    let stars: Int?             // the child's star account (Setup → Sterne)
    let first: Bool?            // finished first – one star extra
    let took: Int?              // seconds from the countdown's start to "all done"
    let in_time: Bool?          // … before the countdown ran out
}

/// The countdown of a routine (seconds since 1970) – the TV counts it down itself.
struct TVRoutineTimer: Decodable, Equatable {
    let start: Double
    let end: Double
    let min: Int?
    let auto: Bool?
}

/// A routine running now (the morning or the evening routine) – ticked off with the remote.
struct TVRoutine: Decodable, Identifiable {
    let id: String
    let title: String
    let emoji: String?
    let to: String?
    let kids: [TVRoutineKid]
    let all_done: Bool?
    let timer: TVRoutineTimer?  // running (or run out); nil: not started
    let timer_min: Int?         // the countdown's length, 0/nil: none set up
    let auto_at: String?        // starts by itself at …
    let done_text: String?      // "Alle fertig – gute Nacht! 🌙"
}

/// Familien-Board (Kanban): one task – shown read only on the TV.
struct TVBoardTask: Decodable, Identifiable {
    let id: String
    let title: String
    let who: [String]?          // "🦊 Name" – from Setup → Familien-Board
    let emoji: String?          // the task's own emoji (bridge ab v257)
    let due: String?            // "heute", "morgen", "Freitag", "überfällig" …
    let late: Bool?             // overdue
}

/// What is in progress and what comes next (changed in the app or on the wall iPad).
struct TVBoard: Decodable {
    let doing: [TVBoardTask]
    let todo: [TVBoardTask]
    let doing_n: Int?
    let todo_n: Int?
    let done_today: Int?
}

/// One camera at the house (set up in the app: Setup → Kameras). The bridge talks to
/// the camera; the Apple TV only gets the pictures and never the password.
struct TVCam: Decodable, Identifiable {
    let id: String
    let name: String
    let still: String           // path of the still picture (JPEG)
    let live: String            // path of the live video (HLS)
}

struct TVPayload: Decodable {
    let ok: Bool?
    let ts: Int?
    let stand: String?
    let live: TVLive?
    let header: TVHeader?
    let alerts: [TVAlert]?
    let more: Int?
    let flow: [TVTile]?
    let today: [TVTile]?
    let rooms: [TVRoom]?
    let events: [TVEvent]?
    let party: TVParty?
    let routines: [TVRoutine]?
    let radio: [TVRadioStation]?
    let news: [TVNews]?
    let ticker: [TVTickerItem]?
    let weather: TVWeather?
    let consumers: [TVConsumer]?
    let board: TVBoard?
    let cams: [TVCam]?
    let car: TVCar?
    let savings: TVSavings?
    let note: String?
}

/// What PV system, car and heat pump saved, today and so far. Every text comes
/// from the bridge (savings.py).
struct TVSavings: Decodable {
    let items: [TVSaving]
    let sum: TVSavingSum?
    let demo: Bool?
}

struct TVSaving: Decodable, Identifiable {
    let id: String
    let icon: String
    let label: String
    let since: String?
    let today_txt: String
    let total_txt: String
}

struct TVSavingSum: Decodable {
    let today_txt: String
    let total_txt: String
}

/// The car (BMW CarData through the bridge): battery, range, ready time, costs –
/// and when to plug in. Every text comes from the bridge (car_plan.py).
struct TVCar: Decodable {
    let title: String
    let tiles: [TVTile]
    let advice: String?
    let detail: String?
    let note: String?
}

/// One of the other big consumers right now, next to the heat pump: a measured
/// Smart Home device from 100 W, the rest of the house nothing measures on its
/// own (house − heat pump − devices, with the smart meter; named after a running
/// AEG appliance), or the smallest ones pooled.
struct TVConsumer: Decodable, Identifiable {
    let id: String
    let name: String
    let icon: String
    let w: Double?
    let value: String           // "2,1 kW"
    let sub: String?            // the room, "ungemessen", "noch 42 min", the pooled names
    let kind: String?           // dev, rest, more
}

/// "Sonne & Wetter": today and the next two days, and a tip when to run the
/// big appliances.
struct TVWeather: Decodable {
    let days: [TVWeatherDay]
    let tip: String?
    let note: String?
}

struct TVWeatherDay: Decodable, Identifiable {
    let id: String
    let label: String           // Heute, Morgen, weekday
    let icon: String
    let text: String            // sonnig, heiter, wechselhaft, trüb (+ Regen/Schnee/Nebel)
    let temp: String?           // "2° / 7°"
    let sun: String?            // "4,2 h Sonne"
    let share: Double?          // 0 … 1: sunshine as a share of daylight
    let pv: String?             // "≈ 12,4 kWh" expected from the PV system
    let pv_frac: Double?        // 0 … 1 against the sunniest of the three days
}

/// A headline from the feeds chosen in Setup.
struct TVNews: Decodable, Identifiable {
    let id: String
    let title: String
    let source: String
    let ago: String?
}

/// One piece of the running band: a football result or match, or a headline.
struct TVTickerItem: Decodable, Identifiable {
    let id: String
    let icon: String?
    let source: String?
    let text: String
}

/// What a station plays, as the bridge read it from the stream (GET /api/radio/now).
struct RadioNowAnswer: Decodable {
    let song: String?
    let cover: String?
    let meta: Bool?
}

/// A radio station from the app's Setup (found via radio-browser.info).
struct TVRadioStation: Decodable, Identifiable {
    let id: String
    let name: String
    let url: String
    let logo: String?           // the station's logo from the directory, if it has one
}

/// Apple's public iTunes search – used only to find the cover of the song the
/// radio plays (artist and title are sent, nothing else).
private struct ITunesAnswer: Decodable {
    struct Hit: Decodable {
        let artistName: String?
        let artworkUrl100: String?
    }
    let results: [Hit]
}

/// Plays a radio stream inside the app, so the dashboard stays in front. The
/// song now playing comes from the stream itself (Icecast/Shoutcast titles),
/// when the station sends it.
@MainActor
final class RadioPlayer: NSObject, ObservableObject, AVPlayerItemMetadataOutputPushDelegate {
    @Published private(set) var playingID: String?
    @Published private(set) var nowPlaying: String?
    @Published private(set) var problem: String?
    /// cover of the song now playing (streams rarely send pictures – it is
    /// looked up by artist and title); nil → the station's logo is shown
    @Published private(set) var cover: URL?
    private var player: AVPlayer?
    private var statusObservation: NSKeyValueObservation?
    private var coverTask: Task<Void, Never>?
    private var coverCache: [String: URL] = [:]
    /// asks the bridge what plays – it reads the stream's titles itself and finds the cover
    private var bridgeTask: Task<Void, Never>?
    /// the bridge knows this station's titles: the stream's own then only says "changed"
    private var bridgeKnows = false

    /// Click on a station: play it – or stop it, when it is the one playing.
    func toggle(_ station: TVRadioStation) {
        if playingID == station.id {
            stop()
        } else {
            play(station)
        }
    }

    func play(_ station: TVRadioStation) {
        stop()
        guard let url = URL(string: station.url) else {
            problem = "Die Adresse von \(station.name) ist ungültig."
            return
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        let item = AVPlayerItem(url: url)
        let output = AVPlayerItemMetadataOutput(identifiers: nil)
        output.setDelegate(self, queue: DispatchQueue.main)
        item.add(output)
        let name = station.name
        statusObservation = item.observe(\.status, options: [.new]) { [weak self] observed, _ in
            let failed = observed.status == .failed
            Task { @MainActor in
                guard failed, let self else { return }
                self.stop()
                self.problem = "\(name) spielt gerade nicht – der Sender ist nicht erreichbar."
            }
        }
        let newPlayer = AVPlayer(playerItem: item)
        player = newPlayer
        playingID = station.id
        nowPlaying = nil
        problem = nil
        newPlayer.play()
        let id = station.id
        Task { @MainActor [weak self] in
            self?.followBridge(id, fresh: true)
        }
    }

    func stop() {
        player?.pause()
        player = nil
        statusObservation = nil
        coverTask?.cancel()
        coverTask = nil
        bridgeTask?.cancel()
        bridgeTask = nil
        bridgeKnows = false
        playingID = nil
        nowPlaying = nil
        cover = nil
        problem = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// A new title from the stream: show it and look for its cover.
    private func setNowPlaying(_ text: String?) {
        guard text != nowPlaying else { return }
        nowPlaying = text
        coverTask?.cancel()
        cover = nil
        guard let text, let artist = RadioPlayer.split(text).artist else { return }
        if let known = coverCache[text] {
            cover = known
            return
        }
        let title = RadioPlayer.split(text).title
        coverTask = Task { [weak self] in
            let found = await RadioPlayer.findCover(artist: artist, title: title)
            guard !Task.isCancelled, let self else { return }
            if let found {
                if self.coverCache.count > 60 { self.coverCache.removeAll() }
                self.coverCache[text] = found
            }
            self.cover = found
        }
    }

    /// While a station plays: every 20 s – and right after the stream says the song
    /// changed – ask the bridge what plays and for the cover.
    @MainActor private func followBridge(_ stationID: String, fresh: Bool) {
        bridgeTask?.cancel()
        bridgeTask = Task { @MainActor [weak self] in
            var fresh = fresh
            while !Task.isCancelled {
                let answer = await RadioPlayer.askBridge(stationID, fresh: fresh)
                guard !Task.isCancelled, let self, self.playingID == stationID else { return }
                if let answer {
                    self.applyBridge(answer)
                }
                fresh = false
                // a stream without titles (or a bridge that cannot tell) is asked less often
                let seconds: UInt64 = answer?.meta == true ? 20 : 120
                try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            }
        }
    }

    /// The bridge's answer: when it can read the stream's titles, its title and
    /// cover win; otherwise the stream's own titles (as the Apple TV gets them) stay.
    @MainActor private func applyBridge(_ answer: RadioNowAnswer) {
        guard answer.meta == true else {
            bridgeKnows = false
            return
        }
        bridgeKnows = true
        let song = answer.song?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if song.isEmpty {                          // news, talk, ads: just the station
            if nowPlaying != nil {
                nowPlaying = nil
                coverTask?.cancel()
                cover = nil
            }
            return
        }
        let art = answer.cover.flatMap { URL(string: $0) }
        if song != nowPlaying {
            nowPlaying = song
            coverTask?.cancel()
            cover = art
        } else if let art, cover != art {
            cover = art
        }
    }

    /// GET /api/radio/now?id=… (nil when the bridge does not answer – an older
    /// bridge, say; then the stream's own titles are shown).
    nonisolated static func askBridge(_ stationID: String, fresh: Bool) async -> RadioNowAnswer? {
        let raw = UserDefaults.standard.string(forKey: "bridgeURL") ?? ""
        let path = "/api/radio/now?id=" + stationID + (fresh ? "&fresh=1" : "")
        guard let url = DashboardModel.endpoint(raw, path: path) else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.cachePolicy = .reloadIgnoringLocalCacheData
        guard let result = try? await URLSession.shared.data(for: request),
              (result.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONDecoder().decode(RadioNowAnswer.self, from: result.0)
    }

    /// Stream titles carry no character set and arrive read as Latin-1: UTF-8
    /// titles then look garbled ("Ã¼" for "ü"), Turkish Windows ones show "Þ"/"ý"
    /// for "Ş"/"ı" – both are put right here.
    nonisolated static func repair(_ text: String) -> String {
        for encoding in [String.Encoding.isoLatin1, .windowsCP1252] {
            if let bytes = text.data(using: encoding), bytes.contains(where: { $0 >= 0xC2 && $0 <= 0xF4 }),
               let fixed = String(data: bytes, encoding: .utf8), fixed != text {
                return fixed
            }
        }
        let turkish: [Character: Character] = ["Þ": "Ş", "þ": "ş", "Ð": "Ğ", "ð": "ğ", "Ý": "İ", "ý": "ı"]
        return String(text.map { turkish[$0] ?? $0 })
    }

    /// "Artist - Title" (the usual stream title) → its parts; anything else is
    /// taken as a plain title.
    nonisolated static func split(_ text: String) -> (artist: String?, title: String) {
        for separator in [" - ", " – ", " — "] {
            if let range = text.range(of: separator) {
                let artist = text[..<range.lowerBound].trimmingCharacters(in: .whitespaces)
                let title = text[range.upperBound...].trimmingCharacters(in: .whitespaces)
                if !artist.isEmpty && !title.isEmpty {
                    return (artist, title)
                }
            }
        }
        return (nil, text)
    }

    /// The cover from Apple's iTunes search – only when the artist found matches
    /// the one the station named (station slogans and ads get no stray cover).
    nonisolated static func findCover(artist: String, title: String) async -> URL? {
        let want = fold(artist)
        if want.isEmpty { return nil }
        for country in ["DE", "TR"] {
            var comps = URLComponents(string: "https://itunes.apple.com/search")
            comps?.queryItems = [
                URLQueryItem(name: "term", value: artist + " " + title),
                URLQueryItem(name: "media", value: "music"),
                URLQueryItem(name: "entity", value: "song"),
                URLQueryItem(name: "limit", value: "5"),
                URLQueryItem(name: "country", value: country)
            ]
            guard let url = comps?.url,
                  let result = try? await URLSession.shared.data(from: url),
                  let answer = try? JSONDecoder().decode(ITunesAnswer.self, from: result.0) else { continue }
            for hit in answer.results {
                guard let art = hit.artworkUrl100, let name = hit.artistName else { continue }
                let have = fold(name)
                if !have.isEmpty && (have.contains(want) || want.contains(have) || sharesWord(have, want)) {
                    return URL(string: art.replacingOccurrences(of: "100x100bb", with: "600x600bb"))
                }
            }
        }
        return nil
    }

    nonisolated static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    nonisolated static func sharesWord(_ a: String, _ b: String) -> Bool {
        func words(_ s: String) -> Set<String> {
            Set(s.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init).filter { $0.count >= 3 })
        }
        return !words(a).isDisjoint(with: words(b))
    }

    nonisolated func metadataOutput(_ output: AVPlayerItemMetadataOutput,
                                    didOutputTimedMetadataGroups groups: [AVTimedMetadataGroup],
                                    from track: AVPlayerItemTrack?) {
        // ICY streams send "StreamTitle"; others (HLS) title and artist apart
        var streamTitle: String?
        var title: String?
        var artist: String?
        var other: String?
        for group in groups {
            for item in group.items {
                guard let raw = item.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !raw.isEmpty else { continue }
                let text = RadioPlayer.repair(raw)
                if item.identifier == .icyMetadataStreamTitle {
                    streamTitle = streamTitle ?? text
                } else if item.commonKey == .commonKeyTitle {
                    title = title ?? text
                } else if item.commonKey == .commonKeyArtist {
                    artist = artist ?? text
                } else if item.identifier != .icyMetadataStreamURL {
                    other = other ?? text
                }
            }
        }
        var found = streamTitle
        if found == nil, let title {
            found = artist.map { $0 + " - " + title } ?? title
        }
        let text = found ?? other
        Task { @MainActor in
            if self.bridgeKnows, let id = self.playingID {
                self.followBridge(id, fresh: true)      // the song changed – the bridge reads it right
            } else {
                self.setNowPlaying(text)
            }
        }
    }
}

// MARK: - Technik (the hidden page: heat pump and PV system in detail)
//
// /api/tv/tech (bridge ab v258). Like /api/tv every text comes ready to show;
// the curves come as fractions of the day (x 0 … 1), so the app only draws.

/// One value with a label, e.g. "Laufzeit · 7 h 50 min · Heizen 7 h".
struct TVFact: Decodable, Identifiable {
    let id: String
    let label: String
    let value: String
    let sub: String?
    let tone: String?           // good / warn / bad / cold / heat / muted
}

/// A measured COP on the scale: "now" (5 minutes) or "hour" (the last hour).
struct TVCopMark: Decodable, Identifiable {
    let id: String
    let label: String
    let cop: Double
    let tone: String?
    let value: String           // "2,37"
    let text: String            // "78 % – gut, üblich"
    let sub: String?            // the datasheet there, when it differs
}

/// The live COP next to the datasheet at the same outdoor and flow temperature,
/// with the band that real systems usually reach (70–85 % of it).
struct TVCopScale: Decodable {
    let lo: Double
    let hi: Double
    let ds: Double              // the datasheet value
    let bandLo: Double
    let bandHi: Double
    let marks: [TVCopMark]
    let tone: String?
    let head: String
    let advice: String?
    let notes: [String]?

    enum CodingKeys: String, CodingKey {
        case lo, hi, ds, marks, tone, head, advice, notes
        case bandLo = "band_lo"
        case bandHi = "band_hi"
    }
}

struct TVChartSeries: Decodable, Identifiable {
    let id: String
    let label: String
    let color: String           // heat / hp / sun / house / green
    let v: [Double?]            // one value per x; null = no data (a gap)
    let fill: Bool?
    let axis: String?           // "pct": 0 … 100 over the full height
}

/// A stretch of the day in one state (heating, hot water, defrost, heater).
struct TVChartBand: Decodable {
    let a: Double
    let b: Double
    let k: String
}

struct TVChartLegend: Decodable, Identifiable {
    let id: String
    let label: String
    let color: String
}

struct TVChartYTick: Decodable {
    let v: Double
    let label: String
}

struct TVChartXTick: Decodable {
    let x: Double
    let label: String
}

struct TVChart: Decodable {
    let x: [Double]             // 0 … 1 of the day
    let series: [TVChartSeries]
    let bands: [TVChartBand]?
    let legend: [TVChartLegend]?
    let ymax: Double
    let unit: String?
    let yticks: [TVChartYTick]?
    let ticks: [TVChartXTick]?
    let now: Double?

    enum CodingKeys: String, CodingKey {
        case x, series, bands, legend, unit, yticks, ticks, now
        case ymax = "max"
    }
}

struct TVTechString: Decodable, Identifiable {
    let id: String
    let label: String
    let value: String
    let sub: String?
    let frac: Double            // against the strongest string
}

struct TVTechHP: Decodable {
    let title: String
    let model: String?
    let state: String
    let icon: String?
    let tone: String?
    let stand: String?
    let note: String?
    let tiles: [TVTile]
    let temps: [TVFact]
    let cop: TVCopScale?
    let chart: TVChart?
    let today: [TVFact]
    let life: [TVFact]
}

struct TVTechPV: Decodable {
    let title: String
    let model: String?
    let state: String?
    let tone: String?
    let tiles: [TVTile]
    let strings: [TVTechString]
    let chart: TVChart?
    let today: [TVFact]
    let battery: [TVFact]
    let inverter: [TVFact]
}

struct TVTech: Decodable {
    let ok: Bool?
    let ts: Int?
    let stand: String?
    let demo: Bool?
    let hp: TVTechHP?
    let pv: TVTechPV?
    let empty: String?
}

/// Polls /api/tv/tech every 20 seconds while the Technik page is open.
@MainActor
final class TechModel: ObservableObject {
    @Published var payload: TVTech?
    @Published var error: String?

    private var loop: Task<Void, Never>?

    func start() {
        loop?.cancel()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                await self?.load()
                try? await Task.sleep(nanoseconds: 20_000_000_000)
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
    }

    func load() async {
        let raw = UserDefaults.standard.string(forKey: "bridgeURL") ?? ""
        guard let url = DashboardModel.endpoint(raw, path: "/api/tv/tech") else {
            error = "Bitte zuerst die Adresse der Bridge eintragen (⚙︎ auf der ersten Seite)."
            return
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 25            // the first call may compute the heat-pump analysis
        request.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard code == 200 else {
                error = code == 404
                    ? "Die Bridge kennt die Technik-Seite noch nicht – bitte die Bridge aktualisieren (ab v258)."
                    : "Die Bridge antwortet mit Fehler \(code)."
                return
            }
            do {
                payload = try JSONDecoder().decode(TVTech.self, from: data)
                error = nil
            } catch {
                self.error = "Die Antwort der Bridge passt nicht zu dieser App – bitte Bridge und App auf denselben Stand bringen."
            }
        } catch {
            self.error = "Bridge nicht erreichbar – \(error.localizedDescription)"
        }
    }
}

/// Why there is no picture – in a few words from the bridge.
private struct CamProblem: Decodable {
    let short: String?
    let kind: String?
}

/// The still picture of one camera, renewed for as long as its tile is on the screen.
@MainActor
final class CamPicture: ObservableObject {
    @Published private(set) var image: UIImage?
    @Published private(set) var taken: Date?
    @Published private(set) var problem: String?

    /// Runs until the tile goes away.
    func follow(_ cam: TVCam) async {
        while !Task.isCancelled {
            let seconds = await load(cam)
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
        }
    }

    /// One look at the camera; returns in how many seconds to look again.
    private func load(_ cam: TVCam) async -> UInt64 {
        let raw = UserDefaults.standard.string(forKey: "bridgeURL") ?? ""
        guard let url = DashboardModel.endpoint(raw, path: cam.still) else { return 10 }
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.cachePolicy = .reloadIgnoringLocalCacheData
        guard let answer = try? await URLSession.shared.data(for: request),
              let http = answer.1 as? HTTPURLResponse else {
            if !Task.isCancelled { problem = "Die Bridge antwortet nicht" }
            return 10
        }
        if http.statusCode == 200, let picture = UIImage(data: answer.0) {
            let seconds = http.value(forHTTPHeaderField: "X-Picture-Time").flatMap { Double($0) }
            image = picture
            taken = seconds.map { Date(timeIntervalSince1970: $0) } ?? Date()
            problem = nil
            return 30
        }
        let why = try? JSONDecoder().decode(CamProblem.self, from: answer.0)
        if why?.kind == "starting" { return 3 }        // the bridge is just connecting
        problem = why?.short ?? "Gerade kein Bild"
        return 15
    }
}

/// The live video of one camera. The bridge only repacks the camera's picture (HLS);
/// that costs a few seconds – without delay it is in the Home app.
@MainActor
final class CamLive: ObservableObject {
    /// what to say instead of the picture; nil: it runs
    @Published private(set) var message: String? = "Livebild startet …"
    @Published private(set) var failed = false
    let player = AVPlayer()

    /// Runs until the live picture is closed or another camera is chosen: starts the
    /// video, watches it and starts it again when it breaks off.
    func follow(_ cam: TVCam, muted: Bool) async {
        failed = false
        message = "Livebild startet …"
        player.isMuted = muted
        var breaks = 0                                 // broke off so often within a short time
        while !Task.isCancelled {
            let raw = UserDefaults.standard.string(forKey: "bridgeURL") ?? ""
            guard let url = DashboardModel.endpoint(raw, path: cam.live) else { return }
            let why = await CamLive.whyNot(url)
            if Task.isCancelled { return }
            if let why {
                failed = true
                message = why
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                continue
            }
            let item = AVPlayerItem(url: url)
            player.replaceCurrentItem(with: item)
            player.play()
            let began = Date()
            await watch(item)
            if player.currentItem === item {           // not yet taken over by the next camera
                player.replaceCurrentItem(with: nil)
            }
            if Task.isCancelled { return }
            breaks = Date().timeIntervalSince(began) > 30 ? 1 : breaks + 1
            failed = breaks > 2
            message = failed ? "Das Livebild bricht immer wieder ab" : "Die Verbindung wird erneuert …"
            try? await Task.sleep(nanoseconds: failed ? 8_000_000_000 : 2_000_000_000)
        }
    }

    /// Comes back when the video broke off – or stood still for 15 seconds.
    private func watch(_ item: AVPlayerItem) async {
        var place = -1.0
        var moved = Date()
        while !Task.isCancelled && item.status != .failed {
            let now = item.currentTime().seconds
            if player.timeControlStatus == .playing && now.isFinite && now != place {
                place = now
                moved = Date()
                if message != nil {
                    message = nil
                    failed = false
                }
            } else if Date().timeIntervalSince(moved) > 15 {
                break
            }
            try? await Task.sleep(nanoseconds: 500_000_000)
        }
    }

    /// Asks the bridge for the video: it answers as soon as there is some (nil) – or
    /// says why there is none.
    nonisolated private static func whyNot(_ url: URL) async -> String? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 40
        request.cachePolicy = .reloadIgnoringLocalCacheData
        guard let answer = try? await URLSession.shared.data(for: request) else {
            return "Die Bridge antwortet nicht"
        }
        if (answer.1 as? HTTPURLResponse)?.statusCode == 200 { return nil }
        return (try? JSONDecoder().decode(CamProblem.self, from: answer.0))?.short ?? "Gerade kein Livebild"
    }
}

@MainActor
final class DashboardModel: ObservableObject {
    @Published var payload: TVPayload?
    @Published var error: String?
    @Published var lastOK: Date?

    private var loop: Task<Void, Never>?

    /// Polls the bridge every 15 seconds while the app is in front.
    func start() {
        loop?.cancel()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                await self?.load()
                try? await Task.sleep(nanoseconds: 15_000_000_000)
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
    }

    func load() async {
        let raw = UserDefaults.standard.string(forKey: "bridgeURL") ?? ""
        guard let url = DashboardModel.endpoint(raw) else {
            error = "Bitte die Adresse der Bridge eintragen – Mitte der Fernbedienung drücken (⚙︎ oben rechts)."
            return
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if code == 401 {                    // a bridge with a password: show the code to confirm
                error = "Dieses Apple TV ist noch nicht freigegeben."
                payload = nil
                BridgeLogin.shared.needed = true
                return
            }
            guard code == 200 else {
                error = code == 403
                    ? "Die Bridge lehnt den Zugriff ab (403) – ist das Apple TV im Heimnetz?"
                    : "Die Bridge antwortet mit Fehler \(code) – ist sie aktuell (ab v219)?"
                return
            }
            payload = try JSONDecoder().decode(TVPayload.self, from: data)
            error = nil
            lastOK = Date()
        } catch {
            self.error = "Bridge nicht erreichbar – \(error.localizedDescription)"
        }
    }

    /// Kinder-Routine: tick (or untick) a task with the remote; the bridge keeps
    /// the list, so the wall dashboard shows the same at once.
    func toggleRoutine(routine: String, kid: String, item: String) async {
        let raw = UserDefaults.standard.string(forKey: "bridgeURL") ?? ""
        guard let url = DashboardModel.endpoint(raw, path: "/api/routine/toggle") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["routine": routine, "kid": kid, "item": item])
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if code != 200 {
                error = "Abhaken hat nicht geklappt (Fehler \(code))."
            }
        } catch {
            self.error = "Abhaken hat nicht geklappt – \(error.localizedDescription)"
        }
        await load()
    }

    /// Kinder-Routine: start the countdown ("Los!") or stop it with the remote –
    /// it runs in the bridge, so the wall dashboard counts down the same time.
    func routineTimer(routine: String, start: Bool) async {
        let raw = UserDefaults.standard.string(forKey: "bridgeURL") ?? ""
        guard let url = DashboardModel.endpoint(raw, path: "/api/routine/timer") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["routine": routine, "start": start]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if code != 200 {
                error = "Countdown hat nicht geklappt (Fehler \(code))."
            }
        } catch {
            self.error = "Countdown hat nicht geklappt – \(error.localizedDescription)"
        }
        await load()
    }

    /// "192.168.2.20", "mac.local:8090", "http://…/" → http://…:8090/api/tv
    nonisolated static func endpoint(_ raw: String, path: String = "/api/tv") -> URL? {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return nil }
        let lower = s.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") {
            s = "http://" + s
        }
        while s.hasSuffix("/") { s.removeLast() }
        guard let base = URL(string: s) else { return nil }
        if base.port == nil && base.scheme == "http" && base.path.isEmpty {
            s += ":8090"            // the bridge's default port
        }
        return URL(string: s + path)
    }
}
