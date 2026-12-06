# LED-Leiste als Signalanzeige (Govee, WLED)

Eine LED-Leiste zeigt die Hinweise des Wohn-Dashboards **in Farbe** – ohne dass jemand auf einen
Bildschirm schaut: **rot** = Fenster zu lange offen, **braun/blau** = Bio- bzw. Papiertonne raus,
**grün** = die Sonne liefert gerade mehr, als das Haus braucht, ein **Balken** für den Akku …

Die Leiste wird in **Felder** geteilt; jedes Feld zeigt **ein Signal**. Die Bridge rechnet die
Signale aus denselben Daten wie das Wohn-Dashboard und das Apple TV und schickt der Leiste nur,
was sich geändert hat.

Einrichten: **Setup → 📺 Wohn-Dashboard → 💡 LED-Leiste**.

> **Ehrlich vorweg:** Gebaut und getestet wurde das gegen **nachgebaute Geräte** (eine simulierte
> WLED-Leiste, ein simulierter Govee-Server und eine simulierte Govee-Leiste im Netz). Mit einer
> echten Leiste lief es noch nicht. Die Befehle folgen der Govee-Entwickler-Dokumentation und der
> WLED-JSON-API; ob ein bestimmtes Govee-Modell Segment-Befehle wirklich umsetzt, zeigt erst der
> Test mit dem Gerät (Knopf **🧪 Felder zeigen**).

## Geht das – und pro LED?

| | Govee über die Cloud | Govee lokal (WLAN) | WLED |
|---|---|---|---|
| Anbindung | Govee-Developer-API mit **API-Key** (Internet nötig) | „LAN Steuerung“, im Heimnetz, ohne Konto | im Heimnetz, ohne Konto |
| Was einzeln steuerbar ist | **Segmente** (je nach Modell meist 10–15) | **die ganze Leiste** (eine Farbe) | **jede LED** |
| Tempo | höchstens **10 Befehle pro Minute** und Leiste, 10.000 am Tag (Govee) | sofort | sofort |
| Blinken, Farbwechsel | nein (wären zu viele Befehle) | ja | ja |
| Am besten für | 3–5 Felder mit ruhigen Signalen | „Wichtigster Hinweis“ als Raumlicht | Balken, viele Felder, Blinken |

**Einzelne LEDs gehen bei Govee nicht** – RGBIC-Leisten sind in Segmente gruppiert, und genau die
lassen sich einzeln färben (Govee: `segmentedColorRgb`, je Befehl eine Farbe für eine Liste von
Segmenten). Wer wirklich jede LED einzeln möchte (z. B. einen Akku-Balken aus 20 LEDs), nimmt
**WLED**: eine freie Firmware für einen kleinen ESP32-Controller an einer WS2812B-/SK6812-Leiste
(oder eine fertige WLED-Leiste).

**Signale pro Feld hinterlegen: ja** – jedes Feld bekommt einen Bereich (Segmente bzw. LEDs von–bis)
und ein Signal aus der Liste unten; Signale mit ✎ dürfen eine eigene Farbe haben.

## Einrichten

1. **Setup → 📺 Wohn-Dashboard → 💡 LED-Leiste** öffnen. Oben siehst du sofort eine **Vorschau**:
   so würde die Leiste jetzt leuchten (auch ganz ohne Gerät – „Nur Vorschau“).
2. **Leiste wählen:**
   * **Govee über die Cloud:** in der **Govee-Home-App** Profil → Einstellungen (⚙︎) →
     **„Apply for API Key“** – der Key kommt per E-Mail. Ihn in der Karte eintragen →
     **Speichern & Geräte laden** → deine Leiste antippen (die Karte zeigt die Zahl der Segmente).
     Ein neu beantragter Key macht den alten ungültig.
   * **Govee lokal:** in der Govee-Home-App bei der Leiste **„LAN Steuerung“** einschalten
     (Geräteeinstellungen; nicht jedes Modell hat es) → **🔎 Im WLAN suchen** → antippen. Findet die
     Suche nichts (manche Router lassen sie nicht durch), die IP der Leiste eintragen → **Prüfen &
     übernehmen**.
   * **WLED:** Adresse eintragen (z. B. `192.168.1.60` oder `wled-flur.local`) → **Prüfen &
     übernehmen** – die Karte liest Name und LED-Zahl.
   Mehrere Leisten (z. B. links und rechts vom Fernseher): einfach **mehrere antippen** – siehe
   „Mehrere Leisten“ unten.
