# 🔆 Mikro-Wechselrichter (Growatt NEO & Co.) – ab v273

Ein Mikro-Wechselrichter (z. B. **Growatt NEO 800M-X**, Hoymiles, APsystems) hängt mit
seinen Modulen **hinter** dem Fronius-Smart-Meter, an einer Steckdose oder einem eigenen
Stromkreis. Der Zähler am Netzanschluss sieht seinen Strom nur als **weniger Bezug**
(oder mehr Einspeisung). Daraus folgt:

- Sein Ertrag fehlt in den Fronius-PV-Zahlen, also bei Erzeugung, Autarkie und Wirtschaftlichkeit.
- Der **Hausverbrauch** laut Fronius ist um genau seine Leistung zu klein. Fronius rechnet
  Verbrauch = eigene PV + Netz ± Batterie, und der Mikro-WR kommt darin nicht vor.

Mit den eigenen Werten des Mikro-WR zeigt die App beides getrennt und richtig.

## Wo in der App

**PV → ☀️ Meine Anlage → „🔆 Mikro-Wechselrichter“.** Die Karte erscheint auch ohne Fronius.

| Teil | Was es zeigt |
|---|---|
| Jetzt | aktuelle Leistung; Hinweis „am 800-W-Limit“, sobald er ≥ 97 % seiner Höchstleistung liefert |
| Kacheln | heute · diesen Monat · gesamt (laut Growatt) · **gespart in €** im Zeitraum |
| 🏠 Echter Hausverbrauch heute | Fronius-Verbrauch + Mikro-WR (nur für die Zeit, in der beide Werte da sind) |
| Tagesverlauf | 5-Minuten-Kurve des Mikro-WR mit der Limit-Linie, darüber Haus laut Fronius (gestrichelt) und tatsächlich |
| Tagesbalken (14/30/90 Tage) | je Tag **selbst genutzt** und **eingespeist**, im Tooltip die Stunden am Limit |
| Fakten | Eigenverbrauchsanteil, Stunden am Limit, Jahreshochrechnung und mit „Anschaffung“ die Amortisation |

### So wird gerechnet

- **Energie:** Trapez über die Messpunkte. Lücken über 15 Minuten werden nicht überbrückt.
- **Selbst genutzt / eingespeist:** Der Zähler kann Fronius- und Mikro-WR-Strom nicht
  unterscheiden. Die gemessene Einspeisung im selben 5-Minuten-Fenster wird deshalb
  **anteilig zur Erzeugung** aufgeteilt: Einspeisung × Mikro-WR ÷ (Fronius-PV + Mikro-WR).
  Das ist eine Näherung.
- **Gespart:** selbst genutzt × Strompreis + eingespeist × Einspeisevergütung, mit den Preisen
  aus den Einstellungen. Ohne Fronius-Daten ist die Aufteilung unbekannt, dann steht dort „–“.
- **Jahreshochrechnung:** die gemessenen Tage, gewichtet mit dem typischen Monatsprofil
  (ab 7 Tagen). Aus wenigen Winterwochen ist sie grob. Im Sommer kappt das Limit mehr.
- **Am Limit:** Zeit, in der zwei aufeinanderfolgende Messwerte ≥ 97 % der Höchstleistung
  lagen (Standard 800 W, einstellbar unter Setup → Verbindungen). Bei vier Modulen an einem
  800-W-Gerät ist das normal, es kappt die Mittagsspitze an klaren Tagen.

## In der Amortisation je String (ab v274)

Unter **PV → 🧮 Planen → „⚖️ Was amortisiert sich wie?“** ist der Mikro-WR eine **dritte
Zeile im Bestand** neben den zwei Fronius-Strings. Die Zeile erscheint, sobald Messwerte da
sind.

- **Modell:** kWp, Ausrichtung und Neigung trägst du direkt dort ein (Standard 1,8 kWp,
  Süd, 30°). Dazu kommt das AC-Limit (800 W). Kalibriert wird das Modell mit den gemessenen
  Tagen, genau wie die Strings: Die Messung zählt so stark, wie vom Modelljahr schon
  gemessen ist.
