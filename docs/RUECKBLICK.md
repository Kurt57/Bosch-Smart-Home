# 🎉 Jahresrückblick (ab v256)

Dein Energiejahr als Geschichte zum Durchwischen, ähnlich wie der Jahresrückblick einer Musik-App:
eine Seite je Thema, große Zahlen, Monatsbalken, Rekorde und am Ende eine Zusammenfassung.
Für das laufende Jahr reicht er bis heute, für vergangene Jahre über das ganze Jahr.

## Öffnen

* **Übersicht** – im **Dezember und Januar** erscheint eine Karte „Dein Energiejahr …“ mit drei
  Zahlen (im Januar für das Jahr davor). Mit **✕** blendest du sie für dieses Jahr auf diesem Gerät aus;
  ab v259 steht danach ein paar Sekunden „Ausgeblendet … Verbrauch → 📊 Verlauf“ mit **Rückgängig**.
* **Verbrauch → 📊 Verlauf** – Karte „🎉 Jahresrückblick“ (weiter unten) mit einem Knopf je Jahr, für das
  die App Daten hat. Diese Karte gibt es das ganze Jahr über. Ist die Übersichtskarte ausgeblendet, steht
  hier der Link „Karte „Dein Energiejahr“ wieder auf der Übersicht zeigen“.
* **Direkt**: Adresse mit `#rueckblick` am Ende (das aktuelle Jahr, im Januar das Vorjahr) oder
  `#rueckblick-2025` für ein bestimmtes Jahr.

Blättern: wischen, die Pfeile unten, die Striche oben antippen oder ← → auf einer Tastatur.
**✕** oder Esc schließt. Jede Seite ist für sich scrollbar; Monatsbalken lassen sich antippen
(Wert des Monats wie überall in der App).

## Die Seiten

Jede Seite erscheint nur, wenn es dafür Daten gibt. Hat die App erst im Lauf des Jahres
angefangen aufzuzeichnen, steht das auf der ersten Seite („Die App zeichnet seit dem … auf“), und
die Monatsbalken beginnen mit dem ersten Monat mit Daten.

