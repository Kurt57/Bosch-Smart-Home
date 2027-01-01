# Wärmepumpe anbinden (Bosch HomeCom Easy)

Die Bosch **Compress 6800i AW** (und verwandte 5800i/6800i) gehört **nicht** zum
Smart Home Controller, sondern zur Bosch-Heizungswelt. Die App liest sie über
**HomeCom Easy** (Bosch-Cloud) aus – zusätzlich zu den Licht-/Rollladenmodulen.

Angezeigt werden (soweit deine Anlage sie liefert), im Tab **Wärme**
und kombiniert in **Übersicht** und **Verbrauch**:

* **Aktuelle elektrische & thermische Leistung** (W/kW) – aus den kumulativen
  Zählern je Poll abgeleitet
* **Stromverbrauch gesamt** (kWh), aufgeteilt in **Kompressor** und **Heizstab**
* **Wärme erzeugt gesamt** (kWh) und **COP jetzt** sowie **Jahresarbeitszahl**
* **Modulation** (%), **Betriebsmodus** (Warmwasser/Heizung/Bereitschaft),
  **Außentemperatur**, **Vor-/Rücklauf**, **Starts/Betriebsstunden**
* **Historie** (Strom & Wärme pro Tag/Monat, COP-Verlauf, Wärmekarte) baut die
  Bridge selbst aus den gepollten Zählern auf – die Cloud liefert dafür keine API.

> Hinweis: HomeCom ist eine **Cloud**-Anbindung. Die Zugangsdaten (Login-Token)
> werden nur **lokal** in der Bridge gespeichert (in `config.json`, per
> `.gitignore` von Commits ausgeschlossen). Es werden keine Passwörter gepusht.

---

## Voraussetzungen

* Deine Wärmepumpe ist in der **Bosch HomeCom Easy**-App eingerichtet und online.
* Du kennst deine **Bosch SingleKey ID** (dieselbe Anmeldung wie in der App).
* Die Bridge läuft (siehe `docs/SETUP.md`).

---

## Verbinden – Schritt für Schritt

Alles passiert im **Setup**-Tab der App (Unter-Tab **🔌 Verbindungen**), Karte **„🔥 Wärmepumpe (HomeCom)"**.

### Weg 1 – am Mac mit dem Login-Helfer, ohne Code-Kopieren (ab v247, empfohlen)

1. **Einmal** im Bridge-Ordner **`install-homecom-login-macos.command`** doppelklicken. Das legt die
   kleine App **„HomeCom-Login“** in `~/Applications` an und meldet sie für die Bosch-Adresse
   `com.bosch.tt.dashtt.pointt://…` an. Am Ende testet das Skript, ob der Helfer die Bridge erreicht
   („Fertig – der Helfer funktioniert …“); in der App steht danach „✓ Eingerichtet“.
2. Die Energie-App **am Mac** im Browser öffnen (z. B. `http://localhost:8090`) → Setup → Wärmepumpe →
   **„Login-Link öffnen“** → bei Bosch anmelden.
3. Fragt der Browser „… „HomeCom-Login“ öffnen?“ → **Zulassen**. Der Helfer gibt die Adresse an die
   Bridge weiter; die Seite zeigt „✅ Verbunden“, macOS eine Mitteilung.

Der Helfer läuft nur, wenn Bosch nach dem Login auf die App-Adresse umleitet; er schickt sie an die Bridge
auf **demselben** Mac (`127.0.0.1`, Port wie die Bridge, sonst 8090 – anderer Port:
`./install-homecom-login-macos.command 8091`). Entfernen: `~/Applications/HomeCom-Login.app` in den
Papierkorb. Ist auf dem Mac die HomeCom-App (iPad-Version) installiert, trägt das Skript den Helfer als
Standard für die Adresse ein.

> **Am iPhone geht es leider nicht.** Nach dem Login leitet Bosch auf eine App-Adresse um, die Safari nie
> anzeigt (und die keine Web-Seite abfangen kann); eine andere Rücksprung-Adresse lässt Bosch nicht zu, und
> eine Anmeldung nur mit E-Mail und Passwort (ohne Browser) blockiert SingleKey ID mit einem Captcha. Deshalb
> der Helfer am Mac – und ein eigenes Konto für die Bridge (unten), damit man selten neu verbinden muss.

### Weg 2 – Code von Hand

1. **„Login-Link öffnen"** tippen. Es öffnet sich die Bosch-Anmeldung
   (SingleKey ID). Melde dich mit deiner E-Mail + Passwort an.
2. Nach der Anmeldung versucht der Browser, zu einer Adresse zu springen, die mit
   `com.bosch.tt.dashtt.pointt://…` beginnt. Der Browser zeigt dann eine
   **Fehlerseite oder leere Seite** – **das ist normal und richtig.**
3. Kopiere die **komplette Adresse aus der Adressleiste** des Browsers. Sie
   enthält `…?code=XXXXXXXX…`. (Nur den Wert hinter `code=` bis zum nächsten `&`
   reicht auch.)
4. Zurück in der App: die Adresse (oder nur den Code) in das Feld einfügen und
   **„Verbinden"** tippen.

Bei Erfolg erkennt die Bridge automatisch dein Wärmepumpen-Gateway, beginnt zu
pollen, und im Tab **Wärme → 🔥 Heizung** erscheint die Wärmepumpen-Karte.

### Safari zeigt „Adresse ungültig" – wie komme ich an den Code?
Nach dem Login leitet Bosch auf eine **App-Adresse** `com.bosch.tt.dashtt.pointt://…?code=…`
weiter. Safari (besonders am iPhone) kann diese nicht öffnen und zeigt nur
„Adresse ungültig" – **ohne** dir den `code` zu zeigen. Die Zwischenseite
„Weiterleitung…" enthält den Code **noch nicht**. So bekommst du ihn trotzdem:

**Ohne Helfer – Google Chrome am Mac:**
1. Öffne den **Login-Link in Chrome** (Desktop).
2. **Vor** dem Anmelden: Entwicklertools öffnen (⌥⌘I) → Tab **Network/Netzwerk**,
   Häkchen **„Preserve log"** setzen.
3. Anmelden. Am Ende scheitert das Öffnen der App-Adresse – das ist ok.
4. Im Netzwerk-Tab die letzte Zeile suchen, die mit
   **`com.bosch.tt.dashtt.pointt://app/login?code=…`** beginnt (Filter: `code=`).
   Rechtsklick → **„Copy → Copy link address"**.
5. Diese Adresse in der App ins Code-Feld einfügen → **Verbinden**.

**Oder Firefox mit Add-on:** Die Community-Erweiterung
**„SingleKey Code Catcher"** (Firefox) zeigt den Code nach dem Login automatisch an.

> Wichtig: Du brauchst die **finale** Adresse mit `…?code=…` (App-Schema
> `com.bosch…`), **nicht** die Zwischenseite „Weiterleitung…" bzw. die
> `…/authorize/callback?…`-Adresse – die enthält noch keinen Code.

---

## Tag-genaue Historie per CSV-Import

Die Cloud liefert bei diesem Gerät **keine** tag-genaue Verlaufs-API. Für echte
Vergangenheitsdaten (Verlauf, COP, Wärmekarte, Monatsbilanz, Prognose – inkl.
Aufteilung **Heizung/Warmwasser**) gibt es einen CSV-Import:

1. In **HomeCom Easy** (App/Website) die **Energiedaten exportieren** (CSV).
   Die Datei enthält Stunden-, **Tag-** und **Monatswerte** (`EnergyData_*.csv`).
2. In der App: **Setup → „📁 Wärmepumpen-Historie (CSV)"** → Datei auswählen.
3. Die Bridge liest die deutschen Spalten (`;`-getrennt, Komma-Dezimal) selbst
   aus – elektrischer Verbrauch (Wärmepumpe + Elektro-Zuheizer), erzeugte Wärme
   (inkl. Umgebungswärme) und die Aufteilung Heizung/Warmwasser – und speichert
   sie **lokal** (`hp_history` in `energy.db`, nicht im Repo). Erneuter Import
   aktualisiert vorhandene Tage/Monate.

Danach zeigen alle Ansichten echte Werte; die Jahresprognose basiert auf den
importierten Monaten statt auf einer Hochrechnung.

## Häufige Meldungen

