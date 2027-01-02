#!/bin/bash
# Builds Tailnet.xcframework: the Tailscale node for the iPhone and the simulator.
# Needs Xcode and Go (brew install go). Does nothing if the sources have not changed.
set -euo pipefail
cd "$(dirname "$0")"
OUT=../Tailnet.xcframework
MIN=17.0
TAGS=$(cat tags.txt)
SUM=$(cat go.mod go.sum node.go export.go include/* tags.txt build.sh | shasum -a 256 | cut -d' ' -f1)
if [ -f "$OUT/Info.plist" ] && [ "$(cat build/sum 2>/dev/null || true)" = "$SUM" ]; then
  echo "Tailscale-Baustein ist aktuell."; exit 0
fi
echo "Baue den Tailscale-Baustein (beim ersten Mal einige Minuten) …"
rm -rf build && mkdir -p build/iphoneos build/iphonesimulator

one() {                                          # one SDK GOARCH TRIPLE FILE
  local sdk; sdk=$(xcrun --sdk "$1" --show-sdk-path)
  CGO_ENABLED=1 GOOS=ios GOARCH=$2 CC="$(xcrun --sdk "$1" --find clang) -target $3 -isysroot $sdk" \
    go build -trimpath -ldflags "-s -w" -tags "$TAGS" -buildmode=c-archive -o "$4" .
}
one iphoneos arm64 "arm64-apple-ios$MIN" build/iphoneos/libtailnet.a
one iphonesimulator arm64 "arm64-apple-ios$MIN-simulator" build/arm64.a
one iphonesimulator amd64 "x86_64-apple-ios$MIN-simulator" build/amd64.a
lipo -create build/arm64.a build/amd64.a -output build/iphonesimulator/libtailnet.a

rm -rf "$OUT"
xcodebuild -create-xcframework \
  -library build/iphoneos/libtailnet.a -headers include \
  -library build/iphonesimulator/libtailnet.a -headers include \
  -output "$OUT" > build/xcframework.log || { cat build/xcframework.log; exit 1; }
rm -f build/*.a build/*.h build/*/*.a build/*/*.h
echo "$SUM" > build/sum
echo "Fertig: Tailnet.xcframework"