- **€/Jahr = fairer Anteil (Shapley):** Strings und Mikro-WR teilen sich mittags denselben
  Verbrauch und den Akku. Jeder Teil bekommt deshalb das Mittel seines Zusatznutzens über
  alle Reihenfolgen, in denen die drei dazukommen können. Die Summe ergibt den Nutzen der
  ganzen Anlage, geeicht an den Fronius-Messwerten. Daneben stehen „allein“ und
  „zuletzt dazugekommen“ sowie der bisher **gemessene** Nutzen des Mikro-WR.
- **Kosten:** deine Anschaffung, dasselbe Feld wie in der Mikro-WR-Karte. Daraus ergibt
  sich die Amortisation, und die Zeile „Ganze Anlage + Mikro-WR“ rechnet alles zusammen.
- **Neue Module** werden jetzt **zusätzlich** zum Mikro-WR gerechnet und bekommen nur, was
  Strings, Akku und Mikro-WR noch übrig lassen. Sind die Growatt-Module schon die geplanten
  neuen Module, ist die Neu-Tabelle also „noch mehr obendrauf“.
- „nicht mitrechnen“ blendet den Mikro-WR dort aus.

## Verbinden: zwei Wege

Es gibt **keinen großen Unterschied im Ergebnis**: Die Karte zeigt dieselben Werte. Für die
NEO-Serie gibt es **keine offizielle lokale Schnittstelle**. Das Gerät schickt seine Daten
alle ~5 Minuten in die Growatt-Cloud, und auch die Home-Assistant-Integration
*Growatt Server* liest nur diese Cloud.

| | Growatt direkt (Bridge) | Home Assistant |
|---|---|---|
| Was du brauchst | nur den API-Token aus der ShinePhone-App | HA + Integration *Growatt Server* (Cloud) oder **GroBro** (lokal) |
| Datenweg | Growatt-Cloud → Bridge | Cloud → HA → Bridge, bzw. mit GroBro lokal im WLAN → HA → Bridge |
| Auflösung | 5 Minuten, einige Minuten Verzug | je nach Integration, die Bridge liest den Sensor jede Minute |
| Frühere Tage | holt die Bridge nach (bis 45 Tage) | nur ab dem Zeitpunkt der Zuordnung |
| Ohne Internet | nein | mit GroBro ja |

Sind beide eingerichtet, nimmt die Bridge die Growatt-Werte, und der HA-Sensor wird dann nicht
zusätzlich gespeichert.

### A) Growatt direkt

1. **ShinePhone**-App → **Ich** (unten rechts) → auf den **Benutzernamen** tippen → **API Token**.
2. Schalter **„Use Status“** einschalten und den Token kopieren. **„Reopen“** erzeugt einen
   neuen, der alte ist dann ungültig. Mit einem Besucherzugang geht das nicht. Über die
   Weboberfläche erzeugte Tokens sollen laut Nutzerberichten nicht immer funktionieren.
3. In der App unter **Setup → 🔌 Verbindungen → „🔆 Mikro-Wechselrichter (Growatt) verbinden“**
   den Server wählen (Europa = `openapi.growatt.com`), den Token einfügen und **Verbinden** tippen.
   Bei mehreren Anlagen im Konto fragt die App, welche es ist.

Die Bridge benutzt die offizielle **Growatt OpenAPI V1** (Header `token`) und davon nur
**lesende Abfragen auf Anlagenebene**. Die funktionieren unabhängig von der Geräteserie;
die Geräte-Endpunkte der V1 sind für MIN/TLX und SPH dokumentiert, nicht ausdrücklich für NEO.

| Abfrage | wofür | wie oft |
|---|---|---|
| `plant/list` | Token prüfen, Anlage wählen | beim Verbinden |
| `plant/power?plant_id&date` | 5-Minuten-Kurve eines Tages | alle 5 Minuten für heute, dazu **ein** fehlender früherer Tag pro Runde |
| `plant/data?plant_id` | aktuelle Leistung, heute / Monat / gesamt | alle 5 Minuten |

Growatt begrenzt die Abfragen. Deshalb holt die Bridge frühere Tage nur einzeln nach,
45 Tage dauern so knapp 4 Stunden. Tage vor Inbetriebnahme, die leer zurückkommen, merkt sie
sich und fragt sie nicht erneut ab.

