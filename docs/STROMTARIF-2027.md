# Bosch-Dashboard: Stromsteuer-Senkung 2027 wird erneut abgezogen

**Stand:** 1. Januar 2027 · **Status:** Behoben in v290.5 (eigene App) und v297 (Produkt-Branch).

## Was ist passiert?

Bis v290.4 konnte die Schaltfläche **„Stromsteuer-Senkung einrechnen“** die Senkung ein zweites Mal vom bereits angepassten Arbeitspreis abziehen. Dadurch rechnete das Dashboard mit zu niedrigen Stromkosten und überschrieb den ursprünglichen Vergleichspreis. Die Abrechnung des Stromanbieters ändert sich dadurch nicht.

## Was tun?

Wer den Knopf mit v290.4 oder älter ab dem 1. Januar 2027 mehrfach gedrückt hat, prüft **Setup → Stromtarif**: Die App kann einen schon zu oft gesenkten Preis nicht von selbst erkennen.

1. Den richtigen Arbeitspreis eintragen, bei eigenem Wärmepumpentarif auch dessen Preis.
2. Unter „Neuer Preis ab …“ bei **„Preis davor“** den alten Preis eintragen. Er dient nur dem Vergleich.

## Reproduktion mit Testwerten

| Zustand | Haushalt | Wärmepumpe |
| --- | ---: | ---: |
| Vor der Umstellung | 35,00 ct/kWh | 25,00 ct/kWh |
| Senkung am 31.12. vorgemerkt und am 01.01. einmal übernommen | 32,68 ct/kWh | 22,68 ct/kWh |
| Knopf am 01.01. erneut gedrückt | 30,36 ct/kWh | 20,36 ct/kWh |

Die Werte stammen aus einem Test mit nachgestelltem Jahreswechsel. Sie sind keine Messwerte oder Tarife aus einer laufenden Installation.

## Der Fix

- Die Senkung ist je Tarif (Haushalt, Wärmepumpe) nur einmal anwendbar, auch nach Neuladen und wenn die Seite über Mitternacht offen war.
- Der erste Preis bleibt als Vergleichspreis erhalten.
- Ein ab dem 1. Januar 2027 von Hand eingetragener Preis gilt als neuer Anbieterpreis. Weder der Knopf noch die Karte „Dein Strom 2027“ ziehen davon etwas ab.
- Ein vorher selbst geplanter Preis wird vom Knopf nicht überschrieben.

**Test:** `node tests/tariff_2027.js http://127.0.0.1:8090/` gegen eine Bridge im Demo-Modus.

**Code vor dem Fix:** [Tarif-Handler in `frontend/app.js`](https://github.com/Kurt57/Bosch-Smart-Home/blob/87bb586bad65173d6178c5127b4657c5d5bb635f/frontend/app.js#L2997-L3048)