| Meldung | Bedeutung |
|---|---|
| „Login fehlgeschlagen … Code korrekt/kopiert?" | Der Code ist nur wenige Minuten gültig. Login-Link neu öffnen, neu anmelden, Adresse frisch kopieren. |
| „Keine Wärmepumpe gefunden" | Anmeldung ok, aber HomeCom liefert kein Gateway. Ist die WP in der HomeCom-App online? |
| „Fehler" im Setup-Status | Letzter Abruf schlug fehl (z. B. Token abgelaufen/Netz). Die Bridge erneuert den Token automatisch; bei dauerhaftem Fehler neu verbinden. |
| „HomeCom-Anmeldung beendet (von Bosch)" (früher „abgelaufen") / `invalid_grant` | Bosch nimmt den Refresh-Token nicht mehr an – im Setup **neu verbinden** (am Mac mit dem Login-Helfer). Die Setup-Karte nennt den wahrscheinlichen Grund, meist eine neue Anmeldung mit demselben Konto in der HomeCom-Easy-App (siehe „Warum die Anmeldung verloren gehen kann“). |
| „HomeCom-Modul nicht installiert" | Datei `bridge/homecom.py` fehlt – aus dem Repo nachziehen. |
| „Zeitüberschreitung beim Verschlüsseln (TLS-Handshake) mit …" | Die Bridge erreicht den Bosch-Server, die verschlüsselte Verbindung kommt aber nicht zustande. Erst den **Verbindungstest** (unten) machen. Zeigt er „kein TLS 1.3" und klappt `curl` im Terminal, liegt es am Python der Bridge → siehe „Python der Bridge". |
| „Name … nicht auflösbar (DNS)" / „antwortet nicht" | Internet, Router/DNS, VPN oder Filter am Rechner der Bridge prüfen. |
| „HTTP 429 – Bosch drosselt gerade" | Zu viele Anfragen; legt sich meist nach einiger Zeit. Die Bridge versucht es danach von selbst. |
| „HomeCom antwortet, liefert aber keine Werte" | Anmeldung ok, aber das Gateway meldet nichts – in der HomeCom-App prüfen, ob die Wärmepumpe online ist. |
| „WP · Betriebsart unbekannt (Datenlücke)" | Die Bridge hat die Wärmepumpe länger als 30 Minuten nicht erreicht (Rechner aus/im Ruhezustand, Cloud gestört, Anmeldung abgelaufen). Der Stromzähler zeigt danach, wie viel in der Zeit verbraucht wurde – das zählt voll zum Tagesverbrauch. Ob dafür geheizt oder Warmwasser gemacht wurde, war aber nicht zu sehen; deshalb wird diese Menge keiner Betriebsart zugeschlagen. In der Stundenreihe und im Tagesablauf bleibt die Lücke leer. |

### Warum die Anmeldung verloren gehen kann

Seit v247 zeigt die Setup-Karte, **seit wann** die Bridge angemeldet ist, **wann** Bosch die Anmeldung
beendet hat, **wie lange** sie hielt (auch die bisherigen Anmeldungen) und den **wahrscheinlichen Grund**;
der Verbindungstest nennt zusätzlich Bosch' Antwort. Drei Gründe sind möglich:

1. **Neue Anmeldung mit demselben Konto** (am häufigsten): SingleKey ID erlaubt je Konto nur **eine**
   aktive Anmeldung – so dokumentiert es auch die Home-Assistant-Integration für HomeCom. Meldest du dich in
   der **HomeCom-Easy-App** neu an, beendet das die Anmeldung der Bridge; umgekehrt meldet das Verbinden der
   Bridge die App ab. **Abhilfe: ein eigenes Bosch-Konto für die Bridge.** Bosch erlaubt mehrere Konten an
   einer Anlage (jede Person legt ein eigenes Konto an und fügt die Geräte hinzu):
   * ein zweites Konto (SingleKey ID) mit einer **anderen E-Mail-Adresse** anlegen,
   * in der HomeCom-Easy-App mit diesem Konto anmelden und die Wärmepumpe hinzufügen wie bei der
     Ersteinrichtung (Zugangsdaten des Internet-Moduls), danach wieder mit dem eigenen Konto anmelden,
   * die Bridge mit dem **neuen** Konto verbinden.
2. **Eine Erneuerung riss ab:** Bosch tauscht den Refresh-Token bei jeder Erneuerung (etwa stündlich) aus.
   Geht die Antwort unterwegs verloren (Netz kurz weg, Mac schläft ein), hat die Bridge nur noch den alten –
   den lehnt Bosch beim nächsten Mal ab. Die Bridge merkt sich solche Abbrüche (auch über einen Neustart)
   und nennt sie dann als Grund. Selten; hilft: Mac wach halten (`start-macos.command` macht das am
   Netzteil), stabiles Netz. Damit langsame Antworten nicht abreißen, wartet die Bridge bei der Erneuerung
   bis zu 45 s.
3. **Eine feste Frist bei Bosch:** Halten mehrere Anmeldungen jeweils ungefähr gleich lang (über einen Tag),
   sagt die App das dazu – dann hilft auch ein eigenes Konto nicht, nur der Helfer macht das Neu-Verbinden
   bequem.

**Seltener abfragen hilft nicht:** Die Abfragen (alle 5 Minuten) verbrauchen die Anmeldung nicht – sie
benutzen den Zugangsschlüssel, der eine Stunde gilt. Erneuert wird stündlich, egal wie oft abgefragt wird.
Nach einer Abmeldung fragt die Bridge Bosch nicht mehr alle paar Minuten mit dem toten Schlüssel an,
sondern nur noch alle 2 Stunden (falls es eine Störung bei Bosch war).

**Zwei Bridges gleichzeitig** (früher eine Ursache): Bosch (SingleKey ID) gibt bei **jeder**
Token-Erneuerung einen neuen Refresh-Token aus; der alte gilt danach nicht mehr. Benutzt eine zweite Stelle den alten noch einmal, sperrt Bosch
die ganze Anmeldung. Genau das passierte, wenn die Bridge **zweimal lief** – z. B. weil
`update-macos.command` gestartet wurde, während die alte Bridge noch lief: die neue erneuerte sofort
den Token und beendete sich erst danach wegen des belegten Ports; die alte arbeitete mit dem
verbrauchten Token weiter. Seit v202:

* Pro `config.json` läuft nur **eine** Bridge (Sperrdatei `bridge/.bridge.lock`); eine zweite
  beendet sich mit einem Hinweis, **bevor** sie Bosch oder AEG kontaktiert. Auch den Port belegt
  die Bridge zuerst.
* `start-macos.command`, `update-macos.command` und `auto-update-macos.command` beenden eine
  laufende Bridge vorher sauber.
* Beim Beenden (Fenster schließen, Strg+C, `kill`) und beim Neustart nach einem Update wartet die
  Bridge eine laufende Token-Erneuerung ab; `config.json` wird atomar geschrieben.
* Der Demo-Modus benutzt die echten Bosch-/AEG-Zugänge nicht.

Nach einer Sperre hilft nur einmal **neu verbinden**; danach sollte sie halten.

### Verbindungstest

**Setup → Wärmepumpe (HomeCom) → „🩺 Verbindung zur Bosch-Cloud testen"** prüft Schritt für
Schritt, wo es hängt: Name (DNS) → Verbindung → Verschlüsselung (TLS) für die Anmeldung
(`singlekey-id.com`) und die Daten (`pointt-api.bosch-thermotechnology.com`), dann die
Anmeldung selbst und einen Datenabruf. Dazu: wann zuletzt echte Werte kamen und welches Python
die Bridge nutzt. Das Ergebnis lässt sich kopieren. Auf der Wärmepumpen-Karte erscheint ein
Hinweis mit Link zum Test, sobald keine neuen Werte mehr kommen.

Im Terminal geht dasselbe ohne Anmeldung (verändert den Login der laufenden Bridge nicht):

```bash
cd bridge
python3 shc_bridge.py diag
```

### Python der Bridge

macOS bringt mit den Entwicklerwerkzeugen ein älteres `python3` (3.9, SSL-Bibliothek
LibreSSL 2.8.3, **ohne TLS 1.3**). Das reicht normalerweise. Lehnt ein Server ältere
Verschlüsselung ab, hilft ein aktuelles Python von **python.org**: installieren und danach im
Ordner *Programme → Python 3.x* einmal **„Install Certificates.command"** doppelklicken. Die
Startskripte (`start-macos.command`, `update-macos.command`, …) nehmen ein solches Python
(oder eines von Homebrew) automatisch und zeigen beim Start an, welches sie verwenden.

---

## Zwei Tage vergleichen: welcher lief effizienter – und warum? (ab v286)

Wärme → **🔥 Heizung** → **⚖️ Zwei Tage vergleichen**. Tag A = vorher, Tag B = nachher; Schnellwahl *Gestern ↔ heute*,
*Vorgestern ↔ gestern* und *🌡️ Ähnlichster Tag zu B* (ähnlichste Außentemperatur beim Heizen).

* **Heute** ist noch nicht vorbei: Beide Tage zählen dann nur bis zur jetzigen Uhrzeit (abschaltbar).
* **Ergebnis** mit Einordnung: Aus der Auflösung der Zähler (ganze kWh, 0,1 kWh …) rechnet die Bridge, wie genau die
  Arbeitszahl eines Tages überhaupt ist. Kleinere Unterschiede (mindestens 0,1) gelten als „kein belastbarer Unterschied“.
* **Was hat die Arbeitszahl verändert?** Aufteilung auf Außentemperatur, Vorlauf, Betriebsweise, Warmwasser-Anteil, Warmwasser
  selbst, Bereitschaft und Heizstab; die Teile ergeben zusammen den Unterschied. Außentemperatur und Vorlauf kommen aus dem
  Datenblatt-Modell (eigene Punkte unter „Arbeitszahl Datenblatt vs. Praxis“). „Betriebsweise“ ist der Rest: Takten, Teillast,
  Abtauen und Messfehler. Eine Rechnung, ohne Gewähr.
* **Tabelle**: Ø Außen, Vorlauf, Rücklauf, Spreizung (nur während geheizt wird, ohne Warmwasser und Abtauen), Räume und Raum-Soll,
  Takte, Modulation, Abtauen, Warmwasser-Anteil, Bereitschaft, Heizstab. **Fett** = wesentlicher Unterschied.
  **Heizstrom je Grad** = Heizstrom pro Tag ÷ (Raum − außen): sinkt er, sparst du, auch wenn die Arbeitszahl gleich bleibt.
