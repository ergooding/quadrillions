"""Measures what every model is made of, by how much of its surface shows each material, and writes it
to resources/materials/made_of.tres. The game takes the material of a thing from there, see MadeOf.
Without Blender: python3 art/made_of.py, with numpy. export.sh runs it after every export. It prints the
models that changed, so that a surprise is seen at once, and all of them with "all" behind it.
With "parts" and the name of a model, it prints the materials to stack its sounds from instead, for
art/stacker/units.json.

Which tiles belong to which material is in the files in resources/materials/.
"""
import glob, json, os, re, struct, sys
import numpy

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = os.path.join(HERE, "..", "resources", "materials")
MODELS = os.path.join(HERE, "..", "resources", "models")
FIRST = 100                                   # tiles of made.png count from here, see kit.py
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
TYPE = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}


def tiles():
    """Number of a tile -> the material it belongs to. The order of the tiles is that of kit.py."""
    kit = open(os.path.join(HERE, "kit.py"), encoding="utf-8").read()
    made = re.findall(r'"(\w+)"', re.search(r"^MADE = \[(.*?)\]", kit, re.M | re.S).group(1))
    owner = {}
    for path in sorted(glob.glob(os.path.join(FOLDER, "*.tres"))):
        text = open(path, encoding="utf-8").read()
        found = re.search(r"^tiles = PackedStringArray\((.*?)\)", text, re.M)
        for tile in re.findall(r'"(\w+)"', found.group(1)) if found else []:
            assert tile in made, "%s names the tile %s, which kit.py doesn't have" % (path, tile)
            assert tile not in owner, "the tile %s has two materials" % tile
            owner[tile] = re.search(r'^id = "(\w+)"', text, re.M).group(1)
    assert len(owner) == len(made), "without a material: %s" % (set(made) - set(owner))
    return {FIRST + i: owner[tile] for i, tile in enumerate(made)}


def shows(name, names):
    """True for the parts one sees of it when it is new: no upgrades, and one pose of what moves by poses."""
    if name.startswith("graft") or re.search(r"_\d(_\w+)?$", name) and re.match(r"(damage|speed|range|fire|piercing|\w*_?radius)_", name):
        return False
    return name == "idle" if "idle" in names else True


def measure(path, owner):
    data = open(path, "rb").read()
    n = struct.unpack("<I", data[12:16])[0]
    j, raw = json.loads(data[20:20 + n]), data[28 + n:]

    def read(i):
        a = j["accessors"][i]
        view, w, kind = j["bufferViews"][a["bufferView"]], WIDTH[a["type"]], numpy.dtype(TYPE[a["componentType"]])
        step = view.get("byteStride", kind.itemsize * w)
        at = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        rows = numpy.frombuffer(raw, "u1", step * (a["count"] - 1) + kind.itemsize * w, at)
        return numpy.lib.stride_tricks.as_strided(rows, (a["count"], kind.itemsize * w), (step, 1)).copy().view(kind)

    names = {node.get("name", "") for node in j["nodes"]}
    area = {}
    for node in j["nodes"]:
        if "mesh" not in node or not shows(node.get("name", ""), names):
            continue
        for p in j["meshes"][node["mesh"]]["primitives"]:
            spots, faces = read(p["attributes"]["POSITION"]).astype(float), read(p["indices"]).reshape(-1, 3)
            if "COLOR_0" not in p["attributes"]:
                continue
            tile = numpy.round(read(p["attributes"]["COLOR_0"])[:, 3].astype(float)).astype(int)
            a, b, c = (spots[faces[:, k]] for k in range(3))
            size = numpy.linalg.norm(numpy.cross(b - a, c - a), axis=1) / 2
            for t in numpy.unique(tile[faces[:, 0]]):
                if t in owner:
                    area[owner[t]] = area.get(owner[t], 0.0) + float(size[tile[faces[:, 0]] == t].sum())
    total = sum(area.values())
    return {k: round(v / total, 2) for k, v in sorted(area.items(), key=lambda x: -x[1]) if v / total >= .005} if total else {}


# What the materials are called in art/stacker/stack.js. It has nothing for stone yet.
STACKED = {"metal": "metal", "wood": "wood", "cloth": "cloth", "flesh": "clay"}


def parts(name, owner):
    """Amounts to begin with. What shows less is still heard, so they are closer together than the shares."""
    shares = {STACKED[k]: v for k, v in measure(os.path.join(MODELS, name + ".glb"), owner).items() if k in STACKED}
    most = max(shares.values())
    amounts = {k: round((v / most) ** .5 * 16) * 5 for k, v in shares.items()}
    return {k: v for k, v in amounts.items() if v >= 15}


if __name__ == "__main__":
    owner = tiles()
    if sys.argv[1:2] == ["parts"]:
        for name in sys.argv[2:]:
            print('"%s": %s' % (name, json.dumps({"parts": parts(name, owner)})))
        sys.exit()
    out = os.path.join(FOLDER, "made_of.tres")
    before = open(out, encoding="utf-8").read().splitlines() if os.path.exists(out) and "all" not in sys.argv else []
    before = {line.rstrip(",") for line in before}
    lines = []
    for path in sorted(glob.glob(os.path.join(MODELS, "*.glb"))):
        shares = measure(path, owner)
        if shares:
            name = os.path.basename(path)[:-4]
            lines.append('"%s": {%s}' % (name, ", ".join('"%s": %.2f' % x for x in shares.items())))
            if lines[-1] not in before:
                print("%-18s %s" % (name, "  ".join("%s %d%%" % (k, round(v * 100)) for k, v in shares.items())))
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write('[gd_resource type="Resource" script_class="MadeOf" load_steps=2 format=3]\n\n'
                '[ext_resource type="Script" path="res://scripts/made_of.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n'
                "shares = {\n%s\n}\n" % ",\n".join(lines))
