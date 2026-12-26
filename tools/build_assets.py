#!/usr/bin/env python3
"""Onslaught asset pipeline.

OpenSCAD (.scad) -> OFF -> Python post-process -> textured Wavefront OBJ.

For every model:
  * each part (module) is rendered by OpenSCAD to an OFF mesh,
  * faces get consistent outward winding,
  * coordinates are converted from OpenSCAD (Z-up, +Y forward) to Godot frame
    (Y-up, -Z forward, meters),
  * UVs are box-projected into a material tile of the model's texture atlas,
  * OBJ + MTL are written and the atlas PNG (procedural texture) is saved.

Usage:  python build_assets.py [--only name1,name2]
"""
import argparse
import json
import os
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))

import materials  # noqa: E402
import config  # noqa: E402

ROOT = TOOLS.parent
PROJECT = ROOT
SCAD_DIR = TOOLS / "scad"
MODELS_DIR = PROJECT / "assets" / "models"
TEX_DIR = PROJECT / "assets" / "textures"
TMP = TOOLS / ".build_tmp"
OPENSCAD = os.environ.get("OPENSCAD_EXE", "D:/OpenSCAD/openscad.com")

TILE = 128
COLS = 4

_geo_cache = {}


# ----------------------------------------------------------------- OpenSCAD io
def render_off(scad_rel, module):
    scad_path = (SCAD_DIR / scad_rel).resolve()
    if not scad_path.exists():
        raise FileNotFoundError(scad_path)
    TMP.mkdir(parents=True, exist_ok=True)
    rel = os.path.relpath(scad_path, TMP).replace("\\", "/")
    wrapper = TMP / f"wrap_{scad_path.stem}__{module}.scad"
    wrapper.write_text(f"use <{rel}>\n$fn = 10;\n{module}();\n", encoding="utf-8")
    off = TMP / f"out_{scad_path.stem}__{module}.off"
    if off.exists():
        off.unlink()
    res = subprocess.run([OPENSCAD, "-q", "-o", str(off), str(wrapper)],
                         capture_output=True, text=True)
    if res.returncode != 0 or not off.exists() or off.stat().st_size == 0:
        raise RuntimeError(f"OpenSCAD failed for {scad_rel}:{module}\nSTDOUT:{res.stdout}\nSTDERR:{res.stderr}")
    if res.stderr.strip():
        # OpenSCAD warnings are useful but not fatal
        print(f"  [scad warn] {scad_path.stem}:{module}: {res.stderr.strip()[:300]}")
    return off


def parse_off(path):
    lines = path.read_text(encoding="utf-8", errors="ignore").splitlines()
    idx = 0
    while idx < len(lines) and (not lines[idx].strip() or lines[idx].lstrip().startswith("#")):
        idx += 1
    head = lines[idx].split()
    idx += 1
    if head[0] == "OFF":
        if len(head) >= 4:
            nv, nf = int(head[1]), int(head[2])
        else:
            hp = lines[idx].split()
            idx += 1
            nv, nf = int(hp[0]), int(hp[1])
    else:
        nv, nf = int(head[0]), int(head[1])
    verts = np.zeros((nv, 3), dtype=np.float64)
    for i in range(nv):
        p = lines[idx].split()
        idx += 1
        verts[i] = (float(p[0]), float(p[1]), float(p[2]))
    faces = []
    for _ in range(nf):
        p = lines[idx].split()
        idx += 1
        n = int(p[0])
        faces.append([int(x) for x in p[1:1 + n]])
    return verts, faces


# ------------------------------------------------------------------ mesh utils
def orient_mesh(verts, faces):
    """Return flip flags so every shell is wound consistently outwards."""
    nf = len(faces)
    edge_faces = defaultdict(list)
    for fi, f in enumerate(faces):
        m = len(f)
        for k in range(m):
            a, b = f[k], f[(k + 1) % m]
            if a == b:
                continue
            key = (a, b) if a < b else (b, a)
            edge_faces[key].append((fi, 1 if a < b else -1))
    adj = [[] for _ in range(nf)]
    for lst in edge_faces.values():
        if len(lst) == 2:
            (f1, d1), (f2, d2) = lst
            if f1 != f2:
                same = (d1 == d2)
                adj[f1].append((f2, same))
                adj[f2].append((f1, same))
    flips = [None] * nf
    for start in range(nf):
        if flips[start] is not None:
            continue
        flips[start] = False
        comp = [start]
        stack = [start]
        while stack:
            f = stack.pop()
            for g, same in adj[f]:
                if flips[g] is None:
                    flips[g] = flips[f] ^ same
                    stack.append(g)
                    comp.append(g)
        vol = 0.0
        for fi in comp:
            idx = list(faces[fi])
            if flips[fi]:
                idx.reverse()
            p = verts[idx]
            v0 = p[0]
            for k in range(1, len(idx) - 1):
                vol += float(np.dot(v0, np.cross(p[k], p[k + 1])))
        if vol < 0:
            for fi in comp:
                flips[fi] = not flips[fi]
    return flips


