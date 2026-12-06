#!/bin/bash
# Doppelklick richtet den Helfer "HomeCom-Login" ein (einmalig, nur am Mac).
#
# Warum: Nach der Bosch-Anmeldung leitet SingleKey ID auf eine App-Adresse um
# (com.bosch.tt.dashtt.pointt://app/login?code=...). Ein Browser zeigt sie nicht
# an – bisher musste man sie mit den Entwicklerwerkzeugen herauskopieren.
# Dieser Helfer ist eine winzige Mac-App, die genau diese Adresse annimmt und
# an die Bridge auf DIESEM Mac weitergibt. Kein Kopieren mehr.
#
# Danach am Mac: Energie-App im Browser oeffnen (z. B. http://localhost:8090)
# -> Setup -> Waermepumpe (HomeCom) -> "Login-Link oeffnen" -> anmelden ->
# den Browser die App "HomeCom-Login" oeffnen lassen ("Zulassen"). Fertig.
#
# Entfernen: ~/Applications/HomeCom-Login.app in den Papierkorb legen.
# Anderer Port als 8090: ./install-homecom-login-macos.command 8091
set -u
APP="$HOME/Applications/HomeCom-Login.app"
SCHEME="com.bosch.tt.dashtt.pointt"
BUNDLE_ID="de.bosch-smart-home.homecom-login"

pause() { read -n1 -r -p "Zum Schliessen eine Taste druecken …"; echo; }
fail() { echo; echo "FEHLER: $*"; pause; exit 1; }

[ "$(uname)" = "Darwin" ] || fail "Dieses Skript ist nur fuer macOS."
for t in osacompile codesign curl lsof open; do
  command -v "$t" >/dev/null 2>&1 || fail "Das Werkzeug '$t' fehlt auf diesem Mac."
done
[ -x /usr/libexec/PlistBuddy ] || fail "/usr/libexec/PlistBuddy fehlt."

echo "Richte den Helfer 'HomeCom-Login' ein …"

