#!/bin/bash
# Films one version of the game and adds the clip to docs/progress/clips.
#   make_clip.sh COMMIT NAME [NATIVES]      such as: make_clip.sh HEAD fire-and-ice 400
# It works on a copy in a temporary folder, so no checkout, save or running game is touched.
# Needs Python with av and Pillow, and a screen that Godot can draw to.
set -e
commit=$1; name=$2; export NATIVES=${3:-400}
[ -n "$name" ] || { grep '^#  ' "$0"; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
main=$(dirname "$(cd "$here" && git rev-parse --path-format=absolute --git-common-dir)")
godot=${GODOT:-$main/tools/godot/Godot_v4.3-stable_win64_console.exe}
day=$(cd "$here" && TZ=${CLIP_TZ:-EST5EDT} git log -1 --format=%ad --date=format-local:%Y-%m-%d "$commit")
out=$here/../clips/$day-$name.webp
copy=$(mktemp -d)
trap 'rm -rf "$copy"' EXIT

git -C "$here/../../.." archive "$commit" | tar -x -C "$copy" --exclude=media --exclude=docs
mkdir "$copy/clip" && cp "$here/clip.gd" "$copy/clip/"
cat > "$copy/clip/clip.tscn" <<'SCENE'
[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://clip/clip.gd" id="1"]
[node name="Clip" type="Node"]
script = ExtResource("1")
SCENE
# A folder of its own gives it its own saves and settings. The window stays off the screen.
cat > "$copy/override.cfg" <<'CONFIG'
[application]
config/name="TerrorTopia clips"
config/custom_user_dir_name="Godot/app_userdata/TerrorTopia clips"

[display]
window/size/no_focus=true
window/size/initial_position_type=0
window/size/initial_position=Vector2i(-6000, -6000)
CONFIG

# Twice, because the first import can miss textures that scripts load.
for i in 1 2; do timeout 100 "$godot" --headless --path "$copy" --import > "$copy/import.txt" 2>&1 || true; done
timeout 200 "$godot" --path "$copy" --resolution 1280x720 --fixed-fps 30 --disable-vsync --quit-after 900 \
	--write-movie "$copy/clip/out.avi" res://clip/clip.tscn > "$copy/log.txt" 2>&1 || true
if grep -A1 "SCRIPT ERROR" "$copy/log.txt"; then echo "$name: the clip has script errors, so it wasn't kept"; exit 1; fi
frames=$(sed -n 's/^CLIP frames //p' "$copy/log.txt")
[ -n "$frames" ] || { tail -5 "$copy/log.txt"; echo "$name: nothing was filmed"; exit 1; }
mkdir -p "$here/../clips"
python "$here/encode.py" "$copy/clip/out.avi" $frames "$out"
echo "$(basename "$out"): $(sed -n 's/^CLIP //p' "$copy/log.txt" | tr '\n' ' ')"
