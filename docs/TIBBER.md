# Tibber verbinden – echte Tarifpreise ⚡

Wenn du einen **Tibber**-Vertrag hast, kann die App deine **tatsächlichen
stündlichen Tarifpreise** anzeigen – statt der Schätzung „Börsenpreis +
Aufschlag". Diese Preise sind **all-in** (Energie + Netzentgelte + Steuern +
MwSt.), also genau das, was du wirklich pro kWh zahlst.

Sobald verbunden, nutzt der ganze **Tarif-Tab** deine Tibber-Preise:
Preiskurve, beste Zeiten für Warmwasser/Waschen/E-Auto, die **Live-Ampel**
(„jetzt guter Zeitpunkt?") und der **Smart-Timer**.

## So bekommst du den Token

1. Öffne **[developer.tibber.com](https://developer.tibber.com/)** und melde
   dich mit **deinem Tibber-Konto** an (dieselben Zugangsdaten wie in der
   Tibber-App).
2. Im Bereich **Access Token** einen persönlichen Token erzeugen bzw. kopieren.
3. In der App: **Setup → „Tibber verbinden"** → Token einfügen → **Verbinden**.

Der Token ist ein **Lese-Zugang** zu deinen Preis- und Verbrauchsdaten. Er wird
**nur lokal** auf deiner Bridge gespeichert (in `bridge/config.json`, per
`.gitignore` von Commits ausgeschlossen) – niemals im Code oder in der Cloud.

## Was genau angezeigt wird

* **Aktuelle & kommende Preise** (heute + morgen, sobald Tibber sie
  veröffentlicht) als **ct/kWh all-in**.
* Die **beste Startzeit** für flexible Lasten – im Smart-Timer wahlweise nach
  Preis, CO₂ oder PV-Überschuss.
* Eine **Live-Ampel**: kombiniert deinen aktuellen Preis mit der
  CO₂-Intensität des Netzes zu einer klaren „jetzt / später"-Empfehlung.

Für die **saisonale Kostenrechnung** (Tarif-Tab, „Welcher Tarif ist für dich am günstigsten?“) wird die
Tages-/Stundenkurve auf das typische Jahresprofil hochgerechnet, weil Tibber
nur die nächsten ~2 Tage liefert.

## Echter Gesamtverbrauch

Zusätzlich zu den Preisen liest die App deinen **tatsächlichen Verbrauch** aus
dem Tibber-Zähler – den **Netzzähler des ganzen Hauses**. Im Tab **Verbrauch → Verlauf**
erscheint dann die Karte **„Gesamtverbrauch (Tibber)"** mit den Tageswerten
(kWh + Kosten) der letzten 30 Tage. Das erfasst **alle** Verbraucher, auch die,
die die Bosch-Module nicht messen (Kühlschrank, Herd, Licht …) – eine gute
Gegenprobe zur gemessenen Smart-Home-Summe.

Route: `GET /api/tibber/consumption?resolution=DAILY&last=30`.

## Kein Tibber?

Ohne Tibber bleibt alles beim **kostenlosen Börsen-Feed** (EPEX Day-Ahead über
aWATTar) plus deinem eingetragenen **Aufschlag** und der **MwSt.** – siehe
**Setup → „Dynamischer Börsentarif"**. Beide Wege liefern **Bruttopreise**.

## Börsenpreis-Verlauf (ab v255)

Tab **Tarif**, Karte **📈 Börsenpreis-Verlauf**: die gespeicherten Day-Ahead-Preise (EPEX Spot über aWATTar)
für eine **Woche** (jeder Preis, seit Oktober 2025 an der Börse auch viertelstündlich), einen **Monat** oder ein
**Jahr** (je Tag Mittelwert und Spanne billigste–teuerste Stunde, im Jahr dazu die Monatsmittel), mit ◀ ▶, Datum und
→ heute zum Blättern. Darunter die **Farbkarte** (jeder Tag × jede Stunde, gleiche Farbskala für alle Zeiträume),
**ein typischer Tag** (im Jahr Sommer gegen Winter) und Kennzahlen: Ø Preis, billigste/teuerste Stunde, Anteil der
Stunden unter deinem Festpreis, Stunden mit negativem Börsenpreis, Ø Tagesspanne, Wochenende gegen Werktag und der
Vergleich mit dem Zeitraum davor. Alles zeitgewichtet (eine Viertelstunde zählt ein Viertel). Die gewählte Ansicht
merkt sich jedes Gerät selbst.

**Brutto und netto (ab v259):** Gespeichert wird der reine Börsenpreis (netto). Die App zeigt überall **brutto** =
netto × (1 + MwSt.) + Aufschlag – ungefähr, was eine kWh mit dynamischem Tarif kostet. MwSt. und Aufschlag kommen aus
dem Setup („Dynamischer Börsentarif“); mit Tibber schätzt die Bridge den Aufschlag aus deinen echten Tibber-Preisen
(Median über die Stunden, in denen beide Preise bekannt sind; Tibber-Preis − Börsenpreis × (1 + MwSt.)), sonst gilt
der Wert aus dem Setup. **Netto** steht nur dort in Klammern, wo es etwas sagt: beim Mittelwert, beim Preis jetzt,
in der Wochen-Ansicht beim Antippen, bei negativen Preisen (negativ wird nur der Börsenpreis; bei PV-Anlagen ab dem
25.02.2025 entfällt in solchen Stunden die Einspeisevergütung, meist erst mit Smart Meter) und beim Vergleich mit
dem Zeitraum davor (netto ändert sich prozentual stärker, Aufschlag und Steuern bleiben). Die Farbskala bleibt an
den Börsenpreis gebunden, die Legende zeigt die Bruttowerte. Der Jahresrückblick rechnet vergangene Jahre mit dem
heutigen Aufschlag.

**Sammeln:** Die Bridge speicherte die Preise schon vorher (Tabelle `spot_prices`), holte sie aber nur, während die App
offen war – so entstanden Lücken. Ab v255 läuft ein **Sammler in der Bridge**: beim Start und dann alle **3 Stunden**
holt er heute/morgen und füllt **fehlende Tage der letzten zwei Jahre** auf (ein Tag gilt mit weniger als 20 Stunden
als fehlend), neueste zuerst, höchstens 12 Abfragen zu je 30 Tagen pro Lauf und frühestens alle 15 Minuten neu
angestoßen – aWATTar bittet um sparsame Nutzung. Was aWATTar nicht hat, wird erst am nächsten Tag wieder versucht.
Voraussetzung: Börsentarif (Setup → „Dynamischer Börsentarif“) oder Tibber eingerichtet; in der Demo wird nichts
abgerufen (dort synthetische Preise).

Route: `GET /api/spot/history?days=7|30|365&end=YYYY-MM-DD` (ohne `end` bis heute; vor dem ersten gespeicherten
Preis wird auf den ersten Zeitraum mit Daten geschoben). Antwort: `daily` (`d`, `avg`, `min`, `max`, `min_ts`,
`max_ts`, `neg_h`, `cov_h`), `profile` (24 Stundenmittel), `stats`, `prev` (Zeitraum davor), für 7/30 Tage `slots`
`[ts, ct]`, für 30/365 Tage `grid` (Tag × 24 Stunden), für ein Jahr `months` und `split` (`sommer` = April–September,
`winter`), dazu `first_day`, `collecting`, `backfilling`, `last_error`, `surcharge_ct`, `vat` und `gross_basis`
(`setup` oder `tibber`); `stats.hist` zählt die Stunden je 1-ct-Band des Nettopreises (`lo` = erstes Band, `h` =
Stunden), damit die App die Stunden unter jedem Bruttopreis zählen kann. Zwischengespeichert: mit heute 15 min,
sonst 6 h. `GET /api/spot` liefert je Preis zusätzlich `net_ct` (bei Tibber der gespeicherte Börsenpreis derselben
Stunde, wenn vorhanden).

## Technik

* Endpoint: `https://api.tibber.com/v1-beta/gql` (GraphQL), Bearer-Token.
* Client: `bridge/tibber.py` (nur Standardbibliothek), gecacht ~15 min.
* Bridge-Routen: `POST /api/tibber/connect` (Token prüfen & speichern),
  `GET /api/tibber` (Status). Bei verbundenem Tibber liefert `GET /api/spot`
  die echten Preise mit `source: "tibber"`.