* **Bei welchem Vorlauf läuft sie effizienter?** Alle vollständigen Heiztage der letzten 60 Tage, die höchstens 1,5 K von der
  Außentemperatur des Tages B entfernt lagen, als Punkte (Vorlauf ↔ Arbeitszahl Heizen). Ab 8 Tagen rechnet die App
  aus, was 1 K weniger Vorlauf bringt. Den Einfluss der Außentemperatur zieht sie dabei ab – sonst sähe ein niedriger Vorlauf
  immer gut aus, weil er durch die Heizkurve mit mildem Wetter zusammenfällt. Ist die Unsicherheit größer als der Effekt oder
  folgte der Vorlauf nur dem Wetter, steht das so da.

**Ein Tag** zeigt dieselben Mittelwerte (Außen, Vorlauf, Rücklauf, Spreizung, Arbeitszahl Heizen und Warmwasser) als Kacheln.
API: `/api/heatpump/compare?a=JJJJ-MM-TT&b=…&clock=1` und `/api/heatpump/flowdays?days=60`.

---

## Aufbau des Wärme-Tabs (ab v246)

Fünf Unter-Tabs, jede Grafik nur noch einmal:

* **🔥 Heizung** – Live-Karte, **🕒 ein Tag ↔ ⚖️ zwei Tage vergleichen** (eine Karte, zwei Ansichten),
  Heizungs-Check, Verlauf & Effizienz (stündlich), **Räume: jetzt am Ziel? ↔ Verlauf & Heizbetrieb**, Fenster & Lüften.
* **📈 Heizkurve** – die Antwort auf „welche Heizkurve braucht mein Haus?“ (siehe unten), die **📸 Momentaufnahme**
  (was die Wärmepumpe an einem Tag oder in 3/7/14 Tagen oder einem Jahr wirklich gefahren hat, ab v254), Strom & Wärme nach
  Außentemperatur, die Gebäude-Karte (**Theorie ↔ Monate ↔ Einordnung ↔ Ausweis ↔ Sanierung**), Raumtemperatur ↔
  Wärmepumpe und – im Expertenmodus – Wärmepumpe steuern. (Vorher „⚙️ Einstellung“; alte Lesezeichen landen hier.)
* **🚿 Warmwasser**, **⚖️ Abgleich** – unverändert.
* **📊 Effizienz** – Kennzahlen, Arbeitszahl Datenblatt vs. Praxis (mit der Arbeitszahl **je Außentemperatur**),
  wofür die WP läuft, **Strom & Wärme ↔ COP pro Tag**, Monatsbilanz (die Arbeitszahl je Monat ist dort eine
  wählbare Reihe), Takt-Trend, **Verbesserungen ↔ Anlagen-Check**, Wärmekarte, **Prognose nächste Tage ↔ Jahr**.

Entfallen, weil doppelt: „Effizienz nach Außentemperatur“ (steckt in „Je Außentemperatur“ der Arbeitszahl-Karte),
„COP pro Monat“ (Monatsbilanz) und „Kalender · Stromverbrauch pro Tag“ (Strom & Wärme pro Tag + Monatsbilanz).

## 📈 Heizkurve – was dein Haus braucht (ab v246)

Tab **Wärme → 📈 Heizkurve**. Die Karte beantwortet: **Wie muss die Heizkurve aussehen, damit die Räume ihre
Zieltemperatur erreichen – mit dem niedrigsten Vorlauf?** Sie lernt das aus deinen Heiztagen; die **kalten Tage**
zählen am meisten, weil sich dort zeigt, ob eine Kurve reicht.

**Welche Daten:** die letzten 60 Tage der Bridge – je Tag Außentemperatur, erzeugte Heizwärme (Wärmezähler bzw.
Leistung), Laufanteil der Wärmepumpe, Vor- und Rücklauf, Volumenstrom (gelesen oder Wärme ÷ Spreizung) und die
Raumthermostate (Ist, Soll, Ventil). Ein Tag zählt, wenn er zu mindestens 75 % gemessen ist, außen höchstens
15 °C hatte und mindestens 2 kWh Heizwärme brauchte; Warmwasser-Stunden werden herausgerechnet. Ohne
Raumthermostate gibt es keine Antwort (die Karte sagt das).

**Das Modell** (je Tag, Tagesmittel – der Estrich glättet ohnehin):

* Wärmebedarf des Hauses: *Q = H · (T<sub>innen</sub> − T<sub>außen</sub>) − G*. **H** ist der Wärmeverlust je Grad
  (W/K), **G** die Gewinne (Sonne, Personen, Geräte).
* Was die Fußbodenheizung abgibt: *Q = K · (T<sub>Wasser</sub> − T<sub>innen</sub>)<sup>1,1</sup>* (Heizkörper: 1,3).
* Daraus der nötige Vorlauf: *T<sub>Vorlauf</sub> = T<sub>Ziel</sub> + (Q/K)<sup>1/n</sup> + Q / (2 · ṁc)*, mit
  dem Volumenstrom ṁc der Pumpe.
* Gewichtet wird mit dem Laufanteil² – an kalten Tagen läuft die WP fast durch, dort ist die Messung am
  aussagekräftigsten.

**Zieltemperatur:** die Raumziele aus dem Abgleich/Setup (sonst die Thermostat-Sollwerte), nach Fläche gewichtet,
wenn der Verteiler-Plan Flächen kennt. In der Karte lässt sie sich in 0,5-K-Schritten verstellen (gespeichert,
„wie die Räume“ setzt zurück).

**Was du bekommst:**

* den **nötigen Vorlauf** bei −10, −5, 0, +5 und +10 °C außen und das **Urteil**: Kurve **absenken** (liegt ≥ 1,5 K
  über dem Bedarf und die Räume waren an den kalten Tagen warm), **anheben** (liegt ≥ 1,5 K darunter und die Räume
  blieben kalt), **passt** (±1,5 K) – oder: Kurve hoch genug, aber die Wärme kommt nicht an (dann Thermostate und
  Abgleich prüfen, nicht die Kurve anheben). Verglichen wird am kalten Ende (Normaußentemperatur, −5, 0, +5 °C);
  Räume, die an kalten Tagen hinterherhinken, während das Haus im Mittel warm ist, sind ein Fall für den Abgleich;
* **zum Einstellen an der Wärmepumpe:** Vorlauf bei der Normaußentemperatur, Fußpunkt bei +20 °C (die Gerade
  verlängert) und eine sinnvolle Maximal-Vorlauftemperatur;
* die Grafik: nötige Kurve (grün), gefahrene Kurve (gemessen, orange gestrichelt), deine Geräte-Kurve (blau, wenn
  eingetragen oder vom Gerät gelesen), jeder Tag als Punkt (grün = Räume am Ziel, rot = zu kalt, weißer Ring = kalter
  Tag); darunter die Tabelle nötig / gefahren / Gerät;
* die **Heizlast**: bei der Normaußentemperatur (im Verteiler-Plan unter ⚖️ Abgleich, Standard −12 °C), an den kalten Tagen, Wärmeverlust je Grad,
  Heizgrenze, dazu die Leistung der Wärmepumpe dort und – falls sie nicht reicht – ab welcher Außentemperatur der
  Heizstab nötig wird; und die **kalten Tage** einzeln (außen, Wärme, Laufanteil, Vorlauf gefahren/nötig, Räume vs. Ziel).

**Güte:** „hoch“ ab 14 Heiztagen mit mindestens 8 K Temperaturspanne, R² ≥ 0,8 und einem Tag bei ≤ 2 °C; „mittel“
ab 8 Tagen; sonst „vorläufig“. Getestet an einem simulierten Haus mit bekannten Werten (Wärmeverlust, Heizflächen,
Durchfluss): die Analyse findet den Wärmeverlust auf ±12 % und den nötigen Vorlauf auf ±1,2 K wieder und erkennt
„zu hoch“, „zu niedrig“ und „passt“. Für einen Heizkreis; eine **Schätzung aus Messwerten**, keine Heizlastberechnung
nach DIN EN 12831. Ändere die Kurve in Schritten von 1–2 K und schau dir danach ein paar kalte Tage an.

## 📸 Heizkurve – Momentaufnahme (ab v254)

Tab **Wärme → 📈 Heizkurve**, Karte unter „was dein Haus braucht“. Sie zeigt, welchen **Vorlauf** die Wärmepumpe
bei welcher **Außentemperatur** tatsächlich gefahren hat – für einen Zeitraum, den du wählst:

* **Tag** zum Durchblättern: **◀ ▶** (ein Tag zurück/vor), das Datum antippen öffnet die Datumsauswahl,
  „→ heute“ springt zurück. Heute läuft bis jetzt mit (der gelbe Punkt ist der Betriebspunkt gerade).
* **3 T, 7 T, 14 T, Jahr** – jeweils bis zum gewählten Tag; ◀ ▶ blättert dann um die ganze Spanne
  (eine Woche, ein Jahr …). Das Jahr sind die 365 Tage bis zum gewählten Tag.
* Gemerkt wird die Spanne und die Legende **je Gerät** (nicht synchronisiert); beim Öffnen beginnt die Karte bei heute.

