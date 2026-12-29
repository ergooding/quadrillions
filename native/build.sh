#!/bin/bash
# Makes the libraries in native/bin again, for Windows and Linux: bash native/build.sh
# It needs Linux (or WSL) with: apt-get install g++ g++-mingw-w64-x86-64-posix scons git
# The first time it fetches Godot's C++ bindings and builds them, which takes some minutes.
set -e
cd "$(dirname "$0")"
BINDINGS="${GODOT_CPP:-$HOME/.cache/godot-cpp-4.3}"
[ -d "$BINDINGS" ] || git clone --depth 1 --branch godot-4.3-stable https://github.com/godotengine/godot-cpp "$BINDINGS"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
FLAGS="-std=c++17 -O3 -ffp-contract=off -fvisibility=hidden -ffunction-sections -fdata-sections -DNDEBUG -Wall
	-I$BINDINGS/include -I$BINDINGS/gen/include -I$BINDINGS/gdextension"

build() {   # platform, compiler, library, what else the compiler and the linker need
	local bindings="$BINDINGS/bin/libgodot-cpp.$1.template_release.x86_64.a"
	[ -f "$bindings" ] || (cd "$BINDINGS" && scons -j"$(nproc)" platform="$1" target=template_release arch=x86_64 use_mingw=yes)
	mkdir "$WORK/$1"
	for source in src/*.cpp; do
		$2 $FLAGS $4 -c "$source" -o "$WORK/$1/$(basename "$source").o"
	done
	$2 -shared -s -Wl,--gc-sections -static-libgcc -static-libstdc++ $5 -o "bin/$3" "$WORK/$1"/*.o "$bindings"
}

build linux g++ quadrillions.linux.x86_64.so "-fPIC -DLINUX_ENABLED -DUNIX_ENABLED"
build windows x86_64-w64-mingw32-g++-posix quadrillions.windows.x86_64.dll "-DWINDOWS_ENABLED" "-static"
ls -l bin
