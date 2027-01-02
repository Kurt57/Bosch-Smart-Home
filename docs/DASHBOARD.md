# Wohn-Dashboard (`…/#dash`), Haus-Dashboard (`…/#dash2`) und 3D-Haus (`…/#dash3`)

Vollbild-Ansicht für ein Wand-iPad oder ein altes Tablet: die App mit `#dash` am Ende der
Adresse öffnen (z. B. `http://<bridge>:8090/#dash`) und zum Homescreen hinzufügen.

Alle Einstellungen dazu stehen in der App unter **Setup → 📺 Wohn-Dashboard** (Unter-Tab, ab v246):
Dashboard öffnen, Wohn-Dashboard, Kinder-Routine, Sterne, Familien-Board, Kalender, Stundenplan, Müllabfuhr,
Fußball, Nachrichten, Radio und Musik.

* **Hell/Dunkel:** dunkel ist Standard; der Knopf 🌙/☀️ oben schaltet um, die Wahl bleibt auf
  diesem Gerät gespeichert.
* **Hinweis-Kacheln** oben – nur was gerade Aufmerksamkeit braucht, Dringendes pulsiert:
  * 🪟/🚪 Fenster oder Tür offen – ab 10 Minuten pulsierend (einstellbar), rot bei laufender
    Heizung, Kälte draußen oder „Abwesend“. Die Dauer zählt ab dem Moment, ab dem die Bridge das
    Öffnen bemerkt hat.
  * 🌬️ lüften (Feuchte/Luftqualität), 🥶 Raum deutlich unter Soll.
  * 📅 Termin in der nächsten Stunde, 🗑️ Mülltonnen am Vorabend (ab 16 Uhr) und am Morgen.
  * 🔋 Batterie lädt aus dem Netz, ☀️/♨️ PV-Anlage oder Wärmepumpe ohne aktuelle Werte,
    ⚡ sehr hoher Verbrauch.
* **Banner:** nur wenn es etwas zu tun gibt – PV-Überschuss jetzt nutzen bzw. Börsenstrom
  günstig/teuer. Die Geldbilanz der PV-Anlage steht in „Heute“ (siehe unten).
* **Termine:** heute, morgen und die nächsten Tage aus deinen Kalendern und der Müllabfuhr. Auf
  breiten Bildschirmen (ab etwa 760 Pixel, z. B. iPad) stehen Termine und Stundenplan nebeneinander.
* **Energiefluss:** Sonne, Batterie, Haus, Netz – gemessen vom Wechselrichter – und vom Haus aus
  Linien zu den größten Verbrauchern (Wärmepumpe, Geräte, nicht einzeln gemessener Rest).
