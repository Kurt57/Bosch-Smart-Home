#!/bin/bash
# Nur noetig, wenn das GitHub-Projekt auf „privat“ steht: gibt diesem Rechner
# einen eigenen Schluessel, der dieses eine Projekt LESEN darf. Danach kommen
# Updates weiter von allein – ohne GitHub-Anmeldung auf dem Rechner.
# Am Mac doppelklicken, unter Linux:  bash github-schluessel.command
cd "$(dirname "$0")" || exit 1
KEY="$PWD/bridge/.github-key"
ende() { echo; [ -t 0 ] && read -n1 -r -p "Zum Schliessen eine Taste druecken …"; echo; exit "${1:-0}"; }

URL="$(git remote get-url origin 2>/dev/null)" || { echo "Hier gibt es kein GitHub-Projekt."; ende 1; }
SLUG="$(printf '%s' "$URL" | sed -nE 's#^(https://([^@/]*@)?github\.com/|git@github\.com:|ssh://git@github\.com/)([A-Za-z0-9._-]+/[A-Za-z0-9._-]+)/?$#\3#p')"
SLUG="${SLUG%.git}"
[ -n "$SLUG" ] || { echo "Die Adresse des Projekts ist unerwartet: $URL"; ende 1; }

if [ ! -f "$KEY" ]; then
  ssh-keygen -q -t ed25519 -N "" -C "energie-bridge-$(hostname -s 2>/dev/null || hostname)" -f "$KEY" || { echo "Der Schluessel liess sich nicht anlegen."; ende 1; }
fi
SSH="ssh -i '$(printf '%s' "$KEY" | sed "s/'/'\\\\''/g")' -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o BatchMode=yes"
pruefen() { GIT_SSH_COMMAND="$SSH" git ls-remote --heads "git@github.com:$SLUG.git" >/dev/null 2>&1; }

if ! pruefen; then
  echo "Diese Zeile ist der oeffentliche Schluessel – bitte ganz kopieren:"; echo
  cat "$KEY.pub"; echo
  echo "Dann im Browser oeffnen:  https://github.com/$SLUG/settings/keys/new"
  echo "  Title: Energie-Bridge   ·   Key: die kopierte Zeile"
  echo "  „Allow write access“ NICHT ankreuzen   ·   Add key"; echo
  if [ "$(uname -s)" = Darwin ]; then pbcopy < "$KEY.pub" && echo "(Die Zeile liegt schon in der Zwischenablage.)"; open "https://github.com/$SLUG/settings/keys/new"; fi
  read -r -p "Wenn das erledigt ist: Enter druecken … "
  pruefen || { echo "GitHub nimmt den Schluessel noch nicht an. Nichts geaendert – bitte pruefen und noch einmal starten."; ende 1; }
fi
git config core.sshCommand "$SSH" && git remote set-url origin "git@github.com:$SLUG.git" && git fetch --quiet \
  || { git remote set-url origin "$URL"; git config --unset core.sshCommand; echo "Umstellen ging nicht – alles ist wie vorher."; ende 1; }
echo "Fertig. Updates kommen jetzt mit dem eigenen Schluessel – das Projekt darf auf „privat“ stehen."; ende 0
