# 🧩 Deine Lücke & 4–6 neue Module (ab v270, Bestand je String ab v271)

Die Karte steht in **PV → 🧮 Planen**, direkt unter der Ausrichtungs-Empfehlung. Sie beantwortet
zwei Fragen:

1. **Wann holst du heute noch Strom aus dem Netz?** Das ist deine Lücke.
2. **Lohnen sich 4–6 zusätzliche Module an einer anderen Stelle auf dem Grundstück**, jeweils mit
   Mikro-Wechselrichter? Und **welche Module amortisieren sich am schnellsten**?

Alles ist eine **vereinfachte Schätzung ohne Gewähr**. Getestet wurde sie bisher nur mit Demo-Daten.

## 1. Die Lücke

* **Raster Monat × Stunde.** Jede Zelle ist der durchschnittliche Netzbezug in dieser Stunde. Je
  dunkler das Rot, desto mehr Bezug. Tippst du auf eine Zelle, siehst du den Wert.
* **Woher die Werte kommen:**
  * Grundlage ist der PV-Planer. Er nimmt deinen gemessenen Verbrauch (Smart Home und Wärmepumpe),
    die bestehende Anlage samt Hausakku und das E-Auto. Für die Ausrichtung nimmt er die Anlage
    aus dem Planer, also die echten kWp, wenn Fronius verbunden ist.
  * Das Modell mischt **klare, mittlere und trübe Tage**. Mit nur einem Durchschnittstag sähe es
    im Winter so aus, als käme mittags nie Strom aus dem Netz.
  * Für jeden Monat mit **mindestens 5 gemessenen Tagen** nimmt die Bridge stattdessen die echten
    Fronius-Werte (15-Minuten-Mittel). Solche Monate tragen im Raster einen •. Die Karte zeigt
    außerdem „gemessen vs. Modell“, damit du siehst, wie gut das Modell passt.
* **Zusammenfassung:** Wie viel vom Jahresbezug auf Winter (Nov–Feb), Nacht, Morgen, Mittag und
  Abend fällt. Neue Module helfen nur bei dem Teil, in dem die Sonne scheint.

## 2. Neue Module

**Eingaben:**
* Anzahl 4, 5 oder 6.
* Modultyp:
  * Standard Glas-Folie;
  * **Glas-Glas bifazial**, das auch auf der Rückseite Licht sammelt;
  * Hocheffizient Full Black.
* Wechselrichter:
  * **Steckersolar** mit 800 VA;
  * **regulär** mit Mikro-Wechselrichter und Elektriker.
* Ausrichtung: Auto, Süd 30°/60°/90°, Südwest, West, Ost, Ost-West-Zaun (senkrecht, nur
  bifazial) oder eine eigene.
* Verschattung und Kabellänge.
* Unter **„Preise anpassen“** kannst du alle Preise durch die aus deinem Angebot ersetzen.

**Rechnung:**
* **Ertrag je Stunde und Monat:**
  * Der Sonnenstand kommt aus deinem Standort (Einstellungen).
  * Klarer Himmel wird anteilig in direkte und diffuse Strahlung aufgeteilt. Hinzu kommt die
    Reflexion vom Boden (Wiese, 20 %), bei bifazialen Modulen außerdem die Rückseite (15 %
    Reflexion × Bifazialität × 0,7).
  * Das Ergebnis wird auf deinen **PVGIS-Ertrag** skaliert. Ohne PVGIS nimmt die Rechnung
    1.000 kWh/kWp.
  * An der Leistungsgrenze des Mikro-Wechselrichters wird gekappt, also bei 800 VA für
    Steckersolar.
* **Zusammen mit der bestehenden Anlage:**
  * Die neuen Module laufen im Planer **zusätzlich** zur vorhandenen Anlage und zum Hausakku.
  * Ihr Nutzen ist nur der Netzbezug, der **zusätzlich wegfällt**, plus die zusätzliche
    Einspeisung.
  * Ist die bestehende Anlage schon groß, landet ein großer Teil im Netz. Das ist der häufigste
    Grund für eine lange Amortisation.