3. **Felder** einteilen: Bereich und Signal je Feld, **+ Feld**, **Gleichmäßig verteilen**. Wird ein
   Feld bis in das nächste verlängert, rückt das nächste beiseite.
4. **Speichern**, dann **LED-Leiste ein**.
5. **🧪 Felder zeigen:** jedes Feld leuchtet 20 s (Govee-Cloud: 90 s) in der Farbe seines
   Kästchens in der Karte – so siehst du, welcher Teil der Leiste welches Feld ist. Liegt Feld 1 am
   falschen Ende: **Richtung umkehren**.

Dazu: **Helligkeit**, **Nachts aus** (Standard 22:30–06:30; die Leiste geht aus und morgens wieder
an). Ausschalten in der Karte schaltet auch die Leiste aus.

## Animationen

Lokal gesteuerte Leisten (WLED, Govee lokal) bewegen sich (Schalter **Animationen** in der Karte):

* **☀️ Sonnenstrom** – ein **Lauflicht**: je mehr Watt im Verhältnis zur Anlagengröße, desto schneller
  (von gemächlich bis etwa 7 Segmente pro Sekunde).
* **🌞 Sonnen-Überschuss** – **funkelt feierlich** in Gold und Weiß über dem Grün; je mehr übrig ist,
  desto lebhafter.
* **🔋 Akku** – beim **Laden** läuft das Licht in den Balken hinein, beim **Entladen** hinaus.
* **Warnungen blinken** (Fenster zu lange offen, Termin in 15 min, wichtigster Hinweis) – unabhängig
  vom Schalter.

Wie es bei dir aussieht, zeigt die Vorschau in der Karte – sie rechnet mit denselben Regeln wie die
Bridge. Hat ein Feld nur ein Segment (oder ist die Leiste einfarbig), wird aus dem Lauflicht ein
**Atmen** (heller/dunkler, schneller mit mehr Watt) und aus dem Funkeln ein **Farbwechsel**
Grün → Gold → Weiß.

| | Bilder pro Sekunde | Wie |
|---|---|---|
| WLED | 20 | UDP-Echtzeit (DNRGB, Port 21324) – in WLED unter Sync Interfaces „Receive UDP realtime“ (ab Werk an) |
| Govee lokal mit Segmenten (Razer, experimentell) | 15 | Farbliste übers WLAN |
| Govee lokal, eine Farbe | 5 | Farbe je Bild (Atmen, Farbwechsel, Blinken) |
| Govee über die Cloud | – | keine Animationen: Govee erlaubt 10 Befehle pro Minute |

Die Bridge rechnet nur dann so oft, wenn sich gerade etwas bewegt; sonst wie bisher alle 30 Sekunden.

### Govee lokal mit Segmenten (experimentell)

Govee-Leisten mit „Razer Chroma“/DreamView in den Geräteeinstellungen (z. B. Strip Light 2 Pro)
nehmen über das WLAN auch eine **Farbliste** an – das inoffizielle „razer“-Protokoll, das z. B.
OpenRGB nutzt: JSON `{"msg":{"cmd":"razer","data":{"pt":"<Base64>"}}}` an Port 4003; `pt` enthält
`BB`, Länge (2 Byte), Befehl (`B1` an/aus, `B0` Farben: Verlauf-Flag, Anzahl, R G B …) und eine
XOR-Prüfsumme. Ohne Daten fällt die Leiste nach etwa einer Minute in ihre eigene Szene zurück; die
Bridge schickt deshalb mindestens alle 10 Sekunden ein Bild.

