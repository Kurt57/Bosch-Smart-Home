#!/bin/bash
# Doppelklick: startet die Produkt-Version NEBEN deiner eigenen Bridge.
#
# Deine eigene Bridge laeuft unveraendert weiter (Port 8090). Die Produkt-Version
# bekommt einen eigenen Ordner (~/Energie-Produkt), eigene Daten und eigene Ports:
#
#   1  demo    erfundene Werte, zum Ansehen und Zeigen          Port 8092
#   2  leer    wie bei jemandem, der neu anfaengt               Port 8091
#   3  kopie   deine bisherigen Werte als Kopie, ohne Anmeldungen   Port 8093
#
# Im Terminal geht es auch direkt:  ./produkt-starten.command demo
#   kopie neu      die Kopie deiner Werte frisch holen
#   leer neu       wieder ganz von vorn anfangen
# Beenden: Fenster schliessen oder Strg+C. Alles loeschen: den Ordner ~/Energie-Produkt.
#
# Die Anmeldungen (Bosch, BMW, AEG …) werden absichtlich nie mitkopiert: sie gelten
# nur fuer EINE Bridge – eine zweite wuerde deine eigene abmelden.
BRANCH="${PRODUKT_BRANCH:-claude/produkt-etappe-1}"
ZIEL="${PRODUKT_ORDNER:-$HOME/Energie-Produkt}"
ROOT="$(cd "$(dirname "$0")" && pwd)" || exit 1
APP="$ZIEL/app"

ende() { echo; [ -t 0 ] && read -n1 -r -p "Zum Schliessen eine Taste druecken …"; echo; exit "${1:-0}"; }

ART="${1:-}"
if [ -z "$ART" ]; then
  echo "Produkt-Version starten – womit?"
  echo "  1  Demo: erfundene Werte"
  echo "  2  Leer: wie bei jemandem, der neu anfaengt"
  echo "  3  Kopie deiner bisherigen Werte (ohne Anmeldungen, nichts wird live abgefragt)"
  printf "Zahl und Enter: "; read -r ART
fi
case "$ART" in
  1|demo)  ART=demo;  PORT=8092 ;;
  2|leer)  ART=leer;  PORT=8091 ;;
  3|kopie) ART=kopie; PORT=8093 ;;
  *) echo "Bitte 1, 2 oder 3 (oder demo, leer, kopie)."; ende 1 ;;
esac
PORT="${PRODUKT_PORT:-$PORT}"
URL="http://localhost:$PORT/"
DATEN="$ZIEL/daten/$ART"

command -v git >/dev/null 2>&1 || { echo "git fehlt. Im Terminal:  xcode-select --install"; ende 1; }
PY=""
for c in /Library/Frameworks/Python.framework/Versions/Current/bin/python3 /opt/homebrew/bin/python3 /usr/local/bin/python3 "$(command -v python3)"; do
  if [ -x "$c" ] && "$c" -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null; then PY="$c"; break; fi
done
[ -n "$PY" ] || { echo "Python 3.9 oder neuer fehlt. Am einfachsten von python.org installieren."; ende 1; }

belegt() { "$PY" -c 'import socket,sys; s=socket.socket(); s.settimeout(1); sys.exit(s.connect_ex(("127.0.0.1", int(sys.argv[1]))))' "$PORT"; }
oeffnen() { [ -z "$PRODUKT_OHNE_BROWSER" ] && command -v open >/dev/null 2>&1 && open "$URL"; }
if belegt; then
  echo "Auf Port $PORT laeuft schon etwas – vermutlich diese Produkt-Version in einem anderen Fenster."
  echo "Adresse: $URL"; oeffnen; ende 0
fi

# 1) Die Produkt-Version holen oder aktualisieren – in ihren eigenen Ordner
if [ ! -d "$APP/.git" ]; then
  [ -e "$APP" ] && { echo "$APP gibt es schon, ist aber nicht vollstaendig. Bitte loeschen und noch einmal starten."; ende 1; }
  HER="$(git -C "$ROOT" remote get-url origin 2>/dev/null)" || { echo "Dieses Skript muss im Ordner deiner Bridge liegen."; ende 1; }
  SSH="$(git -C "$ROOT" config core.sshCommand 2>/dev/null)"
  echo "Hole die Produkt-Version nach $APP …"
  mkdir -p "$ZIEL" || ende 1
  rm -rf "$ZIEL/app.neu"
  if [ -n "$SSH" ]; then git clone --quiet --single-branch --branch "$BRANCH" -c core.sshCommand="$SSH" "$HER" "$ZIEL/app.neu"
  else git clone --quiet --single-branch --branch "$BRANCH" "$HER" "$ZIEL/app.neu"; fi \
    && mv "$ZIEL/app.neu" "$APP" || { echo "Das Herunterladen ging nicht. Internet da?"; ende 1; }