**Was gezeichnet wird:** nur Heizbetrieb mit laufendem Verdichter (Warmwasser, Pausen und Stillstand zählen nicht).
Tag und 3 Tage: jeder Messwert der Bridge (alle ~5 Minuten; bei schnellerer Abfrage Viertelstunden), 7/14 Tage:
ein Punkt je Stunde, Jahr: ein Punkt je Tag – jeweils mittlere Außentemperatur und **typischer Vorlauf** (Median),
damit Abtau-Einbrüche einen Punkt nicht nach unten ziehen. Die Farbe zeigt die Zeit (blass = früh, golden = spät;
beim Tag 0 → 24 Uhr, damit dieselbe Uhrzeit beim Blättern dieselbe Farbe hat). Die **orange Linie** ist der
typische Vorlauf je Grad Außentemperatur – die gefahrene Heizkurve in dem Zeitraum. Einblendbar: der **Bedarf**
(grün, aus der Karte darüber), die **Geräte-Kurve** (blau) und der **Zeitraum davor** (grau gestrichelt). Die Achsen
bleiben beim Blättern stehen (+20 bis −10 °C bzw. bis zur Normaußentemperatur, Vorlauf 20–50 °C), damit eine
Verschiebung sichtbar wird. Antippen eines Punkts zeigt Uhrzeit (Tag), Stunde oder Datum und die Linien bei
dessen Außentemperatur.

**Kennzahlen:** typischer Vorlauf (und wo die mittleren 60 % lagen), Ø Außentemperatur beim Heizen, Abstand zum
Bedarf (Mittel über die Grade, nach Messwerten gewichtet), Heizstunden (beim Tag mit Warmwasser-Stunden),
Spreizung Vor-/Rücklauf und der **Vergleich mit dem Zeitraum davor**: der Unterschied des typischen Vorlaufs nur bei
den Außentemperaturen, die in **beiden** Zeiträumen vorkamen (je Grad, gewichtet; mindestens etwa eine Stunde
gemeinsamer Heizbetrieb). So zeigt sich nach einer Änderung an der Heizkurve, wie viel Kelvin sie wirklich
gebracht hat – auch wenn das Wetter anders war; eine Steigung wird dafür nicht angenommen. Gibt es keine
gemeinsamen Außentemperaturen, sagt die Karte das. Punkte 5 K oder mehr unter der Linie werden gezählt (meist
Abtauen oder der Anlauf nach dem Warmwasser).

**Daten:** `hp_samples` (Vorlauf, Rücklauf, Außentemperatur, Betriebsart, Modulation, ab dem ersten Kontakt mit der
Wärmepumpe) und die Heizkurven-Punkte aus einem HomeCom-CSV-Import (`hp_curve`, stündlich; sie zählen nur für
Stunden ohne eigenen Messwert). Vor der ersten Messung beginnt die Karte am ersten Tag mit Daten; fehlen in einem
Zeitraum Messwerte (Bridge aus), steht das darunter. Zeigt die Karte „Die Bridge kennt die Momentaufnahme noch
nicht“, läuft auf dem Mac noch die alte Bridge – einmal neu starten.

## Arbeitszahl: Datenblatt vs. Praxis

Tab **Wärme → 📊 Effizienz**, Karte **⚖️ Arbeitszahl: Datenblatt vs. Praxis**. Voreingestellt ist die
**Bosch Compress 6800i AW mit Außeneinheit AW 7 OR-S** (R290) mit ihren EN-14511-Punkten
A−7/W35 COP 2,36 (6,71 kW) · A2/W35 4,06 (2,87 kW) · A7/W35 4,8 (2,85 kW) und SCOP 4,58 (35 °C) /
3,51 (55 °C) – zusammengetragen aus Händler- und Fachportal-Angaben des Bosch-Datenblatts (das
Original-PDF konnte nicht direkt geprüft werden). Unter „Datenblatt-Werte anpassen“ lassen sich die
Punkte ändern oder ergänzen (z. B. W55-Punkte); sie gelten dann auf allen Geräten.

* **Theorie für deine Bedingungen:** Jeder Datenblatt-Punkt sagt, welchen Anteil des idealen
  (Carnot-)COP die Maschine bei dieser Außentemperatur erreicht (Verflüssigung 4 K über dem
  Vorlauf, Verdampfung 8 K unter der Luft). Zwischen den Punkten linear, außerhalb gleich. Für jede
  Messung (alle 5 Minuten) wird damit der COP bei genau der gemessenen Außen- und
  Vorlauftemperatur berechnet – Warmwasser mit 50–55 °C Vorlauf bekommt also auch in der Theorie
  einen niedrigeren COP als Heizen mit 30 °C.
* **Praxis:** erzeugte Wärme ÷ Strom aus den Zählern der Wärmepumpe (HomeCom: Verdichter +
  Heizstab, `outputProduced`). Keine geeichten Zähler; die Wärme berechnet die WP selbst. Grobe
  Zähler (1-kWh-Schritte) gleichen sich über Tage aus, einzelne Tage schwanken.
* **Aufteilung:** Heizen und Warmwasser getrennt, Heizen je Außentemperatur (3-K-Stufen), pro Tag
  (ab 46 Tagen Zeitraum pro Monat).
* **Wohin der Mehrverbrauch geht:** Strom im Stillstand (Standby, Frostschutz), der Heizstab (seine
  Wärme hätte die WP mit dem Datenblatt-COP erzeugt) und der Rest (Abtauen, Takten, Teillast,
  Umwälzpumpen, Messgenauigkeit). Den Heizstab-Zähler schreibt die Bridge ab v210 je Abfrage mit
  (`hp_samples.eheater_kwh`); vorher steckt er im Rest.
* **Zum Einordnen:** der SCOP ist ein Normwert (mittleres Klima, nur Heizen, ohne Warmwasser und
  Stillstand); Feldtests des Fraunhofer ISE an Luft-Wärmepumpen im Bestand: Ø JAZ 3,1
  („WPsmart im Bestand“) bzw. 3,4, Spanne 2,6–4,9 („WP-QS im Bestand“).

**Warmwasser-Vorlauf:** Bei der CS6800i sitzt der Vorlauffühler, den HomeCom meldet, im Heizkreis – während der
Speicher lädt, zeigt er nur die ruhende Heizleitung (~30 °C). Durch den **Rücklauffühler** strömt dann das Heizwasser,
das aus der Wendel im Speicher zurückkommt (beobachtet: ~55 °C). Die App nimmt beim Warmwasser deshalb
**Rücklauf + 5 K** als Vorlauf, wenn der Rücklauf deutlich wärmer ist als der gemeldete Vorlauf; sonst
**Speichertemperatur + 6 K** (ohne beides: 50 °C). Der Wert ist mit * markiert.

### COP jetzt – neben Datenblatt und Praxis (ab v255)

In der Live-Karte (**Wärme → 🔥 Heizung**) steht hinter **Wirkungsgrad jetzt (COP)**, was die Maschine laut Datenblatt
bei **genau dieser** Außen- und Vorlauftemperatur schafft und was in der Praxis üblich ist – mit einer kleinen Skala
(Dreieck = jetzt, Punkt = letzte Stunde, Raute = Datenblatt, grünes Band = Praxis):

* **Datenblatt:** dasselbe Modell wie oben (Carnot-Anteil der EN-14511-Punkte, anpassbar in der Arbeitszahl-Karte) für
  die aktuelle Außentemperatur und den aktuellen Vorlauf; beim Warmwasser der geschätzte Vorlauf zum Speicher (*,
  siehe „Warmwasser-Vorlauf“).
* **In der Praxis üblich: 70–85 %** des Datenblattwerts – ein **Faustwert** (derselbe wie im Anlagen-Check), keine
  Norm: Der Prüfstand misst Dauerlauf bei festen Temperaturen, im Alltag kommen Anlauf, Takten, Abtauen, Pumpen und
  Leitungsverluste dazu.
* **Einordnung:** ab 110 % „über dem Datenblatt“ (kommt bei kurzen Messfenstern vor – Zählerschritte, Wärme aus dem
  Estrich), ab 85 % „sehr gut“, ab 70 % „gut, üblich“, ab 60 % „eher schwach“, darunter „deutlich darunter“ (kurz
  normal beim Anlauf oder Abtauen, dauerhaft ein Fall für den Anlagen-Check).
* **Jetzt** ist der 5-Minuten-Wert der letzten Abfrage und springt mit den Zählerschritten. **Letzte Stunde** rechnet die
  Zähler über die letzte Stunde – nur wenn sie lückenlos ist (mindestens 45 Minuten Daten, keine Lücke über 15 Minuten,
  letzter Wert höchstens 20 Minuten alt), die Wärmepumpe mindestens 80 % der Zeit lief, dabei nur heizte oder nur
  Warmwasser machte und die Zählerauflösung höchstens ±20 % Unsicherheit ergibt. Der Rat unter den Werten richtet
  sich nach diesem ruhigeren Wert.
* Bei −3 bis +6 °C außen taut die Außeneinheit regelmäßig ab – einzelne Werte fallen dann niedriger aus.
* Neben der **Jahresarbeitszahl** steht der Feldtest des Fraunhofer ISE „WP-QS im Bestand“ (49 Luft-Wärmepumpen in
  Bestandsgebäuden, Ø 3,4, Spanne 2,6–4,9): unter 2,6 „unter der Feldtest-Spanne“, bis 3,0 „im unteren Bereich“, bis
  3,8 „im üblichen Bereich“, darüber „besser als die meisten“.

### Verbesserungs-Check

Karte **🔧 Verbesserungen ↔ 🩺 Anlagen-Check** (ab v246 eine Karte mit zwei Ansichten), erste Ansicht: was einzelne Stellschrauben mit deinen Messwerten bringen
würden, sortiert nach Wirkung –

* **Vorlauf beim Heizen** 2 bzw. 4 K tiefer (Datenblatt-Modell auf die gemessene Heizwärme),
* **Warmwasser** 2 bzw. 4 K kühler und **mittags** statt bei der Außentemperatur, bei der es heute lädt,
* **Heizstab** vermeiden (gemessen ab v210, vorher der Anteil seit Inbetriebnahme; mit Aufteilung Heizen/Warmwasser),
* **Raumtemperatur** 1 K runter (Faustwert 6 % Heizwärme), ab Ø 22 °C,
* Hinweise ohne Euro-Wert: **Heizen bei ≥ 15 °C** außen (Heizgrenze), **Verdichter-Starts** (Gerätezähler, ab v211
  je Abfrage gespeichert) und **Stillstand** über 30 W.

