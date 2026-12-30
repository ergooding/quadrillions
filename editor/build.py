"""Puts the unit editor together, the page on which Evan looks at everything in the game and says what to change.

    python3 editor/build.py <folder>
    python3 editor/build.py <folder> --published    # after the last call, so that the next build knows

It takes numbers, models and sounds from the game as they are in this folder. Needs Godot (its path in
GODOT, unless it is at the usual places), Python with Pillow, and Node. Models are packed once and kept in
the folder, so building into the same one again is quick. It prints what to publish. How the page is
used is in .claude/skills/unit-editor/SKILL.md.
"""
import csv
import glob
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "art", "shaper"))
import build as shaper  # noqa: E402

GODOTS = ["/opt/godot/Godot_v4.3-stable_linux.x86_64", os.path.join(ROOT, "tools/godot/Godot_v4.3-stable_win64_console.exe"),
          "C:/code/billions-clone/tools/godot/Godot_v4.3-stable_win64_console.exe"]
# The page that Evan uses, and what it has.
PAGE = os.path.join(HERE, "page.json")
TABLES = {"unit_data": "units", "building_data": "buildings", "enemy_data": "natives", "native_buildings": "native_buildings"}


def entities(out):
    """Everything in the game, with its numbers as a run has them."""
    godot = os.environ.get("GODOT") or next((g for g in GODOTS if os.path.exists(g)), None)
    if not godot:
        sys.exit("Godot isn't here. Give its path in GODOT.")
    path = os.path.join(out, "dump.json")
    done = subprocess.run([godot, "--headless", "--path", ROOT, "res://editor/dump.tscn", "--", path],
                          capture_output=True, text=True, timeout=300)
    if "SCRIPT ERROR" in done.stdout + done.stderr or not os.path.exists(path):
        sys.exit("The numbers couldn't be read. Import the project first.\n" + (done.stdout + done.stderr)[-3000:])
    with open(path) as file:
        found = json.load(file)
    os.remove(path)
    return found


def hints():
    """What the comments in the scripts say about each setting: script -> setting -> first sentence."""
    found = {}
    for path in glob.glob(os.path.join(ROOT, "scripts", "**", "*.gd"), recursive=True):
        with open(path, encoding="utf-8") as file:
            text = file.read()
        script = {}
        for note, name in re.findall(r"((?:^##[^\n]*\n)+)(?:@export[^\n]*?var |var )(\w+)", text, re.M):
            words = " ".join(line.lstrip("# ").strip() for line in note.strip().split("\n"))
            script[name] = re.split(r"(?<=[.!?])\s", words)[0]
        found["res://" + os.path.relpath(path, ROOT).replace(os.sep, "/")] = script
    return found


def add_what_is_known(all_of_them):
    notes = hints()
    usual = notes["res://scripts/entity_data.gd"]
    rows = {}
    for table in TABLES.values():
        with open(os.path.join(ROOT, "resources", "combat", table + ".csv"), encoding="utf-8-sig") as file:
            rows[table] = {row["type"]: row for row in csv.DictReader(file)}
    for one in all_of_them:
        for part in one["parts"]:
            script = notes.get(part.pop("script"), {})
            part["hints"] = {}
            for name in part["values"]:
                *front, last = name.split(": ")
                there = notes["res://scripts/abilities/push.gd"] if front[-1:] == ["push"] else script
                note = there.get(last) or usual.get(last)
                if note:
                    part["hints"][name] = note
        folder = one["file"].split("/")[1]
        row = rows.get(TABLES.get(folder), {}).get(one["id"], {})
        if row.get("size") and row.get("job"):
            blank = [what for what in ("health", "damage") if not row.get(what)]
            if blank:
                one["follows"] = (f"{' and '.join(blank).capitalize()} follow{'s' if len(blank) == 1 else ''} from its size ({row['size']}) "
                                  f"and its job ({row['job']}). A number of its own replaces that.")


def pictures(out):
    """The tiles, with the light in them on a sheet of its own, because a browser drops the color under alpha 0."""
    from PIL import Image
    sheet = Image.open(os.path.join(ROOT, "resources", "textures", "skins.png")).convert("RGBA")
    red, green, blue, alpha = sheet.split()
    Image.merge("RGB", (red, green, blue)).save(os.path.join(out, "skins.png"))
    Image.merge("RGB", (alpha, alpha, alpha)).save(os.path.join(out, "skins_light.png"))


