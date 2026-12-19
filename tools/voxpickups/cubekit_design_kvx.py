#!/usr/bin/env python3
"""cubekit_design_kvx.py -- a pickup voxel from a Voxel CubeKit DESIGN (a script of named parts: boxes, ribs, handles),
not from a sprite. Owner 2026-12-19: "they need to look similar to the pickups we already have" -- the BD voxel pack's
voxels are modelled, not extruded, so ours are too. Designs live in tools/voxpickups/designs/<name>.py with build()
returning a forge.Model in which ONE QUARTER CUBE IS ONE VOXEL (V = 1 / forge.FINE main units); whole cubes the Forge
joined are written as their 4 x 4 x 4 voxels.

    python3 -I tools/voxpickups/cubekit_design_kvx.py <blender-cubekit> <FlashFlare/tools> <design.py> <out.kvx> <skin.png>
        [--centre] [--preview preview.png]
Then RSQ_UBQSeries lab/voxmd3/tools/kvx2md3.py one <out.kvx> <out.md3> <atlas.png> --skin <skin.png>, as every voxel here.
"""
import argparse, importlib.util, sys
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument('cubekit'); ap.add_argument('fftools'); ap.add_argument('design'); ap.add_argument('out'); ap.add_argument('skin')
ap.add_argument('--centre', action='store_true')
ap.add_argument('--preview')
a = ap.parse_args()
sys.path.insert(0, a.cubekit); sys.path.insert(0, a.fftools)
import forge                        # noqa: E402
from kvx import Kvx                 # noqa: E402
sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(a.design)))
spec = importlib.util.spec_from_file_location('design', a.design)
d = importlib.util.module_from_spec(spec); spec.loader.exec_module(d)
m = d.build()
F = forge.FINE
vox = {}
for cell, v in m.full.items():
    for i in range(F):
        for j in range(F):
            for k in range(F):
                vox[(cell[0] * F + i, cell[1] * F + j, cell[2] * F + k)] = tuple(int(c) for c in v[0])
for cell, sub in m.fine.items():
    for (i, j, k), v in sub.items():
        if v[0] is not None:
            vox[(cell[0] * F + i, cell[1] * F + j, cell[2] * F + k)] = tuple(int(c) for c in v[0])
xs = [p[0] for p in vox]; ys = [p[1] for p in vox]; zs = [p[2] for p in vox]
x0, y0, z1 = min(xs), min(ys), max(zs)
W, D, H = max(xs) - x0 + 1, max(ys) - y0 + 1, z1 - min(zs) + 1
cols = sorted(set(vox.values()))
assert len(cols) <= 254, 'a design keeps to 254 colours (KVX)'
idx = {c: i for i, c in enumerate(cols)}
kv = Kvx(); kv.size = (W, D, H)
for (x, y, z), c in vox.items():
    kv.vox[(x - x0, y - y0, z1 - z)] = idx[c]
kv.pal = [(c[0] >> 2, c[1] >> 2, c[2] >> 2) for c in cols] + [(0, 0, 0)] * (256 - len(cols))
kv.pivot = (W / 2.0, D / 2.0, H / 2.0 if a.centre else float(H))
kv.write(a.out)
sk = Image.new('RGB', (16, 16)); sk.putdata([tuple((c << 2) | (c >> 4) for c in rgb) for rgb in kv.pal]); sk.save(a.skin)
print('%s: CubeKit design %s: %d x %d x %d voxels, %d filled, %d colours' % (a.out, a.design.split('/')[-1], W, D, H, len(vox), len(cols)))
if a.preview:
    from voxrender import render
    shots = [render(Kvx.read(a.out), yaw=yw, elev=el, scale=8)[0] for yw, el in ((0, 0), (35, 25), (90, 10), (215, 30))]
    out = Image.new('RGBA', (sum(s.width + 16 for s in shots), max(s.height for s in shots)), (38, 38, 46, 255)); x = 0
    for s in shots:
        out.alpha_composite(s, (x, 0)); x += s.width + 16
    out.save(a.preview)