Mit einem HomeCom-Jahresimport stehen kWh und € pro Jahr da, sonst pro Monat beim Wetter des Zeitraums (Preis aus
dem Setup). Schätzungen, nicht einfach addierbar.

### Anlagen-Check (Troubleshooting)

Zweite Ansicht derselben Karte, **🩺 Anlagen-Check** – was die Messwerte über **Einbau und Einstellung** verraten. Die App sieht
Symptome, keine Rohre; jede Auffälligkeit nennt deshalb typische Ursachen, getrennt nach ⚙️ **Einstellung**
(Regler/Fachmann-Menü) und 🔧 **Einbau/Mechanik** (Fachbetrieb).

* **Sind ~75 % okay?** Einordnung des Abstands zum Datenblatt (Prüfstand nach EN 14511: Dauerlauf, feste
  Temperaturen – im Alltag sind 15–30 % Abstand normal, Faustwert), getrennt nach Heizen/Warmwasser, nach
  Außentemperatur (gleichmäßig = allgemeine Verluste; Einbruch in der Kälte = Abtauen/Heizstab/Leistungsgrenze;
  schwächer bei milder Luft = Takten), Aufteilung des Mehrverbrauchs (Stillstand, Heizstab, Rest) und Vergleich
  mit den Feldtests des Fraunhofer ISE (Luft-WP im Bestand: Jahresmittel 3,1 bzw. 3,4).
* **Reichen die 7 kW?** Heizlast über der Außentemperatur: gemessen (ein Punkt je Tag), dein **Gebäudemodell**
  aus den U-Werten („🏗️ Theorie vs. Praxis“) und die **angenommene** Maximalleistung der Außeneinheit
  (Datenblattpunkt A−7/W35 6,71 kW, −2 %/K kälter, −1 %/K je Kelvin Vorlauf über 35 °C – keine Bosch-Kurve).
  Daraus der **Bivalenzpunkt** (darunter braucht es den Heizstab), auch mit der täglichen Warmwasser-Ladezeit
  und mit einem Nacht-Leisemodus (−50 %). Der **Heizstab** nach Außentemperatur: läuft er dort, wo die WP allein
  reichen müsste, ist es eine Einstellung, keine zu kleine WP. Dazu der größte Einzelverlust des Gebäudemodells
  und was seine Dämmung an Heizlast, Bivalenzpunkt und Vorlauf (Fußbodenheizung, Exponent 1,1) bringt.
* **Und nach Norm?** (ab v215) Dieselbe Frage mit den Annahmen der Auslegung statt „wie du lebst“:
  Norm-Innentemperaturen 20 °C (Wohn-/Schlafräume, Küche), 24 °C Bad, 15 °C beheizte Flure/Treppen
  (DIN EN 12831 Beiblatt 1, heute DIN/TS 12831-1; flächengewichtet über die Räume im Verteiler-Layout),
  **keine** Wärmegewinne durch Sonne, Personen und Geräte, Wärmebrücken-Pauschale 0,10 W/m²K, Lüftung wie
  im Gebäudemodell. Der nötige Vorlauf folgt der gemessenen Heizkurve, umgerechnet auf Norm-Raumtemperatur
  und -Last. Ohne Heizstab (monovalent) bräuchte die WP nach VDI 4645
  (Heizlast × 24 h + Warmwasser kWh/Tag) ÷ (24 h − Sperrzeit). Für den üblichen Betrieb mit Heizstab
  (monoenergetisch) zählt der Bivalenzpunkt – angestrebt werden −5 °C oder kälter. Die Heizlast-Linie läuft
  dafür von der Norm-Heizlast bis 0 bei 15 °C Heizgrenze (übliche Planungsannahme; zum Vergleich auch ganz
  ohne Gewinne). Mit den Tagesmitteln des letzten Jahres (CSV/Live) schätzt die Karte für beide Fälle den
  Anteil des Heizstabs an der Heizwärme. **Normaußentemperatur** (je Postleitzahl, eine Nachkommastelle)
  und **EVU-Sperrzeit** lassen sich direkt in der Karte eintragen; die Normaußentemperatur gilt auch im Abgleich.
  Ersetzt keine Heizlastberechnung durch den Fachbetrieb.
* **Automatische Prüfungen:** Heizkurve/Vorlauf, Spreizung, Durchfluss, Außenfühler gegen den Wetterdienst
  (Standort aus dem PV-Tab), Abtauen (aus dem Leistungsverlauf geschätzt), Abstand nach Außentemperatur,
  Heizstab, Warmwasser, Takten, Heizen bei milder Luft, Raumtemperatur, Stillstand.
* **Vor Ort nachsehen:** 14 Punkte zum Abhaken (✓ passt / ⚠ auffällig, gilt auf allen Geräten) – Aufstellung
  und Abstände der Außeneinheit, Lamellen, Fundament/Kondensat, Dämmung der Leitungen außen und innen,
  Leitungslänge/Rohrdurchmesser, Schmutzfänger/Entlüftung/Druck, Puffer/Weiche, Raumregler/Abgleich,
  Warmwasserspeicher, Außenfühler, Reglereinstellungen, Leisemodus, Wartung/Fehlerspeicher. Punkte, zu denen
  eine automatische Prüfung passt, sind markiert. Exakte Werte (Mindestabstände, Rohrdimensionen,
  Mindestdurchfluss) stehen im Bosch-EinbauCheck und in der Installationsanleitung.

**Heizlast-Kennlinie (ab v214):** ein Punkt je Tag – mittlere **Heizwärme** über der mittleren
Außentemperatur, aus dem HomeCom-CSV (Stunden je Tag summiert, sonst Tageszeilen) und aus den Live-Zählern
(Tage mit ≥ 80 % Abdeckung). Vorher rechnete der CSV-Zweig mit dem **Heizstrom** statt der Wärme – die
Heizlast kam etwa um den Faktor COP zu niedrig heraus (auch im Reiter Abgleich). Ein neuer Import speichert
die erzeugte Heizwärme direkt; ältere Importe teilen die Gesamtwärme nach den Stromanteilen auf. Im Abgleich
bekommen Räume ohne Auskühl-Messung (τ) jetzt ihren Anteil an der gemessenen Gesamtlast nach Fläche.

### Strom & Wärme nach Außentemperatur

Tab **Wärme → 📈 Heizkurve**, Karte **🌡️ Strom & Wärme nach Außentemperatur** (unter der Heizkurve). Ein Punkt je Tag: waagerecht die mittlere Außentemperatur des Tages (Fühler der Wärmepumpe;
wie bei der Heizkurve links warm, rechts kalt), senkrecht der **verbrauchte Strom** (rot, linke Achse) und die
**erzeugte Wärme** (gelb, rechte Achse) – Heizen und Warmwasser zusammen. Gestrichelt die Trendlinien über die
Heiztage unter 16 °C. Darunter: wie viel Strom und Wärme ein Grad kälter je Tag mehr bedeutet, was ein Tag mit
0 °C braucht (ist 0 °C noch nicht gemessen, als „geschätzt“ markiert) und die Arbeitszahl über die gezeigten Tage.
Zeitraum 90 Tage, 1 Jahr oder 2 Jahre; Strom, Wärme und Trendlinien einzeln ausblendbar; Tippen auf einen Punkt
zeigt den Tag.

Die Tage kommen aus den eigenen Zählerständen der Bridge (nur Tage, die zu mindestens 80 % gemessen sind) und –
für Tage, die die Bridge nicht gesehen hat – aus dem HomeCom-Import (Stunden- oder Tageswerte mit
Außentemperatur). Der laufende Tag fehlt, weil er noch nicht fertig ist. Endpunkt: `GET /api/heatpump/tempdays?days=90|365|730`.

### Gebäude-Einordnung: „Real je m²“ und Abgleich mit der Bosch-App

Tab **Wärme → 📈 Heizkurve**, Gebäude-Karte → Ansicht **Einordnung** (Skala in kWh/m²·a).

* **Heizwärme gemessen / Heizstrom gemessen (ab v238):** zuerst aus den **Monatswerten von HomeCom** – nur Heizen,
  ohne Warmwasser (siehe „Direkt aus HomeCom“ unten). Genommen werden die letzten 12 Monate (der laufende
  Monat anteilig), hochgerechnet mit den üblichen Gradtagzahl-Anteilen je
  Monat (Promille eines Heizjahres: Jan 170, Feb 150, Mär 130, Apr 80, Mai 40, Jun–Aug je 13,3, Sep 30, Okt 80,
  Nov 120, Dez 160 – die Tabelle der Heizkostenabrechnung bei Ablesung mitten im Jahr): Heizwärme der Monate ÷
  ihr Anteil = ein durchschnittliches Heizjahr, geteilt durch die beheizte Fläche. Heizstrom genauso;
  Warmwasser-Strom läuft das ganze Jahr (je Tag × 365) und zählt nur beim Haushaltsstrom. Erst ab einem Viertel
  eines Heizjahres (250 ‰); fehlen Dezember bis Februar, steht das dabei. Mit HomeCom-Werten ist der
  Zählerstands-Gegencheck darunter eingeklappt.