def models(out, names):
    if not os.path.isdir(os.path.join(HERE, "node_modules")):
        subprocess.run(["npm", "install", "--silent"], cwd=HERE, check=True, shell=os.name == "nt")
    known_at = os.path.join(out, "packed.json")
    known = json.load(open(known_at)) if os.path.exists(known_at) else {}
    now = {}
    for name in names:
        with open(os.path.join(ROOT, "resources", "models", name + ".glb"), "rb") as file:
            now[name] = hashlib.sha256(file.read()).hexdigest()[:16]
    todo = [n for n in names if known.get(n) != now[n] or not os.path.exists(os.path.join(out, n + ".glb"))]
    halves = [todo[i::4] for i in range(4)]
    runs = [subprocess.Popen(["node", os.path.join(HERE, "pack_models.mjs"), out, *half]) for half in halves if half]
    if any([run.wait() for run in runs]):
        sys.exit("Packing the models failed.")
    with open(known_at, "w") as file:
        json.dump(now, file)


def main():
    out = os.path.abspath(sys.argv[1])
    if "--published" in sys.argv:
        with open(PAGE) as file:
            page = json.load(file)
        with open(os.path.join(out, "next.json")) as file:
            page["files"] = json.load(file)
        with open(PAGE, "w") as file:
            json.dump(page, file, indent=1)
        return
    os.makedirs(out, exist_ok=True)
    found = entities(out)
    add_what_is_known(found)
    for one in found:
        if one.get("retired"):
            one["group"] = "Your old units"
    order = ["Your units", "Your buildings", "Locals", "Their buildings", "Crowds", "Your old units"]
    found.sort(key=lambda one: (order.index(one["group"]), one["people"]))
    made = subprocess.run(["git", "log", "-1", "--format=%h"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    with open(os.path.join(HERE, "taken.json")) as file:
        taken = json.load(file)
    with open(os.path.join(out, "entities.json"), "w") as file:
        file.write(f'{{"made": {json.dumps(made)}, "taken": {json.dumps(taken)}, "entities": [\n' + ",\n".join(json.dumps(e, ensure_ascii=False) for e in found) + "\n]}\n")
    shaper.write_sounds(out)
    with open(os.path.join(out, "catalog.json")) as file:
        catalog = {sound["id"] for sound in json.load(file)["sounds"]}
    lost = sorted({f"{s['id']} ({e['name']})" for e in found for s in e["sounds"]} - {f"{s['id']} ({e['name']})" for e in found for s in e["sounds"] if s["id"] in catalog})
    print("sounds that aren't in GROUPS of art/shaper/build.py:", lost or "none")
    shutil.copy(os.path.join(ROOT, "art", "stacker", "units.json"), os.path.join(out, "stacks.json"))
    shutil.copy(os.path.join(ROOT, "art", "stacker", "stack.js"), out)
    shutil.copy(os.path.join(ROOT, "art", "shaper", "shape.js"), out)
    for name in ("index.html", "style.css", "common.js", "model.js", "sounds.js", "stacker.js", "units.js"):
        shutil.copy(os.path.join(HERE, name), out)
    pictures(out)
    models(out, sorted({e["model"] for e in found if e["model"]}))
    publish(out)


def publish(out):
    """In batches, because one call takes 64 MB. Files that didn't change since the last page needn't go up again."""
    with open(PAGE) as file:
        before = json.load(file)["files"]
    batches, room, now = [[]], 0, {}
    names = [n for n in os.listdir(out) if n not in ("packed.json", "next.json") and os.path.isfile(os.path.join(out, n))]
    for name in sorted(names, key=lambda n: (n.endswith(".glb"), n)):
        path = os.path.join(out, name)
        with open(path, "rb") as file:
            now[name] = hashlib.sha256(file.read()).hexdigest()[:16]
        if before.get(name) == now[name]:
            continue
        size = os.path.getsize(path)
        if room + size > 55e6 and batches[-1]:
            batches.append([])
            room = 0
        batches[-1].append({"as": name, "path": path})
        room += size
    with open(os.path.join(out, "next.json"), "w") as file:
        json.dump(now, file)
    gone = sorted(set(before) - set(now))
    print(f"{sum(map(len, batches))} of {len(now)} files changed. To remove: {gone or 'none'}. One call of publish_files for each line:")
    for batch in filter(None, batches):
        print(json.dumps(batch))


if __name__ == "__main__":
    main()