In der Karte: „Govee lokal im WLAN“ → **Segmente über das Razer-Protokoll** → **Zonen je Leiste**
(Standard 20). Wie die Leiste die Zonen über ihre Länge verteilt, ist nicht dokumentiert –
**🧪 Felder zeigen** zeigt es. Von Govee nicht unterstützt; mit einer echten Leiste noch nicht getestet.

## Mehrere Leisten

Govee-Leisten (Cloud oder lokal) und WLED-Leisten lassen sich zu mehreren ansteuern (bis zu 8 einer Art):

* **Alle zeigen dasselbe** – jede Leiste bekommt alle Felder; z. B. links und rechts vom Fernseher im
  gleichen Bild. Hängt eine Leiste andersherum, bei ihr **umgekehrt** anhaken.
* **Hintereinander – wie eine lange Leiste** – die Felder zählen über alle Leisten (Reihenfolge wie
  unter „Gewählte Leisten“); z. B. links die Energie (Überschuss, Akku, Preis), rechts die Hinweise
  (Fenster, Tonnen, Termin). Mit **Govee lokal** (eine Farbe je Leiste) zeigt so jede Leiste ihr
  eigenes Signal.

Die Vorschau in der Karte zeigt jede Leiste als eigene Zeile. Über die Govee-Cloud gilt die Grenze von
10 Befehlen pro Minute **je Leiste**; die 10.000 am Tag gelten fürs ganze Konto – bei „dasselbe“
kostet ein Farbwechsel je Leiste einen Befehl.

**Gruppen aus der Govee-Home-App** (z. B. „Wohnzimmer LED Gruppe“) lassen sich über die API nicht
steuern; die Bridge zeigt sie deshalb nicht an – stattdessen die Leisten der Gruppe einzeln antippen.

### Beispiel: Govee Strip Light 2 Pro (H61F5 5 m / H61F6 10 m)

* Govee gibt **10 Segmente pro Meter** mit je 6 LEDs an (in der App: Farbe → „Sektion“). Über die
  **API** meldet Govee je Modell eine **eigene Segmentzahl** – sie kann kleiner sein, und laut
  Entwicklerforum sind die Angaben nicht bei jedem Modell verlässlich. Die Karte zeigt nach „Geräte
  laden“, was Govee meldet; **🧪 Felder zeigen** zeigt, was wirklich ankommt.
* Die H61F6 steht in Govees Liste der Geräte mit **LAN-API** (Geräteeinstellungen → „LAN Steuerung“) –
  dann geht auch „Govee lokal“ (eine Farbe je Leiste, ohne Cloud, mit Blinken). Fehlt der Schalter oder
  ist er ausgegraut, empfiehlt Govee: Leiste vom Strom trennen, wieder einschalten, etwa 30 Minuten
  warten; erscheint er dann nicht, den Govee-Kundendienst fragen. Die Leiste muss im WLAN sein.

## Die Signale