def to_godot(v):
    """OpenSCAD (x, y, z) Z-up/+Y-forward -> Godot (x, z, -y) Y-up/-Z-forward."""
    return np.array([v[0], v[2], -v[1]], dtype=np.float64)


def load_geometry(scad_rel, module):
    key = (scad_rel, module)
    if key in _geo_cache:
        return _geo_cache[key]
    off = render_off(scad_rel, module)
    verts, faces = parse_off(off)
    verts_g = np.column_stack([verts[:, 0], verts[:, 2], -verts[:, 1]])
    flips = orient_mesh(verts_g, faces)
    _geo_cache[key] = (verts_g, faces, flips)
    return _geo_cache[key]


# ------------------------------------------------------------------- OBJ build
class ObjAcc:
    def __init__(self):
        self.v = []
        self.vt = []
        self.vn = []
        self.faces = []  # (group, face line)


def add_part(acc, verts, faces, flips, mat_idx, group, cols, rows, tile_px):
    tile_m = materials.TILE_M_RESOLVED(mat_idx[1])
    base_v = len(acc.v)
    acc.v.extend(verts)
    inset = 1.0 / tile_px
    col = mat_idx[0] % cols
    row = mat_idx[0] // cols
    for fi, face in enumerate(faces):
        idx = list(face)
        if flips[fi]:
            idx.reverse()
        pts = verts[idx]
        n = np.zeros(3)
        m = len(idx)
        for k in range(m):
            a = pts[k]
            b = pts[(k + 1) % m]
            n[0] += (a[1] - b[1]) * (a[2] + b[2])
            n[1] += (a[2] - b[2]) * (a[0] + b[0])
            n[2] += (a[0] - b[0]) * (a[1] + b[1])
        ln = np.linalg.norm(n)
        if ln < 1e-12:
            continue
        n /= ln
        acc.vn.append(n)
        vn_i = len(acc.vn)
        vt_ids = []
        ax, ay, az = abs(n[0]), abs(n[1]), abs(n[2])
        for p in pts:
            if ay >= ax and ay >= az:
                u, v = p[0], p[2]
            elif az >= ax:
                u, v = p[0], p[1]
            else:
                u, v = p[2], p[1]
            fu = (u / tile_m) % 1.0
            fv = (v / tile_m) % 1.0
            fu = inset + (1.0 - 2.0 * inset) * fu
            fv = inset + (1.0 - 2.0 * inset) * fv
            U = (col + fu) / cols
            V = 1.0 - (row + fv) / rows
            acc.vt.append((U, V))
            vt_ids.append(len(acc.vt))
        for k in range(1, m - 1):
            a, b, c = idx[0], idx[k], idx[k + 1]
            acc.faces.append((group, f"f {base_v + a + 1}/{vt_ids[0]}/{vn_i} "
                                    f"{base_v + b + 1}/{vt_ids[k]}/{vn_i} "
                                    f"{base_v + c + 1}/{vt_ids[k + 1]}/{vn_i}"))


def dump_obj(acc, path, mtl_rel, obj_name, mtl_name):
    lines = [
        f"# Onslaught asset: {obj_name}",
        "# Frame: Y-up, -Z forward (Godot), units: meters",
        f"mtllib {mtl_rel}",
        f"o {obj_name}",
    ]
    lines += [f"v {p[0]:.5f} {p[1]:.5f} {p[2]:.5f}" for p in acc.v]
    lines += [f"vt {t[0]:.6f} {t[1]:.6f}" for t in acc.vt]
    lines += [f"vn {n[0]:.4f} {n[1]:.4f} {n[2]:.4f}" for n in acc.vn]
    lines.append(f"usemtl {mtl_name}")
    cur = None
    for group, fl in acc.faces:
        if group != cur:
            lines.append(f"g {group}")
            cur = group
        lines.append(fl)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def dump_mtl(path, mtl_name, tex_rel):
    path.write_text(
        "# Onslaught material\n"
        f"newmtl {mtl_name}\n"
        "Kd 0.9 0.9 0.9\n"
        "Ks 0.12 0.12 0.12\n"
        "Ns 20.0\n"
        "d 1.0\n"
        "illum 2\n"
        f"map_Kd {tex_rel}\n",
        encoding="utf-8",
    )


def rel_posix(from_dir, target):
    return Path(os.path.relpath(target, from_dir)).as_posix()