* **Heute** (mit PV-Anlage und Smart Meter): ein Ring mit der **Autarkie** – dem Anteil deines
  Verbrauchs, der nicht aus dem Netz kam – und daneben der Wert von gestern. Kacheln: **Sonne**
  (kWh, wie viel davon selbst genutzt), **verbraucht** (mit Wärmepumpe und ihrem Sonnenanteil),
  **aus dem Netz** (und eingespeist), **gespart** (€, davon Einspeisung; dazu „+ ≈ … € im Akku“, solange heute
  Geladenes noch nicht verbraucht ist – siehe [FRONIUS.md](FRONIUS.md#so-rechnet-gespart)), **Batterie** (jetzt und
  heute min–max) und **CO₂ vermieden** (Sonnenstrom × CO₂-Gehalt des Netzstroms in derselben
  Stunde, dasselbe Modell wie im Tab Tarif – eine Schätzung). Darunter 7 Tage, Monat, seit
  Anschluss und der beste Sonnentag. Auf breiten Bildschirmen (iPad quer) neben dem Energiefluss.
* **Räume:** Temperatur, Soll, Fenster, Luft.

**Einstellungen:** Setup → **🖥️ Wohn-Dashboard** – ab wie vielen **Sekunden** der Fenster-Hinweis
blinkt (Standard 600 s; zum Testen z. B. 1 s) und wie viele **Abende vorher** der Tonnen-Hinweis
erscheint (Standard 1). Gilt für alle Geräte; ein laufendes Dashboard übernimmt die Werte innerhalb
einer Minute. Ist ein Fenster offen, schaut das Dashboard alle 20 Sekunden nach. Dort auch fürs Apple TV:
ab welcher Leistung ein Gerät mit Messung (Standard 100 W) und der „Rest im Haus“ (Standard 150 W) als
**weitere Verbraucher** unter dem Energiefluss erscheinen – mit Vorschau, was gerade gemessen wird
([APPLETV.md](APPLETV.md)).

Auf Handy-Breite rutschen Außentemperatur und „aktualisiert“ in eine zweite Zeile, damit die
Knöpfe oben (Zuhause/Abwesend, Hell/Dunkel, ✕) im Bild bleiben.

## Haus-Dashboard (`…/#dash2`)

Die zweite Dashboard-Seite zeigt die PV-Anlage als **Haus-Grafik** (eigene Zeichnung): Dach mit
Modulen, Wechselrichter und Batterie an der Hauswand, Garage mit Auto und Wallbox, Wärmepumpe und
der Hausanschluss am Mast. Hell, im Stil einer Hersteller-App. Öffnen: `…/#dash2`, Setup →
**🏡 Haus-Dashboard**, oder im Wohn-Dashboard nach links wischen bzw. unten auf den zweiten Punkt
tippen (zurück: nach rechts wischen oder der erste Punkt).

* **Kopf:** „Zuhause“ mit Status – grün **Normal**, wenn der Wechselrichter aktuelle Werte liefert
  (höchstens 2 Minuten alt), sonst orange. Der Haus-Blitz-Knopf zeigt den **Notstrom-Status**
  (GEN24 `BackupMode`; wird er nicht gemeldet, steht das dabei), „…“ führt zum Wohn-Dashboard, zur
  PV-Auswertung oder zurück in die App.
* **Werte am Haus** (gemessen vom Wechselrichter und Smart Meter, alle 10 Sekunden):
  **Solar** (PV-Leistung), **Andere Lasten** (Hausverbrauch ohne Wallbox), **Batterie** (Lade- bzw.
  Entladeleistung und Ladestand; orange unter 15 %), **Stromnetz** (Bezug oder Einspeisung) und
  **Wallbox**. Die Leitungen zeigen mit laufenden Strichen, wohin der Strom gerade fließt.
* **Wallbox:** Der Wechselrichter misst keine Wallbox. Die Karte zeigt einen Wert nur, wenn ein
  gemessenes Gerät in der App „Wallbox“, „Ladestation“, „Ladepunkt“ oder „E-Auto“ heißt (Name in
  der Geräteliste); sonst steht dort „keine Messung“ statt erfundener 0 W.
* **Tägliche Energie:** drei Reiter – ⚡ **Solar** (heute erzeugt, Ring = Eigenverbrauchsquote,
  selbst genutzt/eingespeist), 🔋 **Batterie** (lädt/entlädt/Standby, verbleibende Energie =
  Ladestand × Kapazität laut Wechselrichter, Ring = Ladestand, heute auf- und entladen) und
  **Netz** (Bezug/Einspeisung jetzt, Ring = Autarkie heute, bezogen/eingespeist). Das
  Balken-Symbol öffnet die PV-Auswertung, ein Tipp auf „Solar ›“ ebenfalls.
* Ohne verbundene PV-Anlage stehen überall Striche und ein Hinweis aufs Setup.

## 💶 Gespart: PV-Anlage, E-Auto, Wärmepumpe (ab v290)

Alle Dashboards (Wohn-Dashboard, Haus-Dashboard, 3D-Haus, Apple TV) zeigen je **„heute“** und **„insgesamt“**, dazu die Summe
(im 3D-Haus ohne Summe). Was nicht verbunden ist, fehlt einfach. „So wird gerechnet“ klappt den Rechenweg auf.
Gerechnet wird auf der Bridge (`bridge/savings.py`, `GET /api/savings`).

| | Rechnung | „insgesamt“ ab |
|---|---|---|
| ☀️ **PV-Anlage** | (Verbrauch − Netzbezug) × Strompreis + Einspeisung × Vergütung | erster Messung der Bridge, auch über 400 Tage hinaus. War die Anlage vorher schon in Betrieb und liefern Wechselrichter und Zähler ihre Zählerstände, kommt die Zeit davor als Schätzung dazu („≈“, „seit Inbetriebnahme“). |
| 🚗 **E-Auto** | km × (Sprit je 100 km − Strom je 100 km) | erstem Kilometerstand aus BMW CarData. Mit **Kilometerstand bei Übernahme** (PV → E-Auto → „Laden, Kosten & Reichweite“ → ⚙️ Einstellungen, Neuwagen: 0) zählen alle Kilometer. |
| ♨️ **Wärmepumpe** | Wärme ÷ 90 % × Gaspreis − Strom × Strompreis (bzw. Wärmepumpen-Tarif) | Inbetriebnahme (Zähler der Wärmepumpe) |

- **Nichts doppelt:** Auto und Wärmepumpe rechnen mit dem Netzpreis, auch wenn der Strom vom Dach kam. Dieser Vorteil steckt schon in
  der PV-Zahl. Deshalb ist die Wärmepumpe hier niedriger als in der Karte „Wärmepumpe oder Gas?“, die Sonnenstrom, Grundpreis und
  Wartung mitrechnet.
- **Rot mit Minus** heißt: an dem Tag teurer als der Vergleich, z. B. die Wärmepumpe bei starkem Frost.
- **Annahmen**, solange nichts eingetragen ist: 7 l/100 km, 1,80 €/l, Gas 13 ct/kWh. Alles mit heutigen Preisen, ohne Gewähr.
- Ein Mikro-Wechselrichter hinter dem Zähler ist nicht enthalten. Kaufpreise sind nicht abgezogen.
- Im 3D-Haus blendet ⚙️ „Werte zeigen“ auch diese Zeile aus.

## Stundenplan

Setup → **🎒 Stundenplan im Wohn-Dashboard**: eine Zeile je Stunde im Format
`08:10-08:55 | Mo | Di | Mi | Do | Fr` („-“ = frei), darunter eine Vorschau. Das Dashboard zeigt
den heutigen bzw. – nach Schulschluss, am Wochenende, an Feiertagen – den nächsten Schultag mit
der laufenden Stunde und dem Schulschluss. Hinweise: „Morgen Sport – Sportsachen einpacken“ ab
16 Uhr, „Heute Sport“ morgens vor Schulbeginn, „Schule aus um …“ in der letzten halben Stunde.
Feiertage in NRW werden selbst berechnet; **Ferien** und bewegliche Ferientage als ganztägigen
Termin mit „Ferien“ oder „schulfrei“ im Namen in den Kalender eintragen. Der Plan liegt wie die
übrigen App-Einstellungen in der Bridge, nicht im Repository.

## Kalender

Setup → **📅 Kalender im Wohn-Dashboard** → Adresse einfügen → „Speichern & prüfen“.

* **iPhone (iCloud):** Kalender-App → *Kalender* → ⓘ neben dem Kalender → *Öffentlicher
  Kalender* einschalten → *Link teilen …* (beginnt mit `webcal://`).
* **Google:** Kalender-Einstellungen → *Privatadresse im iCal-Format*.

Mehrere Kalender: eine Adresse pro Zeile. Die Adressen stehen nur in `bridge/config.json`
(nicht im Repository); wer eine Adresse kennt, kann den Kalender lesen. Die Bridge holt die
Kalender alle 15 Minuten (`bridge/calendar_ics.py`, nur lesend; Wiederholungen, Ausnahmen,
ganztägige Termine und Zeitzonen werden berücksichtigt).

## Feier-Modus (Geburtstag, Jahrestag)

Setup → **🖥️ Wohn-Dashboard** → *🎉 Feier-Modus*: Glückwunsch eintippen (optional) → **„Heute feiern“**.
Dann zeigen Wohn-Dashboard, Haus-Dashboard und Apple TV den Glückwunsch mit **Konfetti** (beim Öffnen,
alle 10 Minuten und beim Antippen des Banners); im Wohn-Dashboard leuchtet der Hintergrund in Partyfarben, die
App selbst grüßt am Feiertag einmal pro Gerät. Von selbst feiert das Dashboard an einem **ganztägigen
Kalendertermin** mit „Geburtstag“, „Birthday“, „Doğum Günü“, „Jahrestag“, „Hochzeitstag“ oder 🎂 im Namen
(abschaltbar: „Geburtstage aus dem Kalender automatisch feiern“). **„Beenden“** schaltet ihn für den Tag ab,
um Mitternacht endet er ohnehin. Der Text wird wie die übrigen Einstellungen in der Bridge gespeichert
(`bhe_party_text`, `bhe_party_date`, `bhe_party_off`, `bhe_party_auto`) – nichts davon steht im Repository.
Mit „Bewegung reduzieren“ in den Bedienungshilfen gibt es den Glückwunsch ohne Konfetti.

## Fußball im Kalender

Setup → **⚽ Fußball im Kalender**: Mannschaft suchen (Vereine und Nationalmannschaften; Nationalmannschaften
auch auf Deutsch, z. B. „Türkei“ oder „turkei“, und so angezeigt; türkische Buchstaben gehen) → mit ＋ übernehmen, bis zu 8. Die Bridge holt die
nächsten und die letzten Spiele alle 3 Stunden aus dem freien Verzeichnis **TheSportsDB** (gesendet werden nur der
Name bei der Suche bzw. die Nummer der Mannschaft) und trägt sie als Termine ein: im Wohn-Dashboard und auf dem
Apple TV, eine Stunde vorher als Hinweis; auf dem Apple TV laufen Ergebnisse und nächste Spiele durchs Laufband.
Anstoßzeiten kommen aus dem Verzeichnis in UTC und werden in Ortszeit gezeigt. Live-Spielstände bietet der freie
Zugang nicht – das Ergebnis steht da, sobald das Verzeichnis es hat. Ob der freie Zugang alle Spiele einer
Mannschaft liefert, legt der Anbieter fest; im Setup siehst du sofort, ob die Suche klappt.

## Nachrichten

Setup → **📰 Nachrichten**: einen Vorschlag antippen (tagesschau, Deutschlandfunk, SPIEGEL, ZEIT, kicker, NTV,
Hürriyet, BBC) oder eine RSS-/Atom-Adresse eintragen – jeder Feed wird vor dem Übernehmen geprüft (die Vorschläge
sind Adressen, die die Sender veröffentlichen; ändert einer seine Adresse, meldet die Prüfung das). Bis zu 6 Feeds;
die Bridge holt sie alle 15 Minuten im Hintergrund (`GET /api/news`) und behält nur Titel, Link und Zeit. Im
Wohn-Dashboard steht eine Liste der neuesten Schlagzeilen, auf dem Apple TV laufen sie durchs Laufband und stehen
weiter unten als Liste. Feeds mit DOCTYPE-Angabe werden aus Sicherheitsgründen nicht gelesen.

## Kinder-Routine

Setup → **🧒 Kinder-Routine**: einschalten, zwei Namen (mit Tier-Symbol) und zwei Routinen, jede zum Aufklappen:

| | Standard | einstellbar |
|---|---|---|
| ☀️ **Morgenroutine** | Mo–Fr 06:30–07:45, Countdown 20 Min., mit Beispielaufgaben (Bett machen, Anziehen, Frühstücken, Zähne putzen, Haare kämmen, Schulranzen & Brotdose, Jacke & Schuhe) | an/aus, Uhrzeit, Wochentage, Countdown, Auto-Start, Aufgaben |
| 🌙 **Abendroutine** | täglich 18:30–20:30, Countdown 30 Min. | dasselbe |

Aufgaben: eine pro Zeile, ein Emoji vorne ist erlaubt; eine Zeile `Name: Aufgabe` gilt nur für dieses Kind (z. B. den
Schulranzen nur für das Schulkind). Während der Uhrzeit steht im Wohn-Dashboard je Kind eine **Abhakliste** mit großen
Tippflächen und Fortschrittsbalken, auf dem Apple TV dieselbe Liste zum Abhaken mit der Fernbedienung. Die Bridge
führt die Häkchen (`GET /api/routine`, `POST /api/routine/toggle`), deshalb sehen iPad, Handy und Fernseher immer
denselben Stand; um Mitternacht beginnt ein neuer Tag (eine Routine über Mitternacht gehört zum Abend, an dem sie
begann). Setups von vor v244 bekommen die Morgenroutine mit den Beispielen automatisch dazu.

**Countdown ⏱️:** Im Kopf der Routine steht **„▶︎ Los! 30 Min.“** – antippen (oder auf dem Apple TV anklicken), dann
zählt die Zeit rückwärts, mit einem Balken, der schrumpft (in den letzten 2 Minuten orange, danach rot blinkend
„⏰ Zeit um!“). Mit **„startet von selbst um“** beginnt er ohne Knopf zur eingestellten Uhrzeit. ■ hält ihn an
(danach geht „Los!“ wieder von vorn). Der Countdown läuft in der Bridge (`POST /api/routine/timer`
`{"routine": "abend", "start": true|false}`), iPad und Fernseher zählen also dieselbe Zeit herunter. Wer fertig wird,
während er läuft, sieht dazu, wie lange er gebraucht hat („in 12:34 Min. ✓“ = in der Zeit).

**Sterne ⭐:** Jedes Kind hat ein **Sternekonto**. Wer eine Routine geschafft hat, bekommt Konfetti, ein Lob und
**+1 ⭐**; **wer zuerst fertig ist, +1 ⭐ extra** („🏆 Zuerst fertig“, nur wenn mindestens zwei Kinder mitmachen).
Wird ein Haken wieder herausgenommen, gehen die Sterne dieses Tages mit – und der Extra-Stern geht an das Kind, das
jetzt als Erstes fertig ist. Die Sterne bleiben, bis du sie in Setup → **⭐ Sterne der Kinder** änderst: **+1/−1**,
**auf 0**, mehrere auf einmal mit Notiz (z. B. „−10 · Eis eingelöst“) und ein **Verlauf**, in dem jeder Eintrag mit 🗑
rückgängig gemacht werden kann (ein so entfernter Routine-Stern wird auch durch weiteres Abhaken nicht neu vergeben).
Nie unter 0. Beim ersten Start von v244 übernimmt das Konto die Sterne, die vorher angezeigt wurden (geschaffte
Routinen der letzten 7 Tage). Schnittstelle: `GET /api/routine/stars`, `POST /api/routine/stars` mit
`{"action": "add", "kid": "k1", "n": -3, "note": "…"}`, `{"action": "set", "kid": "k1", "n": 0}` (ohne `kid`: alle) oder
`{"action": "delete", "id": "…"}`.

Zum Ausprobieren: **„Heute zum Testen den ganzen Tag zeigen“** (beide Routinen; endet um Mitternacht oder per Knopf;
ein Auto-Start, der schon lange abgelaufen ist, zählt im Test nicht), **„Häkchen von heute löschen“** setzt Häkchen,
Countdown und die Sterne von heute zurück; die Vorschau im Setup lässt sich wie die echte Liste abhaken (auch „Los!“).
Namen und Aufgaben stehen nur in den Einstellungen der Bridge (`bhe_routine`), Häkchen und Sterne in ihrer Datenbank –
nichts davon im Repository.

## Familien-Board (Kanban)

Aufgaben für die ganze Familie in drei Spalten: **📝 Zu tun → 🔨 In Arbeit → ✅ Erledigt**. Öffnen über **📋** oben im
Wohn-Dashboard (dort steht auch eine Kurzübersicht: was gerade in Arbeit ist und was als Nächstes kommt – Fälliges
zuerst, mit „überfällig“/„heute“ – antippen öffnet das Board), über Setup → **📋 Familien-Board** oder direkt
**…/#board** (auf dem iPad als Lesezeichen zum Homescreen). Hell/dunkel wie das Wohn-Dashboard.

**Aufbau (ab v257):** Auf dem iPad und am Mac stehen die drei Spalten nebeneinander. Auf dem **Handy** zeigt das Board
eine Spalte auf einmal – oben **Reiter mit Zahlen** („Zu tun 4 · In Arbeit 2 · Erledigt 3“), seitlich **wischen**
wechselt die Spalte; der zuletzt gewählte Reiter bleibt gemerkt. Darüber die **Personen** als Filter (mit der Zahl
ihrer offenen Aufgaben) und **🏆 Diese Woche**: wer seit Montag wie viel erledigt hat, mit Sternen; wer vorne liegt,
bekommt 👑.

- **Schnell anlegen:** oben in „Zu tun“ tippen, Enter oder ＋ – die Aufgabe landet oben. Am Ende verstanden werden
  **Tage** („heute“, „morgen“, „übermorgen“, „Freitag“, „18.12.“, „15.01.2027“), **Wiederholungen** („täglich“,
  „werktags“, „jede Woche“, „alle 2 Wochen“, „monatlich“, „jeden Samstag“) und **Sterne** („⭐2“, „2 Sterne“, „*2“);
  **„@Name“** irgendwo ordnet zu (auch abgekürzt: „@mi“). Was erkannt wurde, steht beim Tippen darunter. Nur das Ende
  zählt – „Für morgen Brote schmieren“ bleibt, wie es ist. Ein **Symbol** sucht sich die App aus dem Titel (🗑️ Müll,
  🍽️ Spülmaschine, 📚 Hausaufgaben …). Darunter stehen **↻ Vorschläge**: was in den letzten Wochen oft erledigt wurde
  und gerade nicht offen ist – antippen legt es mit denselben Personen wieder an.
- **Karten** zeigen Symbol, Titel, Personen, **Fälligkeit** (rot „überfällig“ mit rotem Rand, orange „heute“, blau
  „morgen“, sonst Wochentag oder Datum), **🔁** Wiederholung und **⭐** Sterne.
- **Spalte wechseln:** ▶ (anfangen), ✓ (erledigt, mit Konfetti), ◀ (zurück), ↺ (wieder öffnen). Danach erscheint
  unten eine Meldung mit **„Rückgängig“** (7 Sekunden), beim Erledigen mit den Sternen („⭐ +2 für …“) und bei
  Wiederholungen mit dem nächsten Termin („🔁 wieder am Fr 18.12.“).
- **Ziehen & Ablegen:** eine Karte festhalten (Finger gut ¼ Sekunde, Maus einfach ziehen) und an die gewünschte
  Stelle oder in eine andere Spalte ziehen – so ordnest du auch die **Wichtigkeit** (oben = wichtig). Auf dem Handy
  bringt das Halten über einem **Reiter** oder am **Bildschirmrand** die Karte in die nächste Spalte; unterhalb der
  Liste ablegen heißt „ans Ende“. Esc bricht am Mac ab.
- **Antippen** öffnet die Aufgabe: **Symbol** (Auswahl oder „Auto“), Titel, **Personen** (mehrere möglich),
  **Fällig** (Ohne, Heute, Morgen, Wochenende oder 📅 Datum), **Wiederholen**, **Sterne** (0–5), Spalte, „Ganz nach
  oben/unten“ und **Löschen** – auch das mit „Rückgängig“.
- **Wiederholungen:** Ist eine wiederkehrende Aufgabe erledigt, steht die nächste sofort wieder in „Zu tun“ – vom
  Fälligkeitstag aus gerechnet (wöchentlich am Freitag bleibt freitags, auch wenn sie mal am Donnerstag erledigt wird;
  monatlich am 31. wird im Februar der 28.). Was erst nach morgen dran ist, liegt eingeklappt unter **📅 Später**, damit
  die Liste kurz bleibt. „Rückgängig“ oder ↺ nimmt die nächste wieder weg, solange sie noch nicht angefangen ist.
- **Sterne:** Gibt es Kinder in der **Kinder-Routine**, kann eine Aufgabe 1–5 ⭐ wert sein. Erledigt ein Kind sie,
  gehen die Sterne auf **sein Sternekonto** (dasselbe wie bei der Routine; im Konto steht „📋 Familien-Board – Titel“),
  bei mehreren Kindern jedes. Zugeordnet wird über **Name und Position**: die Person im Board muss so heißen wie das
  Kind in der Kinder-Routine (Setup schlägt die Kinder genau so vor). Erwachsene bekommen keine Sterne. Wieder öffnen
  oder „Rückgängig“ bucht sie zurück.
- **Filter** oben („Alle“ oder eine Person) zeigt nur deren Aufgaben – gemerkt je Gerät; was bei aktivem Filter neu
  angelegt wird, gehört gleich dieser Person.
- **„Erledigte leeren“** räumt die Spalte, nach 30 Tagen verschwindet Erledigtes von selbst. Gezählt bleibt es trotzdem:
  die Bridge merkt sich jede erledigte Aufgabe (wer, wann, Sterne – etwa zwei Jahre lang) für **Diese Woche** und die
  Seite **📋 Familien-Board** im [Jahresrückblick](RUECKBLICK.md). Beim ersten Start ab v257 übernimmt sie, was gerade
  unter „Erledigt“ steht.

Die **Familie** trägst du in Setup → 📋 Familien-Board ein (Name + Symbol, bis 8 Personen; Vorschlag: die Kinder aus
der Kinder-Routine). Das Board liegt in der Bridge (`GET /api/kanban`, Änderungen einzeln per `POST /api/kanban`:
`add` mit `title`, `who`, `due`, `rep` (`d`, `wd`, `w`, `2w`, `m`), `stars`, `emoji`; `edit`, `assign`, `move` mit
`col` und `before`/`after`/`pos`, `delete`, `restore`, `clear_done`), deshalb sehen Handy, Wand-iPad und Apple TV
denselben Stand – ein offenes Board holt sich Änderungen anderer Geräte alle paar Sekunden. Namen stehen nur in den
Einstellungen der Bridge (`bhe_family`), Aufgaben und das Protokoll in ihrer Datenbank – nichts davon im Repository.

## LED-Leiste

Die Hinweis-Kacheln gibt es auch als Licht: eine **LED-Leiste** (Govee oder WLED) zeigt sie in Farbe –
die Leiste in Felder geteilt, jedes Feld ein Signal (z. B. „Wichtigster Hinweis“, Fenster, Tonnen,
Sonnen-Überschuss, Akku-Balken, Strompreis, Wärmepumpe). Bei bestimmten Ereignissen kann sie stattdessen eine
fertige **Szene** spielen (Govee-/DIY-Szene oder WLED-Preset). Einrichten unter **Setup → 📺 Wohn-Dashboard →
💡 LED-Leiste**; alles Weitere in **[LEDSTRIP.md](LEDSTRIP.md)**.

## Apple TV

Das Wohn-Dashboard gibt es auch als eigene **Apple-TV-App** (Ordner `appletv/`, Daten über `GET /api/tv`, die
versteckte Seite **🔧 Technik** mit Wärmepumpe und Sonne im Detail über `GET /api/tv/tech`) –
Installation mit Xcode und alles Weitere in **[APPLETV.md](APPLETV.md)**. Ohne App: iPad oder Mac per
AirPlay-Bildschirmsynchronisierung aufs Apple TV spiegeln.

## Musik (YouTube Music)

Setup → **„🎵 Musik im Wohn-Dashboard“**: Playlists per Link hinzufügen (YouTube Music → Playlist →
Teilen → Link kopieren). Das Dashboard zeigt sie als Kacheln mit Titel und – bei öffentlichen oder nicht
gelisteten Playlists – Bild (über YouTubes öffentliche oEmbed-Schnittstelle; private Playlists bekommen
den Namen, den du einträgst). Gilt auf allen Geräten.

* **Antippen** öffnet die Playlist in der **YouTube-Music-App**. Den HomePod wählst du dort über das
  Cast-/AirPlay-Symbol. Ist YouTube Music mit dem HomePod verbunden (YouTube Music → Einstellungen →
  Verknüpfte Apps), geht auch „Hey Siri, spiel … auf YouTube Music im Wohnzimmer“.
* **Ein-Tipp per Kurzbefehl (optional):** HomePod-/Raumnamen eintragen und „Ein-Tipp über iOS-Kurzbefehle“
  einschalten. Das Dashboard zeigt dann Knöpfe für die HomePods (Auswahl je Gerät gespeichert) und startet
  beim Antippen den Kurzbefehl „Musik &lt;Raum&gt;“ mit dem Playlist-Link als Eingabe. Der Kurzbefehl
  (einmal je HomePod anlegen): „URLs öffnen“ (Kurzbefehleingabe) → „Warten“ 3 s → „Wiedergabe/Pause“
  auf „Wiedergabe“ → „Wiedergabeziel festlegen“ (HomePod). Auf einem echten iPhone ungetestet – startet
  die Musik nicht, die letzten beiden Schritte tauschen.

**Grenzen:** YouTube Music hat keine offizielle Schnittstelle, über die eine fremde App Musik startet,
steuert oder HomePods auswählt. Die Musik über die Bridge abzugreifen und selbst an die HomePods zu
schicken, wäre ein Verstoß gegen YouTubes Bedingungen und in Deutschland das Umgehen einer technischen
Schutzmaßnahme – das macht die App bewusst nicht. Im „Geführten Zugriff“ (Wand-iPad) darf das Dashboard
keine anderen Apps öffnen. Technisch: `GET /api/music/meta?url=…` (`bridge/ytmusic.py`).

## Müllabfuhr (AWB Köln)

Setup → **🗑️ Müllabfuhr (AWB Köln)** → Straße und Hausnummer → „Adresse suchen“ → deine
Adresse antippen. Die Bridge holt die Abfuhrtermine (Rest-, Bio-, Papier-, Wertstofftonne …) für
ein Jahr und frischt sie alle 12 Stunden auf.

AWB Köln hat **keine offiziell dokumentierte Schnittstelle**. Die App nutzt dieselben
JSON-Abfragen wie der Abfuhrkalender auf awbkoeln.de (`/api/streets`, `/api/calendar`), die auch
die Home-Assistant-Integration „waste_collection_schedule“ verwendet. Ändert AWB sie, zeigt das
Setup eine Fehlermeldung. Die Adresse bleibt lokal und geht nur an awbkoeln.de
(`bridge/awb_koeln.py`).

## 🧊 3D-Haus (`…/#dash3`, ab v279)

Dein Haus zum **Drehen** (⏸/▶ oben hält das langsame Drehen an, die Wahl bleibt gespeichert). Beim ersten Öffnen steht
dort ein **Beispielhaus**; dein eigenes setzt du mit **🏗️ Haus bauen** zusammen (Knopf oben, im Hinweis am Haus oder in ⚙️).

### 🏗️ Haus bauen (ab v303)

Ein Blatt mit acht Reitern, das Haus darüber ändert sich bei jeder Eingabe sofort mit:

| Reiter | Was du einstellst |
|---|---|
| Vorlage | Einfamilienhaus, Stadtvilla, Bungalow, Doppelhaushälfte, Reihenhaus, Giebel zur Straße oder Flachdach – als Startpunkt |
| Haus | freistehend, Doppelhaushälfte oder Reihenhaus, Breite, Tiefe, volle Geschosse, Fassade, Himmelsrichtung der Straßenseite |
| Dach | Sattel-, Walm-, Pult- oder Flachdach, Firstrichtung, Neigung, Dachfarbe, Kniestock, Gauben, Schornstein |
| Fenster | Zahl je Hausseite und Geschoss, Giebelfenster, Terrassentür, Platz der Haustür |
| Anbau | Anbau hinten oder seitlich mit Maßen, Garage oder Carport mit Seite |
| Solar | Module je Dachfläche; mehr, als darauf passen, lässt die App nicht zu. Die Himmelsrichtung kommt von der Straßenseite. |
| Technik | wo die Wärmepumpe steht, Wallbox, Auto |
| Garten | Terrasse, Hecke, Bäume |

- **Fertig** speichert, **Abbrechen** stellt alles wieder her. Die Zuordnung der Fenster zu Räumen, Lampen und Rollläden
  bleibt erhalten, solange es das Fenster noch gibt.
- Gespeichert wird der Bauplan in `bhe_h3d.plan` auf dem Gerät und deiner Bridge, sonst nirgends. Maße und Farben sind
  angenähert, es ist eine Zeichnung und kein Bauplan.
- **iPhone-App und Apple TV** zeigen dasselbe Haus: Die App gibt der Bridge Flächen, Fensterliste, PV-Felder und die Orte
  von Auto, Wärmepumpe und Wallbox (`wins`, `pv`, `at` in `/api/house3d/scene`).
- Wer schon vor v303 ein 3D-Haus eingerichtet hatte, behält das **bisherige Modell**, bis er selbst ein Haus baut, und
  kann im Reiter „Vorlage“ dorthin zurück. Abschnitte mit „(bisheriges Modell)“ gelten nur dafür.

**Rollläden:** Die Bridge liest alle Rollladen-Steuerungen (ShutterControl) mit. Ab v289 zeigt
jedes Fenster **einen** Rollladen, nie mehr den Mittelwert des Raums: den selbst gewählten oder den des Raums. Gibt es im
Raum mehrere und du hast noch nichts gewählt, rät die App (links/Mitte/rechts im Namen, sonst der Reihe nach) und sagt das
mit ❓. Meldet eine Steuerung keine Höhe, bleibt das Fenster ohne Rollladen. Zu, halb oder offen ist zu sehen; Licht scheint
nur durch den offenen Teil. Ändert sich die Höhe, fährt der Rollladen im Bild sichtbar (etwa 12 s für den ganzen Weg –
die Bridge fragt alle 30 s ab, die Animation startet also mit bis zu 30 s Verzögerung).

**Fenster antippen (ab v289):** Das Fenster wird blau umrandet und das Haus hält an. Du wählst den **Raum**, eine oder
mehrere **Lampen** (oder alle im Raum) und den **Rollladen** – auch aus anderen Räumen. Neben jedem Schalter steht der
Stand; solange die Auswahl offen ist, fragt die App alle 4 Sekunden ab. Weißt du nicht, welcher Schalter es ist: Rollladen
kurz fahren oder Licht drücken, die Zeile wird mit „gerade geändert“ markiert. Die Auswahl **schaltet nichts**. Gespeichert
wird sie in `bhe_h3d` (`win`, `lamp`, `shut`) und gilt auch auf dem Apple TV. Die Fensterkontakte gelten weiter je Raum.

**PV-Strings:** In ⚙️ → „PV-Strings“ legst du fest, an welchem MPP-Tracker (String 1 bis 4) jedes Modulfeld hängt. Auf den
Feldern steht dann die Leistung live vom Wechselrichter. Hängen mehrere Felder an einem String oder meldet der
Wechselrichter keine String-Werte, wird nach Modulzahl geteilt und als „geschätzt“ gekennzeichnet. Modulzahl und
Ausrichtung kommen auch in die String-Einstellungen im PV-Tab, aber nur in Felder, die dort noch leer sind.

**Weglicht:** Poller und Laterne leuchten mit dem in ⚙️ gewählten Gerät (automatisch alles mit „Weg“, „Poller“,
„Laterne“ oder „Einfahrt“ im Namen); ohne eigenes Gerät folgen sie dem Gartenlicht.

**Garagentor:** Offen/zu kommt von einem Tür-/Fensterkontakt am Tor oder einer Rollladen-/Torsteuerung
(automatisch alles mit „Garage“ oder „Tor“ im Namen, sonst in ⚙️ wählen). Das Tor fährt im Bild auf und zu.

Es ist allgemeine Geometrie, kein Foto: Maße und Farben sind angenähert.

**Zwei Darstellungen** (⚙️ → Darstellung): **Illustration** (Standard) – isometrisch wie eine Grafik, dunkelblauer
Hintergrund, das Grundstück als Platte, mit **Werten** und **Energiefluss-Linien** (Sonne → Technik → Haus bzw. Netz, laufende Punkte in Flussrichtung); oder
**Realistisch** – Perspektive mit Himmel, Bahnstrecke und vorbeifahrendem Zug. Wo Wechselrichter/Akku und
Hausanschluss im Bild stehen, ist nur angedeutet.

**Bedienen:** ziehen = um das Haus drehen (auch nach oben/unten), zwei Finger oder Mausrad = zoomen, Doppelklick =
Startansicht, ⟳ = langsam von allein drehen (für ein Wand-Display), ⚙️ = Einstellungen. Öffnen: `…/#dash3`,
Setup → Wohn-Dashboard → **🧊 3D-Haus**, oder auf den anderen Dashboards der dritte Punkt unten.

**Was live ist** (die Bridge fasst es in `GET /api/house` zusammen, PV, Wärmepumpe und Wallbox kommen aus den
Live-Werten der App):

| Im Bild | Woher |
|---|---|
| Fenster leuchten warm | eine **Lampe im Raum dahinter** ist an (Smart Home Controller: Lichtschalter, Unterputz-Lichtsteuerung, Hue & Co. – `PowerSwitch` und `BinarySwitch`). **Fenster antippen = Raum oder einzelne Lampen wählen** – die Zuordnung bleibt auf dem Gerät und deiner Bridge. |
| Rollladen der Gauben unten | nur zur Zierde und nur, wenn die Bridge gar keinen Rollladen kennt: nachts, solange im Raum kein Licht an ist |
| oranger Rahmen + „🪟 offen“ | ein **Fensterkontakt** im zugeordneten Raum meldet offen |
| Gartenlampe mit Lichtkegel | die als **Gartenlicht** gewählte Lampe ist an (oder automatisch eine mit „Garten“/„Terrasse“ im Namen) |
| Licht am Eingang | die als **Eingangslicht** gewählte Lampe (oder „Eingang“/„Haustür“) |
| Auto in der Einfahrt | über **BMW CarData** zu Hause (unterwegs = Einfahrt leer); ohne CarData steht es immer da. Ändert sich das, während du zuschaust, **fährt es weg oder kommt an** (Vorschau: 🚗 Fahrt) |
| Leuchtbalken links und rechts vom Auto | **Akkustand** in zehn Feldern: grün ab 50 %, gelb ab 20 %, darunter rot; beim Laden läuft blaues Licht nach (ab v288) |
| Scheinwerfer, Rücklichter | CarData-Zusatzwert „Licht an“ oder „fährt gerade“ (Setup → Auto); Innenraum leuchtet beim **Vorklimatisieren** |
| Kabel Wallbox → Auto mit Energie-Pulsen | das Auto **lädt** (CarData) oder eine gemessene Wallbox zieht über 300 W |
| Lüfter der Wärmepumpe dreht, Dampf bei Kälte | die Wärmepumpe läuft (HomeCom-Leistung über 120 W oder „heizt“) |
| PV-Module glitzern, Wert über dem Dach | Leistung vom Wechselrichter |
| Sonne, Schatten, Tag/Nacht | **Sonnenstand** aus Standort (PV-Tab) und Uhrzeit; die Himmelsrichtung der Straßenseite stellst du in ⚙️ ein |
| Wolken, Regen, Schnee (auch auf Dach und Rasen), Nebel, Gewitter, Wind (Bäume wiegen sich, Windstriche) | **Wetter jetzt** von Open-Meteo für deinen Standort (alle 15 Minuten) |

Mit den Knöpfen unter dem Titel siehst du jedes Wetter als **Vorschau** (☀️ ⛅ ☁️ 🌧️ ❄️ ⛈️ 🌫️ 🌙), „Live“ schaltet zurück.

**Technik:** ein eigener kleiner 3D-Renderer auf einem `<canvas>` (keine Bibliothek, nichts aus dem Internet):
Flächen mit Lichtberechnung, nach Abstand sortiert; Fenster, Türen und Module hängen an ihrer Wand bzw. ihrem Dach,
Büsche, Bäume, Wolken und Leuchten sind „Sprites“, Regen und Schnee Partikel. Schatten werden in Sonnenrichtung auf
den Boden projiziert. Der Zeichen-Takt läuft nur, solange das 3D-Haus offen ist.

**Garten und Terrasse (ab v283, bisheriges Modell):** Die Terrasse unter der Überdachung liegt rund 50 cm über dem Garten, mit Geländer,
Kugelleuchte (sie ist das „Gartenlicht“) und freien Stufen. Der Garten und der Schotterweg fallen sanft zur Garage ab,
die Einfahrt fängt hinter dem Auto an zu fallen. Am Anfang der hohen Hecke ist ein Tor, dahinter läuft der Schotterweg
zum Platz vor der Garage. Außerdem: Pflaster-Sitzplatz mit Mühlstein, gemauerter Grill, Trittsteine, Metall-Pergola
6 × 3 m hinten rechts (ab v284: 6 m längs zum Grundstück, 3 m breit), eine weiße Klinkermauer auf einem Teil der Rückseite, Tür und Fenster an der Garage. Die zwei
Schiebetüren sind unterschiedlich breit (ca. 2,2 und 3,2 m). Spielzeug, Möbel, Kleinkram und Nachbargebäude sind
absichtlich nicht nachgebaut.

**Werte (ab v284):** Statt Kacheln im Bild steht oben unter den Wetter-Knöpfen eine ruhige **Leiste** – Solar,
Haus, Akku, Netz, Wärmepumpe, Auto, außen und offene Fenster, jeweils mit einem Farbstrich in der Farbe der
Energie-Linie. Die PV-Leistung ist **flach auf die Module geschrieben** (je Feld mit Modulzahl und String); sieht man
ein Feld von hinten oder zu flach, verschwindet die Schrift. Offene Fenster blinken orange. Wer die alten Schilder
lieber mag: ⚙️ → „Stattdessen Schilder am Haus“; „Werte zeigen“ schaltet alles ab.

**Auto (ab v284):** ein kompaktes Elektro-SUV im M-Stil, ca. 4,50 × 1,84 × 1,62 m: geschlossene Doppelniere mit
hellem Rahmen, schmale Scheinwerfer, L-förmige Rückleuchten, schwarzer Diffusor mit hellen Finnen, schwarze Säulen und
Dachreling, zweifarbige 20-Zoll-Räder in den Radhäusern. Die Farbe stellst du in ⚙️ ein (z. B. Weiß).

**Auf dem Apple TV (ab v282):** dasselbe Haus im Vollbild in der TV-App („🏠 Zuhause in 3D“, ganz unten auf der Seite
oder direkt beim Start) – die App gibt der Bridge dafür die Hausform, die Bridge rechnet den Zustand mit deinen
Zuordnungen von hier. Details in [APPLETV.md](APPLETV.md).