| Signal | Farbe | Balken | blinkt* |
|---|---|---|---|
| ⚠️ **Wichtigster Hinweis** | Farbe des dringendsten Hinweises vom Wohn-Dashboard; mehrere Segmente: die wichtigsten nebeneinander, eine Farbe: im Wechsel* | – | wie der Hinweis |
| 🪟 **Fenster/Tür offen** ✎ | blau; **rot**, wenn länger offen als die Blinkschwelle des Dashboards | – | ja, wenn zu lange |
| 🗑️ **Tonnen rausstellen** | grau Rest, braun Bio, blau Papier, gelb Wertstoff, grün Glas – mehrere nebeneinander | – | – |
| 📅 **Termin bald** ✎ | violett ab 60 min vorher | schrumpft bis zum Termin | letzte 15 min |
| 🥶 **Raum zu kalt** ✎ | hellblau (1,5 °C unter dem Ziel) | – | – |
| 🌬️ **Lüften** ✎ | türkis (hohe Feuchte / schlechte Luft) | – | – |
| 🌞 **Sonnen-Überschuss** ✎ | grün, solange die Sonne mehr liefert als das Haus braucht (ab 200 W) | wie viel | – |
| ☀️ **Sonnenstrom** ✎ | gelb | Leistung im Verhältnis zur Anlage | – |
| 🔌 **Netz** | rot Bezug, grün Einspeisung | bis 5 kW | – |
| 🔋 **Akku** | rot < 20 %, gelb < 50 %, sonst grün | Ladestand | – |
| ⚡ **Hausverbrauch** | grün bis 1 kW, gelb bis 3 kW, darüber rot | bis 6 kW | – |
| 💶 **Strompreis jetzt** | grün günstig, gelb mittel, rot teuer – verglichen mit heute (Börse bzw. Tibber-Stufe) | Lage zwischen billigster und teuerster Stunde | – |
| ♨️ **Wärmepumpe** | orange heizt, blau Warmwasser, dunkel = steht | bis 3 kW | – |
| 🔑 **Wärmepumpe abgemeldet** ✎ | rot, wenn Bosch die HomeCom-Anmeldung beendet hat oder keine Daten kommen | – | – |
| ⭐ **Kinder-Routine** ✎ | pink, solange eine Routine läuft und nicht alles abgehakt ist | erledigt | – |
| 🎨 **Feste Farbe** ✎ | immer an (Deko, Trenner) | – | – |
| – **aus –** | dunkel (Lücke) | – | – |

\* Blinken und Farbwechsel nur bei **lokaler** Steuerung (WLED, Govee lokal). Über die Govee-Cloud
leuchtet die Farbe ruhig. ✎ = eigene Farbe möglich.

Ein **Balken** braucht ein Feld mit mehreren Segmenten/LEDs; bei einem Feld aus einem Segment sagt
die Farbe alles. Damit eine Leistung knapp an einer Stufe die Leiste nicht flackern lässt (und bei
Govee keine Befehle verbraucht), springt der Balken erst bei einem deutlichen Unterschied.

## Grenzen – ehrlich

* **Govee-Cloud:** Govee erlaubt **10 Befehle pro Minute** und Leiste und **10.000 am Tag** je Konto
  (darüber antwortet Govee mit „429“). Die Bridge schickt nur **geänderte Segmente**, je Farbe
  **einen** Befehl, das Dringendste zuerst, und bleibt unter **8 pro Minute** und **6.000 am Tag**
  (Luft für andere Apps wie Home Assistant). Wechseln viele Felder auf einmal, ist die Leiste erst
  nach bis zu einer Minute ganz aktuell. Alle 30 Minuten schickt sie alles noch einmal (falls die
  Leiste in der Govee-App verstellt wurde). Die Karte zeigt die Befehle der letzten 24 Stunden.
* **Manche Govee-Modelle** melden „erfolgreich“, setzen Segment-Befehle aber nicht um. Dann
  „Govee lokal“ mit einem Feld nehmen – oder WLED.
* **Govee lokal** kann offiziell nur **eine Farbe** für die ganze Leiste.
* **WLED:** Während die Bridge einzelne LEDs setzt, pausiert der Effekt des WLED-Segments; wer in der
  WLED-App etwas ändert, sieht nach spätestens einer Minute wieder die Signale. Hat die WLED-Leiste
  mehrere Segmente, nutzt die Bridge das erste.
* **Die Bridge muss laufen** (der Mac). Ist sie aus, bleibt die Leiste auf der letzten Farbe.
* Die Signale werden alle **30 Sekunden** neu berechnet (Fenster, Preise, PV …).

## Wenn „Prüfen“ nicht klappt

* **„An … läuft kein WLED: das Gerät ist erreichbar, lehnt die Verbindung aber ab“** – unter der
  Adresse ist ein Gerät, aber kein WLED. Meist ist es eine **Govee-Leiste**: Govee-Leisten laufen nicht
  mit WLED (WLED ist eine eigene Firmware für eigene Controller). Für sie **„Govee lokal im WLAN“**
  oder **„Govee über die Cloud“** wählen. Hat die Leiste „LAN Steuerung“ an, erkennt die Bridge sie
  und bietet **„➜ Als Govee-Leiste (lokal) hinzufügen“** an – ein Tipp genügt.
