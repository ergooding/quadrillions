#!/bin/bash
# Makes the version of the game for other people: bash release/build.sh [folder]
# It writes Quadrillions-<version>-windows.zip there, or to build/. The version is
# config/version in project.godot with the commit behind it, and what isn't committed is left out.
#
# It needs Linux (or WSL) with: apt-get install git zip curl unzip g++-mingw-w64-x86-64-posix wine
# The first time it fetches Godot and its export templates, 1.1 GB.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="$(mkdir -p "${1:-build}" && cd "${1:-build}" && pwd)"
CACHE="${RELEASE_CACHE:-$HOME/.cache/quadrillions-release}"
SOURCE=https://github.com/godotengine/godot
TEMPLATES="$HOME/.local/share/godot/export_templates/4.3.stable"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$CACHE" "$TEMPLATES"

fetch() {   # address, file, SHA-256 of it
	[ -f "$CACHE/$2" ] || curl -fL --retry 3 -o "$CACHE/$2.part" "$1"
	[ -f "$CACHE/$2" ] || mv "$CACHE/$2.part" "$CACHE/$2"
	echo "$3  $CACHE/$2" | sha256sum --check --quiet
}

fetch $SOURCE/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip godot.zip 7de56444b130b10af84d19c7e0cf63cf9e9937ee4ba94364c3b7dd114253ca21
fetch https://github.com/electron/rcedit/releases/download/v2.0.0/rcedit-x64.exe rcedit.exe 3e7801db1a5edbec91b49a24a094aad776cb4515488ea5a4ca2289c400eade2a
fetch https://raw.githubusercontent.com/godotengine/godot/4.3-stable/LICENSE.txt license.txt b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80
fetch https://raw.githubusercontent.com/godotengine/godot/4.3-stable/COPYRIGHT.txt copyright.txt 7d27f1b25c53ccf2304e3dd05ed8e6fc957d3e9be079512fac784b1b6441aecd
if [ ! -f "$TEMPLATES/windows_release_x86_64.exe" ]; then
	fetch $SOURCE/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz templates.tpz f5f10dbaf56a7908349e64b94ea8c2c93c2cc11fb1014c9565b68a2bb437b922
	unzip -qoj "$CACHE/templates.tpz" templates/windows_release_x86_64.exe templates/version.txt -d "$TEMPLATES"
fi
unzip -qo "$CACHE/godot.zip" -d "$WORK"
GODOT="$WORK/Godot_v4.3-stable_linux.x86_64"

# A fresh copy of the last commit, so that nothing gets in by accident.
git archive --prefix=game/ HEAD | tar -x -C "$WORK"
GAME="$WORK/game"
NUMBER="$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)"
VERSION="$NUMBER-$(git rev-parse --short=7 HEAD)"
sed -i "s/^config\/version=.*/config\/version=\"$VERSION\"/" "$GAME/project.godot"

DONE="$WORK/Quadrillions"
mkdir "$DONE"
# What was imported for the last release is kept, and Godot only imports again what changed.
mkdir -p "$CACHE/imported"
cp -a "$CACHE/imported" "$GAME/.godot/imported"
echo "Importing, which takes a minute or two the first time..."
# The first import can print errors about classes it hasn't read yet. The second one must not.
"$GODOT" --headless --path "$GAME" --import >"$WORK/import.log" 2>&1 || true
"$GODOT" --headless --path "$GAME" --import >"$WORK/import.log" 2>&1
rm -rf "$CACHE/imported"
cp -a "$GAME/.godot/imported" "$CACHE/imported"
"$GODOT" --headless --path "$GAME" --export-release Windows "$DONE/Quadrillions.exe" >"$WORK/export.log" 2>&1 \
	|| { cat "$WORK/export.log"; exit 1; }
if grep -hE "SCRIPT ERROR|^ERROR" "$WORK/import.log" "$WORK/export.log" | grep -v "still in use at exit"; then
	echo "The game has errors, see above."; exit 1
fi

# The name and the icon that Windows shows. Wine needs an environment without much in it.
env -i HOME="$WORK" PATH="$PATH" WINEDEBUG=-all WINEPREFIX="$WORK/wine" wine "$CACHE/rcedit.exe" \
	"$DONE/Quadrillions.exe" --set-icon "$GAME/resources/icon.ico" \
	--set-file-version "$NUMBER.0" --set-product-version "$NUMBER.0" \
	--set-version-string ProductName Quadrillions --set-version-string FileDescription Quadrillions \
	--set-version-string CompanyName "" --set-version-string LegalCopyright "" \
	--set-version-string OriginalFilename Quadrillions.exe --set-version-string InternalName Quadrillions

x86_64-w64-mingw32-windres "$GAME/release/dinput8.rc" -O coff -o "$WORK/dinput8.res"
x86_64-w64-mingw32-gcc -Os -s -shared -static-libgcc -o "$DONE/dinput8.dll" "$GAME/release/dinput8.c" "$WORK/dinput8.res"

sed "s/@VERSION@/$VERSION/" "$GAME/release/README.txt" | sed 's/$/\r/' >"$DONE/README.txt"
{ echo "Quadrillions is made with Godot Engine, under this license:"; echo; cat "$CACHE/license.txt"
	echo; echo "What Godot Engine contains by others:"; echo; cat "$CACHE/copyright.txt"
} | sed 's/$/\r/' >"$DONE/LICENSES.txt"

ZIP="$OUT/Quadrillions-$VERSION-windows.zip"
rm -f "$ZIP"
(cd "$WORK" && zip -qr -9 "$ZIP" Quadrillions)
ls -l "$DONE" "$ZIP"