> ⚠️ **Der Token gibt vollen Zugriff auf dein Growatt-Konto** und könnte grundsätzlich auch
> Einstellungen ändern. Er steht **nur** in `bridge/config.json` (nicht im Repo). Kein
> Endpunkt gibt ihn zurück, und die Bridge sendet ausschließlich GET-Anfragen. **Trennen**
> löscht ihn, die gemessenen Werte bleiben.

### B) Home Assistant

- **Cloud:** die HA-Integration *Growatt Server* (Token oder Benutzername/Passwort).
- **Lokal ohne Cloud:** **[GroBro](https://github.com/robertzaage/GroBro)**, als HA-Add-on
  oder Container. Es liest die Daten des NEO im WLAN mit. Das ist ein Community-Projekt,
  kein Growatt-Produkt.
- Oder eine **Mess-Steckdose** (Shelly & Co.) vor dem Mikro-WR.

Dann den Leistungssensor im **E-Auto-Tab → „🔌 Wallbox & E-Auto: gemessen“ → Sensoren
zuordnen** als **„Neue Module (Mikro-WR)“** eintragen (W oder kW). Die Bridge liest ihn jede
Minute und speichert ihn zusätzlich für diese Karte.

## Bridge-API

| Endpunkt | |
|---|---|
| `GET /api/mpv?days=30` | Jetzt, heute/Monat, Tageswerte (`kwh`, `self`, `exp`, `lim_h`), Tageskurve (`t`, `w`, `load`), Zeitraum mit `value_eur`, `self_share`, `lim_h`; `live` = Growatt-Summen; `growatt`, `ha_mapped`, `last_error`. **Nie der Token.** |
| `POST /api/growatt/connect` | `{token, region: eu/us/cn, plant_id?}`: prüft per `plant/list` und speichert. Bei mehreren Anlagen kommt `{choose: true, plants}` zurück |
| `POST /api/growatt/disconnect` | löscht Token und Anlage |
| `POST /api/mpv/config` | `{cap_w}`: Höchstleistung 100–5000 W |

Gespeichert wird in der Tabelle `mpv_samples(ts, w, src)` mit `src` = `growatt`, `ha` oder
`demo`. Der Demo-Modus erfindet einen Mikro-WR mit 4 Modulen (~1,8 kWp) hinter 800 W, aus
derselben Wetterkurve wie die Demo-Fronius-Anlage, und ruft nie Growatt auf.

## Grenzen

- Die Werte stammen aus der Growatt-Cloud. Fällt die Cloud oder das WLAN des Geräts aus,
  fehlen sie, und Lücken bleiben Lücken. Lokal geht es nur über GroBro bzw. Home Assistant.
- Die Feldnamen von `plant/data` unterscheiden sich je nach Konto etwas. Fehlt ein Feld, zeigt
  die Karte stattdessen die aus der Kurve gerechneten Werte.
- Getestet wurde nur mit Demo-Daten und nachgebauten Growatt-Antworten, noch nicht mit
  einem echten Konto.

## Quellen

- [Growatt Server Open API protocol (PDF)](https://soulraven.github.io/growatt-monitor/assets/Growatt-Server-Open-API-protocol-standards.pdf)
- [Home Assistant: Growatt Server (Doku-Quelle)](https://github.com/home-assistant/home-assistant.io/blob/current/source/_integrations/growatt_server.markdown)
- [GroBro – lokale Growatt-Daten für HA](https://github.com/robertzaage/GroBro)
- [Grott – Issue zum NEO](https://github.com/johanmeijer/grott/issues/552)
- [Photovoltaikforum: NEO 800M-X und Home Assistant](https://www.photovoltaikforum.com/thread/232923-growatt-neo-800m-x-home-assistant/)
- [Homey-Forum: Growatt-Token, „Use Status“](https://community.homey.app/t/app-pro-cloud-official-growatt/134233?page=9)
- [growatt-mcp-server: Token = voller Zugriff](https://github.com/ratoshniuk/growatt-mcp-server)
