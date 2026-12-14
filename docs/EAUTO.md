# 🚗 E-Auto-Auswahl (ab v261)

**Wo:** PV → Unter-Tab **🚗 E-Auto** (direkt mit `#eauto`, oder über den Knopf
„Konkrete E-Autos und Angebote vergleichen“ in den **E-Auto-Vorteilen** unter 💶 Kosten & Kauf).

Das Werkzeug hilft beim Aussuchen eines E-Autos. Du legst die Autos an, die infrage kommen
(„Kandidaten“), und hängst das **Angebot** an – als PDF vom Händler oder als Screenshot.
Die App liest Rate, Laufzeit, Sonderzahlung & Co. heraus und vergleicht alle Kandidaten in einer
Tabelle mit deinem **jetzigen Auto**:

* **monatlich** – was jeden Monat vom Konto geht,
* **langfristig** – was das Auto über die ganze Zeit kostet, je Monat,
* **Bar, Kredit oder Leasing** – für jeden Kandidaten nebeneinander,
* **Laden mit deiner PV** – aus deiner gemessenen Einspeisung.

> **Ehrlich:** Das ist eine Rechenhilfe, keine Finanzberatung. Förderung, THG-Prämie und
> Restwerte sind Schätzungen nach den Quellen unten – ohne Gewähr. Verbindlich sind dein
> Angebot, die BAFA-Richtlinie und dein Steuerbescheid.

## So gehst du vor

1. **🚙 Heute:** Verbrauch, Spritpreis, Versicherung, Kfz-Steuer, Wartung, ggf. die Rate und den
   **Wertverlust** deines jetzigen Autos eintragen. Wertverlust grob: (heutiger Wert − Wert in
   *n* Jahren) ÷ *n*.
2. **📋 Kandidaten:** „➕ Kandidat hinzufügen“, Namen geben, Angebots-Art wählen (Leasing, Kredit,
   Barkauf) und **📎 PDF oder Screenshot hinzufügen**.
3. Die gefundenen Werte **prüfen** und „✓ Ausgewählte übernehmen“. Nichts wird ungefragt
   eingetragen. Werte, die der Kandidat schon so hat, stehen unter „Schon so eingetragen“.
4. Was fehlt, von Hand ergänzen. Wichtig ist vor allem die **Versicherung** für das neue Auto:
   Leasing verlangt meist Vollkasko.
5. **⚙️ Annahmen:** km pro Jahr, Haltedauer bei Kauf, wann das Auto daheim steht, Wallbox,
   öffentliches Laden, Förderung, Zinsen.

Bis zu 8 Kandidaten. Mit „⧉ Duplizieren“ rechnest du dasselbe Auto mit anderem Angebot
(z. B. 36 statt 48 Monate).

## Angebot als PDF oder Screenshot

| | |
|---|---|
| **Erlaubt** | PDF, PNG, JPEG, HEIC, WebP, GIF – geprüft an den ersten Bytes der Datei, nicht am Namen |
| **Grenzen** | 15 MB je Datei, 30 Dateien je Kandidat, 300 MB insgesamt |
| **Ablage** | nur in der Bridge, Tabelle `ev_docs` der lokalen Datenbank |

* **PDFs** liest die Bridge selbst (`bridge/evdocs.py`, nur Python-Standardbibliothek). Das geht
  mit PDFs, die echten Text enthalten, also fast allen Angeboten aus einem Händlersystem.
  **Verschlüsselte PDFs** liest sie nicht. Dann den Text herauskopieren und unter
  „📋 Text einfügen“ einsetzen.
* **Screenshots und gescannte PDFs:** Auf dem **Mac** erkennt die Bridge den Text mit Apples
  PDFKit und Vision (`bridge/ev_textscan.swift`), komplett auf dem Mac. Das kleine Programm wird
  beim ersten Mal mit `swiftc` übersetzt. Dafür braucht der Mac die Xcode-Befehlszeilenwerkzeuge
  (`xcode-select --install`). Fehlen sie, sagt die Karte das.
* **Ohne Texterkennung** geht es über das iPhone: Screenshot in Fotos öffnen → Text-Symbol
  (Live Text) → „Alle kopieren“ → im Kandidaten unter **📋 Text einfügen** einsetzen →
  „🔍 Werte suchen“.
