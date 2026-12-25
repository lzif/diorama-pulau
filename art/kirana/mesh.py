"""Loft surfaces and export a skinned, morphable glTF 2.0 to Godot.

Draft space uses the front elevation. X goes right, Y down, Z towards the
viewer. Head patterns use a larger scale. Only the final buffers are metric.
"""
import json
import struct
from collections import defaultdict
from pathlib import Path

import numpy as np

UNIT = 1.56 / 664
DETAIL = 2.92
TAU = 2 * np.pi
PARTS = {}
BONES = {}


def joint(name, xyz, parent=None):
    BONES[name] = (np.array(xyz), parent)


joint("Hips", (0, 358, 0))
joint("Spine", (0, 315, 0), "Hips")
joint("Chest", (0, 239, 0), "Spine")
joint("Neck", (0, 118, 0), "Chest")
joint("Head", (0, 94, 0), "Neck")
for side, sign in [("Left", 1), ("Right", -1)]:
    joint(side+"UpperArm", (sign*51, 148, -10), "Chest")
    joint(side+"LowerArm", (sign*77, 230, -14), side+"UpperArm")
    joint(side+"Hand", (sign*114, 331, -3), side+"LowerArm")
    joint(side+"UpperLeg", (sign*36, 358, 0), "Hips")
    joint(side+"LowerLeg", (sign*36, 490, 6), side+"UpperLeg")
    joint(side+"Foot", (sign*47, 681, -5), side+"LowerLeg")


def vec(*args):
    return np.stack(np.broadcast_arrays(*args), axis=-1)


def norm(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-10)


def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def bell(x):
    return np.exp(-x*x)


def curve(points, t):
    """Cardinal cubic through the control rings."""
    p = np.array(points)
    k = np.clip(t, 0, 1)*(len(p)-1)
    i = np.minimum(k.astype(int), len(p)-2)
    f = (k-i)[..., None]
    a, b, c, d = p[np.maximum(0, i-1)], p[i], p[i+1], p[np.minimum(len(p)-1, i+2)]
    return tuple(np.moveaxis(b+.5*f*(c-a+f*(2*a-5*b+4*c-d+f*(3*(b-c)+d-a))), -1, 0))


def section(rows, height):
    # Convert nonuniform Y samples into spline parameters.
    y = np.array(rows)[:, 0]
    params = np.linspace(0, 1, len(y)*8+1)
    samples = curve(rows, params)[0]
    return curve(rows, np.interp(height, samples, params))[1:]


def metric(points):
    return (points - [0, 732, 0])*[UNIT, -UNIT, UNIT]


def grid(n, m):
    return np.meshgrid(np.linspace(0, 1, n+1), np.linspace(0, 1, m+1))


def dual(a, b, w):
    return {a: 1-w, b: w}