# ----------------------------------------------------------------- model build
def build_model(spec, manifest):
    group = spec["group"]
    name = spec["name"]
    team = spec.get("team")
    fmt = (lambda m: m.format(team=team)) if team else (lambda m: m)
    parts = [(module, fmt(mat).strip(), grp) for module, mat, grp in spec["parts"]]
    mats = []
    for _, mat, _ in parts:
        if mat not in mats:
            mats.append(mat)

    # 1. texture atlas
    atlas, rows = materials.build_atlas(mats, TILE, COLS)
    tex_dir = TEX_DIR / group
    tex_dir.mkdir(parents=True, exist_ok=True)
    tex_path = tex_dir / f"{name}.png"
    atlas.save(tex_path, optimize=True)

    # 2. geometry -> accumulators
    mat_idx = {m: (i, m) for i, m in enumerate(mats)}
    split = spec.get("split", False)
    model_dir = MODELS_DIR / group
    out_dir = (model_dir / name) if split else model_dir
    out_dir.mkdir(parents=True, exist_ok=True)

    acc = ObjAcc()
    part_accs = defaultdict(ObjAcc)
    tri_count = 0
    for module, mat, grp in parts:
        verts, faces, flips = load_geometry(spec["scad"], module)
        add_part(acc, verts, faces, flips, mat_idx[mat], grp, COLS, rows, TILE)
        tri_count += mesh_tri_count(faces)
        if split:
            add_part(part_accs[grp], verts, faces, flips, mat_idx[mat], grp, COLS, rows, TILE)

    # 3. write OBJ + MTL
    mtl_name = f"{name}_mat"
    obj_name = name
    obj_path = out_dir / f"{name}.obj"
    mtl_path = out_dir / f"{name}.mtl"
    if split:
        tex_rel = rel_posix(out_dir, tex_path)
    else:
        tex_rel = rel_posix(model_dir, tex_path)
    dump_mtl(mtl_path, mtl_name, tex_rel)
    dump_obj(acc, obj_path, mtl_path.name, obj_name, mtl_name)

    part_files = []
    if split:
        parts_dir = out_dir / "parts"
        parts_dir.mkdir(exist_ok=True)
        for bone, pacc in part_accs.items():
            pobj = parts_dir / f"{bone}.obj"
            pmtl = parts_dir / f"{bone}.mtl"
            dump_mtl(pmtl, mtl_name, rel_posix(parts_dir, tex_path))
            dump_obj(pacc, pobj, pmtl.name, f"{name}_{bone}", mtl_name)
            part_files.append((bone, rel_posix(out_dir, pobj)))

    manifest[name] = {
        "group": group,
        "obj": rel_posix(MODELS_DIR, obj_path),
        "mtl": rel_posix(MODELS_DIR, mtl_path),
        "texture": rel_posix(TEX_DIR, tex_path),
        "texture_size": [atlas.width, atlas.height],
        "triangles": tri_count,
        "materials": mats,
        "parts": [p[0] for p in part_files] if split else None,
    }
    print(f"  built {name:26s} tris={tri_count:5d} atlas={atlas.width}x{atlas.height} mats={len(mats)}")


def mesh_tri_count(faces):
    return sum(max(0, len(f) - 2) for f in faces)


# ---------------------------------------------------------------- metadata
def write_skeleton(spec, manifest):
    sk = config.SKELETON
    out_dir = MODELS_DIR / "characters" / spec["name"]
    bones = []
    for b in sk["bones"]:
        entry = {
            "name": b["name"],
            "parent": b.get("parent"),
            "position": [round(float(c), 4) for c in (b["pos"][0], b["pos"][2], -b["pos"][1])],
            "tail": [round(float(c), 4) for c in (b["tail"][0], b["tail"][2], -b["tail"][1])],
            "hit_group": b["hit_group"],
            "damage_multiplier": b["damage_multiplier"],
            "collider_radius": b["radius"],
        }
        bones.append(entry)
    used = {}
    for module, mat, bone in spec["parts"]:
        used.setdefault(bone, []).append(module)
    parts = []
    for b in sk["bones"]:
        if b["name"] in used:
            parts.append({
                "bone": b["name"],
                "obj": f"parts/{b['name']}.obj",
                "hit_group": b["hit_group"],
                "damage_multiplier": b["damage_multiplier"],
            })
    data = {
        "model": spec["name"],
        "frame": "Godot: Y-up, -Z forward, meters; T-pose",
        "height": sk["height"],
        "bones": bones,
        "parts": parts,
        "hit_groups": sk["hit_groups"],
        "ragdoll_hint": "Each part OBJ is rigid; attach it to a RigidBody3D, join neighbours with joints. "
                        "Capsule colliders per bone use collider_radius and bone position->tail segment.",
    }
    path = out_dir / "skeleton.json"
    path.write_text(json.dumps(data, indent=2), encoding="utf-8")