* **Ersatz ohne HomeCom-Monatswerte (ab v236, ab v238 strenger):** nur aus gemessenen Tagen – kein Gebäudemodell
  darin. Je Tag der letzten 12 Monate (Bridge-Zähler, sonst HomeCom-Import) Wärme
  bzw. Strom der Wärmepumpe gegen die **Heizgradtage** dieses Tages (G20/15: an Tagen unter 15 °C die
  Differenz 20 °C − mittlere Außentemperatur): *je Tag = Sockel (Warmwasser, Bereitschaft) + k × Heizgradtage*.
  Aufs Jahr: k × die Heizgradtage des Gebäudemodells (Standard 3.500 Kd/a) – wetterbereinigt auf dasselbe
  Klima wie der Modellwert (weißer Marker); Warmwasser zählt bei der Heizwärme je m² nicht mit. Tage, die die
  Bridge nur zu 80–99 % gesehen hat, werden auf den ganzen Tag hochgerechnet. Sind kaum warme Tage dabei
  (weniger als 7 Tage mit höchstens 2 Heizgradtagen), kommt der Sockel aus dem Warmwasser des Gebäudemodells.
  Angezeigt wird ab 30 gemessenen Tagen und 30 % der Heizgradtage eines Jahres (ab v238; vorher 250 Heizgradtage –
  mit nur 12 % eines Jahres kam an einem echten Haus 38 % zu viel heraus); vorher sagt die Karte, wie viel noch fehlt.
  Bis v235 war „gemessen“ eine grobe Hochrechnung (Tagesschnitt × 365 bzw. Jahreswerte, die für nicht
  gemessene Wintermonate das Gebäudemodell einsetzten) – im Herbst und Winter meist zu hoch.
* **🔁 Abgleich mit der Bosch-App:** je Kalenderjahr (das laufende bis heute und das Vorjahr) Strom, Wärme,
  Arbeitszahl und Heizstab-Anteil – dieselben Lebenszähler, die die Bosch-App unter **Energiemonitoring →
  Effizienz** je Jahr zeigt (`emon/totalConsumption`: Kompressor + Heizstab, erzeugte Wärme). Die Bridge
  liest den Zählerstand am 1. Januar (zwischen den Abfragen davor und danach gerechnet) und den letzten –
  genau, auch über Abfrage-Lücken hinweg. Hat die Bridge erst im Lauf des Jahres angefangen, kommen die ganzen
  Tage davor aus dem HomeCom-Import; sonst steht dabei, wie viel des Jahres erfasst ist. Die Arbeitszahl steht
  nur da, wenn Strom und Wärme denselben Zeitraum abdecken; den Heizstab gibt es nur aus den Zählerständen
  (der CSV-Export hat ihn nicht). Die Bosch-App rundet die Arbeitszahl auf eine Stelle. Endpunkt:
  `GET /api/heatpump/years`.
* **Direkt aus HomeCom (ab v237):** Darüber fragt die Bridge HomeCom selbst nach den Jahreswerten – fürs
  laufende Jahr (bis heute) und das Vorjahr, aufgeteilt in **Heizen**, **Warmwasser** (und Kühlen, falls genutzt)
  und **Gesamt**: Strom (Kompressor + Heizstab), erzeugte Wärme, Arbeitszahl, Heizstab-Anteil und beim Heizen die
  Wärme je m² (bis heute, nicht wetterbereinigt). Das sind dieselben Werte wie unter „Energiemonitoring →
  Effizienz“ in der Bosch-App. **Bosch dokumentiert diese Abfrage nicht**; die Wege stammen aus
  Community-Projekten (homecom_alt, bosch-homecom-hass, buderus) und können sich ändern. Die Bridge probiert:
  1. die Aufzeichnung je Zweck und Größe mit Jahreszeitraum
     (`/resource/recordings/heatSources/emon/{total|ch|dhw}/{compressor|eheater|outputProduced}?interval=JJJJ`),
     ohne und nach einem HTTP 406 mit `Accept`-Kopf;
  2. die EMON3-Abfrage der neueren Bosch-App
     (`/resource/recordings/heatSources/emon/{total|ch|dhw}?query=all&sampleRate=P1M&startDate=…&endDate=…`)
     mit drei Datumsschreibweisen.

  Der Weg, der klappt, wird gemerkt und beim nächsten Mal zuerst genommen. Gefragt wird im Hintergrund alle 6
  Stunden (nach einem Fehlschlag alle 2 Stunden); ein Jahr, das mehr als zwei Tage vorbei war, wird nicht mehr neu
  gefragt. Zur Kontrolle liest die Bridge die Zähler je Zweck seit Inbetriebnahme
  (`/resource/heatSources/emon/{total|ch|dhw|cooling}Consumption`): Ist ein Jahreswert größer als der Zähler seit
  Inbetriebnahme (falsche Einheit o. ä.), wird er nicht angezeigt; passen Heizen + Warmwasser nicht zur Summe,
  steht ein Hinweis dabei. Liefert HomeCom nichts, zeigt die Karte, welche Wege mit welchem HTTP-Status
  geantwortet haben, und bietet „Erneut abfragen“ an (`GET /api/heatpump/years?refresh=1`, höchstens einmal pro
  Minute). Die Rohantworten aller bekannten Pfade zeigt `GET /api/homecom/probe`.

### Monatsbilanz (ab v239)

Tab **Wärme → 📊 Effizienz**, Karte **Monatsbilanz**: die Monate **Januar bis Dezember** des gewählten Jahres
(Jahresknöpfe oben, sobald es für mehr als ein Jahr Werte gibt). Mit den Knöpfen darunter blendest du Reihen ein
und aus (wird gemerkt; Standard wie bisher Strom + Wärme):

* als **Balken (kWh):** Strom, Wärme, Strom und Wärme fürs **Heizen** und fürs **Warmwasser**, Heizstab,
  Solarstrom für die Wärmepumpe (mit Wechselrichter);
* in **kleinen Diagrammen mit eigener Achse:** Arbeitszahl (gesamt, Heizen, Warmwasser), **Außen-** und
  **Vorlauftemperatur** (Monatsmittel), Heizgradtage (G20/15) und Stromkosten (Strom × Strompreis).

Tippen auf einen Monat zeigt alle Werte dieses Monats, „Tabelle mit allen Werten“ alle Zahlen samt Jahreszeile
(Arbeitszahl des Jahres = Jahreswärme ÷ Jahresstrom, Temperaturen als Mittel der Monate). Der laufende Monat
ist heller (bis heute). Quellen: die Monatswerte aus HomeCom (Heizen und Warmwasser getrennt), für Monate ohne
sie die Zählerstände der Bridge (nur gesamt). Außen- und Vorlauftemperatur sind Monatsmittel aus den
HomeCom-Aufzeichnungen (`/resource/recordings/system/sensors/temperatures/outdoor_t1` und
`/resource/recordings/heatSources/actualSupplyTemperature`, je `?interval=JJJJ`, Mittel = y ÷ c; unplausible
Werte fallen weg), sonst die Tagesmittel der Bridge; Heizgradtage aus den Tagesmitteln, „≈“ = aus dem
Monatsmittel geschätzt.

### Verbrauchsausweis – nachgerechnet (ab v239)

Gebäude-Karte → Ansicht **Ausweis** (**📄 Verbrauchsausweis – nachgerechnet**) – so, wie ein
Energieverbrauchsausweis für Wohngebäude rechnet (§ 82 GEG, seit 29.07.2026 Gebäudemodernisierungsgesetz;
für Energieausweise von Wohngebäuden gilt bis zur späteren Umstellung das bisherige Recht, die Skala A+ bis H
bleibt):

* **Endenergie** = Strom der Wärmepumpe für Heizung + Warmwasser über die **letzten 12 vollen Monate**
  (HomeCom, Heizen und Warmwasser getrennt); der Heizanteil wird mit dem **Klimafaktor des DWD** multipliziert
  (für Postleitzahl und Zeitraum kostenlos auf dwd.de unter „Klimafaktoren“; leer = nicht bereinigt).
* **Gebäudenutzfläche A<sub>N</sub>** = Wohnfläche × 1,2, beim Ein-/Zweifamilienhaus mit beheiztem Keller × 1,35
  (Wohnfläche vorbelegt aus dem Gebäudemodell, änderbar).
* **Kennwert** = Endenergie ÷ A<sub>N</sub> → **Effizienzklasse** nach GEG Anlage 10: A+ ≤ 30, A ≤ 50, B ≤ 75,
  C ≤ 100, D ≤ 130, E ≤ 160, F ≤ 200, G ≤ 250, H > 250 kWh/(m²·a); **Primärenergie** × 1,8 (Netzstrom, Anlage 4).
* Dasselbe mit der **erzeugten Wärme**: Wärme ÷ A<sub>N</sub>. Eine **Gas-Brennwertheizung** bräuchte für dieselbe
  Wärme etwa ÷ 0,9 (Jahresnutzungsgrad 90 %), Primärenergie × 1,1 – beide stehen auf der Skala.
* Warmwasser ist gemessen; die Pauschale von 20 kWh/(m²·a) gilt nur bei unbekanntem dezentralem Warmwasser.
* **Fehlende Monate:** Nur Monate ganz ohne HomeCom-Werte werden geschätzt – Heizen mit den üblichen
  Gradtagzahl-Anteilen des Monats aus den gemessenen Monaten, Warmwasser mit deren Tagesdurchschnitt. Alle
  anderen Monate zählen mit ihren echten Werten.
* **Transparent:** Rechenweg Schritt für Schritt (jede Zahl mit Formel) und eine Monatstabelle; geschätzte Werte
  kursiv mit „≈“.
