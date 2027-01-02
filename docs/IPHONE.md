# Die iPhone-App „Energie“

Eine eigenständige App (SwiftUI, ab iOS 17) im Ordner `ios/`. Sie holt ihre Werte von deiner Bridge, so wie die
Apple-TV-App. Die einzige fremde Bibliothek ist die von Tailscale, für unterwegs und nur auf Wunsch. Die Web-App bleibt daneben bestehen: Einrichten,
Planen und Ändern geschieht dort, die iPhone-App zeigt.

| Seite | Inhalt |
|---|---|
| **Jetzt** | Hinweise, bewegter Energiefluss (Sonne, Netz, Akku, Haus, Wärmepumpe, Auto; je mehr Leistung, desto mehr und schnellere Lichtpunkte), heute, gespart, Sonne der nächsten Tage, was gerade läuft |
| **Solar** | Leistung als Tacho, Tagesverlauf zum Blättern mit Ladestand des Akkus, 7 Tage / 30 Tage / Monate, Module, Akku, Netzphasen, Wechselrichter |
| **Wärme** | Zustand, Strom und Wärme jetzt, Vor- und Rücklauf, Arbeitszahl gegen Datenblatt und üblichen Bereich, Tagesverlauf mit Heizen/Warmwasser/Abtauen/Heizstab, seit Inbetriebnahme – und **Alle Daten**: jede Zahl je Tag, Monat, Jahr und gesamt |
| **Auto** | Ladestand, Reichweite, Lade-Empfehlung, **„Geht die Rechnung auf?“** (Vorteil ggü. dem alten Auto, vorhergesagt und wirklich), die nächsten Tage, Strompreis der nächsten Stunden, Kilometer, Verbrauch nach Temperatur, Kosten je 100 km, Ladevorgänge, Gesundheit des Akkus |
| **Setup** | Adresse der Bridge, Tailscale für unterwegs, was verbunden ist, Bildschirm anlassen |

In jedem Diagramm kannst du mit dem Finger entlangfahren, dann steht der Wert darüber. Ziehen von oben lädt neu. Die
letzten Werte bleiben auf dem iPhone, deshalb steht beim Öffnen sofort etwas da. Karten ohne Daten bleiben weg, etwa das
Auto ohne BMW CarData oder Wallbox.

## Installieren (einmalig, auf dem Mac)

Du brauchst **Xcode** (aus dem App Store) und deine normale Apple-ID.