* **Nutzen pro Jahr** = gesparter Netzbezug × dein Strompreis + Einspeisung × Vergütung.
  * Steckersolar bekommt keine Vergütung.
  * Der Standardwert für die Vergütung, 7,7 ct, ist nur ein Richtwert. Werden die neuen Module
    mit der bestehenden Anlage zusammengefasst (§ 24 EEG), kann ein anderer Satz gelten. Frag
    deinen Netzbetreiber.
* **Kosten** = Module + Mikro-Wechselrichter + Aufständerung + Kabel + optional DTU, dazu
  entweder Elektriker und Anmeldung oder die Einspeisesteckdose.
* **Amortisation** = Kosten ÷ Nutzen pro Jahr. Die Summe über **20 Jahre** rechnet mit der
  Degradation des Modultyps.

**Tabellen:**
* Alle Ausrichtungen mit dem gewählten Modul.
* Alle **Modultypen**, jeweils in ihrer besten Ausrichtung. Das beantwortet, welches Modul sich
  schneller amortisiert.
* 4, 5 und 6 Module im Vergleich.

**Empfehlungen:**
* beste Ausrichtung;
* Hinweis, wenn viel eingespeist wird (§ 24 EEG), im Vergleich zu Steckersolar mit 4 Modulen;
* wie viel von der Lücke nachts liegt;
* dass das Modul nur einen kleinen Teil der Kosten ausmacht;
* Zähler-Hinweis:
  * Der Fronius-Smart-Meter sieht Mikro-Wechselrichter-Strom nur als „weniger Bezug“. Ohne eigene
    Messung (OpenDTU, Mess-Steckdose) erscheint der Hausverbrauch in der App zu niedrig.
    Ab v273 rechnet die Karte **🔆 Mikro-Wechselrichter** (PV → Meine Anlage) das heraus, mit
    Werten aus der Growatt-Cloud oder aus Home Assistant – siehe [MIKRO-WR.md](MIKRO-WR.md).
    Ab v274 steht ein vorhandener Mikro-WR in „Was amortisiert sich wie?“ als dritte Zeile im
    Bestand (fairer Anteil, eigene Kosten), und die neuen Module rechnen zusätzlich zu ihm.
  * Ein GEN24 Plus kann seinen Akku auch AC-seitig laden, also auch aus diesem Überschuss.

### Faustregeln aus der Recherche (Stand Dez. 2026)

* Ein Modul kostet im Handel grob **0,13–0,25 €/Wp**, also 60–140 € für 450 W. Bei einer kleinen
  Freiflächen-Anlage machen die Module nur etwa **20–25 %** der Kosten aus. Über die Amortisation
  entscheiden deshalb vor allem **Ausrichtung, Eigenverbrauch und Fixkosten** (Elektriker, Kabel,
  Gestell). Der Modulpreis spielt eine kleinere Rolle.
* **Bifazial** bringt auf Gestellen über Wiese typisch **5–10 %** mehr Ertrag, senkrechte
  Ost-West-Zäune etwas mehr.
* **Steckersolar** (vereinfacht, ohne Elektriker): bis **800 VA** Wechselrichter-Leistung und
  **2.000 Wp** Module, also 4 × 450 W. Darüber gilt die Anlage als normale PV-Anlage: Elektriker,
  Anmeldung beim Netzbetreiber, eigener Stromkreis.
