# Die iPhone-App „Energie“

Eine eigenständige App (SwiftUI, ab iOS 17) im Ordner `ios/`. Sie holt ihre Werte von deiner Bridge, so wie die
Apple-TV-App – ohne fremde Dienste und ohne fremde Bibliotheken. Die Web-App bleibt daneben bestehen: Einrichten,
Planen und Ändern geschieht dort, die iPhone-App zeigt.

| Seite | Inhalt |
|---|---|
| **Jetzt** | Hinweise, bewegter Energiefluss (Sonne, Netz, Akku, Haus, Wärmepumpe, Auto; je mehr Leistung, desto mehr und schnellere Lichtpunkte), heute, gespart, Sonne der nächsten Tage, was gerade läuft |
| **Solar** | Leistung als Tacho, Tagesverlauf zum Blättern mit Ladestand des Akkus, 7 Tage / 30 Tage / Monate, Module, Akku, Netzphasen, Wechselrichter |
| **Wärme** | Zustand, Strom und Wärme jetzt, Vor- und Rücklauf, Arbeitszahl gegen Datenblatt und üblichen Bereich, Tagesverlauf mit Heizen/Warmwasser/Abtauen/Heizstab, seit Inbetriebnahme – und **Alle Daten**: jede Zahl je Tag, Monat, Jahr und gesamt |
| **Auto** | Ladestand, Reichweite, Lade-Empfehlung, die nächsten Tage, Strompreis der nächsten Stunden, Kilometer, Verbrauch nach Temperatur, Kosten je 100 km, Ladevorgänge, Gesundheit des Akkus |
| **Setup** | Adresse der Bridge, was verbunden ist, Bildschirm anlassen |

In jedem Diagramm kannst du mit dem Finger entlangfahren, dann steht der Wert darüber. Ziehen von oben lädt neu. Die
letzten Werte bleiben auf dem iPhone, deshalb steht beim Öffnen sofort etwas da. Karten ohne Daten bleiben weg, etwa das
Auto ohne BMW CarData oder Wallbox.

## Installieren (einmalig, auf dem Mac)

Du brauchst **Xcode** (aus dem App Store) und deine normale Apple-ID.

1. Neue Version holen, dann im Terminal:
   ```
   brew install xcodegen
   cd ios && xcodegen && open Energie.xcodeproj
   ```
2. In Xcode links oben auf **Energie** klicken → Ziel **Energie** → **Signing & Capabilities** → bei **Team** deine Apple-ID
   wählen. Meldet Xcode, der Name sei vergeben, den **Bundle Identifier** ändern, z. B. `de.<deinname>.energie`.
3. iPhone per Kabel anschließen und oben als Ziel wählen. Beim ersten Mal auf dem iPhone den **Entwicklermodus**
   einschalten (Einstellungen → Datenschutz & Sicherheit → Entwicklermodus).
4. **▶︎** drücken. Verweigert das iPhone den Start: Einstellungen → Allgemein → VPN & Geräteverwaltung → deiner Apple-ID vertrauen.
5. In der App die Adresse der Bridge eintragen und **„Lokales Netzwerk“** erlauben.

**Gut zu wissen:** Mit einer kostenlosen Apple-ID läuft die App 7 Tage, danach drückst du in Xcode noch einmal ▶︎. Mit dem
bezahlten Entwicklerkonto hält sie ein Jahr.

**Nach einem Update:** neue Version holen, `cd ios && xcodegen`, in Xcode ▶︎. Dein Team musst du dann eventuell neu wählen.

## Unterwegs

Außerhalb des WLANs erreicht die App die Bridge über Tailscale (siehe `FERNZUGRIFF.md`). Trag dafür die Tailscale-Adresse
des Computers ein; sie funktioniert auch zu Hause, solange Tailscale auf dem iPhone an ist.

## Voraussetzungen an die Bridge

Ab **v290.4** ist alles dabei. Mit einer älteren Bridge fehlen einzelne Karten, zum Beispiel „Alle Daten“. Ist die Bridge mit
einem Passwort geschützt, zeigt die App einen sechsstelligen Code, den du auf einem schon angemeldeten Gerät bestätigst.

## Technik

- Endpunkte: `/api/tv`, `/api/tv/tech`, `/api/fronius`, `/api/pv`, `/api/heatpump/overview`, `/api/bmw`, `/api/car/plan`, `/api/ext`,
  `/api/spot`, `/api/savings`, `/api/health`. Jede Seite fragt nur ab, was sie zeigt, und nur solange sie offen ist.
- `.github/workflows/ios.yml` baut die App bei jeder Änderung auf einem Mac von GitHub und geht im Simulator alle Seiten durch –
  mit einer Bridge im Demo-Modus, also mit erfundenen Werten. Die Bilder hängen am Lauf unter „screens“.
