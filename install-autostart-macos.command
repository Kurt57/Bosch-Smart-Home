#!/bin/bash
# Doppelklick: Die Bridge startet ab jetzt von selbst, sobald du dich am Mac
# anmeldest – ohne Terminal-Fenster. Noch ein Doppelklick schaltet das wieder aus.
LABEL=de.energiebridge.bridge
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/Energie-Bridge.log"
ROOT="$(cd "$(dirname "$0")" && pwd)" || exit 1
DOMAIN="gui/$(id -u)"

ende() { echo; [ -t 0 ] && read -n1 -r -p "Zum Schliessen eine Taste druecken …"; echo; exit "${1:-0}"; }
[ "$(uname -s)" = Darwin ] || { echo "Dieses Skript ist fuer den Mac. Unter Linux: ./install-linux.sh"; exit 1; }

stop_running_bridge() {
  PIDS=$(pgrep -f "[s]hc_bridge\.py.* serve" 2>/dev/null | tr '\n' ' ')
  [ -z "${PIDS// /}" ] && return 0
  echo "Beende die laufende Bridge (PID $PIDS) …"
  kill -TERM $PIDS 2>/dev/null
  for _ in $(seq 1 60); do
    sleep 0.5
    pgrep -f "[s]hc_bridge\.py.* serve" >/dev/null 2>&1 || return 0
  done
  return 1
}

if [ -f "$PLIST" ]; then
  echo "Der Autostart ist eingerichtet."
  printf "Ausschalten (a) oder neu einrichten (n)? "; read -r A
  case "$A" in
    [aA]*) launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null; rm -f "$PLIST"
           echo "Autostart ist aus. Von Hand starten: start-macos.command"; ende 0 ;;
    [nN]*) launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null ;;
    *) ende 0 ;;
  esac
fi

# Programme im Hintergrund duerfen in diese Ordner nicht ohne Weiteres hinein –
# macOS wuerde den Start stumm verweigern.
case "$ROOT/" in
  "$HOME/Documents/"*|"$HOME/Desktop/"*|"$HOME/Downloads/"*|"$HOME/Library/Mobile Documents/"*|/Volumes/*)
    echo "Der Ordner liegt hier:  $ROOT"
    echo "Dort laesst macOS keine Programme aus dem Hintergrund lesen."
    echo
    echo "Bitte so umziehen:"
    echo "  1. Die laufende Bridge beenden (ihr Terminal-Fenster schliessen)."
    echo "  2. Den ganzen Ordner im Finder in deinen Benutzerordner ziehen (der mit dem Haus-Symbol)."
    echo "  3. Dort dieses Skript noch einmal doppelklicken."
    ende 1 ;;
esac

PY=""
for c in /Library/Frameworks/Python.framework/Versions/Current/bin/python3 /opt/homebrew/bin/python3 /usr/local/bin/python3 "$(command -v python3)"; do
  if [ -x "$c" ] && "$c" -c 'import ssl,sys; sys.exit(0 if sys.version_info >= (3, 9) and ssl.create_default_context().cert_store_stats()["x509_ca"] > 0 else 1)' 2>/dev/null; then
    PY="$c"; break
  fi
done
# sonst wie die anderen Skripte: das python3, das der Mac mitbringt
if [ -z "$PY" ] && python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null; then PY="$(command -v python3)"; fi
[ -n "$PY" ] || { echo "Python 3.9 oder neuer fehlt. Am einfachsten von python.org installieren."; ende 1; }
echo "Python: $PY"
stop_running_bridge || { echo "Die laufende Bridge laesst sich nicht beenden – bitte ihr Fenster schliessen und noch einmal versuchen."; ende 1; }

x() { printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }
mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <!-- haelt den Mac am Netzteil wach, solange genau diese Bridge laeuft -->
    <string>/bin/bash</string><string>-c</string>
    <string>/usr/bin/caffeinate -s -w \$\$ &amp; exec "\$0" "\$1" serve</string>
    <string>$(x "$PY")</string><string>$(x "$ROOT/bridge/shc_bridge.py")</string>
  </array>
  <key>WorkingDirectory</key><string>$(x "$ROOT/bridge")</string>
  <key>EnvironmentVariables</key><dict><key>PYTHONUNBUFFERED</key><string>1</string><key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict>
  <key>RunAtLoad</key><true/>
  <!-- nach einem Absturz neu starten, nicht nach einem gewollten Ende (update-/start-macos.command) -->
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>ThrottleInterval</key><integer>30</integer>
  <key>ExitTimeOut</key><integer>60</integer>
  <key>StandardOutPath</key><string>$(x "$LOG")</string>
  <key>StandardErrorPath</key><string>$(x "$LOG")</string>
</dict>
</plist>
EOF
plutil -lint -s "$PLIST" || { echo "Die Autostart-Datei ist fehlerhaft."; rm -f "$PLIST"; ende 1; }
launchctl bootstrap "$DOMAIN" "$PLIST" || { echo "macOS hat den Autostart nicht angenommen."; rm -f "$PLIST"; ende 1; }

echo "Warte auf die Bridge …"
for _ in $(seq 1 45); do
  if curl -s -m 3 -o /dev/null http://127.0.0.1:8090/api/auth/status; then
    echo; echo "Fertig. Die Bridge laeuft im Hintergrund und startet nach jeder Anmeldung von selbst."
    echo "Dieses Fenster kannst du schliessen."
    echo "Tipp: Damit sie auch nach einem Stromausfall wiederkommt, in den Systemeinstellungen die automatische"
    echo "Anmeldung und „Nach einem Stromausfall automatisch starten“ einschalten."
    ende 0
  fi
  sleep 2
done
echo "Die Bridge antwortet nicht. Das Protokoll liegt in $LOG:"; tail -15 "$LOG" 2>/dev/null; ende 1