| Seite | Inhalt | Woher |
|---|---|---|
| 🎉 **Start** | Strom im Haus, Sonnenstrom, Wärme der Wärmepumpe, Ø Börsenpreis; anderes Jahr wählen | – |
| 🏠 **Strom im Haus** | kWh, Ø je Tag, Kosten, stärkster Monat, Monatsbalken, „Wohin der Strom ging“ (Wärmepumpe, gemessene Geräte, Rest) | mit Smart Meter dessen Hausverbrauch (Kosten = Netzbezug × Arbeitspreis); sonst Wärmepumpe + gemessene Geräte |
| 🔌 **Deine Geräte** | kWh aller Geräte mit Strommessung, die fünf größten mit Kosten, Rekordtag; Haushaltsgeräte (Waschmaschine, Trockner …) mit Durchläufen und kWh je Durchlauf | Tagessummen der Steckdosen; AEG/Electrolux-Zähler |
| 🔥 **Wärmepumpe** | **Jahresarbeitszahl** neben dem Fraunhofer-Feldtest (Ø 3,4, Spanne 2,6–4,9), Strom und Wärme, Heizstab-Anteil, Starts, Monatsbalken Wärme/Strom (antippen: COP des Monats), kältester Tag, Strom-Rekordtag, bester Tag (höchster COP an einem Tag mit mindestens 3 kWh Strom) | Zähler der Wärmepumpe (wie Wärme → Jahre), wo die Bridge nicht lief: importierte HomeCom-Tage |
| 🌡️ **Wetter** | Ø Außentemperatur, kältester und wärmster Tag, Frost- und Heiztage, **Monatsmittel** als Farbfelder, **Heizgradtage** | Außenfühler der Wärmepumpe (ein Mittel je Tag) |
| ☀️ **Sonne** | Sonnenstrom, Autarkie, Eigenverbrauch, gespart, eingespeist, Sonnenanteil der Wärmepumpe, vermiedenes CO₂, Monatsbalken (antippen: Autarkie des Monats), bester Tag, höchste Leistung, sonnigster Monat | Wechselrichter + Smart Meter, dieselbe Rechnung wie PV → Meine Anlage |
| 📈 **Börsenstrompreis** | Ø Preis brutto (netto daneben), Anteil der Stunden unter deinem Festpreis, Stunden mit negativem Börsenpreis, Ø Tagesspanne, Wochenende gegen Werktag, Monatsbalken, billigste/teuerste Stunde und Tag | die gespeicherten Preise (siehe [TIBBER.md](TIBBER.md#börsenpreis-verlauf-ab-v255)) |
| 🪟 **Fenster & Lüften** | wie oft ein Fenster geöffnet wurde, Ø Minuten je Lüften, Stunden offen, Türöffnungen, Öffnungen je Monat, Räume mit Öffnungen und Stunden | das Fenster-Protokoll der Bridge (jede Änderung der offenen Fenster) |
| 📋 **Familien-Board** | wie viele Aufgaben die Familie erledigt hat, pro Woche, wer am meisten (mit gesammelten ⭐), je Monat, die häufigsten Aufgaben | das Protokoll des [Familien-Boards](DASHBOARD.md#familien-board-kanban) (ab v257; auch was später geleert wurde) |
| 🏅 **Rekorde** | die Tage, die herausstachen – aus allen Seiten (ab drei Einträgen) | – |
| ✨ **Zusammenfassung** | das Jahr in sechs Zeilen, der Vergleich mit dem Vorjahr, woher die Zahlen kommen | – |

## Vergleich mit dem Vorjahr

* Im **laufenden Jahr** mit **denselben Tagen** des Vorjahrs (1. Januar bis heute vor einem Jahr;
  am 29. Februar bis zum 28.), sonst mit dem ganzen Vorjahr.
* Nur, wenn **beide** Zeiträume zu **mindestens 90 %** aufgezeichnet sind – ein halb
  aufgezeichnetes Vorjahr würde sonst „50 % weniger“ melden. Fehlt das, sagt die Zusammenfassung es.
* Mehr Verbrauch ist rot, mehr Sonnenstrom grün. Unter 2 % Unterschied steht „etwa wie …“.
* **Heizgradtage 20/15** (Gradtagzahl G20/15 nach VDI 3807) machen verschieden kalte Jahre vergleichbar: für jeden Tag mit
  weniger als 15 °C im Mittel die Differenz zu 20 °C, aufsummiert. Mit beiden Jahren zeigt die
  Wetter-Seite außerdem **Strom der Wärmepumpe je Heizgradtag** – sinkt der, arbeitet die Anlage
  bei gleichem Wetter sparsamer.

## Was die Zahlen sind – und was nicht

* Die Zähler von Wärmepumpe, Wechselrichter, Smart Meter und Steckdosen sind **keine geeichten
  Zähler**; für die Abrechnung zählt der Stromzähler des Netzbetreibers.
* **Kosten** zum Arbeitspreis aus den Einstellungen, **ohne Grundgebühr**; der Börsenpreis steht ab v259
  **brutto** da (Börsenpreis × (1 + MwSt.) + Aufschlag, beide Jahre mit dem heutigen Aufschlag), der reine
  Börsenpreis (netto, ohne Netzentgelte, Steuern und Umlagen) in Klammern. Die Bridge liefert dafür `spot_gross`
  (`vat`, `surcharge_ct`, `basis`).
* **CO₂** nach dem Netzmix-Modell der App (rund 380 g/kWh, nach Monat und Uhrzeit gewichtet mit der
  Erzeugung der Anlage) – eine Schätzung, kein Messwert.
* Die Fenster-Seite zählt eine Öffnung, wenn ein Raum zur Liste der offenen Fenster dazukommt; was
  am 1. Januar schon offen war, zählt ab dann, aber nicht als Öffnung. Türen mit Kontakt zählen
  getrennt. Lief die Bridge nicht, fehlen die Öffnungen dieser Zeit.
* In der **Demo** sind alle Zahlen erfunden; die Fenster-Seite rechnet dort mit Beispielwerten,
  weil die Demo keine Fenster protokolliert.

## Technik

* `GET /api/review?year=2026` – rechnet alles auf dem Mac aus der lokalen Datenbank; nichts geht ins
  Internet. Ohne `year` oder für ein Jahr ohne Daten: das aktuelle Jahr. Antwort u. a. `years`
  (alle Jahre mit Daten), `running`, `from`/`to`, je Teil `house`, `plugs`, `hp`, `weather`, `pv`,
  `spot`, `windows`, `appliances`, `family` (oder `null`) und `prev` mit den Summen des Vergleichszeitraums.
* Zwischengespeichert: das laufende Jahr 30 Minuten, ein abgeschlossenes 12 Stunden (die App
  ebenso); nur `family` rechnet die Bridge jedes Mal frisch (das geht schnell). In der Testumgebung
  dauerte ein ganzes Jahr mit Demo-Daten zwei bis drei Sekunden.
* Nach dem Update **die Bridge neu starten** – sonst meldet der Rückblick, dass die Bridge ihn noch
  nicht kennt.
