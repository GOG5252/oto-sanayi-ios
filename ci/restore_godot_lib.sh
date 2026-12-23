#!/bin/bash
# Puts the Godot engine library (libgodot.a, ~190 MB, over GitHub's file limit) back into the exported Xcode project,
# taken from the official Godot export templates and checked against the SHA-256 of the library the Windows export used.
# usage: bash ci/restore_godot_lib.sh
set -euo pipefail
VERSION="${GODOT_VERSION:-4.7.2}"
CACHE="$HOME/godot-templates"
TPZ="$CACHE/Godot_v${VERSION}-stable_export_templates.tpz"
URL="https://github.com/godotengine/godot/releases/download/${VERSION}-stable/Godot_v${VERSION}-stable_export_templates.tpz"
EXPECTED=$(cat ci/libgodot.sha256)

mkdir -p "$CACHE"
if [ ! -f "$CACHE/ios.zip" ]; then
	curl -fL --retry 3 -o "$TPZ" "$URL"
	unzip -o -j "$TPZ" "templates/ios.zip" -d "$CACHE"
	rm -f "$TPZ"
fi

rm -rf ios_tpl && mkdir ios_tpl
unzip -q "$CACHE/ios.zip" -d ios_tpl
# always the release library: it carries the device and the simulator slice, and the plugins are built against
# release headers (a debug engine changes ClassDB::bind_methodfi's signature and the AdMob plugin no longer links)
SRC=ios_tpl/libgodot.ios.release.xcframework
ACTUAL=$(shasum -a 256 "$SRC/ios-arm64/libgodot.a" | cut -d' ' -f1)
if [ "$ACTUAL" != "$EXPECTED" ]; then
	echo "libgodot.a mismatch: template $ACTUAL, Windows export $EXPECTED"; exit 1
fi
rm -rf xcode/OtoSanayi.xcframework
cp -R "$SRC" xcode/OtoSanayi.xcframework
rm -rf ios_tpl
echo "engine library restored from $SRC"