* Unter **🖹 Text** siehst du, was gelesen wurde, und kannst es korrigieren. „Text speichern &
  Werte suchen“ sucht dann neu.

**Gefunden werden:**
* **Preise:** Listenpreis/UPE, Kauf-/Hauspreis, Sonderzahlung/Anzahlung, Überführung und Zulassung.
* **Vertrag:** Rate, Laufzeit (auch „4 Jahre“ oder „48 monatliche Raten à …“),
  km pro Jahr (auch aus der Gesamtlaufleistung), Mehr- und Minder-km (€/km oder ct/km),
  effektiver Jahreszins (sonst der Sollzins), Schlussrate, Restwert.
* **Auto:** Akku, Verbrauch, Reichweite, AC- und DC-Ladeleistung, 1- oder 3-phasig, bidirektional.

Umlaute, die bei der Texterkennung verloren gehen („Uberfuhrung“), erkennt die Suche trotzdem.

**🔒 Datenschutz:** Angebote enthalten persönliche Daten. Die Dateien bleiben in der Bridge und
gehen an **keinen Cloud-Dienst**, auch nicht zur Texterkennung. Synchronisiert werden nur die
Zahlen der Kandidaten (`bhe_ev_cands`), nicht die Dateien. Die Datenbank ist per `.gitignore`
von Commits ausgeschlossen. Ein Dokument löschst du mit 🗑. Wenn du einen Kandidaten löschst,
verschwinden seine Dokumente mit.

Ausgeliefert werden die Dateien mit festem Dateityp, `nosniff` und bei Bildern mit einer
Sandbox-Regel. Ein hochgeladenes Dokument kann deshalb nie als Seite der App laufen.

## Wie gerechnet wird

### Monatlich
**Rate + Laden + Versicherung + Kfz-Steuer + Wartung − THG-Prämie (− § 14a-Rabatt)**, je Monat.
Einmalzahlungen (Sonderzahlung, Anzahlung, Überführung) stehen in einer eigenen Zeile. Darum
ist ein **Barkauf** monatlich fast immer am günstigsten. Die App sagt dann dazu, was er
einmalig kostet.

### Langfristig
**Zeitraum:**
* **Leasing:** die Vertragslaufzeit, danach Rückgabe.
* **Kauf und Kredit:** deine **Haltedauer** (Standard 4 Jahre), danach Verkauf zum Restwert.

**Was zählt:**
* **zu Beginn:** die Einmalzahlungen,
* **jeden Monat:** Rate und laufende Kosten,
* **am Ende:**
  * Restwert (zurück),
  * Schlussrate bzw. Restschuld (falls der Kredit länger läuft als du das Auto hältst),
  * Mehr- oder Minder-km beim Leasing,
* **im 3. Monat:** die Förderung (zurück).

Jeder Euro wird auf das Ende hochgerechnet, mit dem Zins aufs Ersparte (Standard 2 %): Geld,
das früher rausgeht, hätte sonst Zinsen gebracht („Zinsverlust“). Die Summe geteilt durch die
Monate ist **„Langfristig / Monat“**. Das funktioniert auch, wenn Leasing (z. B. 36 Monate) und
Kauf (z. B. 48 Monate) verschieden lang laufen.

**Heute:**
* **monatlich:** Sprit (km ÷ 100 × l/100 km × €/l) + Versicherung + Steuer + Wartung (+ Rate),
* **langfristig:** dieselben Kosten, aber mit dem Wertverlust statt der Rate.
* In der Tabelle steht bei „Laden / Monat“ und „pro 100 km“ in der Spalte „Heute“ ein ⛽ –
  das ist der Sprit deines jetzigen Autos.

### Kredit
* Der **effektive Jahreszins aus dem Angebot** wird angezeigt.
* Die App rechnet aus Rate, Laufzeit und Schlussrate nach. Passt das nicht zum Kaufpreis minus
  Anzahlung, warnt sie und rechnet mit der Rate. Häufige Gründe: Gebühren oder eine
  Restschuldversicherung im Angebot.
* Ohne Rate rechnet die App die Annuität aus dem Zins. Fehlt auch der, nimmt sie den
  „Bankkredit zum Vergleich“ (Standard 6,5 %).

