# Bosch Smart Home – Energie-App 🔌🔥📱

Eine schlanke iPhone-Web-App (PWA), die deinen **Stromverbrauch** sichtbar macht –
die Bosch **„Licht-/Rollladensteuerung II"**-Module **und** deine Bosch-Wärmepumpe,
**kombiniert** in einem kleinen Energiemanagement-System: live, historisch, als
Prognose und aufgeschlüsselt nach **wann, wie viel, wofür**. Läuft komplett in
deinem Heimnetz; die Wärmepumpe kommt über Bosch HomeCom Easy dazu.

![Ansichten](https://img.shields.io/badge/Ansichten-Übersicht·Heute·Verlauf·Wärmepumpe·Profil·PV·Börse·Konzept-3ba9ff)

## Was du bekommst

| Ansicht | Inhalt |
|---|---|
| **Übersicht** | **Heute bisher** (kWh + Kosten), aktuelle Gesamtleistung inkl. Wärmepumpen-Anteil, **Energiefluss jetzt** (Sonne · Haus · Batterie · Netz · Wärmepumpe, mit Fronius-Wechselrichter), **🔌 Steckdosen live** (jedes Gerät mit Strommessung, so schnell es der Controller weiß – siehe unten), Monats-Hochrechnung, **Monatsbudget** (Stand + Hochrechnung, warnt vor Überschreitung), **Wofür-heute-Donut** (Wärmepumpe + Geräte), letzte 14 Tage **gestapelt** (Smart Home vs. Wärmepumpe), **Sparpotenzial** (die größten Hebel mit €/Jahr, sortiert nach Wirkung), Wärmepumpen-Kurzstatus |
| **Heute** | Verbrauch **nach Stunde** (Smart Home + Wärmepumpe gestapelt), Aufteilung heute als Donut mit Kosten, Smart-Home-Geräte heute |
| **Verlauf** | kWh **pro Tag** (14/30/90 Tage) bzw. **pro Monat** (1 Jahr, fehlende Monate geschätzt), gestapelt nach Quelle; mit PV-Anlage der **ganze Hausverbrauch laut Smart Meter** (Wärmepumpe, Smart Home und grau „nicht einzeln gemessen“, siehe [docs/FRONIUS.md](docs/FRONIUS.md)), sonst **echter Gesamtverbrauch** aus dem **Tibber**-Zähler (wenn verbunden); **Anteil je Quelle**; **Abwesenheit** (wie oft ihr nicht zuhause wart) + Kalender; **Jahres-Hochrechnung** & Einordnung |
| **Wärmepumpe** | Live-Karte (elektr./therm. Leistung, **COP jetzt**, Zähler-Splits Kompressor/Heizstab, Temperaturen, **Volumenstrom** – gelesen, wenn die Anlage ihn meldet, sonst aus Wärmemenge ÷ Spreizung abgeleitet, Starts/Stunden), **Strom & Wärme pro Tag**, **COP-Verlauf**, **COP pro Monat**, **Monatsbilanz**, **Wärmekarte** Wochentag × Stunde, **Theorie vs. Praxis** (erwarteter Stromverbrauch aus deinen Gebäudedaten – U·A + Heizgradtage – gegen den gemessenen Verbrauch, mit den größten Sanierungs-Hebeln), **Strombedarf-Prognose** (erwarteter WP-Strom der nächsten Tage aus der Wettervorhersage), **Warmwasser-Anteil & -Kosten** pro Jahr mit Optimierungs-Tipp, Ø **Laufzeit je Start** mit Kurztakt-Warnung |
| **Profil** | Ø-Leistung je **Stunde** (Tagesprofil), **Grundlast** (was läuft rund um die Uhr – Standby/Dauerverbraucher, Jahres-kWh & -kosten), Ø-kWh je **Wochentag**, **Wärmekarte** Wochentag × Stunde (Smart Home) |
| **PV** | **Deine PV-Anlage live** (Fronius): Energiefluss, Tagesverlauf, Autarkie, Eigenverbrauch, Ersparnis, Batterie, **Strings** und **Smart Meter**, Verlauf über 7/30/90 Tage bzw. ein Jahr, **Monatswerte mit Erwartung** (PVGIS/Planer) – siehe **[docs/FRONIUS.md](docs/FRONIUS.md)**.
Wohn-Dashboard (Hinweis-Kacheln, Kalender, Müllabfuhr AWB Köln, Musik-Kacheln für YouTube Music, **Kinder-Routine** morgens/abends mit Countdown und Sternekonto, **Familien-Board** als Kanban): **[docs/DASHBOARD.md](docs/DASHBOARD.md)**, als Apple-TV-App: **[docs/APPLETV.md](docs/APPLETV.md)**. Darunter der **PV-Planer** für eine geplante Anlage bzw. Erweiterung: Anlagengröße/Ausrichtung/Batterie/**E-Auto** eingeben → **Jahresertrag**, **Eigenverbrauch & Autarkie** (aus deinem echten Tagesprofil simuliert), Ersparnis, **PV-Ertrag vs. Verbrauch pro Monat**, typischer Sommertag und **Amortisation**. **Echter Standort-Ertrag über PVGIS** (EU/JRC) und **Wetter-Prognose** (Open-Meteo): erwarteter **PV-Ertrag & Wärmepumpen-Strombedarf für morgen** samt bester PV-Stunden. Knopf **„kWp & Speicher vorschlagen"** dimensioniert aus deinem Verbrauch. **Bidirektionales Laden (V2H)**: rechnet, wie viel Heimspeicher dein Auto-Akku ersetzt. **60 %-Einspeisegrenze** (Solarspitzengesetz, ohne Smart Meter): zeigt, wie viel Ertrag durch die Kappung abgeregelt wird – und wie stark ein Speicher das rettet. |
| **Börse** | **Dynamischer Börsentarif**: stündliche **Day-Ahead-Preise** (EPEX über aWATTar, kostenlos) – oder deine **echten Tibber-Tarifpreise** (all-in), wenn verbunden – als Verbraucherpreis, **beste Zeiten** für Warmwasser/Waschen/E-Auto, **dynamisch vs. Festpreis** und **Speicher clever laden** (Arbitrage) – gewichtet mit deinem echten Lastprofil. Dazu die **CO₂-Bilanz** (Netz-CO₂ je Stunde, dein **Jahres-Fußabdruck**, die **grünsten Stunden**) und der **Smart-Timer**, der die **beste Startzeit** für Waschen/Warmwasser/E-Auto nach Preis, CO₂ oder PV-Überschuss findet. |
| **Konzept** | **Gesamt-Konzept**: vergleicht deine Jahres-Stromkosten in drei Abrechnungs-Varianten – **ein Zähler**, **zwei Zähler** (Wärmepumpen-Sondertarif) und **Börse** (lastgewichtet mit echten/historischen Preisen) – jeweils **ohne und mit PV**, erklärt **warum Börse nicht automatisch günstiger** ist, den PV-vs-WP-Zähler-Konflikt, rechnet die **Investition als Kredit** (Zins, Laufzeit, Break-even) und gibt eine **auf dich zugeschnittene Empfehlung**. |

Auf der **Übersicht** erscheinen zusätzlich verbundene **AEG/Electrolux-Haushaltsgeräte**
(Waschmaschine, Trockner) mit **Zustand, Strom pro Waschgang und Gesamtzähler** – siehe
**[docs/AEG.md](docs/AEG.md)**. Mit einem **Tibber**-Konto nutzt der Börse-Tab deine
**echten Tarifpreise** statt der Börse-Schätzung – siehe **[docs/TIBBER.md](docs/TIBBER.md)**.
Ein **Fronius-Wechselrichter** (GEN24, Tauro, Symo/Primo) wird direkt im Heimnetz über die
**Solar API** gelesen – PV, Batterie, Smart Meter und der Sonnenanteil der Wärmepumpe – siehe
**[docs/FRONIUS.md](docs/FRONIUS.md)**.
Läuft bei dir **Home Assistant**, liest die App dessen **Leistungs-/Energiesensoren** mit (z. B. eine
alte **Koogeek-Steckdose** über den HomeKit Controller) – siehe **[docs/HOME-ASSISTANT.md](docs/HOME-ASSISTANT.md)**.
| **Setup** | Strompreis, **Controller automatisch finden**, Kopplung per Formular, Live-Status, **Geräte lokal umbenennen**, **Wärmepumpe (HomeCom) verbinden**, **Wärmepumpen-Historie als CSV importieren**, **AEG/Electrolux verbinden**, **Tibber verbinden** (echte Tarifpreise), **PV-Anlage (Fronius) verbinden** (Suche im Heimnetz, Rohdaten-Diagnose), **Home Assistant verbinden** (Leistungs-/Energiesensoren, z. B. Koogeek-Steckdose), **Gesamt-Stromzähler** ablesen (kalibriert Prognosen & deckt fehlenden Hausstrom auf), **Verbrauchsdaten als CSV exportieren** (Tageswerte für Excel/Steuer), **Bridge aktualisieren** (Self-Update, manuell oder **automatisch** im Hintergrund) |

Der Smart-Home-Teil basiert auf den `PowerMeter`-Daten (Wirkleistung in W,
Energiezähler in Wh) der Bosch-Module; die Wärmepumpe liefert kumulative
Energiezähler (Strom = Kompressor + Heizstab, Wärme = erzeugte Energie), aus
denen die Bridge Leistung, COP und Historie ableitet.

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
* **`auto-update-macos.command`** – startet den Normalbetrieb **und hält die Bridge automatisch aktuell**: prüft alle paar Minuten auf neue Versionen, holt sie (git pull) und startet neu. Praktisch, wenn du Aufgaben nur per iPhone schickst. *Dasselbe geht auch ohne Extra-Skript direkt in der App:* Tab *Setup* → **„Automatisch aktualisieren"**.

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
und Datenbank sind per `.gitignore` von Commits ausgeschlossen.
