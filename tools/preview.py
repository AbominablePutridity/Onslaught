#!/usr/bin/env python3
"""Quick software renderer for the built OBJ assets (for visual checks only).

Usage: python preview.py out.png model_name [model_name ...] [--views right,left,top,iso]
Models are looked up in manifest.json. Each model is rendered as a row of views.
"""
import argparse
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
import config  # noqa: E402

ROOT = TOOLS.parent
MODELS_DIR = ROOT / "assets" / "models"
TEX_DIR = ROOT / "assets" / "textures"

VIEW_DEFS = {
    # name: (forward, up)
    "right": ((-1, 0, 0), (0, 1, 0)),
    "left": ((1, 0, 0), (0, 1, 0)),
    "top": ((0, -1, 0), (0, 0, -1)),
    "front": ((0, 0, 1), (0, 1, 0)),
    "back": ((0, 0, -1), (0, 1, 0)),
    "iso": ((-0.62, -0.5, 0.6), (0, 1, 0)),
}


def load_model(name, manifest):
    entry = manifest[name]
    obj_path = MODELS_DIR / entry["obj"]
    mtl_path = MODELS_DIR / entry["mtl"]
    tex = Image.open(TEX_DIR / entry["texture"]).convert("RGB")
    tex_arr = np.asarray(tex, dtype=np.float32)
    th, tw = tex_arr.shape[:2]
    verts, uvs, faces = [], [], []
    for line in obj_path.read_text(encoding="utf-8", errors="ignore").splitlines():
        if line.startswith("v "):
            _, x, y, z = line.split()[:4]
            verts.append((float(x), float(y), float(z)))
        elif line.startswith("vt "):
            _, u, v = line.split()[:3]
            uvs.append((float(u), float(v)))
        elif line.startswith("f "):
            parts = line.split()[1:]
            if len(parts) < 3:
                continue
            idx = []
            for p in parts:
                sp = p.split("/")
                vi = int(sp[0]) - 1
                ti = int(sp[1]) - 1 if len(sp) > 1 and sp[1] else None
                idx.append((vi, ti))
            faces.append(idx)
    return np.array(verts, dtype=np.float64), np.array(uvs, dtype=np.float64), faces, tex_arr


def render_view(verts, uvs, faces, tex, view, size=360, bg=(150, 156, 164)):
    forward = np.array(view[0], dtype=np.float64)
    forward /= np.linalg.norm(forward)
    up = np.array(view[1], dtype=np.float64)
    right = np.cross(forward, up)
    right /= np.linalg.norm(right)
    up = np.cross(right, forward)
    px = verts @ right
    py = verts @ up
    pz = verts @ forward
    minx, maxx = px.min(), px.max()
    miny, maxy = py.min(), py.max()
    span = max(maxx - minx, maxy - miny, 1e-6)
    scale = (size - 30) / span
    ox = (size - (maxx - minx) * scale) / 2 - minx * scale
    oy = (size - (maxy - miny) * scale) / 2 + maxy * scale
    img = Image.new("RGB", (size, size), bg)
    draw = ImageDraw.Draw(img)
    th, tw = tex.shape[:2]
    light = np.array([0.35, 0.75, -0.55])
    light /= np.linalg.norm(light)
    tri_list = []
    for f in faces:
        ia = [t[0] for t in f]
        ta = [t[1] for t in f]
        a, b, c = verts[ia[0]], verts[ia[1]], verts[ia[2]]
        n = np.cross(b - a, c - a)
        ln = np.linalg.norm(n)
        if ln < 1e-14:
            continue
        n /= ln
        if np.dot(n, forward) > 0:
            n = -n
        shade = 0.42 + 0.58 * max(0.0, float(np.dot(n, light)))
        if ta[0] is not None:
            uv = (uvs[ta[0]] + uvs[ta[1]] + uvs[ta[2]]) / 3.0
            tx = int((uv[0] % 1.0) * (tw - 1))
            ty = int(((1.0 - uv[1]) % 1.0) * (th - 1))
            col = tex[ty, tx]
        else:
            col = np.array([180, 180, 180], dtype=np.float32)
        col = np.clip(col * shade, 0, 255).astype(int)
        depth = (pz[ia[0]] + pz[ia[1]] + pz[ia[2]]) / 3.0
        pts = []
        for i in range(3):
            pts.append((ox + px[ia[i]] * scale, oy - py[ia[i]] * scale))
        tri_list.append((depth, pts, tuple(col)))
    tri_list.sort(key=lambda t: -t[0])
    for depth, pts, col in tri_list:
        draw.polygon(pts, fill=col)
    return img


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("models", nargs="+")
    ap.add_argument("--views", default="")
    ap.add_argument("--size", type=int, default=360)
    args = ap.parse_args()
    manifest = json.loads((TOOLS / "manifest.json").read_text(encoding="utf-8"))
    views = [v for v in args.views.split(",") if v] or ["right", "left", "top", "iso"]
    rows = []
    for name in args.models:
        verts, uvs, faces, tex = load_model(name, manifest)
        row = Image.new("RGB", (args.size * len(views), args.size), (60, 64, 70))
        for i, v in enumerate(views):
            render_view(verts, uvs, faces, tex, VIEW_DEFS[v], args.size).save("/dev/null") if False else None
            row.paste(render_view(verts, uvs, faces, tex, VIEW_DEFS[v], args.size), (i * args.size, 0))
        d = ImageDraw.Draw(row)
        d.rectangle([0, 0, 8 + 8 * len(name), 16], fill=(20, 20, 24))
        d.text((4, 2), name, fill=(255, 220, 90))
        rows.append(row)
    sheet = Image.new("RGB", (rows[0].width, sum(r.height for r in rows)), (30, 32, 36))
    y = 0
    for r in rows:
        sheet.paste(r, (0, y))
        y += r.height
    sheet.save(args.out)
    print("saved", args.out)


if __name__ == "__main__":
    main()
