# 🚗 E-Auto-Auswahl (ab v261, Modell-Katalog ab v262, Entscheidungshilfe ab v263, Tank- und Kreditbelege ab v264, Firma oder privat ab v265, Zeitplan-Grafiken ab v266, effektive Monatswerte ab v267, „wann wieder drin“ ab v268, Ladestrom-Pauschale und Wallbox ab v269, Wallbox- und Auto-Messwerte ab v270)

**Wo:** PV → Unter-Tab **🚗 E-Auto** (direkt mit `#eauto`, oder über den Knopf
„Konkrete E-Autos und Angebote vergleichen“ in den **E-Auto-Vorteilen** unter 💶 Kosten & Kauf).

Das Werkzeug hilft beim Aussuchen eines E-Autos. Du legst die Autos an, die infrage kommen
(„Kandidaten“), und hängst das **Angebot** an – als PDF vom Händler oder als Screenshot.
Die App liest Rate, Laufzeit, Sonderzahlung & Co. heraus und vergleicht alle Kandidaten in einer
Tabelle mit deinem **jetzigen Auto**:

* **monatlich** – was jeden Monat vom Konto geht,
* **langfristig** – was das Auto über die ganze Zeit kostet, je Monat,
* **Bar, Kredit oder Leasing** – für jeden Kandidaten nebeneinander,
* **Laden mit deiner PV** – aus deiner gemessenen Einspeisung,
* **ab v263:** Fahrprofil, „behalten“ als Alternative, alle Alternativen mit Vor- und Nachteilen,
  Fazit mit Gewichtung, Liquidität & Vermögen Monat für Monat und ein Selbständig-Modus mit
  Steuern – siehe [Entscheidungshilfe](#-entscheidungshilfe-ab-v263).

> **Ehrlich:** Das ist eine Rechenhilfe, keine Finanzberatung. Förderung, THG-Prämie und
> Restwerte sind Schätzungen nach den Quellen unten – ohne Gewähr. Verbindlich sind dein
> Angebot, die BAFA-Richtlinie und dein Steuerbescheid.

## 🏁 Geht die Rechnung auf? (ab v290.6)

**Wo:** PV → 🚗 E-Auto, ganz oben. In der iPhone-App: Auto.

Nach dem Kauf stellt diese Karte die **Vorhersage** dieses Werkzeugs neben die **Wirklichkeit**: ein Diagramm
mit dem gesamten Vorteil des E-Autos gegenüber dem bisherigen Auto, aufsummiert seit der Übernahme.

### Einrichten (einmal)

1. Das gekaufte Auto muss unter 📋 Kandidaten stehen, mit Preis oder Rate. Prüfe, ob die Werte noch die
   von vor dem Kauf sind.
2. Auto wählen, Datum der Übernahme und Kilometerstand eintragen, **🧊 Prognose einfrieren**. Spätere
   Änderungen im Werkzeug ändern die Vorhersage nicht mehr.
3. Unter **✏️ Eintragen** die neue **Versicherung** (Betrag, Zahlweise, ab wann).
4. Unter **⛽ Spritpreise deiner Umgebung** den kostenlosen Schlüssel von
   [Tankerkönig](https://creativecommons.tankerkoenig.de) einfügen. Oben in der Karte wählst du den Kraftstoff des alten Autos. Gesucht wird ab deiner Adresse aus Setup → 🏠 Mein Zuhause; die Karte zeigt den Punkt an. Gezählt werden Preise von 6 bis 22 Uhr.
5. Unter **⚙️ Übernahme, Kauf und altes Auto** steht, was wirklich bezahlt wurde: Anzahlung, Rate, Verkauf des
   alten Autos, Förderung. Leer heißt „wie vorhergesagt“.

### Woher die Werte kommen

| Posten | Automatisch | Von Hand |
|---|---|---|
| Gefahrene km | BMW CarData | Kilometerstand |
| Sprit, den das alte Auto gebraucht hätte | km × Verbrauch × Spritpreis **des Tages** in deiner Umgebung (Mittel der drei günstigsten offenen Tankstellen, stündlich 6–22 Uhr) | Verbrauch, Spritpreis ab Datum |
| Laden zu Hause | Wallbox, Netzanteil aus dem Stromzähler; ohne Wallbox aus dem Akkustand (+10 % Verlust) | kWh und Betrag |
| Strompreis | Preis aus den Einstellungen | Preis ab Datum – ein Tarifwechsel gilt erst ab dann |
| Laden unterwegs | aus BMWs Ladehistorie mit gemessenen kWh (ab v290.7), sonst am Akkustand erkannt, wenn das Auto nicht zu Hause steht | Betrag (steht schon da, falls BMW ihn kennt), „Kostenlos“ oder „War zu Hause“; Ladekarte |
| Versicherung, Steuer | – | Beitrag ab Datum; altes Auto: letzter Beitrag |
| Wartung, Reifen, Reparatur | – | Belege; solange sie unter dem Plan liegen, zählt der Plan |
| THG-Prämie, Wert des E-Autos, Sonstiges | – | Betrag mit Datum |

„Unterwegs“ erkennt die Bridge erst, wenn der Parkplatz zu Hause gelernt ist (Setup → BMW CarData).

**Was BMW nicht weiß:** Versicherung, Strompreis zu Hause, Wartung, Reifen und Ladekarten-Gebühren stehen nicht in BMW CarData; die trägst du ein.
Die Ladehistorie fragt die Bridge einmal am Tag ab, dazu gleich nach jedem Laden (alle drei Stunden, bis BMW es aufführt, höchstens einen Tag lang) und mit „Jetzt abrufen“ – je ein Abruf von den etwa 50. Versuche mit 0 kWh fallen weg. Gespeichert werden Zeit, kWh, Betrag und „zu Hause ja/nein“, nie eine
Adresse. Ob sie ankommt, steht unter Setup → BMW CarData in der Zeile „🔌 Ladehistorie“. Laden unterwegs ist mit einem echten Auto geprüft; Laden zu Hause und Beträge von BMW bisher nur mit nachgestellten Antworten.

### 🧭 Fahrten & Laden unterwegs (ab v292)

**Fahrten.** BMW CarData hat keine Fahrtenliste. Die Bridge leitet sie aus Kilometerstand und Akku ab, die sie alle ~40 Minuten
liest: aufeinanderfolgende Schritte mit mehr Kilometern gehören zu einer Fahrt, zu Hause endet sie. Kurze Stopps
verschmelzen deshalb, die Uhrzeiten sind Grenzen, und unter 10 km ist der Verbrauch wegen der ganzen Akku-Prozente nur grob
(sonst „Verbrauch geschätzt“). Strom = Verbrauch ÷ 0,9 × Mischpreis der letzten 90 Tage; gespart = Sprit des bisherigen
Autos für dieselbe Strecke zum Preis des Tages minus Strom. Ziele oder Orte werden nicht gespeichert.

**Beträge fürs Laden unterwegs.** Eine Schnittstelle, über die Kunden ihre Ladekarten-Rechnungen abrufen können, haben wir
nicht gefunden. Die Ladehistorie nennt aber Betreiber, kWh und Dauer. Daraus entsteht der Betrag, der erste Treffer gilt:

1. dein eingetragener Betrag,
2. der Betrag aus BMWs Ladehistorie (falls BMW einen nennt),
3. dein eigener Preis für den Betreiber,
4. der €/kWh-Preis deiner letzten Rechnung bei diesem Betreiber (AC und DC getrennt),
5. die Preisliste der gewählten Ladekarte (mit Gebühr für langes Stehen),
6. geschätzt mit „Preis öffentlich“.

Gespeichert wird nur der Name des Betreibers, keine Adresse. Die letzten 14 Tage liest die Bridge jedes Mal neu, falls BMW
Beträge nachreicht. Die Grundgebühr der Karte zählt in „Geht die Rechnung auf?“ ab dem eingetragenen Datum. Ob BMW nach einem
Preis-Eintrag in der My-BMW-App Beträge liefert, ist noch nicht mit einem echten Auto bestätigt.

Code: `bridge/car_plan.py` (`trips`), `bridge/charge_tariff.py` (Preise, neue Ladekarten in `TEMPLATES`),
`GET /api/car/trips?days=30`; Tests `tests/test_ev_balance.py`.

### So wird gerechnet

* **Vorhersage:** Vermögen mit dem E-Auto minus Vermögen mit „behalten“, für jeden Monat bis 5 Jahre – dieselbe
  Rechnung wie unter 💧 Liquidität & Vermögen. Ein Auto zählt dabei nie mehr, als es gekostet hat.
* **Wirklich:** die Vorhersage, in der jeder bekannte Posten durch den echten ersetzt ist. Was niemand gemessen oder
  eingetragen hat, bleibt auf der Vorhersage und ist mit 🔮 markiert.
* **Warum anders?** Die Abweichung, zerlegt in gefahrene km, Spritpreis, Strom, Versicherung, Wartung, Kauf … – die
  Summe ergibt genau den Unterschied.
* **Nur laufende Kosten** lässt Kaufpreis, Finanzierung und Wertverlust weg.
* **Wenn es so weitergeht** (ab 30 Tagen): die laufende Abweichung wird fortgeschrieben, Einmaliges nicht. Ohne
  ein volles Jahr mit Winter und Sommer ist das grob.
* Sonnenstrom kostet hier die **entgangene Einspeisevergütung**. Die Kachel „bis heute gespart“ rechnet mit dem
  Netzpreis, weil der Sonnenvorteil dort schon bei der PV steht.
* Im Selbständig-Modus enthält die Vorhersage Steuern; die Abweichungen sind vor Steuern.

Der Tankerkönig-Schlüssel steht nur in `bridge/config.json` und wird nie an die App zurückgegeben. An Tankerkönig
gehen Schlüssel, Standort (auf rund 100 m gerundet) und Umkreis. Preisdaten: Tankerkönig / MTS-K, CC BY 4.0. Alles ohne Gewähr.

Code: `bridge/ev_balance.py` (Rechnung), `bridge/fuelprice.py` (Preise), `GET /api/ev/bilanz`, `POST /api/fuel/config`;
Tests: `python3 -m unittest tests.test_ev_balance`.

## So gehst du vor

1. **🚙 Heute:** Verbrauch, Spritpreis, Versicherung, Kfz-Steuer, Wartung, ggf. die Rate und den
   **Wertverlust** deines jetzigen Autos eintragen. Wertverlust grob: (heutiger Wert − Wert in
   *n* Jahren) ÷ *n*.
2. **📋 Kandidaten:** entweder **„📚 Aus dem Katalog“** – Modell suchen, Häkchen bei Barkauf,
   Finanzierung oder Leasing, „hinzufügen“ (siehe [Modell-Katalog](#-modell-katalog-ab-v262)) –
   oder **„➕ Eigener Kandidat“**: Namen geben, Angebots-Art wählen (Leasing, Kredit, Barkauf) und
   **📎 PDF oder Screenshot hinzufügen**.
3. Die gefundenen Werte **prüfen** und „✓ Ausgewählte übernehmen“. Nichts wird ungefragt
   eingetragen. Werte, die der Kandidat schon so hat, stehen unter „Schon so eingetragen“.
4. Was fehlt, von Hand ergänzen. Wichtig ist vor allem die **Versicherung** für das neue Auto:
   Leasing verlangt meist Vollkasko.
5. **⚙️ Annahmen:** km pro Jahr, Haltedauer bei Kauf, wann das Auto daheim steht, Wallbox,
   öffentliches Laden, Förderung, Zinsen.

Bis zu 8 Kandidaten. Mit „⧉ Duplizieren“ rechnest du dasselbe Auto mit anderem Angebot
(z. B. 36 statt 48 Monate).

## 🧭 Entscheidungshilfe (ab v263)

Ab v263 beantwortet das Werkzeug nicht nur „was kostet es?“, sondern **„welches Auto passt zu uns –
und was heißt das für Konto und Steuern?“**. Neu, von oben nach unten:

### 🧭 Fahrprofil

Alltag (km pro Tag, Tage pro Woche, Einzelfahrten), Umgebung (Fahrten pro Monat, km je Fahrt),
Langstrecke (Fahrten pro Jahr, km einfach, Tempo 110/130/150, Laden am Ziel), Mitfahrer
(Erwachsene, Kinder, Kindersitze, gelegentlich zusätzlich) sowie Kofferraum und Anhängelast.
Daraus rechnet die App:

* **km pro Jahr** – mit einem Knopf als Fahrleistung für alle Rechnungen übernehmen,
* **Kurzstrecken-Anteil** und **Kurzstrecken-Risiko für einen Diesel** (0–10): wie viel Strecke
  in kurzen Alltagswegen anfällt und wie oft im Monat eine längere Fahrt den Partikelfilter frei
  brennen kann (ab ~20 km am Stück),
* **was das Auto können muss**: Akku für die Langstrecke im Winter (Autobahn bei 0 °C und
  130 km/h rund +57 % Verbrauch laut ADAC/AUTO BILD), Sitze für alle (ab 6 Personen: 7-Sitzer),
  Kofferraum, Anhängelast.

Solange nichts eingetragen ist, stehen dort **Beispielwerte** (deutlich markiert).

### ⛽ Tankbelege und 🏦 Kreditunterlagen (ab v264)

Statt die Werte des jetzigen Autos einzutippen, kannst du in **„Werte deines Autos“** Unterlagen
hochladen. Sie liegen wie die Angebote **nur in der Bridge** (SQLite) – nichts geht an einen
Cloud-Dienst, und nichts davon kommt ins Repo.

**⛽ Tankbelege** – am besten die letzten 12 Monate, bis zu 120 Dateien:

* Gelesen werden **Tankkarten-Abrechnungen** mit einer Zeile je Tankung
  (`Datum Uhrzeit Belegnr. Tankstelle Produkt Menge Liter … Netto USt Brutto`) und **einzelne
  Quittungen** (Datum irgendwo, „Diesel 45,20 l … 81,31“, sonst „Summe“). Screenshots gehen über
  die Texterkennung auf dem Mac.
* Dieselbe Tankung auf zwei Belegen zählt einmal. AdBlue wird erkannt, aber nicht als Sprit
  gezählt; Autowäsche & Co. zählen nicht.
* Ergebnis: Anzahl Tankungen und Zeitraum, **Liter und Sprit pro Jahr** (hochgerechnet: Liter ÷
  (Zeitraum + ein Tank-Intervall) × 365), Ø Preis je Liter (und der der letzten 90 Tage),
  **Umsatzsteuer** darin, Liter je Monat mit **Monaten ohne Beleg**, Ø Liter je Tankung und
  Abstand, **wo du tankst**: die häufigste Tankstelle gilt als „daheim“, Tankungen woanders sind
  meist die längeren Fahrten.
* **km/Jahr** = Liter pro Jahr ÷ Verbrauch × 100. Genauer mit dem **km-Stand beim ersten Beleg**
  (z. B. aus dem Werkstatt- oder TÜV-Bericht): dann rechnet die App den **echten Verbrauch**
  ((Liter ohne die erste Tankung) ÷ gefahrene km × 100) und km/Jahr aus den km-Ständen (heutiger
  km-Stand = heute).
* Abgleich mit dem **Fahrprofil** („im Profil fehlen rund … km“) und Hinweis, wenn überwiegend ein
  anderer Kraftstoff getankt wird als eingestellt.
* Knöpfe: **Spritpreis**, **Verbrauch** und **km/Jahr** übernehmen.

**🏦 Kreditunterlagen** (Vertrag, Kontoauszug der Bank, Ablöseangebot):

* Gesucht werden **Rate**, **Restlaufzeit**, **Schlussrate** und **Ablöse** (Ablösebetrag,
  Restschuld, Saldo), dazu der Zins (nur als Info).
* Restlaufzeit: aus „offene Raten“ (+1 Monat, wenn es eine Schlussrate gibt – die App zählt die
  Schlussrate als letzten Monat), sonst aus dem **Vertragsende**, sonst aus **Vertragsbeginn +
  Laufzeit** – jeweils ab dem Startmonat der Rechnung.
* Mehrere Unterlagen: das **neueste Dokument gewinnt**, abweichende Werte stehen als
  „⚠️ anders: …“ daneben. Nichts wird ungefragt eingetragen.
* Ohne Ablöse im Dokument: Hinweis, bei der Bank ein Ablöseangebot anzufragen.

### 🚙 Jetziges Auto: behalten oder ersetzen?

Neu: **Benzin/Diesel**, **Kilometerstand**, **Baujahr**, eine **Reparatur-Rücklage** (leer =
Vorschlag nach km-Stand; beim Diesel mit viel Kurzstrecke höher), **Finanzierung**
(Rate, Restlaufzeit, Schlussrate, Ablöse heute), **Verkaufswert**, Sitze, Kofferraum,
Anhängelast, eigene Bewertung von Platz und Komfort (1–5) und die Ausstattung zum Antippen.
Typische Kosten bei hohem km-Stand (Faustwerte, ohne Gewähr): Partikelfilter reinigen
375–400 €, tauschen 1.000–3.000 €, Turbolader 1.500–2.500 €, Injektor 300–450 € je Stück,
AGR-Kühler 900–1.500 €, AdBlue-Tank 1.400–1.850 €.

„Behalten“ ist danach eine **eigene Alternative** in allen Vergleichen: Rate weiter bis zum
Ende, Schlussrate, Sprit mit Preissteigerung, Reparatur-Rücklage, Wertverlust.
Ersetzen heißt: Verkauf zum Verkaufswert, Ablöse der Restschuld – beides im Startmonat.

### 📎 Alle Dokumente auf einmal

* Mehrere PDFs/Screenshots auf einmal hochladen – die App wertet **alle zusammen** aus.
  Mit zwei oder mehr Dokumenten gibt es zusätzlich „🔍 Alle N Dokumente auf einmal auswerten“.
* Jeder Wert zeigt, **aus welcher Datei** er stammt. Sagen zwei Dokumente Verschiedenes, steht
  „⚠️ anders: …“ daneben.
* Steht im Stapel ein **Leasing- und ein Finanzierungsangebot** (oder beides in einem PDF),
  bietet die App „＋ … als eigenen Kandidaten anlegen“ an: Die Finanzierung wird ein zweiter
  Kandidat (Name „… · Finanzierung“), ihre Dokumente ziehen mit um, Fahrzeugdaten bekommen beide.
* Neu erkannt: **Kofferraum** (bei „500–1.750 l“ der erste Wert), **Anhängelast gebremst**,
  **Sitze**, **Ladezeit 10–80 %** und **20 Ausstattungs-Merkmale** (z. B. Sitzheizung,
  Wärmepumpe, Anhängerkupplung, Head-up-Display, Panoramadach, Einparkhilfe, 7 Sitze).

Wie bisher: nichts wird ungefragt eingetragen, alles bleibt lokal in der Bridge.

### ⚖️ Alle Alternativen

Eine Tabelle mit allen Kandidaten **und** „behalten“: Punkte gesamt, monatlich, auf Dauer,
tiefster Kontostand, dazu je Kriterium 0–10 Punkte (grün = bester Wert der Spalte). Darunter je
Alternative **👍 Vorteile, 👎 Nachteile und ✂️ Abstriche ggü. heute** (z. B. „Kofferraum 500 statt
650 l“, „Anhängelast 2.500 statt 2.700 kg“, fehlende Ausstattung).

### 🏆 Fazit, Gewichtung, Auto auswählen

* **Gewichtung (0–5)** für: monatliche Belastung, Kosten auf Dauer, Liquidität, Platz & Familie,
  Komfort & Fahrerlebnis, Langstrecke, Ausstattung, Kurzstrecke, Reparaturrisiko, Umwelt & PV.
  Die Punkte rechnen sofort neu; „↺ Standard-Gewichtung“ setzt zurück.
* **Ausstattung: Muss, wichtig, schön, egal** je Merkmal (Antippen wechselt). Fehlt ein
  Muss-Merkmal, sinken die Ausstattungs-Punkte stark.
* Das **Fazit** nennt, welches Auto am besten zum Profil passt, wo es stark und schwach ist,
  wer dahinter liegt, was „behalten“ kostet und wer nur nach Geld bzw. nur nach Familie & Komfort
  gewinnen würde. Es warnt, wenn ein teureres Angebot kaum mehr bringt.
* **Auto auswählen:** Knopf je Alternative → Balken je Kriterium plus Vor- und Nachteile.

Bewertungsregeln (vereinfachte Heuristik, damit die Zahl nachvollziehbar bleibt):
Kosten relativ zur günstigsten Alternative; Liquidität relativ zur Alternative, die am wenigsten
Geld bindet (je 5.000 € tiefer ein Punkt weniger; mit eingetragenem Kontostand nach dem
tiefsten Stand); Platz aus Sitzen, Kofferraum und Anhängelast gegen das Profil; Komfort aus
deiner Bewertung oder grob aus dem Listenpreis; Langstrecke aus Ladestopps im Winter und
Ladezeit 10–80 %; Kurzstrecke: E-Auto 10, Diesel 10 − Risiko; Reparaturrisiko aus Alter,
km-Stand und Garantie.

### 💧 Liquidität & Vermögen

Monat für Monat ab dem nächsten Monatsersten, für **12 bis 72 Monate** („Nach wie vielen
Monaten?“):

* **Kontostand ggü. heute** als Linie je Alternative (behalten gestrichelt),
* Tabelle **nach N Monaten**: Konto, Auto (netto), Schulden, **Vermögen ggü. heute**,
  Kosten pro Monat, tiefster Stand,
* **📅 Fälligkeiten** der gewählten Alternative: Verkauf, Ablöse, Anzahlung/Sonderzahlung,
  Überführung, Schlussraten, Anschluss-Leasing, im Selbständig-Modus auch
  Umsatzsteuer-Voranmeldungen und Einkommensteuer (mit Aufschlüsselung).
* Optional: **Kontostand heute** und **Preissteigerung** (Sprit +3 %/Jahr, Strom +2 %/Jahr
  voreingestellt; PV-Strom bleibt bei der Einspeisevergütung).

Leasing über die Laufzeit hinaus rechnet die App als Anschluss-Leasing zu gleichen Konditionen.

### 💼 Selbständig & Steuern (vereinfachte Schätzung, ohne Gewähr)

Einschalten, wenn das Auto über die Firma läuft. Dann rechnet die App:

* **Vorsteuer** (abschaltbar für Kleinunternehmer), **USt-Voranmeldung** monatlich oder
  vierteljährlich, mit oder ohne **Dauerfristverlängerung** (Fälligkeit am 10. des Folgemonats
  bzw. einen Monat später),
* **Privatnutzung:** 1 %-Regel mit **0,25 %** (E-Auto bis 100.000 € Bruttolistenpreis), 0,5 %
  darüber, 1 % beim Verbrenner – oder Fahrtenbuch mit privatem Anteil; Kostendeckelung, wenn die
  Pauschale die Kosten übersteigt; **Umsatzsteuer auf die Privatnutzung** (Pauschale × 80 % ×
  19 %),
* **Abschreibung:** **Sonder-AfA für E-Autos** (§ 7 Abs. 2a EStG: 75 % im ersten Jahr, dann
  10/5/5/3/2 %, Anschaffung 1.7.2025–31.12.2027, auch gebraucht) oder linear über 6 Jahre,
* **Verkauf des jetzigen Firmenwagens:** mit 19 % USt (abschaltbar) und Gewinn über dem
  Restbuchwert,
* **Einkommensteuer** je Jahr mit deinem Grenzsteuersatz, fällig nach einstellbarer Verzögerung
  (Standard: 12 Monate nach Jahresende), EÜR oder Bilanz.
* Im Selbständig-Modus gibt es **keine BAFA-Förderung** (die Förderung 2026 gilt nur für
  Privatpersonen).

#### Je Auto: Firma oder privat? Bereits abgeschrieben? (ab v265)

* **Jetziges Auto im Betriebsvermögen** (Haken, Standard an) – sonst gilt es als Privatauto:
  Verkauf ohne Umsatzsteuer und ohne Einkommensteuer (ein privat genutztes Auto ist ein
  Gegenstand des täglichen Gebrauchs, § 23 Abs. 1 Nr. 2 EStG).
* **Bereits voll abgeschrieben** (Haken unter „Werte deines Autos“): Restbuchwert 0 €, der ganze
  Netto-Verkaufspreis ist Gewinn. Ein leerer Restbuchwert zählt genauso.
* **📅 Verkauf – was wann fällig wird** (in „Werte deines Autos“): Erlös und Ablöse im
  Startmonat, die **Umsatzsteuer** aus dem Verkauf am 10. nach dem Voranmeldungszeitraum, die
  **Einkommensteuer** auf den Gewinn mit der Steuer des Verkaufsjahres – dazu „kommt aufs Konto“,
  „davon zurücklegen“ und „bleibt dir wirklich“. Beispiel mit erfundenen Zahlen: 30.000 € brutto,
  10.000 € Ablöse, voll abgeschrieben, 42 % → 4.790 € USt am 10.04.2027, ~10.588 € ESt ab
  12/2028, wirklich frei ~4.622 €.
* **Neues Auto über die Firma oder privat** (Auswahl im Formular oder Knopf in „💧 Liquidität“).
  Die Karte **„💼 Neues Auto: über die Firma oder privat?“** rechnet für jeden Kandidaten beide
  Varianten durch (Kosten / Monat, Vermögen) und zeigt, woran es liegt:
  * Firma: Vorsteuer zurück, Abschreibung (Sonder-AfA), Steuer auf die Privatnutzung, USt und
    Steuer beim Wiederverkauf.
  * Privat: BAFA-Förderung (nur Privatpersonen), **0,30 € je betrieblichem km** als
    Betriebsausgabe – damit sind alle Kosten abgegolten.
* **Betrieblicher Anteil der Fahrten** (Standard 60 %): Die **1 %-Regel** gibt es nur bei mehr
  als 50 % betrieblicher Nutzung (§ 6 Abs. 1 Nr. 4 Satz 2 EStG) – darunter rechnet die App den
  Privatanteil nach Kosten; unter 10 % gehört das Auto ins Privatvermögen (Warnung).
* Nicht gerechnet: Gewerbesteuer, Aufwand für Fahrtenbuch und Buchhaltung, Sonderfälle.

#### 🔌 Laden daheim & Wallbox – Steuer (ab v269)

Unter **☀️ Laden mit deiner PV**, für den gewählten Kandidaten. Die Eingaben stehen darunter in
„🔌 Eingaben: Ladestrom, Wallbox & PV (Steuer)“. Kilometer, Verbrauch, Anteil öffentlich laden,
PV-Anteil und Strompreis übernimmt die App aus „🚗 Fahren & Laden“ und vom Kandidaten. Sie
fragt sie nicht doppelt ab.

**Ladestrom daheim beim Firmenwagen (Selbständige)**

* Seit dem **BMF-Schreiben vom 21.07.2026** zählt jede daheim geladene, **nachgewiesene** kWh
  mit der **Strompreispauschale** als Betriebsausgabe. 2026 sind das **0,34 €/kWh**. Grundlage
  ist der Destatis-Haushaltsstrompreis aus dem 1. Halbjahr 2025 (34,36 ct, abgerundet).
* Die Pauschale gilt **auch für Strom aus der eigenen PV-Anlage**. PV- und Netzstrom müssen
  nicht getrennt werden.
* Alternativ gehen die **tatsächlichen Kosten**. Dann setzt die App PV-Strom mit der entgangenen
  Einspeisevergütung an, Netzstrom mit dem Haushaltspreis.
* **Seit 1.8.2026 nur mit Nachweis der kWh.** Es reicht der Zähler der Wallbox oder die
  Auswertung im Auto. Der Zähler muss nicht geeicht sein. Ein repräsentativer Zeitraum von
  3 Monaten darf hochgerechnet werden.
* Ohne gemessene kWh rechnet die App mit einer **Schätzung**: km × Verbrauch × Anteil daheim,
  optional plus Ladeverluste (Standard 0 %, der WLTP-Wert enthält sie). In der Anzeige steht
  dann „Schätzung“.
* Mit der 1-%- bzw. 0,25-%-Regel wird der Ladestrom **nicht** um private Fahrten gekürzt. Die
  Privatnutzung wird über die Regel versteuert.

**Ein Wert je Steuerjahr**

* Die Werte stehen in **`frontend/tax-params.json`**, mit Quelle, und nicht im Code.
* Für **2027** ist noch nichts veröffentlicht. Bis dahin rechnet die App mit dem letzten
  bekannten Wert und schreibt „Annahme“ dazu.
* In den Eingaben kannst du für jedes Jahr der Haltedauer einen eigenen Wert eintragen.
* Fehlt die Datei (z. B. offline beim ersten Start), rechnet die App ohne Pauschale mit den
  tatsächlichen Kosten und sagt das dazu.

**Wallbox**

* Eingaben: Gerät und Installation (brutto), Nebenkosten, Förderung, Kaufmonat und
  Nutzungsdauer.
* Nutzungsdauer: Standard **10 Jahre** laut AfA-Tabelle.
* Wer Vorsteuer zieht, schreibt den Nettobetrag ab. Die Förderung mindert die Kosten.
* Abgeschrieben wird **linear und monatsgenau** ab dem Kaufmonat, der Kaufmonat zählt voll.
  Bis **800 € netto** geht die Wallbox als GWG sofort ab.
* „Lädt nur den Firmenwagen“ bedeutet 100 % betrieblich. Ohne den Haken gilt ein eigener Anteil,
  Standard wie bei den Fahrten.
* In der Liquiditätsrechnung erscheint die Wallbox als Zahlung im Kaufmonat (ohne Datum: im
  Wechselmonat), mit Vorsteuer nach Anteil. Die Abschreibung läuft dort als „Wallbox-AfA“.
* Die Wallbox-AfA zählt nicht zu den Kfz-Kosten (Kostendeckelung, Fahrtenbuch). Das ist
  vereinfacht.

**PV-Anlage**

* Eingaben: kWp, Kosten, Förderung (z. B. Kommune), Inbetriebnahme und Ertrag.
* Angezeigt werden die Kosten nach Förderung und wie viel vom Jahresertrag ins Auto geht.
* **Standardmäßig wird die PV-Anlage nicht abgeschrieben.** Anlagen bis 30 kWp sind meist nach
  § 3 Nr. 72 EStG steuerfrei, und dann gibt es nach § 3c EStG keine AfA.
* Abschreiben geht nur, wenn du einschaltest **und** bestätigst, dass dein Steuerberater es
  freigegeben hat. Dann rechnet die App 20 Jahre linear, monatsgenau, mit eigenbetrieblichem
  Anteil.
* Ein hoher Ladeanteil fürs Firmenauto allein macht die Anlage nicht abschreibbar. Daraus
  schließt die App nichts.
* Mit PV-AfA zählt die Pauschale nur den **Netzstrom**, damit nichts doppelt angesetzt wird. Die
  PV-AfA hängt nicht am Auto und fehlt deshalb im Vergleich der Autos.

**Ergebnis** (je volles Jahr):

* tatsächliche Ladestromkosten
* PV-Ersparnis gegenüber Netzstrom
* steuerlich ansetzbare Ladestromkosten
* Wallbox-AfA und gegebenenfalls PV-AfA
* zusätzliche Betriebsausgaben
* Einkommensteuer-Ersparnis pro Jahr und pro Monat
* davon mehr als mit den tatsächlichen Kosten
* Vorteil inkl. PV-Ersparnis
* je Steuerjahr und zusammen über die Haltedauer

Dazu steht, was die Rechnung insgesamt effektiv ergibt: x €/Monat weniger oder mehr als heute.
„💧 Liquidität & Vermögen“ und alle effektiven Monatswerte rechnen die Pauschale („Ladestrom
(Pauschale)“) und die Wallbox schon ein.

**Beispiel aus der Anforderung** (ein volles Jahr, als Test hinterlegt):

* Eingaben: 10.000 km, 20 kWh/100 km, alles daheim, 0,34 €/kWh, Grenzsteuersatz 42 %,
  Wallbox 2.000 € zu 100 % über 10 Jahre.
* Ladestrom: 2.000 kWh, also **680 €** Betriebsausgaben.
* Wallbox-AfA: **200 €**. Zusätzliche Betriebsausgaben zusammen: **880 €**.
* Einkommensteuer-Ersparnis: **369,60 €/Jahr = 30,80 €/Monat**.

Vereinfachte Schätzung, **ohne Gewähr**. Bitte prüf das mit deinem Steuerberater.

#### 🔌 Wallbox & E-Auto: gemessen (ab v270)

Diese Karte ist eine Vorbereitung für die Zeit, wenn **Wallbox (**Fronius Wattpilot**) und **E-Auto** da sind. Sie
liegt im E-Auto-Tab unter „☀️ Laden mit deiner PV“.

* **Der Weg führt über Home Assistant.** Fronius bietet für den Wattpilot **keine offizielle lokale
  Schnittstelle**.
  * **Wattpilot:** Die Community-Integration [ha-wattpilot](https://github.com/ruaan-deysel/ha-wattpilot)
    (HACS, lokal) nutzt das inoffizielle WebSocket-Protokoll der App. Sie liefert Ladeleistung,
    Energie und Autostatus. Weitere Projekte mit demselben Protokoll:
    [wattpilot (Python)](https://github.com/joscha82/wattpilot),
    [openHAB-Binding](https://www.openhab.org/addons/bindings/froniuswattpilot/).
  * **E-Auto (BMW):** **BMW CarData** ist der offizielle, kostenlose Daten-Stream von BMW. Du schaltest ihn
    im myBMW-Konto frei; in HA landet er z. B. über
    [BimmerData Streamline](https://community.home-assistant.io/t/bimmerdata-streamline-bmw-cardata-for-home-assistant/939911)
    oder [direkt per MQTT](https://community.home-assistant.io/t/bmw-cardata-directly-via-mqtt/999864).
    Ob dein Auto Ladezustand und Reichweite liefert, siehst du in der Datenliste im CarData-Portal.
  * **Optional:** die Leistung der **neuen Module am Mikro-Wechselrichter** (OpenDTU/AhoyDTU oder
    eine Mess-Steckdose in HA).
* **Zuordnen:** „⚙️ Wallbox & Auto verbinden“ → „🔍 Sensoren in HA suchen“ (macht Vorschläge nach
  Name und Einheit) → prüfen → „💾 Speichern“. Danach liest die Bridge jede Minute die Werte und
  speichert sie in der Tabelle `ext_samples`. Tokens und Passwörter bleiben in Home Assistant; in
  `config.json` stehen nur die Entitäts-IDs (`ext_entities`).
* **Anzeige:**
  * jetzt: lädt mit x kW, angesteckt, Ladezustand, Reichweite;
  * 30 Tage, 90 Tage oder 1 Jahr: geladene kWh, Anzahl der Ladungen, **Anteil PV/Hausakku**, Netz;
  * Monatsbalken PV vs. Netz;
  * die letzten Ladungen mit Dauer, kWh, max. kW, PV-Anteil und Ladezustand vorher und nachher;
  * **Hochrechnung kWh/Jahr**.
* **PV-Anteil:** Der Fronius-Zähler sitzt am Netzanschluss und enthält die Wallbox. Was während
  einer Ladung nicht aus dem Netz kommt (`min(Wallbox, Netzbezug)`), stammt von PV oder Hausakku.
  Ohne Fronius-Werte zu diesem Zeitpunkt zählt die Ladung als „ohne PV-Daten“.
* **„📥 … kWh/Jahr in die Steuer-Rechnung übernehmen“** trägt die Hochrechnung als „Gemessen: kWh
  daheim pro Jahr“ in die Ladestrom-Rechnung ein (v269, Pauschale braucht seit 1.8.2026 einen
  kWh-Nachweis). Die Hochrechnung ist geladene kWh ÷ gemessene Tage × 365. Das ist grob, solange
  nur wenige Wochen da sind, denn im Winter braucht das Auto mehr.
* Misst die Bridge die Wallbox, kannst du in „Lastspitzen“ die angenommene 11-kW-Wallbox
  weglassen. Sie steckt dann schon in den echten Spitzen.
* **Grenzen:** Ungetestet mit echter Hardware, bisher nur mit Demo-Daten geprüft. Die Integrationen
  sind Community-Projekte und können bei Firmware-Updates brechen. Ob dein Gerät jedes Feld
  liefert, hängt von der Integration ab.
* **Technik:**
  * `GET /api/ext?days=30|90|365`: jetzt, Ladungen, Monate, Summen, `year_kwh`.
  * `GET /api/ext/candidates`: passende HA-Sensoren.
  * `POST /api/ext/config` mit `{"entities": {"wb_w": "sensor.…", …}}`; erlaubt sind die Felder
    `wb_w`, `wb_kwh`, `plugged`, `soc`, `range_km`, `mpv_w`.
  * Einheiten werden umgerechnet: kW → W, Wh → kWh, Meilen → km. Der Wattpilot-Status „car“
    (1 = frei, 2–4 = Auto da) wird zu angesteckt ja/nein.
  * Im Demo-Modus erfindet die Bridge ein E-SUV mit Abendladungen (11 kW) und PV-Überschuss am
    Wochenende.

#### ⏱️ Wann ist das Geld wieder drin? (ab v268)

Unter „📅 Verkauf – was wann fällig wird“: je Kandidat eine Linie **Kontostand mit dem neuen Auto
minus Kontostand beim Behalten**, Monat für Monat aus der Liquiditätsrechnung (Verkauf, Ablöse,
Sonderzahlung bzw. Kauf, laufende Kosten, Restraten beim Behalten, USt und Einkommensteuer zum
Termin). Unter null fehlt dir Geld ggü. „weiterfahren wie bisher“; der Punkt markiert den Monat,
ab dem es **dauerhaft** wieder drin ist. Liegt er hinter dem Zeitraum, wird mit der Ersparnis des
letzten Jahres hochgerechnet. Dazu je Auto: Ersparnis pro Monat (effektiv), tiefstes Loch, und
die Faustregel „Loch ÷ Ersparnis“. Endet beim Behalten dein Kredit im Zeitraum, wird die Linie
danach flacher (ohne Rate ist Behalten billiger) – darauf weist die App hin. Nicht enthalten:
der Restwert deines jetzigen Autos beim Behalten (steht unter „Vermögen“). Ist die Ablöse höher
als der Erlös, heißt es „zahlst du drauf“.

#### 💶 Effektiv statt brutto (ab v267)

Als Selbständiger stehen alle Monatsaussagen („… €/Monat weniger als heute“, Vergleichstabelle,
Zusammenfassung, Fazit, Alternativen, Zeitplan) **effektiv**: netto nach Vorsteuer **und** nach
Einkommensteuer. Für „monatlich“ zählt die Steuerwirkung der laufenden Posten (Sprit/Strom,
Versicherung, Kfz-Steuer, Wartung, Leasing, Zinsen, THG-Prämie, 0,30 €/km, Privatnutzung);
Abschreibung, Förderung und Verkauf stecken in „auf Dauer“. Beim Verbrenner mit 1 %-Regel
greift oft die **Kostendeckelung** – dann gleicht der Privatanteil die Abzüge aus, effektiv ≈
brutto. „Vom Konto“ im Zeitplan bleibt die Liquidität (brutto, mit Vorsteuer zum Termin).

#### 🗓️ Grafiken zum Wechsel (ab v266)

* **Verkaufserlös als Balken:** Ablöse · Umsatzsteuer · Einkommensteuer · „bleibt dir wirklich“,
  darunter die Klammer „kommt aufs Konto“. Reicht der Erlös nicht, steht da, wie viel vom Konto
  kommen muss.
* **Zeitplan rund um den Wechsel** (in „💧 Liquidität“, für die gewählte Alternative): 6 Monate
  vorher die Kosten deines jetzigen Autos (Monate vor heute blass = fiktiv), dann der Wechsel
  (Verkauf, Ablöse des Kredits, Leasing-Sonderzahlung bzw. Kauf), danach die laufenden Kosten
  als Balken und alle Einmalzahlungen (USt, Einkommensteuer, Schlussrate) als nummerierte
  Marken mit Liste – bis zur Steuer auf den Verkauf, höchstens 24 Monate.
* **Wechsel in 0/3/6/12 Monaten:** verschiebt die ganze Rechnung – Verkaufswert minus
  Wertverlust bis dahin, Restschuld nach den weiteren Raten (Zins aus deinen Kreditangaben),
  Restlaufzeit kürzer, alle Steuertermine ab dem Wechsel.

> **Ohne Gewähr:** Steuern hängen an vielem, was die App nicht kennt (Vorauszahlungen, andere
> Einkünfte, Verlustvorträge, genaue Buchung). Das ist eine Planungs-Schätzung –
> **bitte mit deinem Steuerberater prüfen.**

## 📚 Modell-Katalog (ab v262)

**Wo:** 📋 Kandidaten → **„📚 Aus dem Katalog“**.

Der Katalog liegt als `frontend/ev-catalog.json` in der App (32 Modelle, Stand 14.12.2026):

| Marke | Modelle |
|---|---|
| **Tesla** | Model 3 (Standard, Premium Heck, Premium Allrad, Performance), Model Y (Standard, Premium Heck, Premium Allrad, Performance) |
| **BMW** | iX1 eDrive20 / xDrive30, i4 eDrive35 / eDrive40, i5 eDrive40 Touring, iX3 50 xDrive (Neue Klasse) |
| **VW, Skoda, Cupra** | ID.3 Pro S, ID.4 Pro, ID.7 Tourer Pro / Pro S, Elroq 85 / 85x, Enyaq 85, Born 79 kWh |
| **Hyundai, Kia** | Kona Elektro 64,8 kWh, Ioniq 5 84 kWh Heck, EV3 Long Range / Long Range Allrad |
| **Renault, Mercedes, MG, BYD** | 5 E-Tech 52 kWh, CLA 250+, MG4 Urban Long Range, MG4 Long Range, Atto 2 64,8 kWh, Dolphin Surf 43,2 kWh |

Je Modell stehen drin:
* Bruttolistenpreis,
* Akku (netto), Verbrauch und Reichweite nach WLTP,
* AC- und DC-Ladeleistung und ob es V2H kann.

Bei **Tesla** gibt es zusätzlich Angebote:

| Modell | Finanzierung (Aktion bis Ende 2026) | Leasing (Vergleichsportal) |
|---|---|---|
| Model 3 Standard | 1,49 % Soll / **1,50 % eff.** – Beispiel: 5.900 € Anzahlung, 1. Rate 259 €, dann 58 × 299 €, Schlussrate 16.276 € | ab **449 €** privat, 48 Mon., 10.000 km/Jahr, 980 € Bereitstellung |
| Model Y Standard | 1,99 % Soll / **2,01 % eff.** – Beispiel: 6.200 € Anzahlung, 1. Rate 311 €, dann 58 × 349 €, Schlussrate 16.796 € | ab **419 €** (Stand 13.12.2026), Paket wie oben angenommen |
| Model Y Premium Allrad, Performance | 2,49 % Soll / **2,52 % eff.** – nur der Zins ist bekannt | – |

**So geht's:**
1. Suchen (z. B. „Model Y“, „iX1“, „ID.7“, „Škoda“) oder nach Marke filtern.
2. Modell antippen. Es klappt auf und zeigt die Möglichkeiten: **💶 Barkauf zum Listenpreis**,
   bei Tesla **🏦 Finanzierung** und **📝 Leasing**.
3. Häkchen setzen. Beim Ankreuzen erscheinen die Hinweise zum Angebot.
4. **„＋ N zum Vergleich hinzufügen“**. Jede Auswahl wird ein eigener Kandidat. Alle Felder sind
   ausgefüllt und lassen sich danach frei ändern.

**Was beim Übernehmen eingetragen wird:**
* **Tesla:** Kaufpreis = Listenpreis + **980 € Tesla-Gebühr** („Ziel- und Behördengebühr“).
  Überführung steht dann auf 0 €, denn die Gebühr ist schon im Preis. Die Finanzierung finanziert
  die Gebühr mit: Das Beispiel geht nur mit 40.970 € auf.
* **Andere Marken:** Kaufpreis = Listenpreis. Überführung und Zulassung sind nicht enthalten.
  Trag sie aus deinem Angebot ein.
* **Finanzierung mit Beispielrechnung** (Model 3 und Model Y Standard): Anzahlung, Laufzeit 60,
  Rate, Schlussrate, eff. Zins. Die App rechnet 59 × die Folgerate. Die niedrigere erste Rate
  (259 € bzw. 311 €) kennt sie nicht, dadurch liegt sie um 40 € bzw. 38 € zu hoch.
* **Finanzierung nur mit Zins** (Model Y Premium Allrad, Performance): Laufzeit 60, ohne
  Anzahlung und Schlussrate. Die Rate rechnet die App aus dem Zins.
* **Leasing:** Rate, 48 Monate, 10.000 km/Jahr, 0 € Anzahlung, 980 € Bereitstellung.
  Den Mehr-km-Preis kennt der Katalog nicht. Ohne ihn rechnet die App keine Mehr-km.
* **Herkunft:** Oben im Kandidaten steht „📚 Aus dem Katalog“ mit Angebot, Stand und Enddatum.
  Unter „Hinweise & Quellen“ stehen die Hinweise und die Links.

**Weitere Regeln:**
* **Abgelaufen:** Nach dem Enddatum (31.12.2026) zeigt die App die Aktion im Katalog als
  „abgelaufen“ und lässt sie nicht mehr auswählen. Bereits übernommene Kandidaten bekommen
  „📚 ⚠️ abgelaufen“ und einen Hinweis im Editor.
* **Alter Katalog:** Ist der Katalog-Stand älter als 3 Monate, weist die App darauf hin.
* **Schon übernommen:** Was schon in deiner Liste ist, steht als „✓ schon in deiner Liste“ da und
  ist gesperrt.
* **Plätze:** Es gibt höchstens 8 Plätze. Wählst du mehr aus als frei ist, sagt die App, wie viele
  du wieder rausnehmen musst.
* **Nicht dabei?** Eintippen → „＋ „…“ als eigenen Kandidaten“ legt einen leeren Kandidaten mit
  diesem Namen an. Dazu dann das Angebot als PDF oder Screenshot hochladen.
* **≈** heißt unsicher: Der Wert ist nicht belegt (z. B. AC 11 kW dreiphasig als Standard) oder
  die Quellen sind uneinig (z. B. Model Y Standard DC 175 oder 225 kW).

### Gibt es eine API?

Nein, nicht für Preise und Angebote.
* **Tesla:** Die [Fleet API](https://developer.tesla.com/docs/fleet-api) ist nur für eigene,
  verbundene Fahrzeuge da. Preise, Finanzierung und Leasing liefert sie nicht.
* **BMW, VW & Co.:** Sie bieten keine offene Schnittstelle für Listenpreise oder
  Finanzierungsangebote an.
* **Open EV Data** (Chargeprice) wird nicht mehr gepflegt. Aktuelle Daten gibt es nur über die
  kostenpflichtige Chargeprice-API, und Preise stehen dort nicht drin.
* **EEA-Daten:** Die Umweltagentur veröffentlicht WLTP-Daten der Neuzulassungen, aber ohne Preise.

Darum ist der Katalog **per Websuche recherchiert** und fest eingebaut, mit Stand und Quelle je
Modell und Angebot. Die Seiten von Tesla oder anderen Herstellern liest die App **nicht** aus
(kein Scraper – deren Nutzungsbedingungen und Bot-Schutz sprechen dagegen). Zum Aktualisieren
wird die JSON-Datei neu erzeugt.

**Ohne Gewähr:**
* Preise und Aktionen ändern sich oft. Vor dem Kauf im Tesla-Konfigurator bzw. beim Händler prüfen.
* Tesla.com selbst konnte ich von hier aus nicht abrufen. Die Tesla-Werte stammen aus den
  Quellen unten.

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
* **Laufzeit mit Schlussrate (ab v262):** Laufzeit 60 Monate = 59 Monatsraten + Schlussrate im
  60. Monat, so wie in den Angeboten (Tesla: 1 + 58 Raten + Schlussrate). Vorher hat die App
  eine Rate zu viel gerechnet. Liest die App „47 Raten à … + Schlussrate“ aus einem Angebot,
  trägt sie die Laufzeit 48 ein.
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
| Kandidaten | `bhe_ev_cands` | über die Bridge auf alle Geräte (Katalog-Kandidaten mit `cat`: Modell, Angebot, Stand, Quellen) |
| Modell-Katalog | `frontend/ev-catalog.json` | kommt mit der App, auch offline (Service Worker) |
| Steuerwerte je Jahr (Strompreispauschale, Wallbox, PV) | `frontend/tax-params.json` | kommt mit der App, mit Quelle; neuer Wert je Jahr einfach dort eintragen |
| Annahmen + jetziges Auto, Fahrprofil, Gewichtung, Ausstattungs-Wichtigkeit, Selbständig-Modus, Zeitraum, Ladestrom/Wallbox/PV (`chg`) | `bhe_ev_cfg` | über die Bridge auf alle Geräte |
| km/Jahr | `bhe_pv_evkm` | dasselbe Feld wie im PV-Planer |
| l/100 km, €/l, Kfz-Steuer heute, THG | `bhe_ev_l100`, `bhe_ev_fuelp`, `bhe_ev_tax`, `bhe_ev_thg` | dieselben Felder wie in den E-Auto-Vorteilen |
| Dokumente | Tabelle `ev_docs` | **nur in der Bridge** (Angebote je Kandidat; `cand=cur`: Kreditunterlagen, `cand=tank`: Tankbelege) |

## API

| Aufruf | Was |
|---|---|
| `POST /api/ev/doc?cand=<id>&name=<datei>` | Body = die Datei → `{ok, doc, encrypted, scan, scan_reason}`; 413 über 15 MB, 415 bei falschem Typ; höchstens 30 Dokumente je Kandidat, 120 für `cand=tank` |
| `GET /api/ev/docs[?cand=<id>]` | `{docs, count, bytes, max_bytes, max_file, per_cand, scan, scan_reason}`, Text bis 60.000 Zeichen je Dokument |
| `GET /api/ev/doc?id=<16 hex>[&dl=1]` | die Datei selbst |
| `POST /api/ev/doc/text` `{id, text}` | Text speichern (z. B. aus Live Text) |
| `POST /api/ev/doc/scan` `{id}` | Texterkennung auf dem Mac |
| `POST /api/ev/doc/move` `{id, cand}` | Dokument einem anderen Kandidaten geben (z. B. die Finanzierungs-Seiten eines Angebots mit Leasing und Finanzierung) |
| `POST /api/ev/doc/delete` `{id}` oder `{cand}` | ein Dokument bzw. alle eines Kandidaten löschen |
| `GET /api/ev/surplus?days=7…400` | Einspeisung je Viertelstunde und Tag: `{days: [{d, wd, m, ex[96], bc?[96]}], n_days, months, kwh_export, kwh_batt, has_batt}` |

## Getestet

* **Nur mit erfundenen Daten:** ein selbst gebautes Leasing-PDF („Autohaus Beispiel GmbH“),
  OCR-artiger Text, Demo-Messwerte. Kein echtes Angebot.
* **PDF-Leser:**
  * Textschrift-PDFs, Unicode-Schriften und Objekt-Streams,
  * verschlüsselte, abgeschnittene und 400 zufällig beschädigte PDFs,
  * Entpack-Bomben (begrenzt auf 16 MB je Stream und 64 MB je Dokument).
* **Katalog (v262):**
  * Für jedes Modell wird geprüft:
    * Quellen und Links vorhanden,
    * Werte im plausiblen Bereich,
    * Akku ÷ Verbrauch passt zur WLTP-Reichweite (± 25 %).
  * Suche, Marken-Filter, Übernahme aller drei Tesla-Möglichkeiten, Platzlimit, eigener Name und
    Sync über die Bridge.
  * Abgelaufene Aktion: mit Uhrzeit im Januar 2027 simuliert.
  * Katalog nicht ladbar (404).
  * Die Tesla-Beispielrechnungen nachgerechnet:
    * Model 3: 1,53 % statt 1,50 %,
    * Model Y: 2,04 % statt 2,01 %.
    * Der kleine Rest kommt von der niedrigeren ersten Rate. Die App warnt dabei nicht.
* **Entscheidungshilfe (v263), nur mit erfundenen Daten** („Familien-SUV E“, „Diesel-SUV
  (Beispiel)“, „Autohaus Beispiel GmbH“):
  * Unit-Tests (151 Prüfungen): Fahrprofil, Reparatur-Rücklage, Ausstattung finden, Leasing +
    Finanzierung + Datenblatt im Stapel (Aufteilen, Widersprüche), Fälligkeiten, die Simulation
    privat (deckt sich mit der Vergleichstabelle auf 2 Cent), behalten (Schlussrate, Ablöse),
    Selbständig (USt beim Verkauf, Sonder-AfA 75/10 %, Restbuchwert, USt-VA im April für Q1,
    Einkommensteuer 2027 im Dezember 2028, Privatnutzung 0,25 % genau nachgerechnet,
    Kostendeckelung, lineare AfA, monatliche USt-VA), Punkte und Gewichtung, Escaping.
  * Browser-Test (53 Prüfungen, iPhone-Breite 390 px): Profil + km übernehmen, Diesel-Werte,
    Upload von Leasing- und Finanzierungs-PDF auf einmal → Aufteilen → zwei Kandidaten, Dokument
    zieht in der Bridge mit um, Alternativen, Gewichtung (nur Geld → „behalten“ gewinnt),
    Fälligkeiten (Schlussraten im richtigen Zeitraum), Selbständig-Modus, Sync über die Bridge,
    Neuladen, keine JS-Fehler, kein seitliches Scrollen.
  * Die Steuerlogik ist gegen die Quellen unten plausibilisiert, aber **nicht von einem
    Steuerberater geprüft**.
* **Tank- und Kreditbelege (v264), nur mit erfundenen Daten** (Tankkarte „Beispiel Kunde“,
  „Beispielbank AG“):
  * Parser: Abrechnungszeile (Liter, Diesel, brutto/netto/USt, Ort, Datum), Zeile mit
    gesperrten Buchstaben, Quittung (Super E10), AdBlue, Autowäsche, Marke vor dem Ort;
    Kontoauszug (13 offene Raten + Schlussrate → 14 Monate), Vertrag (Beginn + Laufzeit),
    Vertragsende; Hochrechnung und echter Verbrauch exakt nachgerechnet.
  * Browser-Test (36 Prüfungen, 390 px): 11 Monats-Abrechnungen auf einmal → 31 Tankungen, Juni
    als fehlend markiert, Tankstellen unterwegs, Spritpreis/Verbrauch/km übernommen;
    Kontoauszug + Ablöseangebot → neuestes gewinnt, Abweichung markiert, übernommen, löschen,
    Neuladen.
  * Ein echter Tankkarten-Beleg wurde nur **lokal** gegen den Leser geprüft (2 von 2 Tankungen
    richtig) – er ist nicht im Repo und in keinem Test.
* **Firma oder privat, abgeschrieben, Verkaufsplan (v265), nur mit erfundenen Daten:**
  * Browser-Test (42 Prüfungen, 390 px): Privatauto → Verkauf steuerfrei; Restbuchwert 20.000 €
    → 4.790 € USt am 10.04.2027 und 2.188 € ESt ab 12/2028 (nachgerechnet); voll abgeschrieben →
    10.588 €; Vorsteuer 8.303 € beim Kauf über die Firma, keine beim Privatauto; 0,30 €/km;
    BAFA nie beim Firmenwagen; 40 % betrieblich → keine 1 %-Regel; 5 % → Warnung; jetziges
    Auto privat → keine Steuer beim Verkauf; Speichern und Neuladen; keine JS-Fehler.
  * v266: Balken (Segmente, Klammer 20.000 €), Zeitplan (6 Vormonate, Verkauf + Ablöse +
    Sonderzahlung im Wechselmonat, vorher = heutige Kosten inkl. Rate), Wechsel in 6 Monaten →
    Start 07/2027, Verkaufswert 28.750 €, 18 Monate Restlaufzeit, USt am 10.10.2027.
  * v267: effektiv = brutto + Steuerwirkung; Leasing effektiv unter brutto; Verbrenner mit
    1 %-Regel und Kostendeckelung ≈ brutto; Texte „effektiv, nach Steuern“; ohne Selbständig
    keine effektiven Zeilen.
  * v268: Ablöse 21.000 € > Erlös 20.000 € → „zahlst du drauf −1.000 €“; je Kandidat ein
    Monat (oder hochgerechnet), vorher unter null, danach dauerhaft ≥ 0; nichts ragt auf 390 px
    über den Rand.
  * v269: 55 Unit-Tests: das Beispiel aus der Anforderung (2.000 kWh, 680 €, 200 €, 880 €,
    369,60 €, 30,80 €, PV nach Förderung 19.500 €), Wallbox unterjährig (2 Monate im Kaufjahr,
    Summe = Kosten), GWG, Vorsteuer und Förderung bei gemischter Nutzung, Förderung höher als
    Kosten, tatsächliche Kosten, fehlender Jahreswert, privat ohne Steuerwirkung, PV-AfA ohne
    oder mit Bestätigung (nur Netz-kWh), eigener Jahreswert, Parameterdatei mit Unsinn.
    Dazu 37 Browser-Checks: Pauschale und Wallbox in der Liquidität, Modus tatsächliche Kosten,
    gemessene kWh, eigener Wert, Wallbox-Anteil, Speichern und Neuladen, 390 px ohne Überlauf.
    Nur mit erfundenen Daten getestet.
  * Alle Tests von v261–v264 laufen weiter grün. Steuerlogik **nicht von einem Steuerberater
    geprüft**.
* **Noch nicht auf einem Mac getestet:** Die Texterkennung mit PDFKit und Vision
  (`ev_textscan.swift`) habe ich ohne Swift geschrieben. Schlägt sie fehl, zeigt die Karte den
  Grund, und Live Text vom iPhone geht immer.

## Quellen

* Laden daheim, Wallbox, PV (v269, gesucht 15.12.2026; die Seiten selbst ließen sich aus der
  Cloud nicht laden, Stand laut Suchergebnis):
  * [Haufe – BMF zu Stromkosten betrieblicher E-Fahrzeuge](https://www.haufe.de/finance/steuern-finanzen/bmf-betriebliche-elektrofahrzeuge-stromkosten_190_696890.html),
    [Haufe – pauschaler Ansatz als Betriebsausgaben](https://www.haufe.de/finance/steuern-finanzen/e-fahrzeuge-steuerliche-behandlung-des-aufladens-beim-ag/e-auto-pauschaler-ansatz-von-stromkosten-als-betriebsausgaben_190_699772.html) – BMF-Schreiben 21.07.2026, 0,34 €/kWh, Nachweis ab 1.8.2026
  * [Deloitte Tax-News](https://www.deloitte-tax-news.de/arbeitnehmerentsendung-personal/thema-des-monats/bmf-erleichtert-nachweis-von-ladestromkosten-fuer-betriebliche-elektro-und-hybridfahrzeuge.html),
    [WeTreu](https://www.wetreu.de/wissensportal/2246/privates-aufladen-betrieblicher-pkw-neue-vorgaben-fuer-den-betriebsausgabenabzug),
    [RWT](https://www.rwt-gruppe.de/news/e-firmenfahrzeug-privat-laden-betriebsausgabenabzug-nur-mit-nachweis.html),
    [ETL](https://www.etl.de/aktuelles/stromkosten-fuers-laden-von-e-autos/) – Nachweis (Zähler, 3 Monate), PV-Strom, tatsächliche Kosten
  * [BMF-Schreiben 11.11.2025 (Arbeitnehmer)](https://www.bundesfinanzministerium.de/Content/DE/Downloads/BMF_Schreiben/Steuerarten/Lohnsteuer/2025-11-11-selbst-getragenen-stromkosten.pdf?__blob=publicationFile&v=3) – Strompreispauschale statt Monatspauschalen ab 2026
  * [onlinebilanz – Abschreibung Ladestation](https://onlinebilanz.de/abschreibung-ladestation-elektroauto/),
    [iww – Nutzungsdauer Ladeinfrastruktur](https://www.iww.de/astw/sonstige-steuern/abschreibung-fuer-abnutzung-betriebliche-nutzungsdauer-von-ladeinfrastruktur-fuer-e-mobilitaet-f137903) – 10 Jahre, GWG, Installation
  * [Haufe – Wallbox und PV](https://www.haufe.de/id/beitrag/photovoltaik-steuerpflichtige-anlagen-564-wallbox-HI13604573.html),
    [Haufe – § 3 Nr. 72 EStG](https://www.haufe.de/steuern/finanzverwaltung/steuerbefreiung-fuer-kleinere-photovoltaikanlagen-ab-2022_164_601416.html),
    [LfSt Bayern – Hilfe zu PV-Anlagen](https://www.lfst.bayern.de/fileadmin/RESSOURCEN/INFORMATIONEN/Steuerinfos/Weitere_Themen/Photovoltaikanlagen/Hilfe_zu_Photovoltaikanlagen_Juni_2025.pdf) – PV bis 30 kWp steuerfrei, keine AfA

* Firma oder privat (v265, abgerufen 14.12.2026):
  * [IHK Osnabrück – Fahrtenbuch oder 1-%-Methode](https://www.ihk.de/osnabrueck/recht-und-fair-play/steuerrecht/einkommensteuer/pkw-kosten-fahrtenbuch-ein-prozent-methode-5162446) – 1 %-Regel erst über 50 % betrieblich
  * [IHK-Merkblatt Kfz-Kosten](https://www.ihk.de/blueprint/servlet/resource/blob/1826428/4450393e4ea80e01035470684823f594/merkblatt-steuerliche-behandlung-von-kfz-kosten-data.pdf) – notwendiges, gewillkürtes, Privatvermögen (50 % / 10 %)
  * [iww – gewillkürtes Betriebsvermögen](https://www.iww.de/gstb/gestaltungshinweis/firmenfahrzeug-zuordnung-des-gemischt-genutzten-pkw-zum-betriebsvermoegen-kann-vorteilhaft-sein-f118585)
  * [Haufe – Varianten der Privatnutzung](https://www.haufe.de/id/beitrag/firmen-pkw-betriebliche-nutzung-ueber-50-3-es-gibt-5-varianten-fuer-die-berechnung-des-privaten-pkw-nutzungsanteils-HI3458487.html)
  * [steuertipps – betrieblicher Pkw](https://www.steuertipps.de/steuern-finanzen/selbststaendigkeit/betrieblicher-pkw),
    [Haufe – private Fahrzeuge in der EÜR](https://www.haufe.de/id/beitrag/einnahmen-ueberschussrechnung-worauf-sie-bei-betriebsaus-11-betriebliche-fahrten-mit-dem-privaten-fahrzeug-HI2854552.html) – 0,30 € je betrieblichem km

* Modell-Katalog (abgerufen 14.12.2026, alle Links stehen auch in der App unter „Quellen & Stand“):
  * [EV Database](https://ev-database.org/de/) – Listenpreis, Akku, Verbrauch, Reichweite aller Modelle
  * [ADAC – Tesla Model 3](https://www.adac.de/rund-ums-fahrzeug/autokatalog/marken-modelle/tesla/model-3/1generation-facelift/347729/),
    [Tesla-Guide – Model 3 Preise](https://tesla-guide.de/modelle/model-3/),
    [AUTO BILD – Tesla Model Y](https://www.autobild.de/marken-modelle/tesla/model-y/),
    [leasingkostencheck.de – Tesla-Preise](https://www.leasingkostencheck.de/tesla-leasing/preise/)
  * [Tesla-Guide – Finanzierung oder Leasing](https://tesla-guide.de/artikel/finanzierung-leasing/) – Zinsaktion und Beispielrechnungen
  * [mivodo – Model 3 Leasing](https://www.mivodo.com/marken/tesla-leasing/model-3/),
    [leasingkostencheck.de – Model Y Leasing](https://www.leasingkostencheck.de/tesla-leasing/model-y/)
  * [GoingElectric – Model Y Standard](https://www.goingelectric.de/elektroautos/tesla-model-y-standard-rwd/)
  * [electrive – BMW iX3 (400 kW)](https://www.electrive.net/2025/06/11/bmw-verraet-weitere-details-zum-ix3/),
    [InsideEVs – BMW iX3 Neue Klasse](https://insideevs.de/news/767818/bmw-ix3-neue-klasse-daten/)
  * [inside-digital – Dolphin Surf](https://www.inside-digital.de/e-auto-vergleich/byd-dolphin-surf-115-kw-2/tesla-model-y-2025-maximum-range),
    [inside-digital – MG4 Urban](https://www.inside-digital.de/e-auto-vergleich/mg-mg4-ev-urban-54-kwh/byd-dolphin)
  * [Open EV Data (Chargeprice)](https://github.com/chargeprice/open-ev-data) – nicht mehr gepflegt

* Entscheidungshilfe (v263), Steuern für Selbständige (ohne Gewähr):
  * Sonder-AfA: [IHK Rhein-Neckar](https://www.ihk.de/rhein-neckar/recht/steuerrecht/lohnsteuer/investitionsbooster-elektrofahrzeuge-6701044),
    [steuerschroeder.de](https://www.steuerschroeder.de/blog/?p=78102),
    [Deutsche Handwerks Zeitung](https://www.deutsche-handwerks-zeitung.de/75-prozent-turboabschreibung-e-auto-363957/),
    [electrive – gilt auch für Gebrauchte](https://www.electrive.net/2025/09/04/klarstellung-des-bundes-sonderabschreibung-fuer-e-fahrzeuge-gilt-auch-fuer-gebrauchte/)
  * Privatnutzung 0,25 % bis 100.000 €: [auto motor und sport](https://www.auto-motor-und-sport.de/verkehr/wichtige-gesetze-der-e-dienstwagen-darf-jetzt-100-000-euro-kosten/),
    [lexware](https://www.lexware.de/wissen/buchhaltung-finanzen/elektro-firmenwagen-kaufpraemien-und-steuervorteile/)
  * USt auf die Privatnutzung: [Haufe](https://www.haufe.de/steuern/finanzverwaltung/umsatzsteuer-private-nutzung-von-elektrofahrzeugen_164_560866.html),
    [Deutsche Handwerks Zeitung](https://www.deutsche-handwerks-zeitung.de/?p=370394)
  * Kostendeckelung: [Haufe](https://www.haufe.de/finance/buchfuehrung-kontierung/private-pkw-nutzung/kostendeckelung-pkw-1-regelung-fuer-unternehmer_186_410318.html)
  * USt-Voranmeldung, Dauerfristverlängerung: [lexware](https://www.lexware.de/wissen/buchhaltung-finanzen/umsatzsteuervoranmeldung/),
    [buhl](https://www.buhl.de/steuer/ratgeber/antrag-auf-dauerfristverlaengerung/)
  * Verkauf des Firmenwagens: [selbststaendig.de](https://www.selbststaendig.de/firmenwagen-verkaufen-gewaehrleistung),
    [rechtslupe – BFH VIII R 9/18](https://www.rechtslupe.de/steuerrecht/einkommensteuer/einkommensteuer-betrieb/der-veraeusserungserloes-eines-auch-privat-genutzten-gechaeftswagens-3219958)
  * BAFA 2026 nur für Privatpersonen: [auto motor und sport](https://www.auto-motor-und-sport.de/verkehr/e-auto-praemie-2026-wer-bekommt-die-e-auto-foerderung-und-wer-nicht/),
    [Bundesregierung – Förderportal](https://www.bundesregierung.de/breg-de/aktuelles/e-auto-förderportal-2403088)
* Diesel, Sprit- und Strompreis:
  * Diesel Dezember 2026: [fuel-prices.eu](https://www.fuel-prices.eu/news/germany-diesel-hits-with-station-gap-2026-12-10/),
    [ZDF heute](https://www.zdfheute.de/wirtschaft/spritpreis-rekord-2026-100.html)
  * Tankrabatt bis 31.12.2026: [Bundesregierung](https://www.bundesregierung.de/breg-de/service/fragen-und-anworten/entlastung-spritpreise-2453192),
    [IHK Gera](https://www.ihk.de/gera/recht-und-steuern/aktuelles-rechtundsteuern/neuer-tankrabatt-startet-7189312)
  * CO₂-Preis 2027: [VDIV](https://vdiv.de/news-details/co2-preis-bleibt-2027-gedeckelt-bundesregierung-verlaengert-preiskorridor),
    [IHK Schwaben](https://www.ihk.de/schwaben/produktmarken/energie/energiewirtschaft-und-entlastungen/verschiebung-des-ets-2-handels-6830228)
  * Strom: [Finanztip](https://www.finanztip.de/strompreis/),
    [IHK Braunschweig – Netzentgelte 2027](https://www.ihk.de/braunschweig/beratung-und-service/umwelt-und-energie/energie/energiepolitik/netzentgelte-stromumlagen-und-eeg-foerderkosten-steigen-im-jahr-2027-weiter-an-7254222)
* Diesel-Kurzstrecke und Reparaturen bei hohem km-Stand:
  * [ADAC – Partikelfilter reinigen](https://www.adac.de/rund-ums-fahrzeug/reparatur-pflege-wartung/wartung-inspektion/diesel-partikelfilter-reinigung/),
    [mobile.de – Dieselpartikelfilter](https://www.mobile.de/magazin/artikel/dieselpartikelfilter-was-du-ueber-funktion-und-reinigung-wissen-musst-8022)
  * [mobile.de – Turbolader](https://www.mobile.de/magazin/artikel/defekter-turbolader-anzeichen-reparatur-und-kosten-3712),
    [hh-autos – BMW-Diesel Mängel](https://hh-autos.com/bmw-diesel-maengelquote-kostenfalle/),
    [kfz-dietrich – Schwachstellen nach Laufleistung](https://kfz-dietrich.com/blog/gebrauchtwagen-schwachstellen-nach-laufleistung/)
* Winter und Autobahn:
  * [ADAC – Reichweite im Winter](https://www.adac.de/rund-ums-fahrzeug/elektromobilitaet/elektroauto/e-auto-reichweiten-test-im-winter/),
    [AUTO BILD – Autobahn bei Tempo 130](https://www.autobild.de/artikel/e-auto-autobahn-reichweite-test-tempo-130-20977681.html)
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

## 🚗 Auto direkt über BMW CarData – ohne Home Assistant (ab v278)

**BMW CarData** ist BMWs offizieller, kostenloser Datenzugang für Kunden (EU-Data-Act). Die Bridge spricht ihn
jetzt direkt an (`bridge/bmw_cardata.py`, nur Standardbibliothek) – Home Assistant ist dafür nicht mehr nötig.

**Einrichten (einmalig):**
1. Im **myBMW-Webportal** am Computer (die App bietet das Menü nicht): Fahrzeugübersicht → **BMW CarData** →
   **Technischer Zugriff** → **Client-ID erzeugen** und **„CarData API“** abonnieren.
2. In der App: **Setup → Verbindungen → „🚗 Auto (BMW CarData) verbinden“** → Client-ID einfügen → **Anmelden**.
3. Die App zeigt einen **Code** und einen Link: bei BMW einloggen, Code bestätigen. Die App wartet darauf und meldet
   „Verbunden“; der erste Abruf läuft sofort.

**Wie es technisch läuft:**
* Anmeldung per **Gerätecode** (OAuth 2.0 Device Authorization Grant, RFC 8628, mit PKCE S256) bei
  `customer.bmwgroup.com/gcdm/oauth/…`. Dein Passwort sieht die Bridge nie. Der Zugangs-Token gilt eine Stunde,
  der Erneuerungs-Token **zwei Wochen** und verlängert sich bei jedem Abruf. War die Bridge länger als zwei Wochen aus,
  einmal neu anmelden.
* REST-API `api-cardata.bmwgroup.com` mit Header `x-version: v1`: einmal das Fahrzeug (`/customers/vehicles/mappings`),
  einmal ein **Container** mit den gewünschten Datenfeldern (`/customers/containers`), dann je Abruf
  `/customers/vehicles/{vin}/telematicData?containerId=…`.
* **BMW erlaubt etwa 50 Abrufe am Tag.** Die Bridge fragt standardmäßig **alle 40 Minuten** (einstellbar 30–240) und
  zählt mit; bei 46 Abrufen am Tag hört sie auf, damit „Jetzt abrufen“ und die Einrichtung noch Luft haben.
* Gelesen werden dieselben Datenfelder wie im Open-Source-Laderegler [evcc](https://github.com/evcc-io/evcc)
  (`vehicle/bmw/cardata`): Ladezustand, Ladeziel, Reichweite, Kilometerstand, Ladestatus, Ladeanschluss,
  Restladezeit, Vorklimatisierung, Position. Welche dein Auto liefert, zeigt die Datenliste im CarData-Portal.
* **Zusätzliche Werte** (für das 3D-Haus: Licht, „fährt gerade“, verriegelt, Tür offen): Schlüssel aus BMWs
  *Telematics Data Catalogue* im Setup eintragen; die Bridge legt dann einen neuen Container an.
* Gespeichert wird je Abruf eine Zeile in `car_samples` (Akku, Reichweite, km-Stand, lädt, angesteckt, klimatisiert,
  zu Hause, Status). Endpunkte: `GET /api/bmw?days=30`, `POST /api/bmw/login/start|poll`, `/api/bmw/refresh`,
  `/api/bmw/config`, `/api/bmw/disconnect`.

**Datenschutz:** Client-ID und Tokens stehen **nur** in `config.json` (nicht im Git, kein Endpunkt gibt sie heraus).
Die **GPS-Position wird nicht aufgezeichnet** – nur, ob das Auto im Umkreis von 150 m um dein Zuhause steht. Einzige Ausnahme:
tippst du auf „Auto steht jetzt zu Hause“, bleibt diese eine Position als Stellplatz in `config.json` (kein Endpunkt gibt sie heraus).
Im Demo-Modus wird kein echtes Konto verbunden.

**Zeigt „unterwegs“, obwohl das Auto daheim steht? (ab v287)** Ohne gemerkten Stellplatz vergleicht die Bridge mit dem Standort
aus dem PV-Tab, und der ist über die Ortssuche oft nur die Ortsmitte. Einmal **„🏠 Auto steht jetzt zu Hause“** tippen, wenn das Auto
wirklich dort steht (Karte „Dein Auto“ oder Setup → Auto; kostet einen BMW-Abruf). Ohne Stellplatz gilt ein Auto bis 15 km um den
PV-Standort als „unbekannt“ und bleibt im 3D-Haus in der Einfahrt. Ist die Position älter als die letzte Fahrt (Kilometerstand),
zählt sie nicht. `POST /api/bmw/home` (`{"clear": true}` vergisst den Stellplatz).

**Anzeige:** PV → 🚗 E-Auto → **„🚗 Dein Auto: Akku & Kilometer“**: Akku jetzt, Reichweite, Kilometerstand, Ladestatus,
zu Hause/unterwegs, gefahrene km im Zeitraum (7/30/90 Tage, 1 Jahr), **km im Jahr hochgerechnet** (ab 14 Tagen) und der
Akku-Verlauf mit den Ladephasen. Die genaue kWh je Ladung kommt weiter von der Wallbox.

Quellen: [BMW CarData Kundenportal (API-Dokumentation)](https://bmw-cardata.bmwgroup.com/customer/public/api-documentation),
[evcc – BMW CarData](https://github.com/evcc-io/evcc/tree/master/vehicle/bmw/cardata),
[bmw-cardata-ha (Community-Doku)](https://github.com/JjyKsi/bmw-cardata-ha/blob/main/cardata_api_documentation.md).
Die Feldnamen stammen aus diesen Quellen und sind nicht am echten Auto geprüft.

## 🔌 Laden, Kosten & Reichweite (ab v288)

Sobald CarData Werte liefert, stehen im E-Auto-Tab oben zwei Karten: **„🔌 Laden, Kosten & Reichweite“** und „🚗 Dein Auto“.
Gerechnet wird auf der Bridge (`bridge/car_plan.py`, `GET /api/car/plan`), alle Sätze sind für App, Dashboard und Apple TV gleich.
Die App **steuert nichts** – weder Auto noch Wallbox – und BMW-Werte sind bis zu 40 Minuten alt.

| Bereich | So wird gerechnet |
|---|---|
| **Lade-Empfehlung** | Prognose-Einstrahlung je Stunde × Ertragsfaktor deiner Anlage (letzte 30 Tage) − üblicher Hausverbrauch je Stunde (Median 14 Tage) − Hausakku (zuerst, außer „Auto zuerst“). Es zählen nur Stunden ab 1,4 kW (einphasig, mit Phasenumschaltung) bzw. 4,2 kW (dreiphasig), in denen das Auto meist zu Hause steht (letzte 4 Wochen). |
| **Günstigste Stunden** | nur mit **Tibber**: zusammenhängende Stunden bis „Fertig bis“, passend zur nötigen Energie und Wallbox-Leistung |
| **Kosten je 100 km** | Verbrauch ab Akku ÷ 0,9 (10 % Ladeverlust, Annahme) × Mischpreis der letzten 90 Tage: Netz = Strompreis, Sonne = entgangene Einspeisevergütung, unterwegs = öffentlicher Ladepreis. Mit Wallbox-Werten gemessen, sonst aus Akku-% und Netzbezug beim Laden **geschätzt**. |
| **Verbrauch nach Temperatur** | Tage mit mindestens 5 km, Akku-% × Kapazität ÷ km, nach Tagesmitteltemperatur; inklusive Standverbrauch |
| **Reicht der Akku?** | heute + 3 Tage ohne Laden: übliche km je Wochentag (Median 8 Wochen) plus Termine mit Ort, für die du die einfache Strecke eingetragen hast (hin und zurück gerechnet) |
| **Akku-Gesundheit** | nutzbare kWh je Monat von BMW (`…batteryManagement.maxEnergy`, sonst `batterySizeMax`) oder aus Wallbox-kWh je Ladung ab 20 % Hub; Trend ab vier Monaten |

**Erinnerung „Auto anstecken“** (Dashboard und Apple TV): ab 18 Uhr, wenn das Auto sicher zu Hause steht, nicht angesteckt ist und der Akku
unter 30 % liegt oder für morgen nicht reicht. Tagsüber der Hinweis „Sonne übrig“, wenn mindestens 1,5 kW ins Netz gehen. Voraussetzung ist der
gemerkte Stellplatz („🏠 Auto steht jetzt zu Hause“). „Unterwegs“ aus der Zeit davor wird nicht gewertet. Nach dem Anstecken kann der Hinweis bis zum
nächsten BMW-Abruf stehen bleiben – mit gemessener Wallbox verschwindet er früher.

**Neue Datenfelder:** Die Bridge legt bei BMW einmal einen neuen Container mit Akku-Kapazität und -Gesundheit an. Lehnt BMW die Felder ab, geht es ohne weiter;
dann die Kapazität unter ⚙️ eintragen (sonst werden 65 kWh angenommen).

**Gespart (ab v290):** Die Dashboards zeigen, was das Auto gegenüber einem Verbrenner heute und insgesamt gespart hat (siehe
`DASHBOARD.md`). Dafür gibt es unter ⚙️ Einstellungen den **Kilometerstand bei Übernahme**; ohne ihn zählt erst, was seit der Verbindung gefahren wurde.

**Datenschutz:** Termine, Orte und Strecken bleiben auf deiner Bridge; Orte werden **nicht** an einen Kartendienst geschickt – deshalb trägst du die km selbst ein.
