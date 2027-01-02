# Neue Versionen automatisch aufs iPhone: TestFlight

Ist TestFlight eingerichtet, baut GitHub nach jeder Änderung an der iPhone-App eine neue Version und gibt sie an Apple weiter.
Auf dem iPhone erscheint sie in der App „TestFlight“, mit „Automatische Updates“ sogar von selbst. Mac und Kabel brauchst du dafür nicht mehr.

**Voraussetzung:** das [Apple Developer Program](https://developer.apple.com/programs/) (kostenpflichtig, jährlich). Mit der kostenlosen
Apple-ID geht TestFlight nicht; dort bleibt es beim Weg über Xcode (`IPHONE.md`).

> Dieser Weg wurde noch nicht mit einem echten Entwicklerkonto durchlaufen. Klappt ein Schritt nicht, hilft das Protokoll unter
> GitHub → Actions → TestFlight.

## Einmal einrichten (etwa 20 Minuten)

1. **App anlegen:** [App Store Connect](https://appstoreconnect.apple.com) → Apps → ＋ → Neue App. Plattform iOS, Sprache Deutsch, ein freier Name.
   Als Bundle-ID brauchst du eine eigene, z. B. `de.meinhaus42.energie` (frei gewählt, sie lässt sich später nicht ändern); du legst sie vorher unter
   [Identifiers](https://developer.apple.com/account/resources/identifiers/list) an (App IDs → App → „Explicit“, keine Zusätze ankreuzen).
2. **Schlüssel erzeugen:** App Store Connect → Benutzer und Zugriff → Integrationen → App Store Connect API → ＋, Rolle **Admin**
   (nur damit darf GitHub die App signieren). Beim allerersten Mal steht dort erst „Zugriff anfordern“. Lade die `.p8`-Datei herunter – das geht nur einmal. Notiere Schlüssel-ID und Aussteller-ID.
3. **Bei GitHub eintragen:** Repository → Settings → Secrets and variables → Actions.

   | Reiter | Name | Inhalt |
   |---|---|---|
   | Secrets | `ASC_KEY_ID` | Schlüssel-ID |
   | Secrets | `ASC_ISSUER_ID` | Aussteller-ID (Issuer ID) |
   | Secrets | `ASC_KEY` | der ganze Text der `.p8`-Datei, samt „BEGIN“- und „END“-Zeile |
   | Secrets | `APPLE_TEAM_ID` | Team-ID (10 Zeichen, developer.apple.com → Membership) |
   | Secrets | `APP_ID` | deine Bundle-ID aus Schritt 1 |
   | Variables | `TESTFLIGHT` | `an` |

   Die Einträge dürfen direkt im Repository stehen („Repository secrets“ und „Repository variables“) oder in einem Environment namens
   `Claude`. Heißt deins anders, ändere den Namen in `.github/workflows/testflight.yml` (zwei Stellen).

   Schreib den Schlüssel **nirgendwo sonst** hin, auch nicht in einen Chat. GitHub zeigt Secrets nie wieder an und gibt sie nicht an Kopien (Forks) weiter.
4. **Tester:** App Store Connect → deine App → TestFlight → Interne Tests → ＋, dich selbst hinzufügen, „Automatisch verteilen“ einschalten.
5. **iPhone:** die App „TestFlight“ laden und die Einladung annehmen.

Ab der nächsten Änderung an der iPhone-App läuft es von selbst. Abschalten: die Variable `TESTFLIGHT` löschen.

## Gut zu wissen

- **Frage zur Verschlüsselung:** Beim ersten Build fragt App Store Connect, ob die App verschlüsselt. Das tut sie: Tailscale bringt seine eigene,
  übliche Verschlüsselung mit. Die Antwort musst du selbst geben. Sagt Apple danach, dass keine Unterlagen nötig sind, lege die Variable
  `EXPORT_FREI` mit dem Wert `ja` an – dann fragt Apple nicht bei jeder Version neu.
- **90 Tage:** So lange läuft eine TestFlight-Version. Danach brauchst du eine neue.
- **Andere Tester:** Für Menschen außerhalb deines Teams prüft Apple die App einmal kurz („Externe Tests“).
- **Neue App-Kennung, neue App:** Hast du die App bisher über Xcode mit einer anderen Bundle-ID installiert, liegen beide nebeneinander. Lösche die alte
  und melde dich in der neuen einmal bei Bridge und Tailscale an.
