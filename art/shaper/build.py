"""Lists the sounds of the game for the tab Sounds of the unit editor, and packs them for it.

editor/build.py calls write_sounds. It starts from the sounds as the game has them now, with all earlier
rounds in them, and what Evan does on the page becomes the next round: see take.py. How to go from
here to the game is in .claude/skills/unit-editor/SKILL.md.
"""
import glob
import json
import os
import re
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
SOUNDS = os.path.join(ROOT, "resources", "sounds")

# id of the SoundKind, or of the file for what is no kind, name, who or what makes it
GROUPS = [
    ("Blows and hits", [
        ("claw", "Claws", "Mauler"), ("slash", "Slash", "Lure"), ("revenant_strike", "Revenant blow", "Revenant"), ("stalker_strike", "Stalker blow", "Stalker"),
        ("maul", "Maul", "Grinder"), ("breaker_strike", "Breaker blow", "Breaker"), ("shield", "Shield", "Bulwark"), ("slam", "Slam", "Behemoth"),
        ("piston", "Piston arm", "Nobody now"), ("strider_strike", "Strider blow", "Strider"), ("spear", "Spear", "Spear Guard and other City-States people"),
        ("sword", "Sword", "Man-at-Arms and other Kingdoms people, Warden"),
        ("butt", "Rifle butt", "Scout and other Industry people"), ("gears", "Clockwork arm", "Bronze Automaton"),
        ("lance", "Lance", "Knight"), ("colossus_strike", "Giant of bronze strikes", "Bronze Colossus"), ("procession_strike", "Barrel hammer", "Procession Giant"), ("crane_strike", "Wrecking ball", "Wrecking Crane"), ("ram", "Ram", "Covered Ram"), ("steam", "Boiler arm", "Steam Walker, Steam Tank"),
        ("squish", "Shot hits flesh", "Locals who are shot"), ("ping", "Shot hits metal", "Heavy locals who are shot"),
        ("chip", "Shot hits stone", "Local buildings that are shot"), ("splinter", "Shot hits wood", "Nothing yet"), ("flap", "Shot hits cloth", "Nothing yet"),
        ("blow_on_building", "Hit on a building", "Whatever strikes it"), ("blow_on_unit", "Hit on your unit", "Whatever strikes it")]),
    ("Guns and shots", [
        ("gun", "Bolt gun", "Gun Tower, Strider"), ("scatter", "Scatter gun", "Scatter Tower"),
        ("gazer", "Miniguns", "Gazer"), ("shutters", "Steel eyelid", "Gazer, while it loads"),
        ("grinder_build", "Meat mill, filling up", "Grinder"), ("grinder", "Meat mill, letting go", "Grinder"),
        ("mortar", "Mortar", "Mortar, Steam Tank"), ("cannon", "Cannon", "Juggernaut, Citadel"),
        ("great_gun", "Great gun", "Siegebreaker, Worldbreaker"), ("rail", "Spike rail", "Impaler"), ("rail_build", "Spike rail, drawn back", "Impaler"),
        ("rifle", "Rifle", "Marksman, Fusilier, Machine Gunner"), ("spit", "Spit", "Spitter"),
        ("heave", "Heave", "Lobber"), ("bow", "Bow", "Archer, Crossbowman"), ("sling", "Sling", "Stone throwers"),
        ("beam", "Sun beam", "Sun Mirror")]),
    ("Explosions and collapses", [
        ("explosion", "Explosion", "Martyr and other large blasts"), ("burst", "Small burst", "Somebody who bursts"),
        ("landing", "Shell lands", "Mortar, Lobber"), ("collapse", "Collapse", "Buildings"), ("stalker_death", "Stalker dies", "Stalker"), ("breaker_death", "Breaker dies", "Breaker"),
        ("strider_death", "Strider dies", "Strider"), ("revenant_death", "Revenant dies", "Revenant"), ("impaler_death", "Impaler dies", "Impaler"),
        ("colossus_death", "Giant of bronze falls", "Bronze Colossus"), ("procession_death", "Giant of wood falls", "Procession Giant"), ("crane_death", "Crane falls", "Wrecking Crane")]),
    ("Deaths", [
        ("small_death", "Small death", "Whoever has none of their own"), ("large_death", "Large death", "Your units, heavy locals"),
        ("death_city", "City-States death", "Spear Guard, Archer"), ("death_kingdom", "Kingdoms death", "Man-at-Arms, Crossbowman"),
        ("death_industry", "Industry death", "Fusilier, Scout"), ("death_clockwork", "Clockwork death", "Bronze Automaton"),
        ("death_horse", "Horse death", "Knight and riders"), ("motor_death", "Motorbike death", "Dispatch Rider"), ("death_timber", "Timber death", "Covered Ram"),
        ("death_boiler", "Boiler death", "Steam Walker, Steam Tank")]),
    ("Steps", [
        ("step_heavy", "Heavy boots", "Mauler, Bulwark, Warden, Grinder"), ("breaker_step", "Breaker step", "Breaker"), ("step_light", "Light boots", "Marksman"),
        ("step_claws", "Claws on the ground", "Lure"), ("revenant_step", "Revenant step", "Revenant"), ("impaler_step", "Cart wheels", "Impaler"),
        ("colossus_step", "Bronze foot", "Bronze Colossus"), ("procession_step", "Wooden foot", "Procession Giant"), ("crane_step", "Crane tracks", "Wrecking Crane"), ("stalker_step", "Stalker step", "Stalker"), ("step_wet", "Wet feet", "Spitter"),
        ("step_walker", "Metal legs", "Worker, Woodcutter, Quarrier"), ("step_wheel", "Wheels", "Lobber, Martyr, Mender"),
        ("servo_step", "Servo step", "Nobody now"), ("strider_step", "Strider step", "Strider"), ("servo_step_large", "Large servo step", "Behemoth"),
        ("servo_step_huge", "Huge servo step", "Juggernaut and other walking buildings"), ("giant_foot", "Giant foot", "Three or more giants")]),
    ("Crowds", [
        ("march_city_few", "City-States, a few marching", "Up to a dozen of them"), ("march_city", "City-States march", "Spear Guards on their way"), ("march_kingdom_few", "Kingdoms, a few marching", "Up to a dozen of them"), ("march_kingdom", "Kingdoms march", "Knights and Men-at-Arms on their way"),
        ("march_industry_few", "Industry, a few marching", "Up to a dozen of them"), ("march_industry", "Industry march", "Fusiliers on their way"), ("swarm", "Dozens of locals", "Any large crowd"),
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
PARTS = [("sounds", "Single"), ("many", "Many at once"), ("close", "When selected"),
         ("afar", "Selected, from far away")]


def files_of(stem):
    found = [stem] if os.path.exists(os.path.join(SOUNDS, stem + ".wav")) else []
    return found or sorted((os.path.basename(p)[:-4] for p in glob.glob(os.path.join(SOUNDS, stem + "_*.wav"))
                            if re.fullmatch(re.escape(stem) + r"_\d+", os.path.basename(p)[:-4])),
                           key=lambda n: int(n.rsplit("_", 1)[1]))


def number(text, key, usual):
    found = re.search(rf"^{key} = ([-\d.]+)$", text, re.M)
    return float(found[1]) if found else usual


def next_round():
    return len(glob.glob(os.path.join(HERE, "rounds", "*.json"))) + 1


def list_all():
    """What is on the page: its sounds, and the sets they are made of."""
    catalog, seen, plans = [], set(), []
    for group, entries in GROUPS:
        for id, name, who in entries:
            path = os.path.join(ROOT, "resources", "sound_data", id + ".tres")
            entry = {"id": id, "name": name, "who": who, "group": group, "parts": [], "makeup": 0.0, "variety": 0.0}
            stems = []
            if os.path.exists(path):
                text = open(path).read()
                entry["makeup"] = number(text, "makeup", 0.0)
                entry["blow"] = "is_blow = true" in text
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
                continue
            seen.add(stem)
            lengths = []
            for file in files:
                with wave.open(os.path.join(SOUNDS, file + ".wav")) as w:
                    assert (w.getframerate(), w.getnchannels(), w.getsampwidth()) == (32000, 1, 2)
                    lengths.append(w.getnframes())
            entry["parts"].append({
                "key": key, "title": title, "stem": stem, "files": files, "lengths": lengths,
                "loop": stem.startswith(LOOPS), "hits": 5 if key == "many" else 1})
        catalog.append(entry)
    return catalog, seen


def write_sounds(out):
    """catalog.json, and one .wav for each group of the list."""
    catalog, seen = list_all()
    with open(os.path.join(HERE, "..", "stacker", "game_sounds.json")) as file:
        stacked = json.load(file)
    for i, (group, _) in enumerate(GROUPS):
        name, data = f"sounds_{i + 1}.wav", b""
        for part in (part for entry in catalog if entry["group"] == group for part in entry["parts"]):
            part["wav"], part["from"] = name, len(data) // 2
            for file in part["files"]:
                with wave.open(os.path.join(SOUNDS, file + ".wav")) as w:
                    data += w.readframes(w.getnframes())
        with wave.open(os.path.join(out, name), "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(32000)
            w.writeframes(data)
    for entry in catalog:   # the recipe in art/stacker/units.json that it comes from
        entry["stack"] = next((stacked[p["stem"]]["from"] for p in entry["parts"] if p["stem"] in stacked), "")
    every = {re.sub(r"_\d+$", "", os.path.basename(p)[:-4]) for p in glob.glob(os.path.join(SOUNDS, "*.wav"))}
    print("not on the page, so add them to GROUPS:", sorted(every - seen) or "nothing")
    with open(os.path.join(out, "catalog.json"), "w") as f:
        f.write(f'{{"round": {next_round()}, "sounds": [\n' + ",\n".join(json.dumps(e) for e in catalog) + "\n]}\n")
