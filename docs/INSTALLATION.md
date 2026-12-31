# Installieren, schützen, sichern, umziehen

Ab v291. Die Bridge läuft auf einem Rechner, der immer an ist – einem **Raspberry Pi**, einem anderen
Linux-Rechner oder einem **Mac**. Handys, Tablets, Apple TV und Wand-Display zeigen nur an.

> **Getestet:** Passwort, Sicherung, Wiederherstellen und Umzug mit einer echten Bridge ohne angeschlossene Geräte.
> Die Einrichtungs-Skripte liefen auf Linux mit nachgestelltem systemd bzw. macOS – **noch nicht auf einem echten
> Raspberry Pi oder Mac**. Die Apple-TV-Anmeldung ist nur auf Syntax geprüft.

## Raspberry Pi oder Linux

Empfohlen: Pi 4 oder 5, **SSD statt SD-Karte** (die Bridge schreibt jede Minute) und ein Netzwerkkabel.
Raspberry Pi OS „Lite“ genügt, einen Bildschirm braucht der Pi nicht.

```bash
sudo apt install -y git
git clone https://github.com/Kurt57/Bosch-Smart-Home.git
cd Bosch-Smart-Home
./install-linux.sh
```

Das Skript installiert, was fehlt (`python3`, `openssl`), fragt nach einem Passwort und richtet den Dienst
`energie-bridge` ein: Er startet mit dem Rechner, auch nach einem Stromausfall, und wartet dann bis zu 90 Sekunden auf
die richtige Uhrzeit. Am Ende steht die Adresse fürs iPhone da.

| Befehl | Wirkung |
|---|---|
| `./install-linux.sh --port 8091` | anderer Port |
| `./install-linux.sh --restore DATEI.zip` | dabei eine Sicherung einspielen |
| `./install-linux.sh --uninstall` | Dienst entfernen, Daten bleiben |
| `journalctl -u energie-bridge -f` | Protokoll |

Wer den älteren Dienst `bosch-strom` aus der Einrichtungs-Anleitung nutzt, beendet ihn vorher:
`sudo systemctl disable --now bosch-strom`.

**Ohne systemd** (NAS, Container): `python3 bridge/shc_bridge.py serve` über die Autostart-Funktion des Geräts starten.

**Nur am Mac:** Texterkennung in fotografierten Dokumenten und der HomeCom-Login-Helfer. Unter Linux meldest du die
Wärmepumpe über den Weg mit dem kopierten Code an ([HEATPUMP.md](HEATPUMP.md)).

## Mac: von selbst starten

**`install-autostart-macos.command`** doppelklicken. Die Bridge läuft dann ohne Terminal-Fenster im Hintergrund und startet
bei jeder Anmeldung. Ein zweiter Doppelklick schaltet das wieder aus.

* Der Ordner darf **nicht** in Dokumente, Schreibtisch, Downloads oder iCloud liegen – dort lässt macOS keine
  Hintergrundprogramme lesen. Das Skript sagt es, wenn es so ist.
* `start-macos.command` und `update-macos.command` gehen weiter: Sie beenden die Bridge im Hintergrund und starten sie im
  Fenster. Schließt du das Fenster, läuft bis zur nächsten Anmeldung keine.
* Protokoll: `~/Library/Logs/Energie-Bridge.log`

## Erster Start: Was gibt es im Haus?

Ab v292 fragt eine neue Installation beim ersten Öffnen nach Wärmepumpe, PV, E-Auto, Bosch Smart Home Controller und
Familien-Dashboard. Danach sind nur passende Tabs und Karten zu sehen. **Ein Bosch-Controller ist nicht nötig.**

* Ändern: **Setup → 🏠 Dein Haus.** Dort geht auch „Wieder alles zeigen“.
* Verbundene Geräte bleiben immer sichtbar. Bestehende Installationen zeigen weiter alles, bis du etwas auswählst.

**Vor dem Umbau (Planungsmodus):** Steht die Wärmepumpe oder die PV-Anlage auf „Geplant“, zeigt die Übersicht die Schritte bis
zum Umbautag. Im Tab *Wärme* gibt es dann:

* **Gaszähler:** Ablesungen in m³. Ab etwa einer Woche rechnet die App das Jahr hoch. Grundlage sind die üblichen
  Gradtagszahlen je Monat, dazu ein gleichmäßiger Anteil fürs Warmwasser (15 %, änderbar). Wenige Winterwochen sind nur grob.
* **Was die Wärmepumpe brauchen würde:** Strom, Kosten und grobe Heizleistung aus dem Verbrauch laut Abrechnung oder Gaszähler.
  Voreingestellt sind eine Jahresarbeitszahl von 3,3 und 85 % Nutzungsgrad der alten Heizung. **Ohne Gewähr**, die Heizlast
  berechnet der Fachbetrieb.

Läuft die neue Anlage, stellst du auf „Habe ich“. Die Ablesungen bleiben erhalten.

## Passwort

**Setup → ⚙️ System → 🔒 Passwort & Geräte.** Ohne Passwort bleibt alles wie bisher: Jedes Gerät im WLAN sieht und schaltet
alles, aus dem Internet kommt niemand hinein. Mit Passwort meldet sich jedes Gerät **einmal** an und bleibt angemeldet,
solange es mindestens alle 180 Tage benutzt wird.