else
  echo "Suche nach einer neueren Produkt-Version …"
  git -C "$APP" pull --quiet --ff-only 2>/dev/null || echo "  Aktualisieren ging nicht (offline?) – starte die vorhandene Version."
fi
echo "Version: $(sed -nE "s/^const APP_BUILD = '([^']+)'.*/\1/p" "$APP/frontend/app.js" | head -1)"

# 2) Eigene Daten
if [ "${2:-}" = neu ] && [ -d "$DATEN" ]; then
  ALT="$DATEN-alt-$(date +%Y%m%d-%H%M%S)"; mv "$DATEN" "$ALT" && echo "Der bisherige Stand liegt jetzt in $ALT"
fi
mkdir -p "$DATEN" || ende 1
chmod 700 "$ZIEL/daten" "$DATEN"
"$PY" - "$ART" "$DATEN" "$ROOT/bridge" <<'PYEOF' || { rm -f "$DATEN/energy.db.teil"; ende 1; }
import json, os, sqlite3, sys
art, daten, eigen = sys.argv[1:]
ziel_cfg, ziel_db = os.path.join(daten, "config.json"), os.path.join(daten, "energy.db")
if os.path.exists(ziel_cfg):
    sys.exit(0)
cfg = {"db": ziel_db, "cert": os.path.join(daten, "shc-client-cert.pem"), "key": os.path.join(daten, "shc-client-key.pem"), "auto_update_interval": 0}
if art == "kopie":
    try:
        with open(os.path.join(eigen, "config.json"), encoding="utf-8") as fh:
            alt = json.load(fh)
    except (OSError, ValueError):
        alt = {}
    # nur Preise – keine Anmeldung, kein Schluessel, keine Geraete-Adresse
    for k in ("price_per_kwh", "currency", "spot_enabled", "spot_market", "spot_surcharge_ct", "spot_vat"):
        if k in alt:
            cfg[k] = alt[k]
    quelle = os.path.join(eigen, alt.get("db") or "energy.db")
    if not os.path.exists(quelle):
        sys.exit(f"Hier liegen keine Werte deiner Bridge: {quelle}\nStarte das Skript aus dem Ordner deiner eigenen Bridge.")
    print("Kopiere deine bisherigen Werte (deine Bridge laeuft dabei weiter) …", flush=True)
    teil = ziel_db + ".teil"
    von = sqlite3.connect("file:" + quelle.replace("%", "%25").replace("?", "%3f").replace("#", "%23") + "?mode=ro", uri=True, timeout=30)
    nach = sqlite3.connect(teil)
    von.backup(nach, pages=5000, sleep=0.01)
    nach.close(); von.close()
    os.replace(teil, ziel_db)
with open(ziel_cfg, "w", encoding="utf-8") as fh:
    json.dump(cfg, fh, indent=2)
PYEOF

# 3) Starten. Der Umweg ueber starter.py ist Absicht: start-, update- und auto-update-
# macos.command beenden jede Bridge, die sie am Programmnamen erkennen – diese hier nicht.
cat > "$ZIEL/starter.py" <<'PYEOF'
import os, runpy, sys
ordner = os.path.join(os.path.dirname(os.path.abspath(__file__)), "app", "bridge")
sys.path.insert(0, ordner)
runpy.run_path(os.path.join(ordner, "shc_bridge.py"), run_name="__main__")
PYEOF
echo "Daten:   $DATEN"
echo "Adresse: $URL   (deine eigene Bridge bleibt auf ihrer Adresse)"
echo "Beenden: dieses Fenster schliessen oder Strg+C."
( for _ in $(seq 1 60); do sleep 1; belegt && { oeffnen; break; }; done ) &
cd "$DATEN" || ende 1
if [ "$ART" = demo ]; then exec "$PY" "$ZIEL/starter.py" --config "$DATEN/config.json" serve --demo --port "$PORT"; fi
exec "$PY" "$ZIEL/starter.py" --config "$DATEN/config.json" serve --port "$PORT"
