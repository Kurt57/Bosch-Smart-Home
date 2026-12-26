# 🔌 SLS-Hauptschalter & Wallbox (ab v260)

**Wo:** Verbrauch → 🕒 Muster → Karte **⚡ Lastspitzen & Dimensionierung**, Block **🔌 SLS & Wallbox**.

Die Karte legt deine gemessenen Leistungsspitzen neben den **Nennstrom des SLS** im
Zählerschrank – auf Wunsch mit einer **angenommenen 11-kW-Wallbox** obendrauf. So siehst du,
ob Haus + Wallbox unter den Hauptschalter passen, wie oft es eng geworden wäre und wie viel
Ladeleistung bei deiner höchsten Spitze noch frei ist.

> **Ehrlich:** Das ist eine Abschätzung aus deinen Messdaten. Sie ersetzt keine
> Elektrofachkraft – die entscheidet, welcher SLS und welche Wallbox-Absicherung passen.

## Was ist der SLS?

Der **selektive Hauptleitungsschutzschalter** sitzt im Zählerschrank vor dem Zähler und
schützt die Leitung deines Hausanschlusses – **jede Phase (L1, L2, L3) einzeln** mit ihrem
Nennstrom. Die Anschlussregel VDE-AR-N 4100 verlangt dort eine selektive, sperr- und
plombierbare Überstrom-Schutzeinrichtung; die Produktnorm für SLS ist DIN VDE 0641-21.

Bei Überlast löst ein SLS **thermisch verzögert** aus. Laut Hersteller-Datenblatt liegt der
Überlastbereich der E-Charakteristik zwischen dem **1,05- und 1,2-fachen Nennstrom**. Eine
Spitze von Sekunden hält er also, eine Überlast über viele Minuten nicht.

## Einstellen

| Auswahl | Werte | Standard | Gespeichert als |
|---|---|---|---|
| **SLS** (Nennstrom je Phase) | 25 · 35 · 40 · 50 · 63 A | 35 A | `bhe_lp_sls_a` |
| **Wallbox** | ohne · 11 kW (Annahme) | 11 kW | `bhe_lp_wb_kw` (`0` / `11`) |

Beide Werte werden über die Bridge **auf alle Geräte synchronisiert**. Solange kein SLS
gewählt ist, rechnet die Karte mit 35 A und bittet darum, den Wert einzutragen, den dein
Elektriker vorgeschlagen hat (er steht auf dem Schalter, z. B. „E 35 A“).

**Sobald die Wallbox wirklich läuft**, misst der Smart Meter sie im Hausverbrauch mit. Dann
„ohne“ wählen, sonst zählt sie doppelt. Findet die App ein gemessenes Gerät mit „Wallbox“,
„Ladestation“ o. ä. im Namen, weist sie darauf hin.

## Wie gerechnet wird

* **Kapazität des SLS:** 3 × Nennstrom × 230 V – 35 A ≈ 24,2 kW, 50 A ≈ 34,5 kW, 63 A ≈ 43,5 kW.
* **Wallbox (Annahme):** 11 kW = 3 × 16 A × 230 V, stundenlang mit voller Leistung.
  Gerechnet ist der **ungünstigste Fall**: Das Auto lädt genau während deiner höchsten Spitze.
* **Urteil:** höchste Spitze (mit Smart Meter: höchster 15-s-Wert des ganzen Hauses) +
  Wallbox in % der Kapazität.
  * **✓ passt:** bis 80 %
  * **⚠ knapp:** über 80 %
  * **✗ zu viel:** Das Haus hätte mit laufender Wallbox **in den Minutenmitteln** über dem SLS
    gelegen. Nur dann droht eine Auslösung, kurze Spitzen allein reichen dafür nicht.
* **Zeit über 80 % / über dem SLS:** aus der Verteilung der Minutenmittel im Zeitraum
  (24 h / 7 T / 30 T), so als liefe die Wallbox die ganze Zeit.
* **Für die Wallbox frei bei deiner höchsten Spitze:** Nennstrom minus Hausstrom je Phase.
  Ab 16 A geht die volle Leistung, darunter regelt eine Wallbox mit **Lastmanagement**
  herunter. Unter etwa 6 A je Phase lädt kaum ein Auto (dreiphasig ≈ 4,2 kW): Dann pausiert
  die Wallbox oder schaltet auf eine Phase um, wenn sie das kann.
* **Je Phase gerechnet:** Hausleistung ÷ (3 × 230 V) – also gleichmäßig auf L1–L3 verteilt.

### Je Phase gemessen

Herd, Wasserkocher oder Trockner hängen oft an **einer** Phase. Darum speichert die Bridge ab
v260 **jede Minute den Strom je Phase** vom Smart Meter am Netzanschluss (Spalten `i1_a`,
`i2_a`, `i3_a` in `pv_samples`; + Bezug, − Einspeisung). Die Werte stammen aus derselben
Abfrage wie die Zählerstände.

Nach ein paar Tagen zeigt die Karte je Phase den **höchsten gemessenen Strom + 16 A Wallbox**
gegen den Nennstrom und wie lange es mit Wallbox darüber gewesen wäre. Ab 30 Messpunkten im
Zeitraum erscheinen L1–L3, vorher ein Hinweis.