def surface(part, mat, pos, bind="Head", shapes=None, uv=None, flip=False, ring=False, head=False):
    """Register one patch. Morph values are displacements in pattern units."""
    shapes = shapes or {}
    m, n = np.array(pos.shape[:2])-1
    if uv is None:
        uv = vec(*grid(n, m))
    if head:
        pos = (pos-[0, 946, 0])/DETAIL+[0, 68, 0]
    # Continuous lumbar curve shared across the fitted pieces.
    if part in ("Midriff", "Compass", "Sail", "Belt", "Tide", "Mini", "Trim", "Shorts"):
        pos[..., 2] += 10*bell((pos[..., 1]-234)/49)
        x,y,z = np.moveaxis(pos,-1,0)
        flare = smooth(244,322,y)
        bust = bell((y-177)/28)
        x *= 1+.109*flare+.106*bust
        z *= 1+.09*flare+.15*bust*smooth(0,35,z)
        # Clearance over the lumbar curve, including the skirt under the belt.
        z -= 5.2*smooth(-8,-27,z)*bell((y-265)/20)
    if part=="Gloves":
        x,y,z = np.moveaxis(pos,-1,0)
        cx,cz = section([(281,98,-10),(304,107,-7),(329,114,-3),(352,118,-1),(365,121,-1)],y)
        gain = .28*smooth(375,283,y)
        x += (x-np.sign(x)*cx)*gain
        z += (z-cz)*gain*.8
    if callable(bind):
        bind = bind(*np.moveaxis(pos, -1, 0))
    if isinstance(bind, str):
        bind = {bind: 1}
    weights = np.zeros((*pos.shape[:2], 4))
    bones = np.zeros_like(weights, dtype=np.uint8)
    for i, (bone, w) in enumerate(bind.items()):
        weights[..., i] = w
        bones[..., i] = list(BONES).index(bone)
    assert np.allclose(weights.sum(-1), 1) and weights.min() >= -1e-7
    p = metric(pos)
    dv, du = np.gradient(p, axis=(0, 1))
    if ring:
        du[:, 0] = du[:, -1] = (p[:, 1]-p[:, -2])*.5
    normals = norm(np.cross(du, dv) if flip else np.cross(dv, du))
    j = np.arange(p.size//3).reshape(m+1, n+1)[:-1, :-1, None]
    faces = (j+[0, n+1, 1, 1, n+1, n+2]).reshape(-1, 3)
    attrs = dict(POSITION=p, NORMAL=normals, TEXCOORD_0=uv, JOINTS_0=bones, WEIGHTS_0=weights)
    attrs.update({key: d*[UNIT, -UNIT, UNIT]/(DETAIL if head else 1) for key, d in shapes.items()})
    attrs = {k: a.reshape(-1, a.shape[-1]) for k, a in attrs.items()}
    assert all(len(a) == p.size//3 and np.isfinite(a).all() for a in attrs.values())
    PARTS.setdefault(part, defaultdict(list))[mat].append((attrs, faces[:, ::-1] if flip else faces))


def tube(part, mat, path, bind="Head", radius=1, n=8, steps=3, head=False, shapes=None, axis=(0, 0, 1)):
    """Swept round trim. The fourth control coordinate varies its radius."""
    u, v = grid(n, (len(path)-1)*steps)
    x, y, z, *w = curve(path, v)
    c = vec(x, y, z)
    tangent = norm(np.gradient(c, axis=0))
    e = norm(np.cross(tangent, axis))
    f = np.cross(e, tangent)
    r = w[0] if w else radius
    p = c + (np.cos(TAU*u)*r)[..., None]*e + (np.sin(TAU*u)*r)[..., None]*f
    surface(part, mat, p, bind, shapes(p) if shapes else None, ring=True, head=head)


def export(filename="kirana.glb"):
    """Group by material, preserving per-part names and target order."""
    data = bytearray()
    doc = dict(asset={"version": "2.0"}, scene=0, scenes=[{"nodes": [0]}],
               nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[])
    materials = {}

    def buffer(a, kind="VEC3", dtype="<f4"):
        a = np.ascontiguousarray(a, dtype=dtype)
        data.extend(bytes(-len(data) % 4))
        doc["bufferViews"].append(dict(buffer=0, byteOffset=len(data), byteLength=a.nbytes))
        data.extend(a.tobytes())
        desc = dict(bufferView=len(doc["bufferViews"])-1, type=kind, count=len(a),
                    componentType={"<f4": 5126, "<u2": 5123, "u1": 5121}[dtype])
        if kind == "VEC3":
            desc.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        doc["accessors"].append(desc)
        return len(doc["accessors"])-1

    matrices = []
    for name, (pos, parent) in BONES.items():
        p = metric(pos)
        rel = p-metric(BONES[parent][0]) if parent else p
        doc["nodes"].append(dict(name=name, translation=rel.tolist()))
        if parent:
            doc["nodes"][list(BONES).index(parent)].setdefault("children", []).append(len(matrices))
        matrix = np.eye(4)
        matrix[3, :3] = -p
        matrices.append(matrix)
    doc["skins"] = [dict(joints=list(range(len(BONES))), inverseBindMatrices=buffer(matrices, "MAT4"))]
    count = 0
    layout = {"POSITION": "VEC3", "NORMAL": "VEC3", "TEXCOORD_0": "VEC2",
              "JOINTS_0": "VEC4", "WEIGHTS_0": "VEC4"}
    for name, groups in PARTS.items():
        doc["scenes"][0]["nodes"].append(len(doc["nodes"]))
        doc["nodes"].append(dict(name=name, mesh=len(doc["meshes"]), skin=0))
        keys = sorted({key for pieces in groups.values() for a, _ in pieces for key in a} - layout.keys())
        mesh = dict(name=name, primitives=[])
        if keys:
            mesh.update(extras={"targetNames": keys}, weights=[0]*len(keys))
        doc["meshes"].append(mesh)
        for mat, pieces in groups.items():
            if mat not in materials:
                materials[mat] = len(materials)
                doc["materials"].append(dict(name=mat))
            indices, offset = [], 0
            for a, faces in pieces:
                indices.append(faces+offset)
                offset += len(a["POSITION"])
                count += len(faces)
            assert offset < 65536
            attrs = {k: buffer(np.concatenate([a[k] for a, _ in pieces]), kind,
                               "u1" if k == "JOINTS_0" else "<f4") for k, kind in layout.items()}
            prim = dict(attributes=attrs, material=materials[mat],
                        indices=buffer(np.concatenate(indices).ravel(), "SCALAR", "<u2"))
            if keys:
                prim["targets"] = [dict(POSITION=buffer(np.concatenate([
                    a[key] if key in a else np.zeros_like(a["POSITION"]) for a, _ in pieces
                ]))) for key in keys]
            mesh["primitives"].append(prim)
    data.extend(bytes(-len(data) % 4))
    doc["buffers"] = [{"byteLength": len(data)}]
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" "*(-len(header) % 4)
    path = Path(__file__).resolve().parents[2]/"godot-diorama/naia/kirana"/filename
    with path.open("wb") as f:
        f.write(struct.pack("<4sIII4s", b"glTF", 2, 28+len(header)+len(data), len(header), b"JSON"))
        f.write(header)
        f.write(struct.pack("<I4s", len(data), b"BIN"))
        f.write(data)
    print(path.name, len(PARTS), "parts,", count, "triangles")