* **Unterschiede zum echten Ausweis:** Der braucht 36 Monate (drei Abrechnungsjahre, die letzte Abrechnung höchstens
  18 Monate alt) und Abrechnungen statt der Messwerte der Wärmepumpe; der Gasvergleich ist eine Schätzung.

### 🔥 Wärmepumpe oder Gas? – nur Betriebskosten (ab v275)

Gebäude-Karte → Ansicht **WP vs. Gas**. Die Karte beantwortet, ob die Wärmepumpe im Betrieb
die günstigere Wahl war. Sie nimmt dieselbe **Wärme der letzten 12 Monate** (HomeCom, Heizen
und Warmwasser, mit denselben Monaten und Schätzungen wie der Verbrauchsausweis) und rechnet
sie zweimal:

| | Wärmepumpe | Gasheizung |
|---|---|---|
| Energie | ihr Strom (inkl. Heizstab) × Strompreis bzw. WP-Tarif; der Anteil, der laut Fronius von der PV kam, × Einspeisevergütung (die dir dafür entgangen ist) | Wärme ÷ 90 % (Jahresnutzungsgrad Brennwertkessel) × Gaspreis |
| Grundpreis | nur mit eigenem WP-Zähler (WP-Tarif: Grundpreis + Zähler) | Gas-Grundpreis (Standard 150 €/Jahr) |
| Wartung | Standard 120 €/Jahr | Wartung + Schornsteinfeger, Standard 250 €/Jahr |

Angezeigt werden das Urteil („… günstiger/teurer“), zwei gestapelte Balken, eine Tabelle mit
jeder Zahl und der **Gleichstand-Gaspreis**: der Gaspreis, bei dem beide gleich viel gekostet
hätten. Dazu kommt, was ein Cent mehr für Gas bzw. Strom im Jahr ausmacht. Unter
„Annahmen ändern“ lassen sich Gaspreis (Standard 13 ct/kWh brutto), Grundpreis und Wartung
anpassen.

