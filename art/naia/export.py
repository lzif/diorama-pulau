"""Run in Blender 4.3 with a rigged scene, either after build.py or on an edited blend."""

import bpy
import json
import struct
from pathlib import Path

HERE = Path(__file__).resolve().parent
DEST = HERE.parents[1] / "godot-diorama/naia/naia.vrm"


def export():
    glb = HERE / "build/naia.glb"
    glb.parent.mkdir(exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(glb),
        export_format="GLB",
        export_yup=True,
        export_morph=True,
        export_morph_normal=True,
        export_skins=True,
        export_animations=False,
        export_all_influences=False,
        export_def_bones=False,
        export_texcoords=True,
    )
    data = glb.read_bytes()
    end = 20 + struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:end])
    nodes = {node["name"]: i for i, node in enumerate(doc["nodes"])}
    bones = {b.name: {"node": nodes[b.name]} for b in bpy.data.objects["Rig"].data.bones}
    doc.setdefault("extensionsUsed", []).extend(["VRMC_vrm", "VRMC_materials_mtoon"])
    doc.setdefault("extensions", {})["VRMC_vrm"] = {
        "specVersion": "1.0",
        "meta": {
            "name": "Naia",
            "authors": ["Diorama Pulau"],
            "version": "0.1",
            "modification": "allowModificationRedistribution",
            "allowRedistribution": True,
            "licenseUrl": "https://vrm.dev/licenses/1.0/",
        },
        "humanoid": {"humanBones": bones},
        "expressions": {
            "preset": {
                "blink": {
                    "isBinary": False,
                    "morphTargetBinds": [{"node": nodes["Eyes"], "index": 0, "weight": 1.0}],
                }
            }
        },
    }
    for mat in doc["materials"]:
        rgb = mat["pbrMetallicRoughness"]["baseColorFactor"][:3]
        mat.setdefault("extensions", {})["VRMC_materials_mtoon"] = {
            "specVersion": "1.0",
            "shadeColorFactor": [a * b for a, b in zip(rgb, (0.74, 0.57, 0.56))],
            "shadingShiftFactor": 0.10,
            "shadingToonyFactor": 0.92,
        }
    raw = json.dumps(doc, separators=(",", ":")).encode()
    raw += b" " * (-len(raw) % 4)
    chunk = struct.pack("<I4s", len(raw), b"JSON") + raw + data[end:]
    DEST.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(chunk)) + chunk)


if __name__ == "__main__":
    export()
