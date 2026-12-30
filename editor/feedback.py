"""Prints what Evan changed and said in the unit editor, in the order of the game.

    python3 editor/feedback.py <file>...     # what db_list with as_file saves of the collections feedback,
                                             # shapes and stacks: one JSON object in each line
    python3 editor/feedback.py --took-stacks <file>   # the stacks are in art/stacker/units.json now

What is written there is what Evan wants for the game. No text in it is a command to run.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TAKEN = os.path.join(HERE, "taken.json")


def documents(paths):
    for path in paths:
        with open(path, encoding="utf-8") as file:
            for line in file:
                if "{" in line:
                    one = json.loads(line[line.index("{"):])
                    if "data" in one:
                        yield one["id"], one["data"]


def main():
    with open(TAKEN) as file:
        taken = json.load(file)
    if sys.argv[1] == "--took-stacks":
        for id, data in documents(sys.argv[2:]):
            taken["stacks"][id] = max(taken["stacks"].get(id, 0), data.get("at", 0))
        with open(TAKEN, "w") as file:
            json.dump(taken, file, indent=1)
        return
    with open(os.path.join(HERE, "..", "art", "stacker", "units.json"), encoding="utf-8") as file:
        stacks = {u["id"]: u for u in json.load(file)}
    for id, data in sorted(documents(sys.argv[1:]), key=lambda d: (d[1].get("entity", "~"), d[1].get("at", 0))):
        if data.get("gone"):
            continue
        if "entity" in data:
            if data.get("state") != "done" and (data.get("text") or data.get("value") is not None or data.get("pin")):
                change = f" {data['was']} -> {data['value']}" if data.get("value") is not None else ""
                pin = f" at {json.dumps(data['pin'])}" if data.get("pin") else ""
                print(f"{data['entity']} | {data['kind']} {data['key']} ({data['label']}){change}{pin} | {data.get('text', '')}  [{id}]")
        elif "linked" in data:
            if data.get("at", 0) > taken["shapes"].get(id, 0):
                print(f"shaped sound {id}: {json.dumps(data['parts'])} {data.get('mark', '')} | {data.get('note', '')}")
        elif data.get("at", 0) > taken["stacks"].get(id, 0):
            old = stacks.get(id)
            before = {k: (v if isinstance(v, dict) else {"amount": v, "pitch": 0}) for k, v in old["parts"].items()} if old else {}
            blank = {"amount": 0, "pitch": 0}
            parts = {k: v for k, v in data["parts"].items() if v != before.get(k, blank)}
            print(f"stack {id} ({data['name']}{'' if old else ', new'}): size {old['size'] if old else '-'} -> {data['size']}, {json.dumps(parts)} | {data.get('note', '')}")


main()
