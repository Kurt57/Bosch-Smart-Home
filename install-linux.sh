#!/bin/bash
# Richtet die Bridge auf einem Raspberry Pi oder einem anderen Linux-Rechner
# (mit systemd) dauerhaft ein: startet mit dem Rechner, auch nach Stromausfall.
#
#   ./install-linux.sh                     einrichten (oder Einrichtung erneuern)
#   ./install-linux.sh --restore DATEI     dabei eine Sicherung einspielen (Umzug)
#   ./install-linux.sh --port 8091         anderer Port als 8090
#   ./install-linux.sh --uninstall         Dienst entfernen (Daten bleiben)
#
# Als normaler Benutzer starten – nach dem sudo-Passwort fragt das Skript selbst.
set -u
NAME=energie-bridge
UNIT="/etc/systemd/system/$NAME.service"
ROOT="$(cd "$(dirname "$0")" && pwd)"
PORT=8090 RESTORE="" MODE=install

fail() { echo; echo "  ✗ $*" >&2; exit 1; }
say()  { echo "  • $*"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --port)       PORT="${2:-}"; shift 2 || fail "Nach --port fehlt die Nummer." ;;
    --restore)    RESTORE="${2:-}"; [ -f "$RESTORE" ] || fail "Die Sicherung „$RESTORE“ gibt es nicht."
                  RESTORE="$(cd "$(dirname "$RESTORE")" && pwd)/$(basename "$RESTORE")"; shift 2 ;;
    --uninstall)  MODE=uninstall; shift ;;
    --print-unit) MODE=print; shift ;;
    -h|--help)    sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)            fail "Unbekannte Angabe: $1 (Hilfe: ./install-linux.sh --help)" ;;
  esac
done
case "$PORT" in ''|*[!0-9]*) fail "Der Port muss eine Zahl sein." ;; esac
{ [ "$PORT" -ge 1024 ] && [ "$PORT" -le 65535 ]; } || fail "Der Port muss zwischen 1024 und 65535 liegen."

# In einer Unit-Datei haben % und in Anfuehrungszeichen " \ eine eigene Bedeutung
q() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g; s/%/%%/g'; }
unit() {
  cat <<EOF
[Unit]
Description=Energie-Bridge
Wants=network-online.target
After=network-online.target

[Service]
User=$(id -un)
WorkingDirectory=$(printf '%s' "$ROOT/bridge" | sed 's/%/%%/g')
Environment=PYTHONUNBUFFERED=1
# ohne Uhr-Batterie steht die Uhr nach dem Einschalten falsch: bis zu 90 s auf die richtige Zeit warten
ExecStartPre=-/bin/sh -c 'i=0; while [ \$\$i -lt 45 ] && [ "\$\$(timedatectl show -p NTPSynchronized --value 2>/dev/null)" = no ]; do sleep 2; i=\$\$((i+1)); done'
ExecStart="$(q "$PY")" "$(q "$ROOT/bridge/shc_bridge.py")" serve --port $PORT
Restart=always
RestartSec=5
# 3 = es laeuft schon eine Bridge: nicht immer wieder versuchen
RestartPreventExitStatus=3
TimeoutStartSec=180
TimeoutStopSec=60
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target
EOF
}

PY="$(command -v python3 || true)"
if [ "$MODE" = print ]; then PY="${PY:-/usr/bin/python3}"; unit; exit 0; fi
[ "$(uname -s)" = Linux ] || fail "Dieses Skript ist fuer Linux. Am Mac: install-autostart-macos.command"
[ "$(id -u)" -ne 0 ] || fail "Bitte ohne sudo starten, als normaler Benutzer."
command -v systemctl >/dev/null 2>&1 || fail "Hier gibt es kein systemd – siehe docs/INSTALLATION.md, „Ohne systemd“."
command -v sudo >/dev/null 2>&1 || fail "sudo fehlt."

if [ "$MODE" = uninstall ]; then
  [ -f "$UNIT" ] || fail "Der Dienst ist nicht eingerichtet."
  sudo systemctl disable --now "$NAME" && sudo rm -f "$UNIT" && sudo systemctl daemon-reload || fail "Entfernen ging nicht."
  echo; say "Dienst entfernt. Deine Daten liegen weiter in $ROOT/bridge."; exit 0
fi

