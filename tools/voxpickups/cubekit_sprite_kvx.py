#!/usr/bin/env python3
"""cubekit_sprite_kvx.py -- a pickup voxel built with Voxel CubeKit's Forge from ONE Brutal Doom 22 pickup sprite.

2026-12-19 (owner 08:15: "ensure all weapon pickups and related have voxels, i do not think jerrycan for flamethrower
does"; 08:20 "use cubekit"; 08:21 "we have a style we want to stick to ... they need to look similar to the pickups we
already have"). The shape comes from presidentkoopa/blender-cubekit's forge_sprite.model (its depth rule: each vertical
run of pixels gets an ellipse `round` x as deep as the run is tall, so a grenade is round and a magazine box is boxy).
The STYLE stays the BD voxel pack's: times=0 (no Scale2x), so one sprite pixel is one voxel and the pickup is the
sprite's own size, as every other pickup voxel this pack carries (pistG0.kvx, RIFLA.kvx, WM14B.kvx). CubeKit's finer
mixed cubes would look like a different game next to them.

The Forge model's quarter cubes (and the whole cubes it joined, 4 x 4 x 4 each) are written out one voxel each as a KVX,
which RSQ_UBQSeries lab/voxmd3/tools/kvx2md3.py turns into the MD3 + atlas MODELDEF.rsqvox uses, as for WM14B.
Also writes the 16 x 16 palette skin and a preview, as gen_sprite_kvx.py.

    python3 -I tools/voxpickups/cubekit_sprite_kvx.py <blender-cubekit> <FlashFlare/tools> <sprite.png> <out.kvx> <skin.png> \
        [--round R] [--box] [--maxd N] [--centre] [--colours N] [--times N] [--flip] [--preview preview.png]
"""
import argparse, sys
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument('cubekit'); ap.add_argument('fftools'); ap.add_argument('sprite'); ap.add_argument('out'); ap.add_argument('skin')
ap.add_argument('--round', type=float, default=0.5)
ap.add_argument('--flip', action='store_true')
ap.add_argument('--box', action='store_true', help='square sides: each column as deep as its deepest point (boxes, cans)')
ap.add_argument('--maxd', type=int, default=0, help='no thicker than this many voxels (a blade, a thin handle)')
ap.add_argument('--centre', action='store_true', help='pivot at the middle, not the bottom (a thing whose sprite hangs centred: the axe in a wall)')
ap.add_argument('--colours', type=int, default=0, help="CubeKit's colour cut: the sprite's noisy shading to this many flat colours, as the pack's hand-made voxels")
ap.add_argument('--times', type=int, default=0, help="CubeKit's Scale2x passes: 1 = two voxels a sprite pixel (MODELDEF Scale 0.5), for a pickup whose pack relative is that fine (BD22's revolver)")
ap.add_argument('--mask', help="CubeKit part mask: a picture the sprite's size, flat colours naming parts")
ap.add_argument('--parts', help='part colours and roundness: "r,g,b=name:round;..." (each part rounded on its own, as the pack builds a barrel round and a grip flat)')
ap.add_argument('--bright', type=float, default=1.0)
ap.add_argument('--top', type=float, default=1.0)
ap.add_argument('--preview')
a = ap.parse_args()
sys.path.insert(0, a.cubekit)
sys.path.insert(0, a.fftools)
import os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import forge, forge_sprite          # noqa: E402  (blender-cubekit; no Blender needed)
from kvx import Kvx                 # noqa: E402  (RSQ_UBQSeries FlashFlare/tools)

parts, rnd = None, a.round
if a.parts:
    parts, rnd = {}, {'body': a.round}
    for item in a.parts.split(';'):
        c, rest = item.split('=')
        name, r = rest.split(':')
        parts[tuple(int(v) for v in c.split(','))] = name
        rnd[name] = float(r)
m = forge_sprite.model(a.sprite, 'pickup', round=rnd, times=a.times, flip=a.flip, colours=a.colours or None,
                       part_mask=a.mask, parts=parts)
F = forge.FINE
vox = {}
for cell, v in m.full.items():
    for i in range(F):
        for j in range(F):
            for k in range(F):
                vox[(cell[0] * F + i, cell[1] * F + j, cell[2] * F + k)] = tuple(v[0])
for cell, sub in m.fine.items():
    for (i, j, k), v in sub.items():
        vox[(cell[0] * F + i, cell[1] * F + j, cell[2] * F + k)] = tuple(v[0])
if a.box:
    # boxes and cans have flat sides, not the ellipse's bulge: each (x, z) column takes the depth of the deepest
    # pixel in its x column, with its own colour
    deep = {}
    for (x, y, z) in vox:
        lo, hi = deep.get(x, (y, y)); deep[x] = (min(lo, y), max(hi, y))
    col = {}
    for (x, y, z), c in vox.items():
        col.setdefault((x, z), c)
    vox = {(x, y, z): c for (x, z), c in col.items() for y in range(deep[x][0], deep[x][1] + 1)}
if a.maxd:
    ys0 = [p[1] for p in vox]; mid = (min(ys0) + max(ys0) + 1) / 2.0
    vox = {p: c for p, c in vox.items() if abs(p[1] + 0.5 - mid) <= a.maxd / 2.0}
import voxlight
vox = voxlight.light(vox, a.bright, a.top)
xs = [p[0] for p in vox]; ys = [p[1] for p in vox]; zs = [p[2] for p in vox]
x0, y0, z0, z1 = min(xs), min(ys), min(zs), max(zs)
W, D, H = max(xs) - x0 + 1, max(ys) - y0 + 1, z1 - z0 + 1

# colours to the KVX's 254 (6 bits a channel), as gen_sprite_kvx.py
cols = sorted(set(vox.values()))
strip = Image.new('RGB', (len(cols), 1)); strip.putdata(cols)
q = strip.quantize(colors=min(254, len(cols)), method=Image.Quantize.MEDIANCUT)
qpal = (q.getpalette() or [])[:254 * 3]; qpal += [0] * (254 * 3 - len(qpal))
idx = dict(zip(cols, q.getdata()))
kv = Kvx()
kv.size = (W, D, H)
for (x, y, z), c in vox.items():
    kv.vox[(x - x0, y - y0, z1 - z)] = idx[c]          # KVX z runs down
kv.pal = [(qpal[i * 3] >> 2, qpal[i * 3 + 1] >> 2, qpal[i * 3 + 2] >> 2) for i in range(254)] + [(0, 0, 0)] * 2
kv.pivot = (W / 2.0, D / 2.0, H / 2.0 if a.centre else float(H))   # bottom centre, as every BD voxel pack voxel (--centre: middle)
kv.write(a.out)
sk = Image.new('RGB', (16, 16)); sk.putdata([tuple((c << 2) | (c >> 4) for c in rgb) for rgb in kv.pal]); sk.save(a.skin)
print('%s: CubeKit forge_sprite (round %.2f, times %d, colours %s): %d x %d x %d, %d filled' % (a.out, a.round, a.times, a.colours or 'all', W, D, H, len(kv.vox)))
if a.preview:
    from voxrender import render
    shots = [render(Kvx.read(a.out), yaw=yw, elev=el, scale=5)[0] for yw, el in ((0, 0), (35, 25), (90, 10), (200, 30))]
    out = Image.new('RGBA', (max(s.width for s in shots), sum(s.height + 8 for s in shots)), (90, 90, 120, 255))
    yy = 0
    for s in shots:
        out.alpha_composite(s, (0, yy)); yy += s.height + 8
    out.save(a.preview)
