# Bosch-Außenkameras in Apple Home und auf dem Apple TV

Bringt **Bosch-Kameras der 2. Generation** („Eyes Außenkamera II“) live in die **Home-App** – auf iPhone,
iPad, Mac und Apple TV – und als **Kachel in die Apple-TV-App** dieser Bridge. Ohne Home Assistant und ohne
Cloud: Die Bridge auf dem Mac holt das Bild direkt bei der Kamera und gibt es als HomeKit-Kamera weiter.

Einrichten: **Setup → 🔌 Verbindungen → 📷 Kameras** (ab v285).

> **Ehrlich vorweg:** Gebaut und getestet wurde das gegen **nachgebaute Kameras** (gleiche Verschlüsselung, gleiche
> Anmeldung, gleiche Stream-Adresse) und mit einem HomeKit-Testprogramm anstelle eines iPhones – auf Linux, nicht
> auf einem Mac. Mit einer echten Kamera, der echten Home-App und einem echten Apple TV lief es noch nicht. Eine
> Beschreibung der Schnittstelle von Bosch habe ich nicht gefunden; die Stream-Adresse stammt aus Projekten, die sie
> schon nutzen (Quellen unten). Ob deine Kamera mitmacht, zeigt **Testen & speichern** in ein paar Sekunden.

## Welche Wege gibt es?

| Weg | Apple Home | Apple TV | Haken |
|---|---|---|---|
| **Nur Bosch** | nein | nein | Die Außenkamera II kann weder HomeKit noch Matter. Matter kennt Kameras zwar seit Version 1.5, Apple Home zeigt solche aber (Stand Dezember 2026) noch nicht an. |
| **Home Assistant** | ja, über dessen HomeKit-Bridge; seit 2026.12 laut mehreren Berichten auch mit **Aufnahmen in iCloud** (braucht iCloud+, eine Steuerzentrale und einen Bewegungssensor, der zur Kamera gehört) | ja | eigenes System, das durchlaufen muss. Das Livebild kommt aus einer inoffiziellen Erweiterung (HACS); die offizielle Bosch-Kamera-Integration zeigt nur Ereignisbilder. |
| **Diese Bridge** | **ja** | **ja, plus Kachel in der Haus-App** | der Mac muss laufen; keine Aufnahmen in Apple Home |

Möglich ist das seit Herbst 2026: Bosch hat der 2. Generation eine **„Lokale Datenschnittstelle“** gegeben – einen
verschlüsselten Kamerastrom im Heimnetz. Das Übersetzen nach HomeKit übernimmt **go2rtc**, dasselbe freie
Programm (MIT-Lizenz), das auch Home Assistant für seine Kameras benutzt.

## Einrichten

1. **Kamera vorbereiten:** In der App **Bosch Smart Camera** (ab 2.14) in den Einstellungen der Kamera die
   **„Lokale Datenschnittstelle“** einschalten. Fehlt der Schalter, zuerst App und Kamera-Firmware aktualisieren
   (Firmware ab 9.40, seit Ende September 2026 verteilt). In der Bosch-Community berichten einzelne Nutzer, dass
   sich der Schalter bei ihnen noch nicht einschalten lässt – dann hilft nur der Bosch-Support.
2. **Passwort bereitlegen:** Es steht auf dem **Aufkleber mit dem QR-Code** der Kamera. Es ist *nicht* das Passwort
   deines Bosch-Kontos.
3. **Setup → 🔌 Verbindungen → 📷 Kameras** öffnen und einmal **Hilfsprogramme laden**: go2rtc und ffmpeg, zusammen
   etwa 30 MB, geladen von GitHub und PyPI und mit fest eingetragener Prüfsumme geprüft. Ist ffmpeg schon auf dem Mac,
   nimmt die Bridge das vorhandene.
4. **Kameras im Heimnetz suchen** (oder die IP-Adresse aus dem Router eintragen), Name und Passwort eingeben,
   **Testen & speichern**. Die Bridge fragt die Kamera sofort nach einem Bild und sagt, was nicht passt.
5. **In die Home-App bringen:** Am iPhone im selben WLAN **＋ → Gerät hinzufügen → Weitere Optionen …**, die
   **„Kamera …“** antippen, **Trotzdem hinzufügen** und den achtstelligen Code eingeben, der in der Karte steht. Den
   Hinweis „nicht zertifiziert“ zeigt Apple bei jedem selbst gebauten HomeKit-Gerät.
6. Jede weitere Kamera genauso – jede erscheint als eigene Kamera mit eigenem Code (bis zu 8).

Fragt der Mac, ob **„go2rtc“ eingehende Verbindungen** annehmen darf: **Erlauben**. Sonst findet das iPhone die
Kamera, bekommt aber kein Bild. Gib der Kamera im Router **immer dieselbe IP-Adresse**.