Zur Einordnung, Stand Dezember 2026:
- Gas für Neukunden kostet rund 13–15 ct/kWh, Bestandskunden zahlen um 12 ct
  ([Verivox](https://www.verivox.de/gas/gaspreisentwicklung/),
  [Finanztip](https://www.finanztip.de/gaspreisvergleich/gaspreis-gaskosten/),
  [vergleich.de](https://www.vergleich.de/gaspreise.html)).
- Der CO₂-Preis bleibt 2027 im Korridor 55–65 €/t, das sind etwa 1,2–1,6 ct/kWh Gas. Ab 2028
  bildet er sich im EU-Emissionshandel ETS2 am Markt
  ([Bundestag](https://www.bundestag.de/dokumente/textarchiv/2026/kw39-de-brennstoffemissionshandelsgesetz-1211312)).

**Nicht drin:** Anschaffung, Förderung, Gasanschluss und Lebensdauer. Es ist eine reine
Betriebskosten-Schätzung, ohne Gewähr.

#### 📜 Echter Vergleich mit den Gasabrechnungen des Vorbesitzers (ab v276)

Wer die Abrechnungen aus der Zeit vor dem Kauf hat, trägt in derselben Karte den
**Jahresverbrauch** ein, auch mehrere Jahre mit „/“ getrennt. Optional kommen dazu der letzte
Rechnungsbetrag, der Nutzungsgrad des alten Kessels (Standard 85 %), die Personen damals und
heute sowie das Warmwasser je Person (Standard 700 kWh Wärme/Jahr).

- **Vorher:** Gas × Nutzungsgrad = Wärme, minus geschätztes Warmwasser = Heizwärme.
- **Heute:** gemessene Heizwärme und gemessenes Warmwasser (HomeCom). Die Veränderung der
  Heizwärme zeigt die Wirkung von Dämmung, Fenstern und Tür, ist aber auch von
  Gewohnheiten und vom Wetter der Jahre beeinflusst.
- **Drei Stufen**, jeweils mit eurer Familie (euer Warmwasser) und heutigen Preisen:
  1. Haus wie vorher, Gas (alter Kessel)
  2. gedämmt, Gas (neuer Brennwertkessel)
  3. gedämmt, Wärmepumpe (gemessen)

  Daraus ergibt sich, was die Sanierung und was die Wärmepumpe spart.
- Mit Rechnungsbetrag zeigt die Karte außerdem den damaligen Gaspreis „alles inklusive“ in
  ct/kWh.

Die Werte liegen nur in der App und auf der eigenen Bridge, nicht im Repo. Wetterbereinigt
ist der Vergleich nicht.

## Warmwasser-Speicher & Legionellen

Tab **Wärme → 🚿 Warmwasser**, Karte **🛁 Warmwasser-Speicher** (darunter, umgezogen aus
„Abgleich“: **Warmwasser kostet Komfort**). Grundlage: Bei jeder Abfrage der Wärmepumpe
(Standard alle 5 Minuten) schreibt die Bridge die **Speichertemperatur** (`dhwCircuits/dhw1/actualTemp`),
den **Sollwert** (`currentSetpoint`) und den **Betrieb** (`heatSources/actualHeatDemand`:
Heizen/Warmwasser) mit. Alles ist am **Speicherfühler** gemessen – oben im Speicher ist es etwas
wärmer, unten am Kaltwasser-Eintritt kälter.

* **Ladungen:** jede Warmwasser-Ladung mit Temperatur am Start (= tatsächliche
  Einschalttemperatur) und am Ende, Dauer und Heizpause. Wird eine Ladung unterbrochen
  (z. B. maximale Ladezeit erreicht, die Heizung kommt kurz dran) und geht innerhalb von
  90 Minuten weiter, zählt sie als **eine** – so werden die „3-Stunden-Programme“ sichtbar.
  Lange Ladungen bekommen ihre Gründe dazu: *unterbrochen*, *währenddessen gezapft*,
  *kalt draußen*, *die letzten 2 °C dauerten lange*, *Soll nicht erreicht*, *langer Anlauf*.
* **Minuten pro Grad:** wie viel Zeit jedes Grad beim Aufheizen kostet (der erste
  Anstieg einer Ladung zählt zur Anlaufzeit). Je heißer der Speicher, desto langsamer –
  daran sieht man, was die letzten Grad bis zum Soll kosten.
* **Entladen:** wie lange ein voller Speicher hält, der **Ruheverlust** (langsames Fallen
  ohne Zapfen; über ~0,8 °C/h deutet auf eine dauernd laufende Zirkulation oder schlechte
  Dämmung) und die **Zapfungen** (Fühler fällt schneller als 3 °C/h) nach Uhrzeit.
* **Legionellen:** höchster Wert, Stunden pro Tag unter 45 °C bzw. 50 °C, und ob eine
  Aufheizung auf **60 °C** (thermische Desinfektion) vorkam (Fühler ≥ 59 °C oder Soll ≥ 60 °C).
* **Was wäre wenn:** andere Start-/Stopptemperaturen, gerechnet mit den gemessenen
  Minuten je Grad und den Grad, die der Speicher am Tag verliert (Ladungen/Tag =
  Grad pro Tag ÷ Schaltdifferenz; das Modell wird so skaliert, dass die heutige
  Einstellung die gemessene Dauer trifft). Eine **Schätzung**: kleinere Schaltdifferenz =
  kürzere, dafür häufigere Ladungen; die Warmwasser-Zeit pro Tag bleibt etwa gleich.

**Zur Einordnung:** Legionellen vermehren sich vor allem zwischen 25 und 45 °C, ab etwa
50 °C kaum noch; bei 55 °C sterben sie langsam ab (Stunden), bei 60 °C in Minuten. Das
DVGW-Arbeitsblatt W 551 empfiehlt für Ein- und Zweifamilienhäuser 60 °C am Speicher und, ihn
nie dauerhaft unter 50 °C zu betreiben; eine Prüfpflicht gibt es im selbst genutzten
Einfamilienhaus nicht. Mit Wärmepumpe üblich: im Alltag 50–55 °C und 1× pro Woche 60 °C.
Start-/Stopptemperatur (bzw. Schaltdifferenz), maximale Ladezeit und thermische Desinfektion
stehen bei Bosch meist im Fachmann-Menü des Reglers.

## Technischer Hintergrund

* Login: SingleKey ID OAuth 2.0 (Authorization Code + PKCE),
  `https://singlekey-id.com/auth/connect/token`. Die Bridge speichert den
  **Refresh-Token** und erneuert den Access-Token selbstständig.
* Daten: `https://pointt-api.bosch-thermotechnology.com/pointt-api/api/v1/gateways/{id}/resource/...`
  – die **CS6800i AW** liefert die Energie über
  `heatSources/emon/totalConsumption` (Werte `compressor`, `eheater`,
  `outputProduced`), dazu `actualModulation`, `actualSupplyTemperature`,
  `numberOfStarts`, `workingTime/totalSystem`, `system/sensors/temperatures/outdoor_t1`.
  (Ältere Anlagen nutzen ggf. `hs1/actualPower` o. ä. – der `/api/homecom/probe`-
  Endpunkt zeigt, was deine Anlage kennt.)
* **Volumenstrom:** Bosch dokumentiert für die CS6800i keinen festen Pfad. Die
  Bridge durchsucht deshalb nach der ersten Abfrage (danach wöchentlich, oder per
  Knopf im Abgleich unter „Datenlage") die Bäume `heatSources`, `system` und
  `heatingCircuits` nach einem Wert in l/min, l/h oder m³/h und schreibt ihn bei
  jeder Abfrage mit (**gelesen**). Grenz-/Sollwerte (z. B. `max…`) werden nicht
  als Messwert genommen. Meldet die Anlage keinen, wird er **abgeleitet**:
  l/min = Wärmeleistung ÷ (1,163 Wh/(l·K) × Spreizung × 60), je 15–90 min
  Heizbetrieb mit laufendem Verdichter, Abschnitt für Abschnitt (Abtauung und
  Pausen zählen weder bei Wärme noch Zeit); bei einem groben Wärmezähler (z. B.
  1-kWh-Schritte) werden viele Läufe zusammengerechnet. Der Wert gilt für das
  Wasser durch die Wärmepumpe – mit Pufferspeicher oder hydraulischer Weiche
  fließt in den Heizkreisen eine andere Menge. Ergebnis: `/api/heatpump/flow`.
* **Login-Helfer (Mac):** `POST /api/homecom/catch` mit `{"code": "<Rücksprung-Adresse>"}` → Text `OK|…` oder
  `FEHLER|…`; `GET /api/homecom/helper` → wann der Helfer zuletzt die Bridge erreicht hat. Anmelde-Infos
  (seit wann, Erneuerungen, Ende und Grund, frühere Dauern) stehen in `/api/health` unter `homecom_login`.
* **Heizkurve für die Zieltemperatur:** `/api/heating/curve-target?target=21.5&design=-12` (beide optional; ohne
  `target` die Raumziele aus dem Abgleich, ohne `design` die Normaußentemperatur aus dem Verteiler-Plan).
* **Heizkurve – Momentaufnahme:** `/api/heating/curve-snap?days=1&end=2026-12-09` (`days` 1, 3, 7, 14 oder 365;
  `end` = letzter Tag, ohne = heute). Antwort: `points` `[außen, Vorlauf, ts, Anzahl, CSV?]`, `agg`
  (`raw`/`quarter`/`hour`/`day`), `line` `[°C, typischer Vorlauf, Gewicht]`, `stats`, `prev` (Zeitraum davor mit
  `cmp.dk` = Unterschied bei gleicher Außentemperatur), `first_day`. Zwischengespeichert: heute 60 s, Vergangenes 30 min.
* **Arbeitszahl Datenblatt vs. Praxis:** `/api/heatpump/coptheory?days=30&pts=-7:35:2.36,2:35:4.06,7:35:4.8`
  (Punkte: Außen:Vorlauf:COP; ohne `pts` die 6800i AW 7 OR-S).
* **COP jetzt im Vergleich:** `/api/heatpump/analytics` liefert unter `live` zusätzlich `cop_flow_c` und
  `cop_flow_src` (Vorlauf fürs Datenblatt; beim Warmwasser `ret` = Rücklauf + 5 K, `tank` = Speicher + 6 K, `fixed` =
  50 °C), `dhw_c` (Speicher) und `cop_recent` = `{cop, min, elec_kwh, heat_kwh, mode, run_share, outdoor_c, flow_c,
  flow_est, unc}` für die letzte Stunde (`null`, wenn sie nicht lückenlos ist). Das Datenblatt-Modell rechnet die App
  selbst (gleiche Formel wie die Bridge).
* **Warmwasser-Speicher:** `/api/heatpump/dhwtank?days=14` (Ladungen, Minuten je Grad,
  Entladen, Sollwerte, Legionellen-Kennzahlen, Szenarien) aus `dhw_log` + `hp_samples`.
* **Anlagen-Check:** `/api/heatpump/checkup?days=30&design=-12&lat=…&lon=…` (Heizkurve, Heizlast-Kennlinie mit
  Tagespunkten, Leistungsannahme und Bivalenzpunkten, Heizstab nach Außentemperatur und Betriebsart,
  Warmwasser-Stunden, Spreizung, Durchfluss, Außenfühler gegen Wetterdienst, Abtauen, Raumtemperatur,
  Tagesmittel der Außentemperatur des letzten Jahres `tdays`).
* Umgesetzt in `bridge/homecom.py` – **ohne Zusatzpakete** (nur Standardbibliothek).
  Grundlage der Endpunkte: das Community-Projekt
  [`serbanb11/homecom_alt`](https://github.com/serbanb11/homecom_alt).

> Die Cloud-API ist inoffiziell/reverse-engineered und kann sich ändern.

### Bauphase entfernt (ab v277)

Bis v276 gab es ein einstellbares **Bauphasen-Ende** (Setup → Wärmepumpe), eine **Bauphase-Dämpfung** in der
Hochrechnung und im Verbrauchsausweis den Schalter „Monate der Bauphase schätzen“. Mit dem ersten vollen Jahr
nach dem Einzug ist das nicht mehr nötig und wurde überall entfernt: Alle Auswertungen (Hochrechnung, Theorie vs.
Praxis, Strom & Wärme nach Außentemperatur, Gebäude-Einordnung, Verbrauchsausweis, WP vs. Gas) nehmen jetzt die
**echten Messwerte** aller Monate und Tage. Geschätzt wird nur noch, wo HomeCom für einen Monat gar keine Werte
hat. Alte Einstellungen (`bhe_bau_end`, `bhe_hp_damp`, `bhe_va_bau`) werden ignoriert.

Die Karte **WP vs. Gas** nennt den Zeitraum jetzt auch in der Tabelle und weist darauf hin, dass die Bosch-App
das Kalenderjahr zeigt, die Karte die letzten 12 vollen Monate – deshalb weichen die kWh ab, die Arbeitszahl kaum.

## 📋 Alle Daten: jede Zahl je Tag, Monat und Jahr (ab v290.4)

**Wärme → Alle Daten** zeigt alles, was die Wärmepumpe meldet, in vier Stufen: **Gesamt** (eine Zeile je Jahr), **Jahr** (je Monat),
**Monat** (je Tag) und **Tag** (je Stunde). Oben stehen die Summen und Mittelwerte des Zeitraums, darunter ein Diagramm mit wählbarem
Wert und die Tabelle. Mit ‹ › blätterst du, ein Tipp auf eine Tabellenzeile geht eine Stufe tiefer, „↑“ wieder hinauf.

| Gruppe | Werte |
|---|---|
| Energie & Kosten | Strom, Wärme, Arbeitszahl, Stromkosten (dein Preis), Solarstrom-Anteil (mit Wechselrichter) |
| Heizen & Warmwasser | Strom und Wärme je Zweck, Arbeitszahl je Zweck, Heizstab |
| Betrieb | Laufzeit, Starts, Laufzeit je Start, Abtauungen, Heizstab-Zeit, Modulation, höchste Leistung, Durchfluss |
| Temperaturen | außen (Mittel, min, max), Heizgradtage (20/15), Vorlauf, Rücklauf, Spreizung, Warmwasserspeicher |

**Woher die Zahlen kommen**

- **Energie:** aus den Zählerständen der Wärmepumpe, die die Bridge alle paar Minuten liest. Für die Zeit davor gilt der HomeCom-Import.
  Abgeschlossene Monate von diesem und dem letzten Jahr zeigen den Wert von HomeCom selbst (wie in der Bosch-App); weicht die Summe
  der Tage um mehr als 1 % ab, steht das darunter.
- **Laufzeit, Starts, Abtauungen:** nur aus der Zeit, in der die Bridge mitliest – der Import enthält sie nicht. Starts zählt die
  Wärmepumpe selbst; Abtauungen und Heizstab-Zeit leitet die Bridge aus Leistung und Wärme ab.
- **Lücken:** Lief die Bridge eine Weile nicht, verteilt sie den Verbrauch aus dem Zähler gleichmäßig auf die Lücke („ohne Zuordnung“).
  Für Laufzeit und Temperaturen bleibt „–“.
- **Mittelwerte:** Vorlauf, Rücklauf und Modulation zählen nur, solange der Verdichter läuft.

Fertige Tage rechnet die Bridge einmal aus und merkt sie sich (Tabelle `hp_day`); schon gespeicherte Messwerte werden beim ersten
Öffnen nachgerechnet. Schnittstelle: `GET /api/heatpump/overview?scale=day|month|year|all&at=2026-12`.

## „Erwartet“: der Strom eines normalen Jahres

„Erwartet“ (Wärme → Heizkurve → Monate), die Jahresprognose, der PV-Planer und der Tarifvergleich rechnen mit denselben
Monatswerten:

1. **Messung:** die letzten zwölf vollen Monate, je Monat aus der besten Quelle – HomeCom-Monatswert, sonst die
   Zählerstände der Bridge, sonst der CSV-Import.
2. **Heizen und Warmwasser trennen:** HomeCom liefert beides getrennt. Sonst gelten die zwei sparsamsten Sommermonate als
   Warmwasser-Verbrauch je Tag.
3. **Wetter:** Der Heizanteil wird mit den Heizgradtagen (20/15) des Monats auf das übliche Maß umgerechnet, höchstens
   −30 % / +40 %. Warmwasser bleibt unverändert.
4. **Lücken:** Nur Monate ohne Messung kommen aus dem Gebäudemodell.

Die Heizgradtage stammen aus dem Archiv von Open-Meteo (Tagesmittel der letzten zehn Jahre). Die Bridge fragt es im
Hintergrund höchstens alle 6 Stunden ab, normal alle 20 Tage, und schickt den Standort auf 0,1° gerundet (rund 10 km).
Ohne Standort (PV-Tab) oder ohne Internet gelten die Messwerte ohne Wetterkorrektur; der Text unter dem Diagramm sagt es.