### Leasing
* **Leasingfaktor** = Rate ÷ Bruttolistenpreis × 100.
* **Gesamtkostenfaktor** = (Rate + (Sonderzahlung + Überführung) ÷ Laufzeit) ÷ Bruttolistenpreis × 100.
  Je kleiner, desto besser.
* Mehr- oder Minder-km: aus deinen km pro Jahr gegen die km im Vertrag, am Vertragsende.
* Steht im Angebot ein **effektiver Jahreszins**, zeigt die App ihn nur zur Info. Gerechnet wird
  mit dem, was du wirklich zahlst: Rate, Sonderzahlung, Überführung und Mehr-km.

### Bar, Kredit oder Leasing?
Für den gewählten Kandidaten rechnet die Karte nebeneinander:
* das **Angebot**,
* einen **Barkauf** zum Kaufpreis (ohne Kaufpreis zum Listenpreis, mit Hinweis),
* einen **Bankkredit** zum eingestellten Zins, mit derselben Anzahlung, ohne Schlussrate – über
  die Laufzeit des Kreditangebots, sonst 48 Monate.

### Restwert
Wenn du keinen eintragst:
* **neue Autos:**
  * nach 3 Jahren **51,5 % des Listenpreises**: Händlerverkaufspreis dreijähriger E-Autos laut
    DAT-Auswertung vom März 2026,
  * davor eine gleichmäßige Kurve: 1 − 0,485 × (Jahre ÷ 3)^0,8,
  * danach **−14 % je Jahr**. Das ist **meine Annahme**, nicht belegt.
* **Gebrauchte:** −14 % je Jahr vom Kaufpreis.

Bei E-Autos schwanken Restwerte stark. Ein Restwert aus dem Angebot oder ein Händlerpreis ist
immer besser.

### Laden und PV
**Strombedarf** = km × kWh/100 km. Nimm den **WLTP**- oder ADAC-Ecotest-Wert: Der enthält die
Ladeverluste, die Verbrauchsanzeige im Auto nicht.

**Woher der Strom kommt:**
* **öffentlich:** dein Anteil (Standard 10 %) zum öffentlichen Preis (Standard 0,59 €/kWh),
* **daheim per PV:** zur **Einspeisevergütung**, denn so viel entgeht dir, wenn das Auto den
  Strom nimmt,
* **daheim aus dem Netz:** zum Haushaltspreis.

**Der PV-Anteil** wird Tag für Tag aus deiner **gemessenen Einspeisung** simuliert (je
Viertelstunde, bis 1 Jahr zurück):
* Gezählt wird nur, was heute **ins Netz** geht, und nur, wenn das Auto **daheim** ist.
  Unterwegs ist es standardmäßig Mo–Fr 7–17 Uhr, die Tage stellst du ein.
* **Laden geht erst ab dem kleinsten Ladestrom** (6 A):
  * **1,38 kW** einphasig,
  * **4,14 kW** dreiphasig,
  * mit einer Wallbox mit **1-/3-Phasen-Umschaltung** schon ab 1,38 kW.
* **Höchstens** so viel, wie Auto (AC) und Wallbox können. Einphasig ladende Autos sind auf
  **4,6 kW** begrenzt (Schieflast).
* **Der Auto-Akku puffert:** An sonnigen Tagen lädt er bis 90 %. Aus dem Netz wird erst
  nachgeladen, wenn er unter 30 % fällt, und dann auf 50 %.
* **Monate mit weniger als 7 Messtagen** rechnet die App mit dem PV-Planer:
  * typische klare, mittlere und trübe Tage (1,6 / 1,0 / 0,35 × Durchschnittstag),
  * der Hausspeicher wird zuerst geladen,
  * im Diagramm sind das die blassen Balken.
* **Option „Auto lädt vor dem Hausspeicher“:** Dann zählt auch, was heute in den Speicher geht.
  Das fehlt dann abends im Haus.

### Förderung 2026 (ohne Gewähr)
Laut Ratgeber-Seiten (die BAFA-Seite selbst war beim Erstellen nicht erreichbar):

| Bedingung | Betrag |
|---|---|
| Basis (neues E-Auto, gekauft oder geleast, Erstzulassung ab 1.1.2026, Privatperson) | 3.000 € |
| zu versteuerndes Haushaltseinkommen unter 60.000 € | +1.000 € |
| unter 45.000 € | +1.000 € |
| je Kind (höchstens 2) | +500 € |
| **höchstens** | **6.000 €** |

