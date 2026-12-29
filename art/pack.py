"""Makes a model file smaller without a visible difference, because units hold a mesh for each of
their many poses. What two poses have in common is stored once, and what needs no more than 16 bits
gets no more. `export` in kit.py does this to every file."""
import hashlib, json, struct
import numpy

FLOAT, SHORT, WORD = 5126, 5122, 5123
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
TYPE = {5120: "i1", 5121: "u1", SHORT: "<i2", WORD: "<u2", 5125: "<u4", FLOAT: "<f4"}


def _smaller(name, a, v):
    """The numbers of one attribute in fewer bits, with what the file has to say about them."""
    if name == "NORMAL" and v.dtype == "<f4":
        v = numpy.pad(numpy.round(v * 32767).astype("<i2"), ((0, 0), (0, 1)))
        return v, {"componentType": SHORT, "normalized": True}, 8
    if name.startswith("COLOR") and v.dtype == "<u2":      # Godot keeps no more than 8 bits of a color
        return numpy.round(v / 257).astype("u1"), {"componentType": 5121, "normalized": True}, None
    if name.startswith("TEXCOORD") and v.dtype == "<f4" and v.min() >= 0 and v.max() <= 1:
        return numpy.round(v * 65535).astype("<u2"), {"componentType": WORD, "normalized": True}, None
    return v, {}, None


def pack(path):
    data = open(path, "rb").read()
    n = struct.unpack("<I", data[12:16])[0]
    j, raw = json.loads(data[20:20 + n]), data[28 + n:]
    names, indices = {}, set()
    for mesh in j["meshes"]:
        for p in mesh["primitives"]:
            names.update({i: k for k, i in p["attributes"].items()})
            indices.add(p["indices"])
    out, views, accessors, places, new = bytearray(), [], [], {}, {}
    for i, a in enumerate(j["accessors"]):
        view, w = j["bufferViews"][a["bufferView"]], WIDTH[a["type"]]
        assert "byteStride" not in view and "sparse" not in a
        at = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        v = numpy.frombuffer(raw, TYPE[a["componentType"]], a["count"] * w, at).reshape(-1, w)
        v, says, stride = _smaller(names.get(i, ""), a, v)
        a = {k: x for k, x in {**a, **says}.items() if k not in ("bufferView", "byteOffset")}
        if says:
            a.pop("min", None); a.pop("max", None)
        made = v.tobytes()
        key = hashlib.md5(made + json.dumps(a, sort_keys=True).encode()).digest()
        if key not in places:
            view = {"buffer": 0, "byteOffset": len(out), "byteLength": len(made)}
            if i in names:
                view["target"] = 34962
            elif i in indices:
                view["target"] = 34963
            if stride:
                view["byteStride"] = stride
            out += made + bytes(-len(made) % 4)
            views.append(view)
            places[key] = len(accessors)
            accessors.append({"bufferView": len(views) - 1, **a})
        new[i] = places[key]
    for mesh in j["meshes"]:
        for p in mesh["primitives"]:
            p["attributes"] = {k: new[i] for k, i in p["attributes"].items()}
            p["indices"] = new[p["indices"]]
    for motion in j.get("animations", []):
        for s in motion["samplers"]:
            s["input"], s["output"] = new[s["input"]], new[s["output"]]
    j.update(accessors=accessors, bufferViews=views, buffers=[{"byteLength": len(out)}])
    j["extensionsUsed"] = sorted({*j.get("extensionsUsed", []), "KHR_mesh_quantization"})
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(out), b"BIN\0") + out)
