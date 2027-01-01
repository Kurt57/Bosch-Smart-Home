# Bosch-Dashboard: Stromsteuer-Senkung 2027 wird erneut abgezogen

**Stand:** 1. Januar 2027 · **Status:** Im Test reproduziert, nicht behoben.

## Was passiert?

Die Schaltfläche **„Stromsteuer-Senkung einrechnen“** kann die Senkung ein zweites Mal vom bereits angepassten Arbeitspreis abziehen. Dadurch rechnet das Dashboard mit zu niedrigen Stromkosten und überschreibt den ursprünglichen Vergleichspreis. Die Abrechnung des Stromanbieters ändert sich dadurch nicht.

## Was tun?

Wenn die Senkung bereits übernommen wurde, den Knopf nicht erneut drücken. Unter **Setup → Stromtarif** stattdessen den vom Anbieter bestätigten Arbeitspreis und das Gültigkeitsdatum eintragen. Bei einem separaten Wärmepumpentarif den dafür bestätigten Preis verwenden. Keine pauschale Senkung von einem bereits angepassten Anbieterpreis abziehen.

## Reproduktion mit Testwerten

| Zustand | Haushalt | Wärmepumpe |
| --- | ---: | ---: |
| Vor der Umstellung | 35,00 ct/kWh | 25,00 ct/kWh |
| Senkung am 31.12. vorgemerkt und am 01.01. einmal übernommen | 32,68 ct/kWh | 22,68 ct/kWh |
| Knopf am 01.01. erneut gedrückt | 30,36 ct/kWh | 20,36 ct/kWh |

Die Werte stammen aus einem Test mit nachgestelltem Jahreswechsel. Sie sind keine Messwerte oder Tarife aus einer laufenden Installation.

## Ansatz für einen Fix

Die Tarifumstellung muss pro Stichtag nur einmal anwendbar sein. Beim Übernehmen den ursprünglichen Vergleichspreis und die Herkunft des neuen Preises beibehalten; manuell eingetragene Anbieterpreise nicht automatisch überschreiben. Als Regressionstest: Mehrfachklick vor und nach dem Stichtag, Neuladen und manuellen Tarifwechsel testen, jeweils für Haushaltsstrom und den optionalen Wärmepumpentarif.

**Code:** [Tarif-Handler in `frontend/app.js`](https://github.com/Kurt57/Bosch-Smart-Home/blob/87bb586bad65173d6178c5127b4657c5d5bb635f/frontend/app.js#L2997-L3048)
