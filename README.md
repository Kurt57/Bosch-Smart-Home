# Bosch Smart Home – Energie-App 🔌🔥📱

Eine schlanke iPhone-Web-App (PWA), die deinen **Stromverbrauch** sichtbar macht –
die Bosch **„Licht-/Rollladensteuerung II"**-Module **und** deine Bosch-Wärmepumpe,
**kombiniert** in einem kleinen Energiemanagement-System: live, historisch, als
Prognose und aufgeschlüsselt nach **wann, wie viel, wofür**. Läuft komplett in
deinem Heimnetz; die Wärmepumpe kommt über Bosch HomeCom Easy dazu.

![Ansichten](https://img.shields.io/badge/Ansichten-Übersicht·Verbrauch·Wärme·PV·Tarif·Setup-3ba9ff)

## Was du bekommst

Sechs Tabs; lange Tabs sind in **Unter-Tabs** geteilt, und Karten, die dasselbe Thema aus mehreren Blickwinkeln
zeigen, sind **eine Karte mit Umschalter** (z. B. „Ø Tag ↔ Ø Woche ↔ Wochentag × Stunde“). Jede Grafik gibt es nur
einmal; Jahreszahlen kommen aus einem Modell (ab v246 – alte Links wie `#today`, `#profile`, `#konzept` führen an
die neue Stelle).

| Ansicht | Inhalt |
|---|---|
| **Übersicht** | **Heute bisher** (kWh + Kosten), aktuelle Leistung inkl. Wärmepumpen-Anteil, Monats-Hochrechnung, **Energiefluss jetzt** (Sonne · Haus · Batterie · Netz · Wärmepumpe, mit Fronius-Wechselrichter), **🔌 Steckdosen live** (jedes Gerät mit Strommessung, so schnell es der Controller weiß – siehe unten), **Monatsbudget**, **📅 Heute – wofür und wann** (Aufteilung als Donut mit Kosten, Verbrauch nach Stunde gestapelt, Smart-Home-Geräte heute), AEG-Haushaltsgeräte, Home Assistant, **💶 Sparpotenzial & Tipps** (die größten Hebel mit €/Jahr), **Geräte schalten** |
| **Verbrauch** | **📊 Verlauf** – kWh pro Tag/Monat (Tag, 7–90 Tage, Jahr, eigener Zeitraum), gestapelt nach Quelle; mit Smart Meter der **ganze Hausverbrauch** (grau „nicht einzeln gemessen“, siehe [docs/FRONIUS.md](docs/FRONIUS.md)), sonst der **Tibber**-Zähler; erwarteter Verbrauch übers Jahr, **Anteil je Quelle** (kWh & € im Zeitraum), **Abwesenheit**, **Hochrechnung & Einordnung** (die eine Jahreszahl der App). **🕒 Muster** – Tages-/Wochenprofil und Wochentag × Stunde, Muster & Empfehlungen, **Lastspitzen & Dimensionierung** – mit **🔌 SLS-Hauptschalter & Wallbox** (Nennstrom wählbar, 11-kW-Wallbox als Annahme, Strom je Phase vom Smart Meter, siehe [docs/SLS-WALLBOX.md](docs/SLS-WALLBOX.md)). **🔌 Geräte** – was noch nicht einzeln gemessen ist, **Grundlast & Standby** je Gerät, **Verbrauch je Gerät** als Zeitstrahl. **🎉 Jahresrückblick** – dein Energiejahr als Geschichte zum Durchwischen: Strom, Geräte, Wärmepumpe mit Jahresarbeitszahl, Wetter und Heizgradtage, Sonne, Börsenpreise, Fenster, Rekorde, jeweils neben dem Vorjahr (im Dezember und Januar auch auf der Übersicht – ausgeblendet holt sie der Link in der Karte zurück –, direkt mit `#rueckblick`; siehe [docs/RUECKBLICK.md](docs/RUECKBLICK.md)) |
| **Wärme** | **🔥 Heizung** (Live-Karte mit COP jetzt, Temperaturen, **Volumenstrom**, Starts; Tagesverlauf ↔ Zwei-Tage-Vergleich, Heizungs-Check, Räume am Ziel?, Fenster), **📈 Heizkurve** (welche Heizkurve deine **Zieltemperatur** erreicht – gelernt aus deinen Heiztagen, die kalten Tage zählen am meisten –, Einstellwerte für die Wärmepumpe, **Heizlast**; die **📸 Momentaufnahme**: was die WP an einem Tag – zum Durchblättern – oder in 3/7/14 Tagen bzw. einem Jahr wirklich gefahren hat, mit Vergleich zum Zeitraum davor; dazu Strom & Wärme nach Außentemperatur und das Gebäude: Theorie vs. Praxis, Einordnung, Verbrauchsausweis, Sanierung, ab v275 **🔥 WP vs. Gas** – was eine Gasheizung für dieselbe Wärme im Betrieb gekostet hätte), **🚿 Warmwasser**, **⚖️ Abgleich**, **📊 Effizienz** (Arbeitszahl Datenblatt vs. Praxis, wofür die WP läuft, Strom & Wärme ↔ COP pro Tag, Monatsbilanz, Takt-Trend, Verbesserungen ↔ Anlagen-Check, Wärmekarte, **Prognose** nächste Tage ↔ Jahr) – siehe **[docs/HEATPUMP.md](docs/HEATPUMP.md)** |
| **PV** | **☀️ Meine Anlage** (Fronius, siehe **[docs/FRONIUS.md](docs/FRONIUS.md)**: Wetter heute/morgen, Tagesverlauf, Erzeugung & Verbrauch über 7/30/90 Tage bzw. ein Jahr, Wirtschaftlichkeit gemessen, Theorie vs. Praxis, **Strings**, Plausibilitätsprüfung, Wechselrichter/Speicher/Smart Meter – erscheint nur mit Wechselrichter), **🧮 Planen** (PV-Planer: Größe, Ausrichtung, Batterie, **E-Auto**, **V2H**, **60 %-Einspeisegrenze** → Ertrag, Eigenverbrauch & Autarkie aus deinem echten Tagesprofil, **PVGIS**-Standortertrag, Flächen belegen, Nutzung pro Monat, typischer Tag, wann kein Netz, Nachtverbrauch & Speichergröße, Knopf **„kWp & Speicher vorschlagen“**, ab v270 **🧩 Deine Lücke & 4–6 neue Module** mit Mikro-Wechselrichter: wann du Strom aus dem Netz holst, welche Module und Ausrichtung sich am schnellsten amortisieren; ab v271 auch deine **bestehenden Strings je Ausrichtung** im Vergleich – siehe **[docs/PV-ERWEITERUNG.md](docs/PV-ERWEITERUNG.md)**), **💶 Kosten & Kauf** (Wirtschaftlichkeit ↔ nach Anlagengröße ↔ mehr kWp?, **Investition & Finanzierung** mit E-Auto-Vorteilen, Selbstbau vs. Fachfirma, Komponenten ↔ Produktauswahl, Balkonkraftwerk), **🚗 E-Auto** (E-Auto-Auswahl: Kandidaten mit **Angebot als PDF oder Screenshot** – die Bridge liest Rate, Laufzeit, Sonderzahlung & Co. lokal heraus –, Vergleichstabelle mit deinem jetzigen Auto **monatlich** und **langfristig**, **Bar, Kredit oder Leasing?**, **Laden mit deiner PV** aus der gemessenen Einspeisung, Förderung 2026, **📚 Modell-Katalog** mit 37 Modellen (auch 7-Sitzer) – Tesla mit aktueller Finanzierung und Leasing, BMW, VW & Co. – zum Ankreuzen und Übernehmen; ab v263 **Entscheidungshilfe**: 🧭 Fahrprofil (km/Jahr, Kurzstrecke, Diesel-Risiko, Platzbedarf), jetziges Auto „behalten“ als Alternative (Diesel/Benzin, km-Stand, Reparatur-Rücklage, Restfinanzierung, Verkauf), **alle Dokumente auf einmal auswerten** (Leasing + Finanzierung im selben Stapel → zwei Kandidaten), Ausstattung & Platz, ⚖️ alle Alternativen mit Vor-/Nachteilen und Abstrichen, 🏆 Fazit mit Gewichtung, 💧 Liquidität & Vermögen Monat für Monat mit Fälligkeiten, 💼 Selbständig & Steuern als vereinfachte Schätzung ohne Gewähr; ab v264 **⛽ Tankbelege** (Tankkarten-Abrechnungen oder Quittungen → Liter, Sprit und km pro Jahr, echter Verbrauch, wo du tankst) und **🏦 Kreditunterlagen** (Rate, Restlaufzeit, Schlussrate, Ablöse) hochladen statt eintippen ; ab v265 jetziges Auto **im Betriebs- oder Privatvermögen** und **„voll abgeschrieben“**, **📅 Verkauf – was wann fällig wird** (USt, Einkommensteuer, zurücklegen) und **💼 neues Auto über die Firma oder privat?** im Vergleich; ab v266 Grafiken zum Verkaufserlös und **🗓️ Zeitplan rund um den Wechsel** (6 Monate vorher bis zu den Steuern, Wechsel in 0/3/6/12 Monaten); ab v267 alle Monatswerte für Selbständige **effektiv nach Steuern**; ab v268 **⏱️ wann ist das Geld wieder drin?** je Kandidat; ab v269 **🔌 Ladestrom-Pauschale je kWh, Wallbox-AfA und PV (optional)** für den Firmenwagen; ab v270 **🔌 Wallbox & E-Auto: gemessen** (Fronius Wattpilot und BMW CarData über Home Assistant); ab v278 **🚗 Dein Auto: Akku & Kilometer** direkt über **BMW CarData** ohne Home Assistant (Anmeldung per Code, km im Jahr aus dem echten Kilometerstand) – siehe **[docs/EAUTO.md](docs/EAUTO.md)**) |
| **Tarif** | **Welcher Tarif ist für dich am günstigsten?** – ein Zähler, zwei Zähler (Wärmepumpen-Sondertarif) und **Börse**, jeweils **ohne und mit PV**, alle Zeilen aus einem Stunden-Jahresmodell (dasselbe wie der PV-Planer), Grundgebühren eingerechnet; oben das Urteil, darunter warum Börse nicht automatisch günstiger ist, PV-Effekt, Speicher vs. Börse, Lastverschiebung und die **Empfehlung**. Mit Börsentarif: **Ampel jetzt**, stündliche **Day-Ahead-Preise** (EPEX über aWATTar, kostenlos) bzw. deine **echten Tibber-Preise**, **CO₂-Bilanz** & grünste Stunden, **Smart-Timer** mit den günstigsten Fenstern, **Speicher clever laden**, **📈 Börsenpreis-Verlauf** (alle Börsenpreise brutto mit MwSt. und Aufschlag, netto in Klammern; Woche/Monat/Jahr zum Durchblättern: jeder Preis bzw. Tagesmittel mit Spanne, Farbkarte Tag × Stunde, typischer Tag Sommer/Winter, negative Stunden, Tagesspanne, Vergleich mit dem Zeitraum davor – die Bridge sammelt die Preise selbst, siehe [docs/TIBBER.md](docs/TIBBER.md#börsenpreis-verlauf-ab-v255)); ab v272 **📅 Dein Strom 2027 · Stromsteuer sinkt**: was die Senkung (2,05 → 0,1 ct/kWh, befristet 2027) für Rechnung, PV-Eigenverbrauch, Amortisation und neue Module heißt; im Setup „Neuer Preis ab …“, den die App am Stichtag selbst übernimmt – siehe **[docs/STROMPREIS-2027.md](docs/STROMPREIS-2027.md)** |
| **Setup** | **🔌 Verbindungen** (Status, Controller finden & koppeln, Wärmepumpe (HomeCom) – am Mac ohne Code-Kopieren mit dem Login-Helfer `install-homecom-login-macos.command`, mit Anmeldedauer und Grund, falls Bosch abmeldet –, PV-Anlage (Fronius), Stromzähler & Smart Meter, Haushaltsstrom, AEG/Electrolux, Home Assistant, **📷 Kameras** (Apple Home & Apple TV), Stromtarif, Börsentarif, Tibber), **📺 Wohn-Dashboard** (öffnen, Einstellungen, **💡 LED-Leiste**, Kinder-Routine, Sterne, Familien-Board, Kalender, Stundenplan, Müllabfuhr, Fußball, Nachrichten, Radio, Musik), **⚙️ System** (Anzeige, Geräte umbenennen, CSV-Export, Wärmepumpen-Historie importieren, Erreichbarkeit & Fernzugriff, Startzeit, **Bridge aktualisieren** – manuell oder automatisch –, Info, Diagnose) |

**📱 iPhone-App** (`ios/`, neu): Energiefluss, PV, Wärmepumpe und E-Auto mit allen Einzelheiten als eigene App – Anleitung: **[docs/IPHONE.md](docs/IPHONE.md)**.

Das **Wohn-Dashboard** (Hinweis-Kacheln, Kalender, Müllabfuhr AWB Köln, Musik-Kacheln für YouTube Music,
**Kinder-Routine** morgens/abends mit Countdown und Sternekonto, **Familien-Board** als Kanban mit Fälligkeiten, Wiederholungen, Sternen und Ziehen & Ablegen):
**[docs/DASHBOARD.md](docs/DASHBOARD.md)** – ab v279 mit dem **🧊 3D-Haus** (`…/#dash3`): dein Haus zum Drehen, Fenster leuchten mit dem Licht im Raum, Auto mit Lade-Animation, Wärmepumpe, Sonnenstand und Wetter live –, als Apple-TV-App (ab v282 auch mit dem **🏠 3D-Haus im Vollbild**, und mit versteckter Seite **🔧 Technik**: Wärmepumpe mit COP neben Datenblatt und Praxis, Sonne mit Strings, Batterie und Kurven von heute): **[docs/APPLETV.md](docs/APPLETV.md)**.
Eine **LED-Leiste** zeigt dieselben Hinweise in Farbe – Govee über die Cloud (Segmente einzeln) oder lokal im
WLAN (eine Farbe), oder **WLED** (jede LED einzeln); die Leiste wird in Felder geteilt, jedes Feld zeigt ein Signal
(Fenster, Tonnen, Sonnen-Überschuss, Akku, Strompreis, Wärmepumpe …), auch **mehrere Leisten** (alle dasselbe oder
hintereinander), mit **Animationen** (lokal) und **Szenen bei Ereignissen** (Govee-/DIY-Szene oder WLED-Preset statt
der Felder): **[docs/LEDSTRIP.md](docs/LEDSTRIP.md)**.
**Bosch-Außenkameras** der 2. Generation („Eyes Außenkamera II“) bringt die Bridge ab v285 live in die
**Apple-Home-App** (iPhone, iPad, Mac, Apple TV) und als Kachel in die Apple-TV-App – ohne Home Assistant:
**[docs/KAMERAS.md](docs/KAMERAS.md)**.
Auf der **Übersicht** erscheinen zusätzlich verbundene **AEG/Electrolux-Haushaltsgeräte**
(Waschmaschine, Trockner) mit **Zustand, Strom pro Waschgang und Gesamtzähler** – siehe
**[docs/AEG.md](docs/AEG.md)**. Mit einem **Tibber**-Konto nutzt der Tarif-Tab deine
**echten Tarifpreise** statt der Börse-Schätzung – siehe **[docs/TIBBER.md](docs/TIBBER.md)**.
Ein **Mikro-Wechselrichter** (z. B. **Growatt NEO 800M-X**) hinter dem Zähler bekommt ab v273 eine
eigene Karte in PV → Meine Anlage: Ertrag, gespart, Stunden am 800-W-Limit und der **echte
Hausverbrauch**. Die Werte kommen per Growatt-API-Token aus der Cloud oder über Home Assistant
(lokal mit GroBro) – siehe **[docs/MIKRO-WR.md](docs/MIKRO-WR.md)**.
Ein **Fronius-Wechselrichter** (GEN24, Tauro, Symo/Primo) wird direkt im Heimnetz über die
**Solar API** gelesen – PV, Batterie, Smart Meter und der Sonnenanteil der Wärmepumpe – siehe
**[docs/FRONIUS.md](docs/FRONIUS.md)**.
Läuft bei dir **Home Assistant**, liest die App dessen **Leistungs-/Energiesensoren** mit (z. B. eine
alte **Koogeek-Steckdose** über den HomeKit Controller) – siehe **[docs/HOME-ASSISTANT.md](docs/HOME-ASSISTANT.md)**.

Der Smart-Home-Teil basiert auf den `PowerMeter`-Daten (Wirkleistung in W,
Energiezähler in Wh) der Bosch-Module; die Wärmepumpe liefert kumulative
Energiezähler (Strom = Kompressor + Heizstab, Wärme = erzeugte Energie), aus
denen die Bridge Leistung, COP und Historie ableitet.

## ☀️ PV-Rechner – lohnt sich eine Photovoltaik-Anlage?

Eigenständiges Single-File-Tool: **[`frontend/pv-rechner.html`](frontend/pv-rechner.html)**
(einfach im Browser öffnen – kein Server nötig).

* Zeigt pro Monat **gestapelt** Hausstrom, Wärmepumpe, E-Auto und Klima gegen den
  **PV-Ertrag** (selbst genutzt vs. eingespeist) und den **Autarkiegrad**.
* Eingaben: **kWp**, **Speicher (kWh)**, E-Auto (km/Jahr + kWh/100 km), Klima,
  **PLZ** (für den Standort-Ertrag).
* **Amortisation & Rendite**: Investition, Strompreis, Einspeisevergütung, 20-Jahre-Gewinn.
* Offene APIs **ohne Token**: **Zippopotam** (PLZ → Koordinaten) und **PVGIS** der
  EU-Kommission (echter Monatsertrag). Fällt automatisch auf ein eingebautes
  Deutschland-Modell zurück, falls eine API nicht erreichbar ist.

## Architektur

```
   Bosch SHC  ──mTLS──▶  bridge/shc_bridge.py  ──HTTP──▶  frontend/  (PWA auf dem iPhone)
 (lokales LAN)          (Python, ohne pip)               index.html + app.js
```

* **bridge/** – eine kleine Python-Bridge (nur Standardbibliothek). Sie meldet
  sich per Client-Zertifikat am Controller an, fragt regelmäßig die Leistungs-
  werte ab, speichert sie in SQLite und liefert eine JSON-API **plus** die Web-App.
  Zusätzlich hält sie eine **Live-Verbindung** zum Controller (dessen Ereignis-
  Schnittstelle, „Long Polling“, so wie auch Home Assistant dem Controller folgt):
  jeder neue Leistungswert eines Zwischensteckers ist im selben Moment in der
  Bridge – für die Karte **🔌 Steckdosen live**.

### Steckdosen live – wie aktuell sind die Watt?

Ein Bosch-Zwischenstecker misst laufend und schickt neue Werte an den Smart Home
Controller; **wie oft, entscheidet der Stecker selbst** (einen festen Takt habe ich in
Boschs Unterlagen nicht gefunden – die Karte misst ihn deshalb je Gerät). Bisher fragte die Bridge den Controller alle 30 s – so alt konnte
ein Wert also sein, ohne dass man es sah. Jetzt:

* **Controller → Bridge sofort:** Die Bridge meldet sich beim Controller für
  Ereignisse an (`/remote/json-rpc`, `RE/subscribe` + `RE/longPoll`) und bekommt
  jede neue Meldung im selben Moment. Die 30-s-Abfrage läuft weiter (Verlauf in
  SQLite, Sicherheitsnetz). Fällt die Live-Verbindung aus, versucht die Bridge es
  weiter (5 s, 10 s, 20 s … bis 2 min) und die Karte zeigt ehrlich „alle 30 s“.
  Der Controller beendet Anmeldungen etwa täglich – die Bridge meldet sich dann
  von selbst neu an. Abschalten (nur Abfrage): `"shc_events": false` in `config.json`.
* **Bridge → App alle 2 s**, solange die Übersicht offen ist (sonst gar nicht).
* **Je Gerät** steht, wie alt der Wert ist („neuer Wert vor 4 s“, zählt mit), wie
  oft das Gerät **gemessen** neue Werte schickt („kommt etwa alle 9 s“), ob es seit
  einer Weile **unverändert** ist, die **letzten 10 Minuten** als Kurve, der
  Verbrauch **heute** in kWh und €; ein neuer Wert blitzt kurz auf.

Schneller als der Stecker selbst meldet, geht es nicht – aber du siehst jetzt jeden
Wert sofort und weißt immer, wie alt er ist. API: `GET /api/plugs/live`.
* **frontend/** – die Single-File-PWA mit eigenen SVG-Diagrammen (keine externen
  Bibliotheken). Funktioniert auch **ohne Bridge im Demo-Modus**, damit du sofort
  siehst, wie alles aussieht.

## Schnellstart (Demo, ohne Controller)

```bash
cd bridge
python3 shc_bridge.py serve --demo
```

Dann am iPhone (gleiches WLAN) die angezeigte Adresse öffnen,
z. B. `http://192.168.x.x:8090/`.

### macOS – per Doppelklick

Nach dem Klonen (siehe unten) im Finder einfach doppelklicken:

* **`demo-macos.command`** – startet die Demo.
* **`start-macos.command`** – startet den Normalbetrieb (Kopplung dann am iPhone im Tab *Setup*).
* **`install-homecom-login-macos.command`** – richtet einmalig den **Login-Helfer** für die Wärmepumpe ein: danach am Mac „Login-Link öffnen“, bei Bosch anmelden, fertig – ohne Code-Kopieren (siehe [docs/HEATPUMP.md](docs/HEATPUMP.md)).
* **`install-autostart-macos.command`** – die Bridge startet bei jeder Anmeldung von selbst, ohne Fenster (ab v291).
* **`auto-update-macos.command`** – startet den Normalbetrieb **und hält die Bridge automatisch aktuell**: prüft alle paar Minuten auf neue Versionen, holt sie (git pull) und startet neu. Praktisch, wenn du Aufgaben nur per iPhone schickst. *Dasselbe geht auch ohne Extra-Skript direkt in der App:* Tab *Setup* → **„Automatisch aktualisieren"**.
* **`produkt-starten.command`** – startet die **Produkt-Version neben deiner eigenen Bridge**: eigener Ordner
  (`~/Energie-Produkt`), eigene Daten, eigener Port. Beim Start wählst du Demo (Port 8092), leer wie bei einem neuen Nutzer
  (8091) oder eine Kopie deiner bisherigen Werte (8093). Anmeldungen werden nie mitkopiert, deine Bridge läuft weiter.

Beim allerersten Start fragt macOS evtl. „Eingehende Verbindungen erlauben?" → **Erlauben**.
Falls Gatekeeper meckert: Rechtsklick auf die Datei → **Öffnen**.
Tipp: Statt der IP kannst du am iPhone auch `http://<Mac-Name>.local:8090/` als festen Link nutzen.

**Klonen auf dem Mac** (Terminal):
```bash
git clone https://github.com/Kurt57/Bosch-Smart-Home.git
cd Bosch-Smart-Home
git checkout claude/bosch-smart-home-energy-c6p99e
```

## Mit deinem echten Controller

**Am einfachsten – Kopplung direkt in der App:**
```bash
cd bridge
python3 shc_bridge.py serve      # ohne Argumente starten
```
Seite am iPhone öffnen → Tab **Setup** → **„Controller automatisch finden"** →
Systempasswort eingeben → kurz den Knopf am Controller II drücken → **„Jetzt
koppeln"**. Die App schaltet automatisch auf Live.

*Alternativ per Kommandozeile:*
```bash
cd bridge
cp config.example.json config.json      # IP + Systempasswort eintragen
python3 shc_bridge.py pair               # dann kurz Knopf am Controller II drücken
python3 shc_bridge.py serve
```

**Raspberry Pi / Linux:** `./install-linux.sh` richtet alles dauerhaft ein. Dazu **🔒 Passwort**, **🛟 nächtliche
Datensicherung** und Umzug auf einen anderen Rechner: **[docs/INSTALLATION.md](docs/INSTALLATION.md)**.

Ausführliche Anleitung inkl. „Zum Home-Bildschirm hinzufügen":
siehe **[docs/SETUP.md](docs/SETUP.md)**.

## Voraussetzungen

* Python 3.9+ (für die Bridge) auf einem Gerät, das dauerhaft läuft
  (Raspberry Pi, NAS, Mac/PC).
* `openssl` (nur einmalig fürs Erzeugen des Client-Zertifikats).
* iPhone im gleichen WLAN – oder von unterwegs sicher per VPN (Tailscale / FRITZ!Box-WireGuard);
  warum die Bridge manchmal nicht erreichbar ist und wie Fernzugriff geht:
  **[docs/FERNZUGRIFF.md](docs/FERNZUGRIFF.md)**.

## Bekannter Stolperstein: Safari lädt die Seite nicht neu

Zeigt Safari beim **Neuladen** „Safari kann die Seite nicht öffnen … HTTP-URL mit
aktiviertem Modus ‚HTTPS-Only'", liegt das nicht an der App: Die Bridge liefert im
Heimnetz über **HTTP** aus, und Safari blockiert das, wenn in den Safari-Einstellungen
die **Warnung bei nicht sicherer Verbindung** (*Not Secure Connection Warning*)
eingeschaltet ist. Eingetippte Adressen nimmt Safari davon aus, ein Neuladen nicht –
und für lokale Adressen bietet es kein „trotzdem fortfahren" an.

* Abhilfe ohne Einstellung zu ändern: Adresse neu aufrufen (Lesezeichen) oder im
  Verlauf einen Schritt zurück und wieder vor.
* Dauerhaft: die genannte Warnung in den Safari-Einstellungen ausschalten (Safari
  warnt dann auch bei fremden HTTP-Seiten nicht mehr).

## Datenschutz

Alle Daten bleiben lokal (SQLite in `bridge/energy.db`). Zertifikat, Passwort
und Datenbank sind per `.gitignore` von Commits ausgeschlossen. Auto-Angebote, die du im
E-Auto-Tab hochlädst, liegen nur in dieser Datenbank – die Texterkennung läuft auf dem Mac
selbst, nichts geht an einen Cloud-Dienst (siehe [docs/EAUTO.md](docs/EAUTO.md#angebot-als-pdf-oder-screenshot)).
Die Adresse aus Setup → 🏠 Mein Zuhause liegt ebenfalls nur dort; zum Suchen geht sie an OpenStreetMap. Was sich nach ihr
richtet und wer davon was bekommt, steht in [docs/ADRESSE.md](docs/ADRESSE.md).