## Auf dem Apple TV

* **Ohne eigene App:** Sind die Kameras in Apple Home, zeigt sie das Apple TV von selbst: **TV-Taste** der
  Fernbedienung gedrückt halten → Kontrollzentrum → **Home**. Dort stehen die Kameras, auch mehrere nebeneinander
  und als **Bild-in-Bild** über dem laufenden Film. Das Apple TV muss dafür zu deinem Zuhause gehören (mit deiner
  Apple-ID angemeldet sein).
* **In der Haus-App** (siehe [APPLETV.md](APPLETV.md)): Kacheln mit einem Standbild, das sich alle 30 Sekunden
  erneuert; ein Klick zeigt das Livebild im Vollbild. Je Kamera abschaltbar („Als Kachel in der Apple-TV-App zeigen“).
* **Widgets auf dem Startbildschirm** wie am iPhone hat das Apple TV nicht (Stand Dezember 2026). Eine App kann dort
  nur das große Bild oben füllen („Top Shelf“), solange ihr Symbol ausgewählt ist – das ist nicht eingebaut.

## Was geht, was nicht

| | |
|---|---|
| Livebild mit Ton in Apple Home | ✅ direkt als HomeKit-Strom |
| Standbild in der Home-App, auf dem Apple TV und in dieser App | ✅ |
| Von unterwegs in der Home-App | ✅ mit einer Steuerzentrale (Apple TV oder HomePod) |
| Livebild in dieser App und in der Haus-App | ✅ läuft einige Sekunden hinterher (HLS in Stücken) |
| Aufnahmen in iCloud (HomeKit Secure Video) | ❌ kann go2rtc noch nicht – Aufnahmen bleiben in der Bosch-App. Wer sie in Apple Home will, kommt derzeit eher mit Home Assistant ab 2026.12 ans Ziel (mit Bosch-Kameras nicht geprüft) |
| Mitteilungen bei Bewegung aus Apple Home | ❌ bleiben in der Bosch-App |
| Gegensprechen, Licht, Sirene | ❌ nur in der Bosch-App |
| Bild im Privatsphäre-Modus | ❌ die Kamera schließt dann den lokalen Zugang |
| Bild, wenn der Mac schläft oder aus ist | ❌ in der Home-App steht „Keine Antwort“ |

**Bosch-Kameras der 1. Generation** haben die lokale Schnittstelle nicht. Kameras anderer Hersteller mit einer
**RTSP-Adresse** gehen über „Andere Kamera mit RTSP-Adresse“.

## Wer kann die Bilder sehen?

* **Jeder im Heimnetz (oder VPN), der diese App öffnen kann.** Die Bridge hat kein eigenes Passwort – wer die Karte
  *Kameras* öffnet, sieht Standbilder, Livebild und den Kopplungscode. Gäste gehören deshalb ins **Gäste-WLAN**.
  Fremde Webseiten kommen nicht heran (geprüft werden Host, Origin und `Sec-Fetch-Site`), Geräte von außerhalb auch nicht.
* Das **Kamera-Passwort** bleibt in `bridge/config.json` auf dem Mac (die Datei darf nur der Benutzer lesen, unter dem die
  Bridge läuft). Es geht weder ans Handy noch ans Apple TV und steht in keinem Protokoll der Bridge.
* **go2rtc** ist abgeschottet: Aus dem Heimnetz erreichbar ist nur die HomeKit-Kopplung; seine Bedienoberfläche
  ist gesperrt, der interne Kamerastrom hört nur auf den Mac selbst.
* Die Kamera sendet nur, solange jemand zuschaut oder ein Standbild geholt wird.

## Wenn es hakt

| Meldung | Was tun |
|---|---|
| „… der lokale Zugang (Port 9554) ist zu“ | „Lokale Datenschnittstelle“ einschalten, Privatsphäre-Modus ausschalten |
| „… antwortet nichts“ | IP-Adresse im Router prüfen; Kamera und Mac müssen im selben Netz sein (nicht Gäste-WLAN) |
| „… das Passwort passt nicht“ | Passwort vom Aufkleber abtippen – Groß-/Kleinschreibung zählt |
| In der Home-App taucht keine Kamera auf | iPhone im selben WLAN? Mac-Firewall: *Systemeinstellungen → Netzwerk → Firewall → Optionen* → go2rtc erlauben |
| Die Home-App lehnt den Code ab, obwohl er stimmt | Einfach noch einmal versuchen: go2rtc 1.10 weist etwa jeden 85. Versuch zu Unrecht ab (nachgemessen: immer dann, wenn eine der Zufallszahlen beim Koppeln mit einer Null beginnt) |
| Kamera ist da, zeigt aber „Keine Antwort“ | Läuft der Mac? Sonst in der Karte „neu koppeln“ und die Kamera in der Home-App vorher entfernen |
| **Testen & speichern** klappt, aber es kommt nie ein Bild | Ab macOS 15 braucht ein Programm das Recht „Lokales Netzwerk“. Aus dem Terminal gestartet (wie mit `start-macos.command`) hat die Bridge es von selbst; startest du sie anders, unter *Systemeinstellungen → Datenschutz & Sicherheit → Lokales Netzwerk* erlauben ([Apple TN3179](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy)) |
| Das Livebild ruckelt oder startet nicht | in der Karte **Ändern → Bildqualität: Niedrig** |
| Karte sagt „H.265“ | Apple Home kann nur H.264; der Mac rechnet das Bild dann um, solange jemand zuschaut (kostet Rechenleistung) |

