#!/bin/bash
# Builds P.M. for Steam (Windows and Linux/Steam Deck) with GodotSteam inside.
#
# GodotSteam ships as Godot's own export templates with Steam built in. This script downloads
# GodotSteam's official templates for Godot 4.7.2 from GodotSteam's GitHub releases, checks the
# file against the SHA-256 GodotSteam published, packs the game with ordinary Godot, and puts each
# build together:
#   build/steam/linux/    PM.x86_64  PM.pck  libsteam_api.so
#   build/steam/windows/  PM.exe     PM.pck  steam_api64.dll
# Upload each folder as a Steam depot. Needs: godot 4.7.2 on the PATH, curl, sha256sum, tar.
#
# Usage, from the project folder:  tools/steam/build_steam.sh
set -euo pipefail

GS_VERSION="v4.23.2"
GS_FILE="godotsteam-g472-s165-gs4232-templates.tar.xz"
GS_SHA256="c39b88887d823d7b56e8ae7cc47e316fc6df31c34f1687de213b889372ec3884"
GS_URL="https://github.com/GodotSteam/GodotSteam/releases/download/${GS_VERSION}/${GS_FILE}"

cd "$(dirname "$0")/../.."
CACHE="tools/steam/cache"
OUT="build/steam"
mkdir -p "$CACHE"

if [ ! -f "$CACHE/$GS_FILE" ]; then
  echo "Downloading GodotSteam ${GS_VERSION} templates (about 300 MB)..."
  curl -fL --retry 2 -o "$CACHE/$GS_FILE.part" "$GS_URL"
  mv "$CACHE/$GS_FILE.part" "$CACHE/$GS_FILE"
fi
echo "${GS_SHA256}  $CACHE/$GS_FILE" | sha256sum -c -

if [ ! -d "$CACHE/linux64" ] || [ ! -d "$CACHE/win64" ]; then
  tar -xJf "$CACHE/$GS_FILE" -C "$CACHE" linux64/ win64/
fi

rm -rf "$OUT/linux" "$OUT/windows"
mkdir -p "$OUT/linux" "$OUT/windows"
godot --headless --path . --import >/dev/null 2>&1 || true
godot --headless --path . --export-pack "Linux" "$OUT/linux/PM.pck"
cp "$OUT/linux/PM.pck" "$OUT/windows/PM.pck"

cp "$CACHE/linux64/godotsteam.472.template.x86_64" "$OUT/linux/PM.x86_64"
cp "$CACHE/linux64/libsteam_api.so" "$OUT/linux/"
chmod +x "$OUT/linux/PM.x86_64"
cp "$CACHE/win64/godotsteam.472.template.win64.exe" "$OUT/windows/PM.exe"
cp "$CACHE/win64/steam_api64.dll" "$OUT/windows/"

echo "Done:"
ls -la "$OUT/linux" "$OUT/windows"
