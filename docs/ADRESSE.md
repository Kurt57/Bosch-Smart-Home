# 🏠 Mein Zuhause: eine Adresse für alles (v291)

**Setup → Verbindungen → 🏠 Mein Zuhause.** Straße, Hausnummer, PLZ und Ort eintragen, „Adresse suchen“, Treffer antippen.
Findet die Suche das Haus nicht, lassen sich die Koordinaten von Hand eintragen.

## Was sich danach richtet

| Bereich | Was die Adresse bewirkt |
|---|---|
| Wetter, Heiztage, PV-Prognose | Ort der Abfrage. Liegt der neue Punkt höchstens 30 km vom alten, bleiben die gespeicherten Wettertage erhalten |
| Sonnenstand | 3D-Haus, Strings, PV-Planer |
| PV-Ertrag (PVGIS) | Standort im Formular; der Ertrag wird erst auf Knopfdruck neu geholt |
| Spritpreise | Mitte der Umkreissuche, der Preis wird gleich neu abgefragt |
| Auto zu Hause | höchstens 150 m vom Haus. Ein gemerkter Stellplatz geht vor |
| Müllabfuhr | automatisch bei den AWB Köln, sonst über einen Kalender-Link |
| Feiertage im Stundenplan | nach Bundesland; Feiertage einzelner Gemeinden fehlen. Ohne Adresse gilt NRW |

Nicht automatisch: die Normaußentemperatur (je Postleitzahl, von Hand im Anlagen-Check) und die Schulferien (Kalender).

## Wohin die Adresse geht

- Gespeichert wird sie nur auf der eigenen Bridge, zusammen mit den übrigen Einstellungen.
- Beim Suchen geht sie an Nominatim, die freie Adresssuche von OpenStreetMap, höchstens eine Anfrage pro Sekunde.
- Für die Abfuhrtermine gehen Straße und Hausnummer an awbkoeln.de.
- Open-Meteo bekommt nur Koordinaten auf rund 1 km, Tankerkönig und PVGIS auf rund 100 m gerundet.

Adressdaten © [OpenStreetMap-Mitwirkende](https://www.openstreetmap.org/copyright).

Code: `bridge/address.py`, `POST /api/address/search`, `POST /api/address/apply`; Tests: `tests/test_address.py`.
Die Suche ist mit nachgestellten Antworten geprüft, nicht gegen den echten Dienst.