echo; echo "Energie-Bridge einrichten"; echo
# 1) Programme
MISSING=""
command -v python3 >/dev/null 2>&1 || MISSING="$MISSING python3"
command -v openssl >/dev/null 2>&1 || MISSING="$MISSING openssl"
command -v git     >/dev/null 2>&1 || MISSING="$MISSING git"
if [ -n "$MISSING" ]; then
  command -v apt-get >/dev/null 2>&1 || fail "Bitte zuerst installieren:$MISSING"
  say "Installiere:$MISSING"
  sudo apt-get update -qq && sudo apt-get install -y -qq $MISSING || fail "Die Installation von$MISSING ging nicht."
fi
PY="$(command -v python3)"
"$PY" -c 'import sys; sys.exit(sys.version_info < (3, 9))' || fail "Python 3.9 oder neuer wird gebraucht ($("$PY" --version))."
say "$("$PY" --version)"

# 2) Laeuft schon eine?
OLD=""
[ -f "$UNIT" ] && systemctl is-active --quiet "$NAME" && OLD=1
if [ -n "$OLD" ]; then
  say "Halte die laufende Bridge an"
  sudo systemctl stop "$NAME" || fail "Anhalten ging nicht."
elif pgrep -f '[s]hc_bridge\.py.* serve' >/dev/null 2>&1; then
  fail "Auf diesem Rechner laeuft schon eine Bridge (anderes Fenster oder ein aelterer Dienst wie „bosch-strom“).
    Bitte zuerst beenden, dann dieses Skript noch einmal starten."
fi

# 3) Umzug
if [ -n "$RESTORE" ]; then
  say "Spiele die Sicherung ein"
  "$PY" "$ROOT/bridge/shc_bridge.py" restore "$RESTORE" || { [ -n "$OLD" ] && sudo systemctl start "$NAME"; fail "Die Sicherung wurde nicht eingespielt."; }
fi

# 4) Passwort
if [ ! -f "$ROOT/bridge/auth.json" ] && [ -t 0 ]; then
  echo; echo "  Passwort fuer die App – damit nicht jeder im WLAN alles sieht und schaltet."
  printf "  Jetzt festlegen? [J/n] "; read -r A
  case "$A" in [nN]*) say "Ohne Passwort. Nachholen: App → Setup → System" ;;
    *) for _ in 1 2 3; do "$PY" "$ROOT/bridge/shc_bridge.py" password && break; done ;;
  esac
  echo
fi

# 5) Dienst
TMP="$(mktemp)" || fail "Kein Platz fuer eine Hilfsdatei."
trap 'rm -f "$TMP"' EXIT
unit > "$TMP"
sudo install -m 644 "$TMP" "$UNIT" && sudo systemctl daemon-reload && sudo systemctl enable --quiet "$NAME" \
  && sudo systemctl restart "$NAME" || fail "Der Dienst liess sich nicht einrichten."
say "Dienst eingerichtet – startet ab jetzt mit dem Rechner"

# 6) Antwortet sie?
"$PY" - "$PORT" <<'EOF' || fail "Die Bridge antwortet nicht. Protokoll:  journalctl -u energie-bridge -n 50"
import sys, time, urllib.request
for _ in range(60):
    try:
        urllib.request.urlopen(f"http://127.0.0.1:{sys.argv[1]}/api/auth/status", timeout=3).read()
        sys.exit(0)
    except OSError:
        time.sleep(2)
sys.exit(1)
EOF

IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
echo; echo "  ✓ Fertig. Am iPhone oeffnen:"
[ -n "$IP" ] && echo "      http://$IP:$PORT/"
[ -e /run/avahi-daemon/pid ] && echo "      http://$(hostname).local:$PORT/   (bleibt gleich, auch wenn sich die Adresse aendert)"
echo
case "$(findmnt -no SOURCE --target "$ROOT" 2>/dev/null)" in
  /dev/mmcblk*) echo "  Tipp: Die Daten liegen auf einer SD-Karte. Die Bridge schreibt jede Minute, das nutzt sie ab."
                echo "  Besser ist eine SSD – mindestens aber ein zweiter Ort unter Setup → System → Datensicherung."; echo ;;
esac
echo "  Protokoll ansehen:  journalctl -u $NAME -f"
echo "  Neu starten:        sudo systemctl restart $NAME"
echo