* **Apple TV und Wand-Display** zeigen einen sechsstelligen Code. Du gibst ihn am iPhone unter *Passwort & Geräte* ein –
  kein Tippen mit der Fernbedienung.
* **Abmelden** geht für jedes Gerät einzeln, auch aus der Ferne. Beim Ändern des Passworts werden alle anderen abgemeldet.
* **Vergessen?** Am Rechner der Bridge im Ordner `bridge`: `python3 shc_bridge.py password` (mit `--clear` ganz entfernen).
  Das geht, während die Bridge läuft.
* Safari und die App auf dem Home-Bildschirm gelten am iPhone als zwei Geräte.

**Technik:** Das Passwort liegt nur als PBKDF2-Prüfwert in `bridge/auth.json`, von den Anmeldungen steht dort nur ein SHA-256.
Falsche Versuche werden je Adresse gebremst (ab dem fünften, bis 15 Minuten). Ist die Datei beschädigt, bleibt die Bridge
zu. Ausgenommen ist nur der HomeCom-Login-Helfer auf demselben Rechner.

**Grenze:** Im Heimnetz läuft die Verbindung über HTTP, also unverschlüsselt. Von unterwegs weiter nur per VPN, siehe
[FERNZUGRIFF.md](FERNZUGRIFF.md). Das Passwort ersetzt das VPN nicht.

## Datensicherung

**Setup → ⚙️ System → 🛟 Datensicherung.** Jede Nacht um 3 Uhr legt die Bridge eine Sicherung an, im laufenden Betrieb. War
der Rechner aus, holt sie das nach. Jede Sicherung wird danach geöffnet und geprüft.

* **Zweiter Ort:** Trage eine USB-Platte oder ein NAS ein (Mac: `/Volumes/Name`, Pi: `/media/pi/Name`). Ohne ihn liegt die
  Sicherung auf derselben Festplatte wie die Daten. Ist die Platte nicht angeschlossen, meldet die App das.
* **Aufbewahrt** werden auf der Bridge 3 Tage und 2 Wochen, am zweiten Ort 7 Tage, 4 Wochen und 12 Monate.
* **Enthalten:** Messwerte, Einstellungen, Dokumente, Zugänge, das Zertifikat für den Controller und die Kopplung der
  Kameras mit Apple Home. **Nicht enthalten:** das Passwort der Bridge.
* **⚠︎ In der Datei stehen deine Zugänge unverschlüsselt.** Bewahre sie wie ein Passwort auf und lege sie nicht in einen
  geteilten Ordner.
* **Zurückspielen** und **Herunterladen** gibt es erst mit Passwort. Vor dem Zurückspielen sichert die Bridge den jetzigen
  Stand. Laufend erneuerte Anmeldungen (HomeCom, AEG, BMW) bleiben die aktuellen, weil die alten verbraucht sind.

Im Terminal: `python3 shc_bridge.py backup [--to ORDNER]` und bei beendeter Bridge `python3 shc_bridge.py restore DATEI`.

## Umziehen, z. B. vom Mac auf den Raspberry Pi

1. Neue Bridge auf dem Pi einrichten (oben) und ein Passwort setzen.
2. Auf dem **alten** Rechner: *Jetzt sichern*, dann mit ⬇️ herunterladen.
3. Die alte Bridge **beenden** und ihren Autostart ausschalten. Laufen beide, verbrauchen sie sich gegenseitig die Anmeldung
   bei Bosch.
4. Auf dem **neuen**: Datensicherung → *Umzug* → Datei wählen.
5. Auf allen Geräten die neue Adresse öffnen (Apple TV: ⚙︎). Kameras und Fernzugriff einmal prüfen. Meldet HomeCom eine
   abgelaufene Anmeldung, einmal neu anmelden.
6. Den zweiten Ort für die Sicherung neu eintragen.

## Neue Version gefahrlos ausprobieren

Eine **zweite Kopie** mit eigenen Daten stört die normale Bridge nicht:

```bash
git clone -b claude/produkt-etappe-1 https://github.com/Kurt57/Bosch-Smart-Home.git ~/Energie-Test
cd ~/Energie-Test/bridge
python3 shc_bridge.py serve --port 8091
```

Dann `http://<Adresse>:8091` öffnen. **Nicht** mit HomeCom oder AEG verbinden und keine Sicherung der echten Bridge einspielen,
solange die echte läuft (gleiche Anmeldung, siehe oben). Die Start-Skripte (`.command`) hier nicht benutzen: Sie beenden
jede laufende Bridge auf dem Mac.

## GitHub-Projekt auf „privat“ stellen

Updates kommen per `git pull`. Bei einem privaten Projekt braucht jeder Rechner dafür einen Schlüssel. **Vorher** auf jedem
Rechner `github-schluessel.command` starten (Linux: `bash github-schluessel.command`): Es legt einen Schlüssel an, der nur
dieses Projekt lesen darf, und stellt die Updates darauf um. Erst danach das Projekt umstellen.
