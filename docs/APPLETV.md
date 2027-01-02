# Wohn-Dashboard auf dem Apple TV

Das Apple TV hat keinen Webbrowser, und tvOS-Apps dürfen offiziell keine Webseiten einbetten. Deshalb
gibt es zwei Wege:

| Weg | Aufwand | Ergebnis |
|---|---|---|
| **AirPlay-Bildschirmsynchronisierung** | sofort, ohne Programmierung | iPad/Mac zeigt `…/#dash`, das Apple TV spiegelt es. Das Gerät ist dabei belegt. |
| **Eigene Apple-TV-App** (`appletv/`) | einmal mit Xcode installieren | eigenständige App auf dem Apple TV, holt die Werte selbst von der Bridge |

## Die App

Die App zeigt Uhr, Außentemperatur, Zuhause/Abwesend, **Hinweise** (Fenster offen, lüften, Raum zu kalt,
Termin in der nächsten Stunde, Mülltonnen, Batterie lädt aus dem Netz, PV/Wärmepumpe ohne Werte),
**Energie jetzt** als bewegtes Bild – das Haus in der Mitte, Sonne, Batterie, Netz und Wärmepumpe drumherum,
Punkte laufen in Flussrichtung, schneller bei mehr Leistung, darunter die **weiteren großen Verbraucher** –, **Heute** (erzeugt, verbraucht, autark und
Eigenverbrauch mit Ring, Netzbezug, Einspeisung, gespart – mit „+ ≈ … € im Akku“, solange heute Geladenes noch
nicht verbraucht ist), die **Räume** mit Thermometer-Balken (weißer Strich =
deine Wunschtemperatur) und die nächsten **Termine**. Glaskarten über einem langsam wandernden Farblicht, das
warm wird, sobald die Sonne das Haus versorgt (oder ein ruhiges Farbschema, siehe unten); Zahlen rollen beim Aktualisieren auf den neuen Wert. Sie rechnet
nichts selbst: Alle 15 Sekunden holt sie `GET /api/tv` von der Bridge, dort steht alles fertig formuliert
(dieselben Regeln wie im Wohn-Dashboard, z. B. die Fenster-Blinkschwelle und der Tonnen-Vorlauf aus dem Setup).
Der Bildschirmschoner bleibt aus, solange die App offen ist (abschaltbar, siehe unten). ▶︎❙❙ auf der
Fernbedienung lädt sofort neu; ein Klick auf die Mitte der Fernbedienung öffnet die Einstellungen
(⚙︎ oben rechts: Adresse der Bridge, „Bildschirm anlassen“, Farbschema). Damit alles ohne Blättern auf den Fernseher passt,
zeigt die App höchstens 2 Hinweis-Kacheln (weitere als Zeile „+ N weitere: …“), 9 Räume (mit Kameras 6) und so viele Termine,
wie darunter Platz haben.

**Farbschema 🎨:** In den Einstellungen (⚙︎) rechts – nach rechts wischen – wählst du das Aussehen; es wirkt
sofort und bleibt auf dem Apple TV gespeichert. *Aurora* ist das ursprüngliche (wanderndes Farblicht hinter
Milchglas), *Aurora sanft* dasselbe Licht halb so stark mit fast deckenden Karten. Ganz ohne Schimmer und ohne
wanderndes Licht: *Nacht* (Anthrazit), *Graphit* (kühles Blaugrau), *Wald* (tiefes Grün) und *Kamin* (warmes Braun) –
matte Karten, ein ruhiger Verlauf mit einem schwachen Licht in den oberen Ecken, das ein wenig warm wird, wenn die
Sonne das Haus versorgt; das Leuchten um die Kreise im Energiefluss, um das Geburtstagsbanner und hinter dem
Radio-Cover ist dort nur noch ein Hauch, und an Feiertagen färbt sich der Hintergrund nicht pink. Die Statusfarben
(grün = gut, orange = Achtung) bleiben überall gleich.

**Weitere Verbraucher 🔌:** Unter dem Energiefluss steht eine Zeile mit dem, was außer der Wärmepumpe gerade
spürbar Strom zieht – höchstens vier Einträge, der größte zuerst:

- jedes **Smart-Home-Gerät mit Strommessung** (Zwischenstecker), das gerade **ab 100 W** braucht (einstellbar,
  siehe unten), mit Raum (Messwert höchstens 15 Minuten alt);
- mit dem Smart Meter der **Rest im Haus**: Hausverbrauch − Wärmepumpe − alle gemessenen Geräte, also alles, was
  nichts einzeln misst (Herd, Wasserkocher, Backofen …), ab 150 W (einstellbar). Läuft gerade ein AEG-Gerät (Waschmaschine,
  Trockner, Geschirrspüler), heißt der Eintrag „Rest · Waschmaschine läuft“ mit „noch 42 min“ – AEG meldet keine
  Leistung, ihr Strom steckt in diesem Rest. Hat die Wärmepumpe gerade keine aktuelle Leistung, fehlt der Rest,
  weil er sie sonst mit enthielte;
- sind es mehr als vier, werden die kleinsten zu „N weitere“ zusammengefasst.

Der Ring um das Symbol zeigt den Anteil am Hausverbrauch gerade jetzt; ab 1 kW ist ein Eintrag orange und leuchtet.
Damit die Seite weiter ohne Blättern passt, wird das Energiefluss-Bild etwas flacher, wenn es eng wird (höchstens
44 Punkte). Ist nichts davon über der Schwelle, bleibt die Zeile weg und das Bild hat seine alte Größe. Die Bridge
liefert die Einträge fertig in `GET /api/tv` → `consumers`.

**Schwellen einstellen:** In der App unter **Setup → Wohn-Dashboard → „📺 Apple TV: weitere Verbraucher“** –
„Gerät mit Messung ab“ (50 W bis 2 kW, Standard 100 W) und „Rest im Haus ab“ (150 W bis 2 kW, Standard 150 W), jeweils
auch **nie**. Darunter steht, was gerade gemessen wird und was davon auf dem Fernseher erscheint (✅). Die Werte liegen
in der Bridge (`bhe_tvcons_dev_w`, `bhe_tvcons_rest_w`, wie die übrigen Einstellungen); das Apple TV übernimmt eine
Änderung mit seiner nächsten Abfrage (≈ 15 s). Die Vorschau kommt aus `GET /api/tv/consumers`.

**Tachos:** Der Akku hat im Energiefluss einen Ring für seinen Ladestand (grün ab halb voll, orange darunter, rot
unter einem Fünftel); lädt er, läuft ein heller Funke den Ring entlang. Bei „Sonne erzeugt“ zeigt ein Balken, wie
viel vom heute erwarteten Ertrag schon da ist („von ≈ 12 kWh“, ist er erreicht: „Prognose ≈ 12 kWh“), und neben
„außen 4°“ steht das Wetter
des Tages als Symbol.

**Gespart 💶 (ab v290, unter „Sonne & Wetter“):** PV-Anlage, E-Auto und Wärmepumpe mit „insgesamt“ und „heute“, dazu die Summe; im
3D-Haus als zweite Zeile unter den Live-Werten. Rechenweg siehe `DASHBOARD.md`. Braucht die neue TV-App und die neue Bridge.

**Auto 🚗 (ab v288, unter „Sonne & Wetter“):** Akku, Reichweite bei der heutigen Temperatur, „Fertig um …“ beim Laden, Stromkosten je
100 km und wann sich Anstecken lohnt – dieselben Werte wie im E-Auto-Tab der App (siehe `EAUTO.md`). Der Hinweis „Auto anstecken“
erscheint oben bei den Hinweisen, auch in einer älteren TV-App.

**Sonne & Wetter ☀️ (ganz unten):** Heute, morgen und übermorgen: wie der Himmel wird (sonnig, heiter,
wechselhaft, trüb, mit Regen/Schnee), die Temperaturen, die Sonne als Tacho (Anteil der hellen Stunden mit
Sonnenschein) und der **erwartete PV-Ertrag** als Balken – aus der Wettervorhersage und dem, was deine Anlage an den
letzten Tagen aus der Sonne gemacht hat (dieselbe Rechnung wie im PV-Tab; braucht den Standort im PV-Setup). Darunter
ein Tipp, z. B. „Heute am meisten Sonne 11–14 Uhr – gut für Waschmaschine, Spülmaschine & Co.“ oder, wenn heute nicht
mehr viel kommt, „Morgen sonnig, ≈ 18 kWh erwartet“.