Grenzen der Messung:

* **Momentwerte einmal pro Minute:** Spitzen von Sekunden dazwischen sieht diese Messung nicht.
* **Nur der Strom am Netzanschluss:** Dort fließt nur, was Sonne und Batterie nicht decken.
  Einspeisung zählt nicht.
* **Ganze Hausspitze für das Urteil:** Abends fehlt die Sonne und die Batterie kann leer sein.
  Deshalb rechnet das Urteil oben mit der ganzen Hausspitze und nicht mit dem Netzbezug.

### In der übrigen Karte

* **Lastdauerlinie:** Die Grenze für die Hauslast (SLS-Kapazität minus Wallbox) ist eine
  **rote Linie**. Sie erscheint, wenn sie in der Nähe der Kurve liegt, sonst würde sie die
  Kurve plattdrücken. Die Zeile darunter nennt sie immer und sagt, wie lange die Last darüber
  lag.
* **Top-10-Spitzen:** Unter jeder Spitze steht, wie viel % des SLS sie (mit Wallbox)
  ausmachen würde.

## Nicht eingerechnet

* Lädt die **Batterie aus dem Netz** (billige Stunden), kommt das obendrauf. Was tatsächlich
  passiert ist, steckt im gemessenen höchsten Netzbezug.
* **Ohne Smart Meter** kennt die Karte die echte Hausspitze nicht: Ungemessene
  Großverbraucher wie der Herd fehlen, die Rechnung ist dann zu optimistisch.
* Der **Heizstab** der Wärmepumpe zählt nur mit, wenn er im Zeitraum lief. Die 30 Tage eines
  kalten Monats sind am aussagekräftigsten.

## Wallbox anmelden, § 14a

* **Anmelden:** Ladeeinrichtungen müssen dem Netzbetreiber **vor der Inbetriebnahme**
  mitgeteilt werden. Seine **Zustimmung** braucht es erst über **12 kVA** Summen-Bemessungsleistung;
  eine 11-kW-Wallbox liegt darunter (§ 19 NAV).
* **§ 14a EnWG:** Eine private Wallbox über 4,2 kW ist eine **steuerbare
  Verbrauchseinrichtung**. Bei drohender Netzüberlastung darf der Netzbetreiber sie
  vorübergehend dimmen, im Regelfall auf mindestens 4,2 kW. Dafür sinkt das Netzentgelt.

## Quellen

* Hager – [Selektive Hauptleitungsschutzschalter](https://hager.com/de/loesungen/energieverteilung/selektive-hauptleitungsschutzschalter)
  (VDE-AR-N 4100: selektive Überstrom-Schutzeinrichtung im netzseitigen Anschlussraum, laienbedienbar, sperr- und plombierbar)
* Hager – [SLS-Schalter 3-polig E 40 A, Datenblatt](https://hager.com/at/katalog/produkt/htn340e-sls-schalter-3p-e-40a-hutschiene)
  (thermischer Auslösebereich 1,05–1,2 × Nennstrom)
* ABB – [Selektiver Hauptsicherungsautomat S750DR](https://new.abb.com/low-voltage/de/produkte/installationsgeraete/selektive-hauptsicherungsautomaten/s750dr)
  (16–63 A nach DIN VDE 0641-21 und VDE-AR-N 4100, auch für Dauerstrom wie Wallboxen)
* e-mobileo – [Mindest-Ladestrom für ein- und dreiphasiges Laden](https://www.e-mobileo.de/?p=12471)
  und VDE Verlag – [Leseprobe zur DIN EN IEC 61851-1](https://www.vde-verlag.de/buecher/leseprobe/9783800754892_PROBE_01.pdf)
  (Ladestrom nicht beliebig klein, dreiphasig ohne Umschaltung ≈ 4,2 kW Minimum)
* [§ 19 NAV](https://www.gesetze-im-internet.de/nav/__19.html) – Mitteilung von Ladeeinrichtungen, Zustimmung über 12 kVA
* Bundesnetzagentur – [FAQ Ladeeinrichtungen](https://www.bundesnetzagentur.de/DE/Fachthemen/ElektrizitaetundGas/Netzanschluss/FAQLadeeinrichtungen/Ladeeinrichtung_table.html)
* Bundesnetzagentur – [Integration von steuerbaren Verbrauchseinrichtungen (§ 14a EnWG)](https://www.bundesnetzagentur.de/DE/Vportal/Energie/SteuerbareVBE/artikel.html)

## API

`GET /api/loadpeaks?days=1|7|30` liefert zusätzlich:

* `load_hist`: `{step: 100, s: [Sekunden je 100-W-Stufe der Hauslast]}` – daraus liest die App
  die Zeit über jeder beliebigen Grenze ab, ohne neue Anfrage.
* `phases` (nur mit Smart Meter):
  * `n`, `since`, `hours`
  * `max_a` [L1, L2, L3] mit Zeitpunkten `max_ts`
  * `hist` – je Phase Sekunden je 1-A-Stufe des Bezugsstroms
  * `now_a` / `now_ts` – der letzte Wert, wenn er höchstens 3 min alt ist