# 1) Port der laufenden Bridge finden (sonst 8090)
PORT="${1:-}"
if [ -z "$PORT" ]; then
  PIDS=$(pgrep -f "[s]hc_bridge\.py.* serve" 2>/dev/null | paste -sd, -)
  if [ -n "$PIDS" ]; then
    PORT=$(lsof -nP -a -p "$PIDS" -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1 {print $9}' \
      | sed -E 's/.*:([0-9]+)$/\1/' | grep -E '^[0-9]+$' | head -1)
  fi
fi
PORT="${PORT:-8090}"
BASE="http://127.0.0.1:$PORT"
if curl -s -m 4 -o /dev/null "$BASE/api/health"; then
  echo "  Bridge gefunden: $BASE"
else
  echo "  Achtung: Unter $BASE antwortet gerade keine Bridge."
  echo "  Der Helfer wird trotzdem eingerichtet – er braucht die Bridge erst bei der Anmeldung."
  echo "  (Laeuft sie auf einem anderen Port, das Skript im Terminal mit dem Port aufrufen.)"
fi

# 2) Die kleine App bauen (AppleScript; nur ASCII im Quelltext)
TMP=$(mktemp -d) || fail "Kein Temp-Ordner."
SRC="$TMP/HomeCom-Login.applescript"
cat > "$SRC" <<EOF
-- HomeCom-Login: nimmt die Bosch-Ruecksprungadresse (${SCHEME}://app/login?code=...)
-- entgegen und gibt sie an die Bridge auf diesem Mac weiter.
on open location theURL
	set bridgeURL to "${BASE}/api/homecom/catch"
	set body to "{\"code\": \"" & theURL & "\"}"
	try
		set res to do shell script "/usr/bin/curl -s -m 60 -H 'Content-Type: application/json' --data-binary " & quoted form of body & " " & quoted form of bridgeURL
	on error errMsg
		activate
		display dialog "Die Bridge auf diesem Mac antwortet nicht (" & bridgeURL & ")." & return & return & errMsg buttons {"OK"} default button 1 with title "HomeCom-Login" with icon caution
		return
	end try
	if res starts with "OK|" and (length of res) > 3 then
		display notification (text 4 thru -1 of res) with title "HomeCom-Login"
	else
		set msg to res
		if res starts with "FEHLER|" and (length of res) > 7 then set msg to text 8 thru -1 of res
		activate
		display dialog "Die Bridge hat die Anmeldung nicht angenommen:" & return & return & msg buttons {"OK"} default button 1 with title "HomeCom-Login" with icon caution
	end if
end open location
EOF

mkdir -p "$HOME/Applications" || fail "~/Applications laesst sich nicht anlegen."
rm -rf "$APP"
osacompile -o "$APP" "$SRC" || fail "osacompile konnte die App nicht bauen."
rm -rf "$TMP"

# 3) Die App fuer die Bosch-Adresse anmelden (URL-Schema im Info.plist)
PL="$APP/Contents/Info.plist"
PB=/usr/libexec/PlistBuddy
$PB -c "Set :CFBundleIdentifier $BUNDLE_ID" "$PL" 2>/dev/null || $PB -c "Add :CFBundleIdentifier string $BUNDLE_ID" "$PL"
$PB -c "Delete :CFBundleURLTypes" "$PL" 2>/dev/null
$PB -c "Add :CFBundleURLTypes array" "$PL" \
  && $PB -c "Add :CFBundleURLTypes:0 dict" "$PL" \
  && $PB -c "Add :CFBundleURLTypes:0:CFBundleURLName string HomeCom-Login" "$PL" \
  && $PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" "$PL" \
  && $PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string $SCHEME" "$PL" \
  || fail "Info.plist liess sich nicht anpassen."
# nach der Aenderung neu (lokal, ad hoc) signieren – sonst startet macOS die App evtl. nicht
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || echo "  Hinweis: Signieren fehlgeschlagen – meist trotzdem in Ordnung."
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
[ -x "$LSREG" ] && "$LSREG" -f "$APP" >/dev/null 2>&1
# als Standard fuer die Adresse eintragen (falls z. B. die HomeCom-App auf dem Mac installiert ist)
osascript -l JavaScript -e "ObjC.import('CoreServices'); \$.LSSetDefaultHandlerForURLScheme(\$('$SCHEME'), \$('$BUNDLE_ID'))" >/dev/null 2>&1 || true
echo "  App: $APP"

# 4) Selbsttest: der Helfer schickt eine Test-Adresse an die Bridge
START=$(date +%s)
echo "Teste den Helfer (oeffnet ihn einmal kurz) …"
open "$SCHEME://app/login?code=helper-selftest" 2>/dev/null
OK=0
for _ in $(seq 1 30); do
  sleep 0.5
  TS=$(curl -s -m 2 "$BASE/api/homecom/helper" 2>/dev/null | grep -o '"seen_ts": *[0-9]*' | grep -o '[0-9]*$')
  if [ -n "$TS" ] && [ "$TS" -ge "$START" ]; then OK=1; break; fi
done
echo
if [ "$OK" = 1 ]; then
  echo "Fertig – der Helfer funktioniert und erreicht die Bridge."
  echo "Neu verbinden geht jetzt so: am Mac die Energie-App oeffnen -> Setup -> Waermepumpe (HomeCom)"
  echo "-> 'Login-Link oeffnen' -> anmelden -> den Browser 'HomeCom-Login' oeffnen lassen. Kein Kopieren."
else
  echo "Der Helfer ist eingerichtet, der Test kam aber nicht bei der Bridge an."
  echo "- Laeuft die Bridge auf diesem Mac (start-macos.command)? Dann das Skript erneut starten."
  echo "- Fragt macOS nach, ob 'HomeCom-Login' geoeffnet werden darf: erlauben und das Skript erneut starten."
fi
pause