* **„Keine Antwort von … – ist „LAN Steuerung“ … eingeschaltet?“** – in der Govee-Home-App bei der
  Leiste „LAN Steuerung“ einschalten (fehlt oder ausgegraut: laut Govee Leiste kurz vom Strom,
  wieder einschalten, ~30 Minuten warten), IP prüfen. Antwortet unter der Adresse stattdessen WLED,
  bietet die Bridge das an.
* **„UDP-Port 4002 ist belegt“** – auf dem Rechner der Bridge läuft schon ein anderes Govee-Programm
  (z. B. Home Assistant mit Govee-LAN); beide zugleich gehen nicht.
* **„Den Namen … kennt das Netz nicht“** – statt `name.local` die IP-Adresse eintragen.

## Datenschutz

* Der **Govee-API-Key** bleibt nur in `bridge/config.json` (nicht im Git, nie in der App angezeigt).
* An Govee gehen nur **Geräte-ID, Modell, Segmentnummern und Farben** – keine Hinweistexte.
* Govee lokal und WLED bleiben im **Heimnetz**; die Bridge steuert nur Adressen im eigenen Netz
  (bzw. im VPN), keine Adressen im Internet.

## Technik

* Treiber: `bridge/ledstrip.py` (nur Standardbibliothek) – Govee-Cloud
  (`openapi.api.govee.com/router/api/v1`, `user/devices`, `device/control` mit
  `segmentedColorRgb`, `colorRgb`, `brightness`, `powerSwitch`), Govee LAN nach Govees LAN-API-Anleitung
  (Suche: `scan` an die Multicast-Gruppe `239.255.255.250:4001`, die Bridge tritt der Gruppe bei und
  lauscht auf Port 4002; Befehle an Port 4003: `turn` 0/1, `brightness` 1–100, `colorwc` mit
  `colorTemInKelvin` 0 = nur RGB, `devStatus` – mehr kennt die LAN-API nicht, also keine Segmente),
  WLED (`/json/info`, `/json/state` mit `seg[0].i` als
  Bereiche `start, stop, "RRGGBB"`).
* Signale: `led_signals()` in `bridge/shc_bridge.py` aus den Daten von `compute_tv` (die Hinweise
  tragen dafür eine maschinenlesbare Art: `signals` in `/api/tv`).
* Mehrere Leisten: `ledstrip.device_frames()` – „chain“ teilt das Bild auf, „same“ gibt jeder Leiste
  das ganze (auf ihre Länge gestreckt), je Leiste „umgekehrt“. Jede Leiste hat ihren eigenen Stand und
  Fehler; Govee-Minutengrenze je Leiste, Tagesgrenze gemeinsam.
* Endpunkte: `GET /api/led` (Einstellungen, Vorschau, Signale jetzt, Status je Leiste),
  `POST /api/led/config`, `POST /api/led/govee` (Key prüfen/speichern, Geräte),
  `POST /api/led/discover` (WLED prüfen, Govee im WLAN suchen/prüfen), `POST /api/led/test`.
* Einstellungen in `bridge/config.json` unter `"ledstrip"` (`govee_devices`, `lan_devices`,
  `wled_devices`, `layout` = `same`/`chain`, `interval` in Sekunden, Standard 30 – eine einzelne
  Leiste aus v248 wird übernommen) und `"govee_api_key"`.

Quellen: Govee Developer Platform (API-Key, Rate-Limits, Geräte-Steuerung, Entwicklerforum zu
Segmenten), WLED-Dokumentation „JSON API“ (einzelne LEDs mit `i`), Govee „LAN API“ (Suche und Befehle
im WLAN), Govee-Produktseite Strip Light 2 Pro, HACS-Govee-Integration (App-Gruppen nicht steuerbar).
