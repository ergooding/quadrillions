"""Puts the page together on which Evan shapes the sounds of the game.

    python3 art/shaper/build.py <folder>

It writes index.html, shape.js, catalog.json and one .wav for each set of sounds, with its versions one
after the other. The files must not be shaped yet: move shapes.json away and run art/sounds.py first.
"""
import glob
import json
import os
import re
import shutil
import sys
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
SOUNDS = os.path.join(ROOT, "resources", "sounds")

# id of the SoundKind, or of the file for what is no kind, name, who or what makes it
GROUPS = [
    ("Blows by hand", [
        ("claw", "Claws", "Mauler"), ("slash", "Slash", "Stalker, Revenant, Lure"),
        ("maul", "Maul", "Breaker"), ("shield", "Shield", "Bulwark"), ("slam", "Slam", "Behemoth"),
        ("piston", "Piston arm", "Strider"), ("spear", "Spear", "Spear Guard and other City-States people"),
        ("sword", "Sword", "Man-at-Arms and other Kingdoms people"),
        ("butt", "Rifle butt", "Scout and other Industry people"), ("gears", "Clockwork arm", "Bronze Automaton"),
        ("lance", "Lance", "Knight"), ("ram", "Ram", "Covered Ram"), ("steam", "Boiler arm", "Steam Walker, Steam Tank"),
        ("blow_on_building", "Hit on a building", "Whatever strikes it"), ("blow_on_unit", "Hit on your unit", "Whatever strikes it")]),
    ("Guns and shots", [
        ("gun", "Bolt gun", "Gun Tower, Strider"), ("scatter", "Scatter gun", "Scatter Tower"),
        ("mortar", "Mortar", "Mortar, Steam Tank"), ("cannon", "Cannon", "Juggernaut, Citadel"),
        ("great_gun", "Great gun", "Siegebreaker, Worldbreaker"), ("rail", "Spike rail", "Impaler"),
        ("rifle", "Rifle", "Marksman, Fusilier, Machine Gunner"), ("spit", "Spit", "Spitter"),
        ("heave", "Heave", "Lobber"), ("bow", "Bow", "Archer, Crossbowman"), ("sling", "Sling", "Stone throwers"),
        ("beam", "Sun beam", "Sun Mirror")]),
    ("Explosions and collapses", [
        ("explosion", "Explosion", "Martyr and other large blasts"), ("burst", "Small burst", "Somebody who bursts"),
        ("landing", "Shell lands", "Mortar, Lobber"), ("collapse", "Collapse", "Buildings, the Strider")]),
    ("Deaths", [
        ("small_death", "Small death", "Whoever has none of their own"), ("large_death", "Large death", "Your units, heavy locals"),
        ("death_city", "City-States death", "Spear Guard, Archer"), ("death_kingdom", "Kingdoms death", "Man-at-Arms, Crossbowman"),
        ("death_industry", "Industry death", "Fusilier, Scout"), ("death_clockwork", "Clockwork death", "Bronze Automaton"),
        ("death_horse", "Horse death", "Knight"), ("death_timber", "Timber death", "Covered Ram"),
        ("death_boiler", "Boiler death", "Steam Walker, Steam Tank")]),
    ("Steps", [
        ("step_heavy", "Heavy boots", "Mauler, Breaker, Bulwark"), ("step_light", "Light boots", "Marksman"),
        ("step_claws", "Claws on the ground", "Stalker, Revenant, Lure"), ("step_wet", "Wet feet", "Spitter"),
        ("step_walker", "Metal legs", "Worker, Woodcutter, Quarrier"), ("step_wheel", "Wheels", "Impaler, Lobber, Martyr, Mender"),
        ("servo_step", "Servo step", "Strider"), ("servo_step_large", "Large servo step", "Behemoth"),
        ("servo_step_huge", "Huge servo step", "Juggernaut and other walking buildings"), ("giant_foot", "Giant foot", "Three or more giants")]),
    ("Crowds", [
        ("march_city", "City-States march", "Spear Guards on their way"), ("march_kingdom", "Kingdoms march", "Knights and Men-at-Arms on their way"),
        ("march_industry", "Industry march", "Fusiliers on their way"), ("swarm", "Dozens of locals", "Any large crowd"),
        ("roar", "Hundreds of locals", "Any huge crowd")]),
    ("Buildings", [
        ("own_turret", "Tower motor", "A selected tower"), ("own_works", "Works", "A selected Factory or node"),
        ("own_laboratory", "Laboratory", "The selected Laboratory"), ("machine", "Any other building", "Selected, with no hum of its own")]),
    ("Alerts", [
        ("alert_attack", "Under attack", ""), ("alert_home", "Town Hall under attack", ""), ("alert_breach", "Building falls", ""),
        ("alert_lost", "Unit lost", ""), ("alert_wave", "Wave sets out", ""), ("alert_fire", "Fire breaks out", "")]),
    ("Drone", [
        ("radio", "Hiss", "The antenna"), ("crackle", "Crackle", "The antenna"), ("switch", "Feed changes over", "Selecting something")]),
]
LOOPS = ("march_", "own_", "swarm", "roar", "machine", "radio")
PARTS = [("sounds", "Single"), ("many", "Many at once"), ("close", "When selected")]


