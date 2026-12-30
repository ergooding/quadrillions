"""Turns what Evan did on the page into the next round, for the game.

    python3 art/shaper/take.py <file>        # the documents of the page's collection "shapes", as db_list
                                             # with as_file saves them: one JSON object in each line
    python3 art/sounds.py                    # then makes the game's files

It has to run on the same sounds that the page was made from. It writes art/shaper/rounds/NN.json, which
apply.js explains, and prints what a slider can't do: the notes. Those are for whoever runs it.
"""
import json
import os
import sys

from build import HERE, list_all, next_round


def main():
    catalog, _ = list_all()
    known = {entry["id"]: entry for entry in catalog}
    docs = {}
    for line in open(sys.argv[1]):
        start = line.find("{")
        if start >= 0:
            doc = json.loads(line[start:])
            docs[doc["id"]] = doc["data"]
    taken_at = os.path.join(HERE, "..", "..", "editor", "taken.json")
    with open(taken_at) as file:
        taken = json.load(file)
    # What was brought in before is in the game already, and the page doesn't count it any more.
    docs = {id: doc for id, doc in docs.items() if "linked" in doc and doc.get("at", 0) > taken["shapes"].get(id, 0)}
    seen = {id: doc.get("at", 0) for id, doc in docs.items()}
    shapes = {}
    for id, entry in known.items():
        doc = docs.pop(id, None)
        if doc is None:
            continue
        volumes = set()
        for part in entry["parts"]:
            settings = dict(doc["parts"].get("all" if doc["linked"] else part["key"], {}))
            if not settings:
                continue
            volume = settings.pop("volume", 0)
            shape = {"files": part["files"], "loop": part["loop"], "hits": part["hits"], "settings": settings}
            if settings.get("other"):
                other = known[settings["other"]]["parts"][0]
                shape["other"] = {"files": other["files"], "loop": other["loop"]}
            shapes[part["stem"]] = {**shape, "volume": volume, "raised": 0}
            volumes.add(volume)
        print(f"{entry['name']} ({id}):", f"volume {sorted(volumes)}" if volumes else "no change",
              f"[{doc['mark']}]" if doc.get("mark") else "", f"NOTE: {doc['note']}" if doc.get("note") else "")
    taken["shapes"].update(seen)
    with open(taken_at, "w") as file:
        json.dump(taken, file, indent=1)
    if docs:
        print("not in the game any more:", ", ".join(docs))
    if not shapes:
        sys.exit("nothing to take")
    path = os.path.join(HERE, "rounds", f"{next_round():02}.json")
    with open(path, "w") as file:
        file.write("{\n" + ",\n".join(f"  {json.dumps(k)}: {json.dumps(v)}" for k, v in shapes.items()) + "\n}\n")
    print("wrote", os.path.relpath(path), "with", len(shapes), "sets")


main()