## Technik

* `bridge/cameras.py` (nur Standardbibliothek) startet je Kamera einen eigenen go2rtc-Prozess und beendet ihn mit der
  Bridge. Stirbt er oder ändert sich die Adresse des Macs, startet er neu; die Kopplung bleibt erhalten.
* Kamera: `rtsps://localuser:<Passwort>@<IP>:9554/rtsp_tunnel?line=1&inst=1&enableaudio=1` (`inst=2` = niedrige Qualität),
  Digest-Anmeldung, H.264 mit AAC-Ton. Das Bild wird für HomeKit unverändert durchgereicht, der Ton nach Opus gewandelt.
  Das Zertifikat der Kamera hat Bosch selbst ausgestellt; es wird nicht geprüft.
* Ports am Mac je Kamera: ab **8101** (TCP für HomeKit, UDP für das Bild), dazu mDNS; der interne Strom auf
  `127.0.0.1` ab 18101. Ist ein Port belegt, nimmt die Bridge den nächsten freien und merkt ihn sich.
* Dateien: `bridge/camdata/` (nicht im Git) – die Programme und je Kamera die HomeKit-Kopplung. Wer den Ordner
  löscht, muss neu koppeln.
* Schnittstellen: `GET /api/cams`, `GET /api/cams/<id>/still.jpg`, `GET /api/cams/<id>/live/index.m3u8`,
  `POST /api/cams/install|scan|save|delete|unpair`; für den Fernseher steht die Liste in `GET /api/tv` → `cams`.
* Voraussetzung am Mac: macOS 13 oder neuer (für go2rtc 1.10).

## Quellen

* Bosch-Kameras und HomeKit/Matter: [MacGadget](https://www.macgadget.de/News/2024/07/04/Bosch-Smart-Home-Matter-Unterstuetzung-und-neue-Sicherheitskamera-jetzt-verfuegbar),
  [Bosch-Community](https://community.bosch-smarthome.com/t5/funktionen-und-nutzung/au%C3%9Fenkamera-2-apple-homekit-matter/td-p/54751),
  [MacRumors zu Matter 1.5](https://www.macrumors.com/2025/11/20/matter-1-5-camera-support/)
* Lokale Datenschnittstelle: Bosch-Release-Notes vom
  [23.09.2026](https://community.bosch-smarthome.com/t5/release-notes/bosch-smart-camera-update-23-09-2026/ba-p/114885) und
  [19.11.2026](https://community.bosch-smarthome.com/t5/release-notes/bosch-smart-camera-update-19-11-2026/ba-p/117717),
  [openHAB-Binding](https://community.openhab.org/t/bosch-smart-home-camera-binding/170617)
* Stream-Adresse und Anmeldung (aus der Community): [PyPI](https://pypi.org/project/bosch-smart-home-camera-tool/10.13.2/),
  [ioBroker](https://libraries.io/npm/iobroker.bosch-smart-home-camera)
* Home Assistant: [offizielle Integration](https://www.home-assistant.io/integrations/bosch_smart_camera/),
  [HACS-Projekt](https://community.home-assistant.io/t/bosch-smart-home-camera-full-ha-integration-hacs/998974);
  Aufnahmen in Apple Home: [simon42](https://www.simon42.com/homekit-secure-video-home-assistant/),
  [iGeneration](https://www.igen.fr/domotique/2026/12/home-assistant-202612-ajoute-la-video-securisee-aux-cameras-dans-maison-159651)
* [go2rtc](https://github.com/AlexxIT/go2rtc), [go2rtc und HomeKit](https://go2rtc.org/internal/homekit/); derselbe Weg bei
  [Frigate](https://docs.frigate.video/integrations/homekit/)
* Kameras auf dem Apple TV: [Apple-Support](https://support.apple.com/en-nz/guide/tv/atvb90537bb0/tvos)