* Die Einkommensgrenze liegt bei 80.000 €, plus 5.000 € je Kind, höchstens 90.000 €.
* Das Auto muss 36 Monate gehalten werden. Den Antrag stellst du nach der Zulassung.
* Die App rechnet die Förderung nur ein, wenn du unter „Annahmen“ dein Einkommen wählst.
* Steht im Angebot schon eine Prämie, trag sie beim Kandidaten unter „Förderung“ ein. Dann zählt
  sie statt der Schätzung.
* Gebrauchte bekommen nichts.

### THG-Prämie, Kfz-Steuer, § 14a
* **THG-Prämie:**
  * Die Vorgabe ist jetzt **300 €/Jahr**, auch in den E-Auto-Vorteilen (vorher 60 €).
  * 2026 zahlen die Anbieter etwa 300–420 €, weil die Quote auf 12,1 % gestiegen ist.
  * Der Betrag schwankt jährlich.
* **Kfz-Steuer:**
  * E-Autos mit Erstzulassung bis 31.12.2030 sind bis zu 10 Jahre befreit, **längstens bis
    31.12.2035**.
  * Plug-in-Hybride zählen nicht dazu.
  * Den Hinweis in den E-Auto-Vorteilen habe ich korrigiert (vorher „bis Ende 2030“).
* **§ 14a EnWG:**
  * Eine steuerbare Wallbox senkt das Netzentgelt.
  * Modul 1 bringt je nach Netzbetreiber etwa 110–200 € brutto im Jahr.
  * Vorgabe 0, eintragen unter „Annahmen“.

## Gespeichert

| Was | Schlüssel | |
|---|---|---|
| Kandidaten | `bhe_ev_cands` | über die Bridge auf alle Geräte |
| Annahmen + jetziges Auto | `bhe_ev_cfg` | über die Bridge auf alle Geräte |
| km/Jahr | `bhe_pv_evkm` | dasselbe Feld wie im PV-Planer |
| l/100 km, €/l, Kfz-Steuer heute, THG | `bhe_ev_l100`, `bhe_ev_fuelp`, `bhe_ev_tax`, `bhe_ev_thg` | dieselben Felder wie in den E-Auto-Vorteilen |
| Dokumente | Tabelle `ev_docs` | **nur in der Bridge** |

## API

| Aufruf | Was |
|---|---|
| `POST /api/ev/doc?cand=<id>&name=<datei>` | Body = die Datei → `{ok, doc, encrypted, scan, scan_reason}`; 413 über 15 MB, 415 bei falschem Typ |
| `GET /api/ev/docs[?cand=<id>]` | `{docs, count, bytes, max_bytes, max_file, per_cand, scan, scan_reason}`, Text bis 60.000 Zeichen je Dokument |
| `GET /api/ev/doc?id=<16 hex>[&dl=1]` | die Datei selbst |
| `POST /api/ev/doc/text` `{id, text}` | Text speichern (z. B. aus Live Text) |
| `POST /api/ev/doc/scan` `{id}` | Texterkennung auf dem Mac |
| `POST /api/ev/doc/delete` `{id}` oder `{cand}` | ein Dokument bzw. alle eines Kandidaten löschen |
| `GET /api/ev/surplus?days=7…400` | Einspeisung je Viertelstunde und Tag: `{days: [{d, wd, m, ex[96], bc?[96]}], n_days, months, kwh_export, kwh_batt, has_batt}` |

## Getestet

* **Nur mit erfundenen Daten:** ein selbst gebautes Leasing-PDF („Autohaus Beispiel GmbH“),
  OCR-artiger Text, Demo-Messwerte. Kein echtes Angebot.
* **PDF-Leser:**
  * Textschrift-PDFs, Unicode-Schriften und Objekt-Streams,
  * verschlüsselte, abgeschnittene und 400 zufällig beschädigte PDFs,
  * Entpack-Bomben (begrenzt auf 16 MB je Stream und 64 MB je Dokument).