* Quellen:
  * [pv magazine – Modulpreise](https://www.pv-magazine.de/2026/02/23/modulpreise-steigen-schneller-als-erwartet/)
  * [Solarserver – Preisindex](https://www.solarserver.de/pv-modulpreise/)
  * [NREL – bifazial](https://www.nrel.gov/docs/fy19osti/72039.pdf)
  * [arXiv – bifazial](https://arxiv.org/pdf/1806.06666v1)
  * [homeandsmart – 800 VA](https://www.homeandsmart.de/balkonkraftwerk-leistungsgrenze-erhoehung-erklaert-0038-325290)
  * [heise – HMS-1600-4T](https://preisvergleich.heise.de/hoymiles-hms-1600-a2863706.html?va=b)
  * [Fronius GEN24 Plus](https://www.fronius.com/de-de/germany/solarenergie/installateure-partner/technische-daten/alle-produkte/wechselrichter/fronius-primo-gen24-plus/fronius-primo-gen24-6-0-plus)

## ⚖️ Was amortisiert sich wie? Bestand je String und neue Module (ab v271)

Diese Tabelle steht in derselben Karte über den Empfehlungen. Sie beantwortet zwei Fragen: Wie schnell zahlen sich deine **heutigen Module je Ausrichtung** ab? Und wie schneiden die **geplanten Module** im Vergleich ab?

* **Voraussetzung:** Unter **PV → Meine Anlage → 🧵 String-Vergleich** ist für beide Strings die
  **Ausrichtung** eingetragen. kWp je String kommen von dort: eingetragen, aus der Modulzahl oder
  geschätzt aus den String-Spannungen. Die **Neigung** stellst du hier ein (Standard 35°, „flach“ = 10°).
  Für Kosten und Amortisation braucht es außerdem die **Investition** im PV-Planer.
* **Ertrag je String:** Einstrahlungsmodell für Ausrichtung und Neigung, auf deinen PVGIS-Ertrag
  skaliert. Abgeglichen wird mit der **gemessenen Energie des MPP-Trackers**: Gezeigt wird
  „gemessen statt Modell“ in Prozent. Die Abweichung zählt aber nur so stark, wie vom Modelljahr
  schon gemessen ist. So verbiegen ein paar Wintermonate mit tief stehender Sonne und mehr
  Schatten nicht das ganze Jahr.
* **Nutzen je String:** Der Planer rechnet stundenweise mit deinem Verbrauch, dem Akku und einer
  Mischung aus klaren, mittleren und trüben Tagen. Er rechnet drei Fälle: String 1 allein,
  String 2 allein, beide zusammen.
  * **Fairer Anteil:** Jeder String bekommt das Mittel aus „allein“ und „zuletzt dazugekommen“
    (Shapley-Wert). Die beiden Anteile ergeben zusammen genau den Nutzen der ganzen Anlage.
  * **Am Messwert verankert:** Diese Summe wird auf den Jahres-Vorteil aus „💶 Wirtschaftlichkeit ·
    gemessen“ skaliert, also gemessene Monate plus Planer für den Rest.
  * In der Zeile stehen auch „allein“, „zuletzt“ und „schon zurück“ (der Anteil am bisher gemessenen
    Vorteil).
* **Kosten je String:** die Investition, nach kWp aufgeteilt. Akku und Wechselrichter fließen anteilig mit ein.
* **Neue Module:** €/Jahr ist hier nur der **zusätzliche** Nutzen zu deiner Anlage samt Akku.
  Deshalb sind sie direkt mit „zuletzt“ beim Bestand vergleichbar. Ihre Amortisation kann trotzdem
  kürzer sein, weil Freiflächen-Module mit Mikro-WR pro kWp oft billiger sind als die
  Gesamtanlage samt Akku.
* **Grenzen:**
  * Die Kosten sind nach kWp aufgeteilt. Ein String mit teurerem Gerüst oder Kabelweg sieht deshalb
    zu günstig aus.
  * Ost- und West-Strings bringen ihren Strom morgens und abends, wenn du ihn eher selbst
    brauchst. Das steckt in „allein“ und „zuletzt“, also auch im fairen Anteil.

## Technik

* Preise und Module stehen in `frontend/pv-ext.json` (`asOf`, `modules`, `inverters`, `costs`,
  `sources`). Deine Änderungen speichert die App unter `bhe_pv_ext`, synchronisiert mit der Bridge.
* `GET /api/pv/gap?days=400` liefert je Monat 24 Stundenwerte in kWh: Bezug, Einspeisung,
  Verbrauch, PV, Akku laden/entladen und den Anteil „Akku leer“ (SoC ≤ 8 %), außerdem die Zahl der
  gemessenen Tage. Das Ergebnis ist 10 Minuten gecacht.
* Gerechnet wird im Browser mit `simulatePv` (neu: `extraMH`, `trackMH`, `dayMix`) und
  `pvxPoa`/`pvxArray`/`pvxRun`.

## Grenzen

* Ist die Anlage erst seit Kurzem in Betrieb, gibt es nur wenige gemessene Monate. Die
  Wirtschaftlichkeit rechnet deshalb immer mit dem **Modelljahr**.
* Verschattung ist ein pauschaler Abschlag. Bäume oder Gebäude im Tagesverlauf werden nicht
  einzeln berechnet.
* Die Preise sind grobe Marktpreise. Rechne mit deinem Angebot nach.