def files_of(stem):
    found = [stem] if os.path.exists(os.path.join(SOUNDS, stem + ".wav")) else []
    return found or sorted((os.path.basename(p)[:-4] for p in glob.glob(os.path.join(SOUNDS, stem + "_*.wav"))
                            if re.fullmatch(re.escape(stem) + r"_\d+", os.path.basename(p)[:-4])),
                           key=lambda n: int(n.rsplit("_", 1)[1]))


def number(text, key, usual):
    found = re.search(rf"^{key} = ([-\d.]+)$", text, re.M)
    return float(found[1]) if found else usual


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    catalog, seen, plans = [], set(), []
    for group, entries in GROUPS:
        for id, name, who in entries:
            path = os.path.join(ROOT, "resources", "sound_data", id + ".tres")
            entry = {"id": id, "name": name, "who": who, "group": group, "parts": [], "loudness": -8.0, "variety": 0.0}
            stems = []
            if os.path.exists(path):
                text = open(path).read()
                entry["loudness"] = number(text, "loudness", -6.0)
                entry["variety"] = number(text, "variety", 0.12)
                for key, title in PARTS:
                    line = re.search(rf"^{key} = Array.*$", text, re.M)
                    used = re.findall(r'ExtResource\("([^"]+)"\)', line[0]) if line else []
                    used = [re.search(rf'sounds/([^"]+)\.wav" id="{re.escape(u)}"', text) for u in used]
                    used = [u[1] for u in used if u]
                    if used:
                        stems.append((key, title, re.sub(r"_\d+$", "", used[0]), used))
            else:
                stems.append(("sounds", "Single", id, files_of(id)))
            plans.append((entry, stems))
    # Two sounds can share a set. It belongs to the one that plays it alone.
    alone = {stems[0][2] for _, stems in plans}
    for entry, stems in plans:
        for i, (key, title, stem, files) in enumerate(stems):
            assert files, stem
            if stem in seen or (i > 0 and stem in alone):
                print(entry["id"], "shares", stem)
                continue
            seen.add(stem)
            data, lengths = b"", []
            for file in files:
                with wave.open(os.path.join(SOUNDS, file + ".wav")) as w:
                    assert (w.getframerate(), w.getnchannels(), w.getsampwidth()) == (32000, 1, 2)
                    lengths.append(w.getnframes())
                    data += w.readframes(w.getnframes())
            with wave.open(os.path.join(out, stem + ".wav"), "wb") as w:
                w.setnchannels(1), w.setsampwidth(2), w.setframerate(32000)
                w.writeframes(data)
            entry["parts"].append({
                "key": key, "title": title, "stem": stem, "files": files, "lengths": lengths,
                "loop": stem.startswith(LOOPS), "hits": 5 if key == "many" else 1})
        catalog.append(entry)
    every = {re.sub(r"_\d+$", "", os.path.basename(p)[:-4]) for p in glob.glob(os.path.join(SOUNDS, "*.wav"))}
    print("not on the page:", sorted(every - seen) or "nothing")
    with open(os.path.join(out, "catalog.json"), "w") as f:
        f.write("[\n" + ",\n".join(json.dumps(e) for e in catalog) + "\n]\n")
    for name in ("index.html", "shape.js"):
        if os.path.exists(os.path.join(HERE, name)):
            shutil.copy(os.path.join(HERE, name), out)
    print(len(catalog), "sounds,", len(seen), "sets")


main()