1. Neue Version holen, dann im Terminal:
   ```
   ios/projekt.sh
   ```
   Das Skript installiert über [Homebrew](https://brew.sh), was fehlt (`xcodegen` und `go`), baut den Tailscale-Baustein
   und öffnet Xcode. Beim ersten Mal dauert das einige Minuten, danach Sekunden.
2. In Xcode links oben auf **Energie** klicken → Ziel **Energie** → **Signing & Capabilities** → bei **Team** deine Apple-ID
   wählen. Meldet Xcode, der Name sei vergeben, den **Bundle Identifier** ändern, z. B. `de.<deinname>.energie`.
3. iPhone per Kabel anschließen und oben als Ziel wählen. Beim ersten Mal auf dem iPhone den **Entwicklermodus**
   einschalten (Einstellungen → Datenschutz & Sicherheit → Entwicklermodus).
4. **▶︎** drücken. Verweigert das iPhone den Start: Einstellungen → Allgemein → VPN & Geräteverwaltung → deiner Apple-ID vertrauen.
5. In der App die Adresse der Bridge eintragen und **„Lokales Netzwerk“** erlauben.

**Gut zu wissen:** Mit einer kostenlosen Apple-ID läuft die App 7 Tage, danach drückst du in Xcode noch einmal ▶︎. Mit dem
bezahlten Entwicklerkonto hält sie ein Jahr.

**Ohne Kabel und Mac:** mit einem bezahlten Entwicklerkonto kommen neue Versionen über TestFlight, siehe `TESTFLIGHT.md`.

**Nach einem Update:** neue Version holen, `ios/projekt.sh`, in Xcode ▶︎. Team und Bundle Identifier merkt sich das Skript in
`ios/Lokal.xcconfig`; die Datei bleibt auf deinem Mac.

## Dein Haus in 3D

Auf der Seite „Jetzt“ dreht sich das Haus in einer Karte; antippen öffnet es im ganzen Bild.

- **Ein Finger** dreht, **zwei Finger** verschieben oder zoomen, **doppelt tippen** stellt die Ansicht zurück.
- **Antippen:** Fenster (Raum, Licht, Rollladen), Auto, Wärmepumpe und Solarfelder erzählen ihren Zustand.
- Sonne und Schatten stehen nach Uhrzeit und Ausrichtung, Wetter, Rollläden, Lampen, Garagentor und Auto nach den Werten der Bridge.
  Lichtpunkte zeigen, wohin der Strom fließt; ⚡ schaltet sie aus.
- Die Form des Hauses kommt von der Web-App: Was du dort mit **🏗️ Haus bauen** zusammensetzt, steht auch hier. Steht in der Karte ein Hinweis statt des Hauses, öffne die Web-App einmal mit dieser Bridge.
  Welcher Raum, welche Lampe und welcher Rollladen zu einem Fenster gehören, stellst du weiter in der Web-App ein.

## Unterwegs: Tailscale in der App

Die App kann selbst Teil deines Tailscale-Netzes werden. Der VPN-Schalter in den iPhone-Einstellungen bleibt aus, und die
Tailscale-App brauchst du dafür nicht.

1. Auf dem Computer mit der Bridge läuft Tailscale (siehe `FERNZUGRIFF.md`).
2. In der App: **Setup → Unterwegs → Mit Tailscale verbinden**, dann **Bei Tailscale anmelden** – mit demselben Konto wie auf dem Computer.
3. Die App sucht die Bridge in deinem Tailscale-Netz selbst. Steht dort „Bridge“ mit einer Adresse, ist alles fertig.

- **Zu Hause** nimmt die App den direkten Weg, **unterwegs** den Tunnel. Sie prüft das beim Öffnen und bei jedem Netzwechsel.
  Währenddessen läuft oben ein Ladebalken, und du siehst die letzten Werte.
- Es gilt **nur für diese App**. Safari und die Web-App brauchen unterwegs weiter das normale VPN.
- Das iPhone erscheint in der Tailscale-Verwaltung als eigenes Gerät „energie-iphone“. Nach einiger Zeit verlangt Tailscale eine
  neue Anmeldung (üblich: 180 Tage); dort lässt sich das mit „Disable key expiry“ abschalten.
- **Abmelden:** Setup → „Tailscale aus der App entfernen“. Das löscht auch den Schlüssel auf dem iPhone.

## Voraussetzungen an die Bridge

Ab **v290.4** ist alles dabei. Mit einer älteren Bridge fehlen einzelne Karten, zum Beispiel „Alle Daten“. Ist die Bridge mit
einem Passwort geschützt, zeigt die App einen sechsstelligen Code, den du auf einem schon angemeldeten Gerät bestätigst.

## Technik

- **Tailscale:** `ios/Tailnet` ist ein kleiner Go-Baustein um Tailscales eigene Bibliothek `tsnet`, ohne VPN-Erweiterung und ohne
  Protokoll-Upload. Die App spricht mit ihm über einen Zugang auf dem iPhone selbst, der ein zufälliges Passwort verlangt; andere
  Apps können ihn nicht nutzen. Test mit einem nachgestellten Netz: `cd ios/Tailnet && go test -run TestNode .`
- **Bewegung:** Mit „Bewegung reduzieren“ in den iOS-Einstellungen steht alles still.
- Endpunkte: `/api/tv`, `/api/tv/tech`, `/api/fronius`, `/api/pv`, `/api/heatpump/overview`, `/api/bmw`, `/api/car/plan`, `/api/ext`,
  `/api/spot`, `/api/savings`, `/api/health`. Jede Seite fragt nur ab, was sie zeigt, und nur solange sie offen ist.
- `.github/workflows/ios.yml` baut die App bei jeder Änderung auf einem Mac von GitHub und geht im Simulator alle Seiten durch –
  mit einer Bridge im Demo-Modus, also mit erfundenen Werten. Die Bilder hängen am Lauf unter „screens“.