**Kinder-Routine 🧒:** Läuft eine Routine (Morgen- oder Abendroutine, eingerichtet in der App unter Setup →
*Kinder-Routine*), steht sie als erste Karte **unterhalb der ersten Seite** – die Kinder nebeneinander, je Kind eine
Abhakliste mit dem **Sternekonto** (⭐ 12) und, wer zuerst fertig war, „🏆 Zuerst fertig – ⭐ extra!“. Die erste Seite
bleibt wie immer (Energie, Räume); oben bei den Hinweisen steht dann „🌙 Abendroutine: 3 von 12 erledigt – zum
Abhaken nach unten wischen“ (läuft der Countdown: „⏱️ noch 12 Min.“). Von den Senderknöpfen aus einmal nach unten
wischen landet auf der Karte. Im Kopf der Karte: **„▶︎ Los! 30 Min.“** startet den **Countdown** (der Fernseher zählt
ihn selbst sekundengenau herunter, mit schrumpfendem Balken; ■ hält ihn an) – derselbe wie im Wohn-Dashboard, weil
ihn die Bridge führt. Klicken auf eine Aufgabe hakt ab, noch einmal klicken nimmt den Haken zurück. Wer alles
geschafft hat, bekommt Konfetti und einen ⭐, wer zuerst fertig ist, einen zusätzlich. Die Sterne verwaltest du in der
App unter Setup → *⭐ Sterne der Kinder*.

