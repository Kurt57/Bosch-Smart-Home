#!/bin/bash
# Macht das Xcode-Projekt der iPhone-App fertig und öffnet es. Nach jedem Update
# noch einmal ausführen:  ios/projekt.sh      (ohne Öffnen: ios/projekt.sh --nur-bauen)
set -euo pipefail
cd "$(dirname "$0")"
command -v xcodebuild > /dev/null || { echo "Bitte zuerst Xcode aus dem App Store installieren und einmal öffnen."; exit 1; }
for tool in xcodegen go; do
  command -v $tool > /dev/null && continue
  command -v brew > /dev/null || { echo "Es fehlt „$tool“. Installiere Homebrew (https://brew.sh) und starte das Skript noch einmal."; exit 1; }
  brew install $tool
done

[ -f Lokal.xcconfig ] || cp Vorlage.xcconfig Lokal.xcconfig
# Team und Name der App aus dem alten Projekt behalten, falls in Xcode gewählt
OLD=Energie.xcodeproj/project.pbxproj
if [ -f "$OLD" ]; then
  TEAM=$(sed -n 's/^.*DEVELOPMENT_TEAM = "\{0,1\}\([A-Z0-9]\{10\}\)"\{0,1\};.*$/\1/p' "$OLD" | head -1)
  NAME=$(sed -n 's/^.*PRODUCT_BUNDLE_IDENTIFIER = "\{0,1\}\([A-Za-z0-9.-]*\)"\{0,1\};.*$/\1/p' "$OLD" | grep -v 'uitests$' | head -1 || true)
  [ -z "$TEAM" ] || sed -i.alt "s/^DEVELOPMENT_TEAM =.*/DEVELOPMENT_TEAM = $TEAM/" Lokal.xcconfig
  [ -z "$NAME" ] || sed -i.alt "s/^APP_ID =.*/APP_ID = $NAME/" Lokal.xcconfig
  rm -f Lokal.xcconfig.alt
fi

Tailnet/build.sh
xcodegen --quiet
[ "${1:-}" = "--nur-bauen" ] || open Energie.xcodeproj