* **Noch nicht auf einem Mac getestet:** Die Texterkennung mit PDFKit und Vision
  (`ev_textscan.swift`) habe ich ohne Swift geschrieben. Schlägt sie fehl, zeigt die Karte den
  Grund, und Live Text vom iPhone geht immer.

## Quellen

* Kfz-Steuer:
  * [ADAC – Kfz-Steuer für Elektroautos](https://www.adac.de/rund-ums-fahrzeug/elektromobilitaet/kaufen/kfz-steuer-elektroautos)
  * [Bundesfinanzministerium – Pressemitteilung vom 15.10.2025](https://www.bundesfinanzministerium.de/Content/DE/Pressemitteilungen/Finanzpolitik/2025/10/2025-10-15-steuerbefreiung-fuer-elektroautos.html)
  * [steuertipps.de – Steuerbefreiung bis Ende 2035](https://www.steuertipps.de/finanzamt-formalitaeten/elektroautos-kfz-steuerbefreiung-bis-ende-2035-verlaengert)
* Förderung 2026:
  * [emobility.energy – Faktencheck](https://www.emobility.energy/e-auto-magazin/e-auto-forderung-2026-faktencheck)
  * [ACE – E-Auto-Förderung](https://www.ace.de/elektromobilitaet/kosten/e-auto-foerderung/)
  * [biallo.de – E-Auto-Förderung](https://www.biallo.de/autokredit/ratgeber/e-auto-foerderung/)
  * [ADAC – BAFA-Prämie beim Leasing](https://www.adac.de/fahrzeugwelt/auto/leasing/elektroauto-leasen/bafa-praemie/)
* THG-Prämie:
  * [auto motor und sport – THG-Quote 2026](https://www.auto-motor-und-sport.de/verkehr/letzte-chance-fuer-2026-ueber-300-euro-thg-quote-fuers-e-auto-sichern/)
  * [elektroauto-news.net – THG-Prämie 2026](https://www.elektroauto-news.net/news/thg-praemie-2026-400-euro-eauto-fahrerinnen)
  * [Enpal – THG-Quote](https://www.enpal.de/elektroauto/thg-quote)
* Laden:
  * [e-mobileo – Schieflast-Grenzen](https://www.e-mobileo.de/schieflast-begrenzung-deutschland-oesterreich-schweiz/)
  * [e-mobileo – Mindest-Ladestrom](https://www.e-mobileo.de/?p=12471)
  * [ADAC – Ladeverluste](https://www.adac.de/rund-ums-fahrzeug/elektromobilitaet/laden/ladeverluste-elektroauto-studie/)
* Öffentliche Ladepreise:
  * [elektroauto-news.net – Ladesäulencheck 2026](https://www.elektroauto-news.net/news/ladesaeulencheck-2026-ladestrom-preise-lichtblick)
  * [ACE – Ladepreise](https://www.ace.de/elektromobilitaet/laden-wallbox/ladepreise/)
  * [pv magazine – Lichtblick, Nov. 2026](https://www.pv-magazine.de/2026/11/30/lichtblick-monopole-verteuern-oeffentliche-elektroauto-ladesaeulen/)
* § 14a:
  * [42watt – § 14a EnWG](https://42watt.de/magazin/paragraph-14a-enwg)
  * [Vattenfall – steuerbare Verbrauchseinrichtungen](https://www.vattenfall.de/steuerbare-verbrauchseinrichtungen-14a-enwg)
  * [elektronik-zeit – Module 1–3](https://elektronik-zeit.de/14a-enwg/netzentgelte-modul-1-2-3/)
* Restwert:
  * [emobility.energy – Wertverlust E-Auto](https://www.emobility.energy/e-auto-magazin/wertverlust-e-auto)
  * [autohaus.de – DAT zu gebrauchten E-Autos](https://www.autohaus.de/nachrichten/gw-trends/dat-spritpreise-machen-gebrauchte-e-autos-teurer-3909599)
* Leasingfaktor:
  * [leasingmarkt.de – Leasingfaktor](https://www.leasingmarkt.de/ratgeber/leasingfaktor)
  * [goleasy – Gesamtkostenfaktor](https://www.goleasy.de/lexikon/gesamtkostenfaktor-leasing)
  * [ADAC – Leasingfaktor-Rechner](https://www.adac.de/fahrzeugwelt/rechner/leasingfaktor/)