def write_map_layout(spec, manifest, manifest_all):
    m = config.MAP
    name = spec["name"]
    blue = [{"team": "blue", "position": [x, 0.0, -y], "rotation_y_deg": round(-yaw, 2)}
            for (x, y, yaw) in m["blue_spawns"]]
    red = [{"team": "red", "position": [x, 0.0, -y], "rotation_y_deg": round(-yaw, 2)}
           for (x, y, yaw) in m["red_spawns"]]
    pickups = []
    for (kind, x, y, z) in m["pickups"]:
        pickups.append({
            "type": kind,
            "position": [x, z, -y],
            "rotation_y_deg": 0.0,
            "model": config.PICKUP_MODELS[kind],
            "texture": manifest_all[config.PICKUP_MODELS[kind]]["texture"],
        })
    zones = []
    for zn in m["zones"]:
        x0, y0, x1, y1 = zn["rect_scad"]
        zones.append({
            "name": zn["name"],
            "title": zn["title"],
            "rect": [x0, -y1, x1, -y0],
            "floor_y": zn["y"],
        })
    data = {
        "name": name,
        "frame": "Godot: Y-up, -Z forward, meters. Map origin in the center of the arena.",
        "size": {"x": m["size"][0], "z": m["size"][1]},
        "ground_y": 0.0,
        "blue_spawns": blue,
        "red_spawns": red,
        "pickup_spawns": pickups,
        "architecture": m["architecture"],
        "zones": zones,
    }
    out_dir = MODELS_DIR / "maps"
    path = out_dir / "map_layout.json"
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")
    return path


def write_map_data_scad():
    m = config.MAP
    bx_, by_, bz_ = m["blue_flag"]
    rx_, ry_, rz_ = m["red_flag"]
    pad_h = 0.03
    lines = ["// AUTO-GENERATED by build_assets.py from config.MAP - do not edit by hand."]
    lines.append("blue_pads = [" + ",".join(f"[{x},{y}]" for x, y, _ in m["blue_spawns"]) + "];")
    lines.append("red_pads = [" + ",".join(f"[{x},{y}]" for x, y, _ in m["red_spawns"]) + "];")
    lines.append("")
    lines.append("module spawn_pad(x, y) { translate([x, y, 0.045]) cube([1.4, 1.4, 0.03], center = true); }")
    lines.append("module blue_pad_boxes() { for (p = blue_pads) spawn_pad(p[0], p[1]); }")
    lines.append("module red_pad_boxes() { for (p = red_pads) spawn_pad(p[0], p[1]); }")
    lines.append("")
    lines.append("module flag_pole(x, y, z) {")
    lines.append("    translate([x, y, z + 1.2]) cylinder(r1 = 0.05, r2 = 0.035, h = 2.4, center = true, $fn = 8);")
    lines.append("    translate([x, y, z + 2.42]) sphere(r = 0.07, $fn = 8);")
    lines.append("}")
    lines.append(f"module blue_flag_poles() {{ flag_pole({bx_}, {by_}, {bz_}); }}")
    lines.append(f"module red_flag_poles() {{ flag_pole({rx_}, {ry_}, {rz_}); }}")
    lines.append(f"module blue_flag_cloth() {{ translate([{bx_} + 0.52, {by_}, {bz_} + 2.02]) cube([0.95, 0.04, 0.60], center = true); }}")
    lines.append(f"module red_flag_cloth() {{ translate([{rx_} - 0.52, {ry_}, {rz_} + 2.02]) cube([0.95, 0.04, 0.60], center = true); }}")
    p = SCAD_DIR / "maps" / "_map_data.scad"
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text("\n".join(lines) + "\n", encoding="utf-8")


def team_specs():
    specs = []
    for team in config.CHAR_TEAMS:
        specs.append({
            "name": f"soldier_{team}",
            "group": "characters",
            "scad": "characters/soldier.scad",
            "team": team,
            "split": True,
            "parts": [(module, mat, bone) for (bone, module, mat) in config.CHAR_PARTS],
        })
    return specs


def all_specs():
    return config.WEAPONS + config.ITEMS + team_specs() + config.MAPS


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="", help="comma separated model names")
    args = ap.parse_args()
    only = [s for s in args.only.split(",") if s]

    specs = all_specs()
    manifest_path = TOOLS / "manifest.json"
    manifest = {}
    if manifest_path.exists():
        try:
            manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        except Exception:
            manifest = {}

    write_map_data_scad()

    for spec in specs:
        if only and spec["name"] not in only:
            continue
        print(f"[{spec['group']}] {spec['name']}")
        build_model(spec, manifest)
        if spec.get("split"):
            write_skeleton(spec, manifest)
        if spec["group"] == "maps":
            write_map_layout(spec, manifest, manifest)

    manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")
    total_tris = sum(v["triangles"] for k, v in manifest.items())
    print(f"Done. {len(manifest)} models in manifest, {total_tris} triangles total.")


if __name__ == "__main__":
    main()
