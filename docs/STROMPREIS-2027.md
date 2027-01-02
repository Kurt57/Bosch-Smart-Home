# 📅 Dein Strom 2027 · Stromsteuer sinkt (ab v272)

Die Karte steht ganz oben im Tab **Tarif**. Sie zeigt, was ein neuer Strompreis für dein Jahr heißt.
Voreingestellt ist die Senkung der Stromsteuer ab 1.1.2027.

## Stand (20.12.2026, ohne Gewähr)

* Der Bundestag hat am **27.11.2026** mit dem Haushaltsbegleitgesetz 2027 beschlossen: Die
  Stromsteuer sinkt für **alle**, also auch für private Haushalte, von **2,05 auf 0,1 ct/kWh**. Mit
  19 % MwSt. sind das rund **2,32 ct/kWh brutto** weniger.
* Die Senkung ist **befristet bis 31.12.2027**. Ob es danach weitergeht, hängt am Haushalt 2028.
* Laut Berichten hat der Bundesrat am 18.12.2026 zugestimmt. Maßgeblich ist die Veröffentlichung
  im Bundesgesetzblatt.
* Der Bundeszuschuss zu den Netzentgelten sinkt 2027 von 6,5 auf 5,525 Mrd. €. Die Netzentgelte
  für 2027 stehen erst zum Jahreswechsel fest.
* Die Versorger müssen die Senkung weitergeben. **Beantragen musst du nichts.**
* Quellen:
  * [Bundesregierung](https://www.bundesregierung.de/breg-de/bundesregierung/bundeskanzleramt/stromsteuer-spritpreisdeckel-2461514)
  * [netz-trends](https://www.netz-trends.de/stromsteuer-senkung-bundestag-november-2026/)
  * [t-online](https://www.t-online.de/finanzen/energie/id_101551750/stromsteuer-sinkt-2027-das-bedeutet-die-entlastung-fuer-ihren-haushalt.html)
  * [Netzentgelt-Zuschuss](https://www.netz-trends.de/stromnetzentgelte-bundeszuschuss-2027/)

## Was die Karte rechnet

* **Grundlage** ist dein Jahr aus „💶 Wirtschaftlichkeit · gemessen“: gemessene Monate plus Planer
  für den Rest. Ohne Fronius nimmt die Karte nur den Verbrauch.
* **Preise:** Ist kein neuer Preis eingetragen, rechnet die Karte mit der **Annahme**
  „heutiger Preis − 2,32 ct“, also so, als gäbe der Anbieter genau die Steuersenkung weiter.
* **Stromrechnung** = Netzbezug × Preis, einmal bisher, einmal 2027.
* **PV-Eigenverbrauch:** Jede selbst genutzte kWh spart den Strompreis. Sinkt der Preis, spart sie
  etwas weniger. Der PV-Vorteil wird also kleiner, und die **Amortisation** verlängert sich leicht
  (nur, wenn im Planer eine Investition eingetragen ist). Die Einspeisevergütung bleibt gleich.
* **Neue Module:** Die beste Variante aus „Lücke & neue Module“ wird mit beiden Preisen gerechnet.
* **Unterm Strich:**
  * Du zahlst Netzbezug × 2,32 ct weniger.
  * Ohne PV wäre die Ersparnis größer: dein ganzer Verbrauch × 2,32 ct.
  * Das ist kein Verlust, nur der Grund für die etwas längere Amortisation.
* **Hinweise in der Karte:**
  * Preisbrief und Abschlag prüfen;
  * Zählerstand am 1.1. notieren;
  * Wärmepumpen-Tarif sinkt ebenso;
  * beim Börsentarif den Aufschlag im Setup senken;
  * Strompreispauschale 2027 für den Firmenwagen (BMF).

## Neuer Preis ab Stichtag (Setup → Stromtarif)

* Unter **„📅 Neuer Preis ab …“** trägst du Datum und Arbeitspreis ein. Mit eigenem WP-Tarif kommt
  der WP-Preis dazu.
* **„Stromsteuer-Senkung einrechnen“** füllt automatisch aus: 1.1.2027, heutiger Preis − 2,32 ct.
  Überschreib das mit dem echten Preis aus dem Preisbrief.
* **Die Senkung wird nur einmal abgezogen**, egal wie oft du klickst. Haushaltsstrom und WP-Tarif
  zählen getrennt. Einen Preis, den du ab dem 1.1.2027 selbst einträgst, behandelt die App als neuen
  Anbieterpreis und lässt ihn stehen (ab v290.5).
* **„Preis davor“** dient nur dem Vergleich und lässt sich dort korrigieren.
* **Am Stichtag** stellt die App den Arbeitspreis und den WP-Preis selbst um. Den alten Preis merkt
  sie sich als „vorher“, damit die Karte weiter vergleichen kann.
* Gespeichert wird unter `bhe_price_next` und `bhe_price_prev`. Wie alle `bhe_*`-Einstellungen
  werden sie mit der Bridge synchronisiert.

## CO2 verkaufen?

* **E-Auto: ja.** Mit der **THG-Quote** verkaufst du jedes Jahr die CO2-Einsparung deines E-Autos
  über einen Anbieter (Fahrzeugschein hochladen). Ab 2027 steigt die Quote auf 17,5 %. Die Höhe der
  Prämie bildet der Markt, sie steht nicht im Gesetz. Angerechnet wird pauschal, deshalb ändern
  Solarstrom oder Wallbox nichts daran.
* **PV-Anlage: praktisch nein.**
  * Wer EEG-Vergütung bekommt, darf für diesen Strom keine Herkunftsnachweise weitergeben
    (§ 80 EEG, Doppelvermarktungsverbot).
  * Herkunftsnachweise gibt es nur bei Direktvermarktung ohne Förderung, und nur je MWh über das
    Register beim Umweltbundesamt. Für eine Hausanlage lohnt sich das nicht.
* **Private Wallbox und Wärmepumpe: nein.** Quoten gibt es nur für öffentlich zugängliche
  Ladepunkte.
* Quellen:
  * [§ 80 EEG](https://www.gesetze-im-internet.de/eeg_2014/__80.html)
  * [photovoltaik.info – HKN](https://www.photovoltaik.info/herkunftsnachweise-vermarktung/)
  * [Umweltbundesamt – HKN](https://www.umweltbundesamt.de/sites/default/files/medien/372/dokumente/fragen_antworten_hknr_rnr_oekostrom_skz.pdf)
  * [THG-Quote 2027](https://geld-fuer-eauto.de/wissensplattform/thg-quote-2027)
  * [AUTO BILD Vergleich](https://www.autobild.de/artikel/thg-quoten-vergleich-anbieter-21337529.html)