**Familien-Board 📋:** Gibt es offene Aufgaben, steht unterhalb der ersten Seite (nach der Kinder-Routine) eine
Karte mit dem, was gerade **in Arbeit** ist und was **als Nächstes** kommt, jeweils mit Symbol, Personen („🦊 Name“)
und Fälligkeit („📅 heute“, „📅 Freitag“, überfällig als „⏰ überfällig“ in Orange; Fälliges steht oben, Wiederholungen,
die noch nicht dran sind, fehlen) und „… zu tun · … in Arbeit · heute … erledigt“. Auf dem Fernseher nur zum
Anschauen – geändert wird in der App oder auf dem Wand-iPad (…/#board).

**Zuhause in 3D 🏠 (Vollbild, ab v282):** Das 3D-Haus aus dem Wohn-Dashboard der App (`…/#dash3`) als eigene Ansicht
auf dem Fernseher – ganz unten auf der Seite (unter „Sonne & Wetter“) die Karte **Zuhause in 3D** anklicken, oder in den
Einstellungen (⚙︎) **„Beim Start das 3D-Haus zeigen“** einschalten, dann öffnet die App direkt im Vollbild (gut für einen
Fernseher, der als Wandbild läuft). Zu sehen ist dasselbe wie in der App: Fenster leuchten, wenn im Raum Licht an ist
(nur durch den offenen Teil des Rollladens), Rollläden und das Garagentor fahren sichtbar, Garten- und Weglicht, PV-Leistung
flach auf den Modulen je Dach bzw. String, darüber eine Werte-Leiste (Solar, Akku, Netz, Haus, ab v284), Wärmepumpe mit drehendem Lüfter, Auto mit Ladekabel, Sonnenstand,
Wolken, Regen, Schnee, Nebel und Gewitter. Das Haus dreht sich langsam.

| Fernbedienung | Wirkung |
|---|---|
| ◀︎ ▶︎ (wischen oder drücken) | um das Haus drehen (das automatische Drehen pausiert 6 Sekunden) |
| ▲ ▼ | steiler von oben / flacher von der Seite |
| ▶︎❙❙ | automatisches Drehen an/aus |
| Klick auf die Mitte | Werte (Leiste, PV auf den Modulen, Energiefluss) an/aus |
| Menü (Zurück) | zurück zum Dashboard |

So kommt das Haus auf den Fernseher: tvOS kann keine Webseiten anzeigen, deshalb zeichnet die TV-App das Haus selbst
(nach denselben Regeln wie die App: Illustration, Flächen nach Abstand sortiert). Die **Form** des Hauses gibt die App der
Bridge – einmal ein paar Sekunden nach dem Start und nach jeder Änderung in den 3D-Einstellungen (`POST /api/house3d/scene`,
gespeichert in der Bridge-Datenbank, 100 bis 200 kB). Ab v303 kommen Fensterliste, PV-Felder und die Orte von Auto,
Wärmepumpe und Wallbox mit; ein selbst gebautes Haus braucht deshalb einmal die neue TV-App aus Xcode. Den **Zustand** rechnet die Bridge alle 10 Sekunden mit denselben
Zuordnungen wie die App aus (je Fenster Raum, Lampen und Rollladen, Garagentore, Gartenlicht, Weglicht, PV-Strings; alles aus
`bhe_h3d`), die TV-App holt ihn mit `GET /api/tv/house3d`, die Form mit `GET /api/tv/house3d/scene`. Steht dort
„Noch keine Hausform“, öffne einmal die App auf dem iPhone oder iPad mit dieser Bridge. Auf dem Fernseher ist es immer
der Illustrations-Stil.

**Technik 🔧 (versteckte Seite):** Wärmepumpe und Sonne im Detail, auf einer eigenen Seite. Zwei Wege dorthin:
auf der ersten Seite aus der Spalte mit Radio, Räumen und Terminen **nach rechts wischen** – am rechten Rand leuchtet
„🔧 Technik ›“ auf (sonst ist dort nur ein feiner Strich), ein Klick öffnet die Seite –, oder ganz unten nach
„Sonne & Wetter“ die Karte **Technik** anklicken. Zurück mit **‹ Zurück** oben links oder der Zurück-Taste (Menü) der
Fernbedienung. Die Seite holt alle 20 Sekunden `GET /api/tv/tech`.

- **Wärmepumpe** (links): was sie gerade macht (🔥 Heizen, 🚿 Warmwasser, ❄️ Abtauen, ⏸️ Pause), Strom, Wärme, COP
  und Außentemperatur jetzt, Vor- und Rücklauf, Spreizung (mit dem abgeleiteten Durchfluss) und Speicher. Darunter
  **„Wirkungsgrad jetzt (COP)“** wie in der App: eine Skala mit dem Datenblattwert (◆) bei derselben Außen- und
  Vorlauftemperatur, dem Bereich, den echte Anlagen meist erreichen (grün, 70–85 % davon), und deinem Wert jetzt (▲)
  und über die letzte Stunde (●), dazu die Einordnung („78 % – gut, üblich“) und die Hinweise (Warmwasser, geschätzter
  Vorlauf, Abtauen). Die Datenblattpunkte kommen aus der App (Wärmepumpe → Arbeitszahl: Datenblatt vs. Praxis),
  sonst die der Compress 6800i AW 7 OR-S. Dann die **Kurve von heute** (Wärme und Strom, je 10 Minuten) mit einem
  Band darunter: Heizen, Warmwasser, Abtauen, Heizstab; **Heute** (Strom mit Kosten, Wärme, Arbeitszahl, Laufzeit,
  Starts mit Ø Laufzeit – orange unter 15 Minuten –, Abtauen, Heizstab, höchste Leistung) und **Seit
  Inbetriebnahme** (Arbeitszahl neben dem Fraunhofer-Feldtest Ø 3,4, Betriebsstunden, Verdichter-Starts, Strom
  mit Heizstab-Anteil, Wärme). Meldet sich die Wärmepumpe länger als 25 Minuten nicht, fehlen die Live-Werte, die
  Tageswerte bleiben.
- **Sonne** (rechts): PV jetzt (mit Anteil an der Spitzenleistung in kWp), Haus (mit Wärmepumpe und wie viel davon
  aus Sonne & Batterie kommt), Netz, Batterie; die **Strings** mit Leistung, Spannung, Strom und heutigem Ertrag;
  die **Kurve von heute** (Sonne, Hausverbrauch, Ladestand gestrichelt); **Heute** (Ertrag mit Prognose, Spitze mit
  Uhrzeit, Eigenverbrauch, Autarkie, Einspeisung, Netzbezug, gespart, Wärmepumpe mit Sonne); **Batterie** (Modell,
  Kapazität, Ladestand mit kWh, Temperatur, heute geladen/entladen, Spanne des Ladestands, Modus) und
  **Wechselrichter** (Name, kWp, Zustand, Netzspannung und -frequenz, Gesamtertrag je kWp, Smart Meter).

Ohne Wärmepumpe oder ohne Wechselrichter fehlt die jeweilige Hälfte. Adressen und Seriennummern stehen dort nicht.
Braucht die Bridge ab v258 und die neu gebaute App (Xcode → ▶︎ Run); eine ältere Bridge meldet auf der Seite
„bitte die Bridge aktualisieren“.

**Platz auf dem Fernseher – erste Seite und „weiter unten“:** Die erste Seite ist genau so hoch wie der Bildschirm
(nichts rutscht mehr oben heraus): Kopfzeile, Hinweise, Energie, Heute, rechts Radio, Kameras, Räume und – wenn noch Platz
ist – die nächsten Termine, ganz unten ein **Laufband** mit Fußball-Ergebnissen, den nächsten Spielen und
Schlagzeilen. Alles Weitere liegt darunter – **nach unten wischen**: die Kinder-Routine (während sie läuft), alle
Termine (mit den Fußballspielen), die Nachrichten, **Sonne & Wetter** (siehe unten) das **Auto** und als letzte Karte der Weg zur
Seite **Technik** (siehe oben). Jede dieser Karten leuchtet auf, wenn der Fokus auf ihr liegt,
und die Seite rollt mit; nach oben wischen führt zurück.

**Fußball ⚽ und Nachrichten 📰:** Mannschaften (Vereine und Nationalmannschaften) und Nachrichten-Feeds stellst du in
der App im Setup ein (siehe [DASHBOARD.md](DASHBOARD.md)). Die Spiele stehen bei den Terminen und kündigen sich eine
Stunde vorher als Hinweis an; Ergebnisse der letzten drei Tage und die nächsten Spiele laufen durchs Laufband.

**Kameras 📷 (ab v285):** Außenkameras, die du in der App unter Setup → Verbindungen → *Kameras* eingetragen hast
(siehe [KAMERAS.md](KAMERAS.md)), stehen rechts unter den Radiosendern: zwei nebeneinander, weitere durch Wischen zur
Seite. Das Standbild erneuert sich alle 30 Sekunden und trägt die Uhrzeit der Aufnahme; klappt das nicht, steht der Grund
im Bild („Kein Zugang – Privatsphäre-Modus an?“). **Klick = Livebild im Vollbild**, ◀︎ ▶︎ wechselt die Kamera, Zurück
(Menü) schließt es. Das Livebild läuft einige Sekunden hinterher und hat Ton – nur wenn gerade das Radio spielt, bleibt
die Kamera stumm. Damit alles auf die erste Seite passt, stehen dort mit Kameras höchstens 6 Räume; sind es mehr, gibt es
weiter unten eine Karte mit allen. Solange das 3D-Haus oder die Technik-Seite offen ist, werden keine Bilder geholt.
Braucht die Bridge ab v285 und die neu gebaute App (Xcode → ▶︎ Run). Unabhängig davon zeigt das Apple TV die Kameras auch
im Kontrollzentrum, sobald sie in Apple Home sind.

**Radio 📻:** Sender, die du in der App unter Setup → *Radio auf dem Apple TV* eingetragen hast, stehen rechts
oben als Knöpfe. Hinwischen und klicken spielt den Sender in der App selbst – das Dashboard bleibt vorne;
noch einmal klicken stoppt. Oben in der Mitte erscheint dann eine **„Läuft gerade“-Karte**: Cover, Titel und
Interpret, kleine Equalizer-Balken und das Cover unscharf als Farblicht dahinter. An einem Feiertag gehört die Mitte
dem Glückwunsch – die Karte steht dann etwas kleiner (mit Cover) unter den Senderknöpfen.

*Woher Titel und Cover kommen:* Streams schicken nur den Titeltext („Interpret – Titel“, die sogenannten
ICY-Metadaten), kein Bild – und manche Sender gar keinen. Die **Bridge** liest den Titel selbst aus dem Stream (eine
kurze Verbindung, wenige KB, alle 20 Sekunden während das Radio läuft; türkische Buchstaben werden richtig gelesen)
und sucht das Cover über Apples öffentliche iTunes-Suche (gesendet werden nur Interpret und Titel). Das Cover wird nur
genommen, wenn der gefundene Interpret passt – bei Moderation, Werbung oder Sendernamen steht das Senderlogo da.
Schickt ein Sender keine Titel, gibt es auch kein Cover. Ob dein Sender Titel schickt, siehst du im Setup: bei
*Meine Sender* auf 🎵 tippen – dort steht, was gerade läuft und ob ein Cover gefunden wurde. Bei Sendern im
HLS-Format (z. B. KRAL FM) liest die Bridge die Titel aus der Playlist oder aus den ID3-Angaben in den neuesten
Teilen des Streams – so wie das Apple TV; manche HLS-Sender schicken den Titel nur beim Liedwechsel, die Bridge
merkt sich den letzten dann ein paar Minuten. Gefunden werden die
Sender im freien Verzeichnis [radio-browser.info](https://www.radio-browser.info) (Suche im Setup, z. B.
„Metropol FM“, mit ▶︎ zum Probehören am Handy); feste Stream-Adressen sind nicht eingebaut, weil Sender sie ab und
zu ändern. Verlässt du die App, stoppt das Radio. Die Lautstärke regelst du wie gewohnt am Fernseher.

**„Zu kalt“** misst gegen deine **Wunschtemperatur** je Raum (Wärme → Abgleich), sonst gegen das Thermostat-Soll –
aber höchstens 22 °C: Steht ein Thermostat auf 25 °C, ist das bei einer Wärmepumpe meist ein absichtlich offenes
Ventil, kein Wunsch. Gemeldet wird ab 1,5 K darunter (gleiche Regel im Wohn-Dashboard).

**Feier-Modus 🎉:** An einem Geburtstag oder Jahrestag steht oben in der Mitte ein Glückwunsch, das Farblicht
wird pink, violett und gold, und Konfetti fliegt – beim Start aus den unteren Ecken, alle 10 Minuten als
Schauer von oben, jedes Mal, wenn du ▶︎❙❙ drückst, und wenn du den Glückwunsch anklickst (vom ⚙︎ nach links
wischen). Eingeschaltet wird er in der App unter Setup →
🖥️ Wohn-Dashboard → *Feier-Modus* („Heute feiern“, mit eigenem Glückwunsch) oder von selbst durch einen
ganztägigen Kalendertermin mit „Geburtstag“, „Birthday“, „Doğum Günü“, „Jahrestag“, „Hochzeitstag“ oder 🎂 im
Namen. Um Mitternacht ist er vorbei. Mit „Bewegung reduzieren“ (Bedienungshilfen) gibt es den Glückwunsch ohne
Konfetti. Das braucht die Bridge ab v224 und die neu gebaute App (Xcode → ▶︎ Run).

Nur Standard-Schnittstellen von tvOS (SwiftUI, ab tvOS 17). Die erste Fassung lief im tvOS-Simulator; ändert
sich der Code, ohne dass ich ihn bauen kann (kein Mac hier), bitte Fehlermeldungen von Xcode weitergeben.

### Installieren (einmalig, am Mac)

Du brauchst **Xcode** (kostenlos im Mac App Store) und eine **Apple-ID**.

1. **Projekt erzeugen** – am einfachsten mit XcodeGen:
   `brew install xcodegen`, dann im Ordner `appletv` den Befehl `xcodegen` ausführen und
   `HausDashboard.xcodeproj` öffnen.
   *Ohne XcodeGen:* Xcode → File → New → Project → **tvOS → App**, Name „HausDashboard“, Interface SwiftUI.
   Die vorgegebenen Swift-Dateien löschen und die vier Dateien aus `appletv/HausDashboard/` ins Projekt
   ziehen. Unter Target → **Info** hinzufügen: „App Transport Security Settings“ → „Allow Arbitrary Loads“
   = YES (die Bridge spricht im Heimnetz unverschlüsseltes HTTP; dort keine weiteren Einträge wie
   „Allows Local Networking“ setzen, sonst greift „Allow Arbitrary Loads“ nicht mehr) und
   „Privacy – Local Network Usage Description“ mit einem kurzen Text.
2. Xcode → Settings → **Accounts**: Apple-ID hinzufügen. Im Projekt unter **Signing & Capabilities** das
   Team wählen; falls der Bundle Identifier schon vergeben ist, einen eigenen eintragen
   (z. B. `de.deinname.hausdashboard`).
3. **Apple TV koppeln:** Apple TV und Mac im selben Netz. Auf dem Apple TV: Einstellungen → Fernbedienungen
   und Geräte → **Remote-App und Geräte** öffnen und den Bildschirm offen lassen. In Xcode: Window →
   **Devices and Simulators** → links unter „Discovered“ das Apple TV auswählen → **Pair** → den Code vom
   Fernseher eingeben. Beim ersten Mal bereitet Xcode das Apple TV einige Minuten für die Entwicklung vor.
4. Oben in Xcode das Apple TV als Ziel wählen und ▶︎ **Run**. Beim ersten Start die Adresse der Bridge
   eintragen – dieselbe wie am iPhone (z. B. `192.168.2.20:8090`, `mac-name.local:8090` oder die
   Tailscale-Adresse). Tippen geht auch übers iPhone: Es meldet sich mit einer Tastatur für das Apple TV.
   Fragt das Apple TV, ob die App Geräte im lokalen Netzwerk finden darf: **Erlauben**.

### Bridge mit Passwort (ab v291)

Hat die Bridge ein [Passwort](INSTALLATION.md#passwort), zeigt das Apple TV einen sechsstelligen Code. Am iPhone unter
**Setup → System → Passwort & Geräte** eingeben, freigeben, fertig – es bleibt angemeldet. Dafür muss die App auf dem Apple TV
auf dem Stand v291 sein (in Xcode neu installieren); eine ältere zeigt nur „Fehler 401“.

### Gültigkeit der Installation

Selbst installierte Apps laufen nur so lange, wie Apples Signatur gilt:

* **kostenlose Apple-ID:** 7 Tage – danach in Xcode erneut ▶︎ Run (Apple TV muss erreichbar sein);
* **Apple Developer Program** (99 €/Jahr): 1 Jahr.

Tools wie Sideloadly oder atvloadly können das Erneuern übernehmen (Drittanbieter, eigene Prüfung).

### Gut zu wissen

* **Musik (YouTube Music):** Die App kann sie nicht selbst abspielen – tvOS hat keinen Web-Player (kein WebKit),
  und YouTube Music bietet keine Schnittstelle zum Abspielen in fremden Apps. Damit Musik läuft, während das
  Dashboard zu sehen ist: Musik am iPhone/iPad in der YouTube-Music-App starten und per **AirPlay an den
  HomePod** schicken (im Wohn-Dashboard über die Musik-Kacheln, siehe [DASHBOARD.md](DASHBOARD.md)). Das Apple TV
  ist daran nicht beteiligt und zeigt weiter das Dashboard. Direkt auf dem Fernseher geht dagegen **Radio**
  (siehe oben).
* **Apple Music:** Es gibt keine offizielle Schnittstelle für „läuft gerade auf meinem iPhone“; die Apple-Music-API
  kennt nur „zuletzt gehört“, und dafür bräuchte die App den MusicKit-Dienst (kostenpflichtiges
  Apple-Developer-Programm) und ein Apple-Music-Abo. Deshalb nicht eingebaut.

* Die Bridge nimmt nur Verbindungen aus dem Heimnetz bzw. per VPN an (siehe
  [FERNZUGRIFF.md](FERNZUGRIFF.md)) – das Apple TV steht ja im Heimnetz.
* Ist die Bridge nicht erreichbar, bleibt der letzte Stand stehen, oben steht der Grund und die Uhrzeit.
* Mehrere Apple TVs dürfen gleichzeitig laufen; die Bridge rechnet die Ansicht höchstens alle 20 Sekunden
  neu, der Smart-Home-Controller wird also nicht öfter gefragt.
* **Strom:** Ein Fernseher, der durchläuft, braucht je nach Größe und Bauart grob 50–150 W, über 24 Stunden
  also etwa 1–3,5 kWh. Wer das Dashboard nur ab und zu anschaut, schaltet in den Einstellungen der App
  „Bildschirm anlassen“ aus – dann geht das Apple TV wie gewohnt in den Ruhezustand.
* **OLED-Fernseher:** Ein stundenlanges Standbild kann einbrennen. Die App verschiebt den Inhalt deshalb jede
  Minute um ein paar Punkte; die Schutzfunktionen des Fernsehers (z. B. Pixel-Verschiebung) eingeschaltet lassen.
