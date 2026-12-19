#!/usr/bin/env python3
"""cubekit_paint_kvx.py -- a CubeKit DESIGN's clean shape, painted with its BD22 sprite's own colours, at the pack's density.

Owner 2026-12-19 ("START THE FUCK OVER"): the pack's voxels are their sprites' painting carried into a clean shape (its
revolver: 35 colours, outlines, highlights). A 16-pixel ammo sprite pushed straight out gives a dark slab; a plain design
gives a toy. This joins them: the design (tools/voxpickups/designs/*.py) gives the shape and its relief (ribs, rims,
edges), the sprite gives every colour. Each voxel takes the sprite pixel it projects onto from the side (x along, z up),
times its design colour's brightness against the design's main colour, so a raised rib stays lighter and a rim darker.
Built at --scale voxels a design voxel (2: MODELDEF Scale 0.5, as the pack's revolver).

    python3 -I tools/voxpickups/cubekit_paint_kvx.py <cubekit> <FlashFlare/tools> <design.py> <sprite.png> <out.kvx> <skin.png>
        [--scale 2] [--flip] [--centre] [--preview p.png]
"""
import argparse, importlib.util, os, sys
from PIL import Image

ap = argparse.ArgumentParser()
for n in ('cubekit', 'fftools', 'design', 'sprite', 'out', 'skin'):
    ap.add_argument(n)
ap.add_argument('--scale', type=int, default=2); ap.add_argument('--flip', action='store_true')
ap.add_argument('--centre', action='store_true'); ap.add_argument('--mix', type=float, default=1.0, help='how much of the sprite: 1 = all its colour, 0.4 = the design colour carrying 40% of the sprite\'s shading (a noisy camo sprite)')
ap.add_argument('--bright', type=float, default=1.0)
ap.add_argument('--top', type=float, default=1.0)
ap.add_argument('--preview')
a = ap.parse_args()
sys.path.insert(0, a.cubekit); sys.path.insert(0, a.fftools); sys.path.insert(0, os.path.dirname(os.path.abspath(a.design))); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import forge                        # noqa
from kvx import Kvx                 # noqa
spec = importlib.util.spec_from_file_location('design', a.design); d = importlib.util.module_from_spec(spec); spec.loader.exec_module(d)
m = d.build()
F = forge.FINE
vox = {}
for cell, v in m.full.items():
    for i in range(F):
        for j in range(F):
            for k in range(F):
                vox[(cell[0] * F + i, cell[1] * F + j, cell[2] * F + k)] = tuple(v[0])
for cell, sub in m.fine.items():
    for (i, j, k), v in sub.items():
        if v[0] is not None:
            vox[(cell[0] * F + i, cell[1] * F + j, cell[2] * F + k)] = tuple(v[0])
xs = [p[0] for p in vox]; zs = [p[2] for p in vox]
X0, X1, Z0, Z1 = min(xs), max(xs), min(zs), max(zs)
lum = lambda c: 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2] + 1e-6
from collections import Counter
base = lum(Counter(vox.values()).most_common(1)[0][0])
im = Image.open(a.sprite).convert('RGBA')
if a.flip:
    im = im.transpose(Image.FLIP_LEFT_RIGHT)
bb = im.getbbox(); sw, sh = bb[2] - bb[0], bb[3] - bb[1]
px = im.load()
S = a.scale


def sprite_at(fx, fz):
    """fx, fz in 0..1 over the design's side; the nearest opaque sprite pixel."""
    sx = bb[0] + min(sw - 1, int(fx * sw)); sy = bb[1] + min(sh - 1, int((1 - fz) * sh))
    for r in range(0, 4):
        for dx in range(-r, r + 1):
            for dy in range(-r, r + 1):
                x, y = sx + dx, sy + dy
                if bb[0] <= x < bb[2] and bb[1] <= y < bb[3] and px[x, y][3] >= 128:
                    return px[x, y][:3]
    return (60, 60, 60)


out = {}
for (x, y, z), c in vox.items():
    k = max(0.45, min(1.6, lum(c) / base))
    for i in range(S):
        for j in range(S):
            for kk in range(S):
                X, Z = x * S + i, z * S + kk
                fx = (X - X0 * S + 0.5) / ((X1 - X0 + 1) * S); fz = (Z - Z0 * S + 0.5) / ((Z1 - Z0 + 1) * S)
                if c[0] - c[2] > 60 and c[0] > 120:      # an accent the design paints (brass, a stripe): kept, the
                    out[(X, y * S + j, Z)] = c          # sprite is too small to carry it (the magazines' rounds)
                    continue
                sc = sprite_at(fx, fz)
                if a.mix < 1.0:                          # the design's colour, shaded by the sprite's brightness
                    sl = lum(sc) / max(1e-6, sum(lum(v) for v in [sc]) and 70.0)
                    shade = (1.0 - a.mix) + a.mix * min(1.8, lum(sc) / 70.0)
                    out[(X, y * S + j, Z)] = tuple(max(0, min(255, int(ch * shade))) for ch in c)
                    continue
                out[(X, y * S + j, Z)] = tuple(max(0, min(255, int(ch * k))) for ch in sc)
import voxlight
out = voxlight.light(out, a.bright, a.top)
xs = [p[0] for p in out]; ys = [p[1] for p in out]; zs = [p[2] for p in out]
x0, y0, z1 = min(xs), min(ys), max(zs)
W, D, H = max(xs) - x0 + 1, max(ys) - y0 + 1, z1 - min(zs) + 1
cols = sorted(set(out.values()))
strip = Image.new('RGB', (len(cols), 1)); strip.putdata(cols)
q = strip.quantize(colors=min(254, len(cols)), method=Image.Quantize.MEDIANCUT)
qpal = (q.getpalette() or [])[:254 * 3]; qpal += [0] * (254 * 3 - len(qpal))
idx = dict(zip(cols, q.getdata()))
kv = Kvx(); kv.size = (W, D, H)
for (x, y, z), c in out.items():
    kv.vox[(x - x0, y - y0, z1 - z)] = idx[c]
kv.pal = [(qpal[i * 3] >> 2, qpal[i * 3 + 1] >> 2, qpal[i * 3 + 2] >> 2) for i in range(254)] + [(0, 0, 0)] * 2
kv.pivot = (W / 2.0, D / 2.0, H / 2.0 if a.centre else float(H))
kv.write(a.out)
sk = Image.new('RGB', (16, 16)); sk.putdata([tuple((c << 2) | (c >> 4) for c in rgb) for rgb in kv.pal]); sk.save(a.skin)
print('%s: design %s painted from %s: %d x %d x %d, %d colours' % (a.out, os.path.basename(a.design), os.path.basename(a.sprite), W, D, H, len(cols)))
if a.preview:
    from voxrender import render
    shots = [render(Kvx.read(a.out), yaw=yw, elev=el, scale=5)[0] for yw, el in ((0, 0), (35, 25), (90, 10), (215, 30))]
    o = Image.new('RGBA', (sum(s.width + 12 for s in shots), max(s.height for s in shots)), (38, 38, 46, 255)); xx = 0
    for s in shots:
        o.alpha_composite(s, (xx, 0)); xx += s.width + 12
    o.save(a.preview)
