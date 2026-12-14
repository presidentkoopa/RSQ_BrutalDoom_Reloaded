#!/usr/bin/env python3
"""gen_sprite_kvx.py -- a pickup voxel made from a Brutal Doom 22 pickup sprite, for a gun the BD voxel pack has none for.

2026-12-14 (owner's playtest: "No voxel pickup for the sniper rifle"). BD22's Sniper (and PuristSniper, SniperSpawner)
lies on the floor as WM14 B (sprites/WEAPONS/XM21/WM14b0.png, 66 x 20); BD_VoxelPack has no voxel for it, so it was the
one flat gun among voxels. This extrudes the side-view sprite into a solid the way the pack's own small guns are built
(pistG0.kvx is 29 x 3 x 14, MP40I0.kvx 39 x 3 x 16: the side picture, a few voxels thick):
  - one voxel per opaque pixel (alpha >= 128) across x (the gun's length, muzzle to +x, as RIFLA.kvx) and z (KVX z down);
  - each pixel as deep as the part it belongs to: the vertical run of opaque pixels it sits in, x 0.55, rounded, 1 to
    MAXD voxels, centred on the gun's middle plane (a 2-pixel barrel is 1 deep, the stock 4, the scope tube 2-3);
  - the colours the sprite's own, quantized to 254 (KVX palette, 6 bits a channel; 255 left unused);
  - the pivot at the bottom centre (KVX pivot z = height), as every BD_VoxelPack voxel, so it stands on the floor.
Also writes the 16 x 16 palette skin BD22 VR Reloaded's MODELDEF voxel blocks wear (rsqvox/<name>.png: KVX colour
(c << 2) | (c >> 4), as voxaddon/gen_vox.py made the others) and a preview picture.

    python3 -I tools/voxpickups/gen_sprite_kvx.py <RSQ_UBQSeries/FlashFlare/tools> <sprite.png> <out.kvx> <skin.png> [preview.png]
Environment MAXD / DEPTH_K change the depth rule (default 4 and 0.55; a round thing such as a grenade wants more,
a box-shaped one such as the M202 a deeper cap). Shipped so far: WM14B.kvx (the sniper rifle) at the defaults.
"""
import sys
from PIL import Image
sys.path.insert(0, sys.argv[1])
from kvx import Kvx

import os
MAXD = int(os.environ.get('MAXD', '4'))
DEPTH_K = float(os.environ.get('DEPTH_K', '0.55'))


def build(sprite):
    im = Image.open(sprite).convert('RGBA')
    w, h = im.size
    px = im.load()
    solid = [[px[x, y][3] >= 128 for y in range(h)] for x in range(w)]
    # crop to the opaque box
    xs = [x for x in range(w) if any(solid[x])]
    zs = [y for y in range(h) if any(solid[x][y] for x in range(w))]
    x0, x1, z0, z1 = min(xs), max(xs), min(zs), max(zs)
    W, H = x1 - x0 + 1, z1 - z0 + 1
    # colours: the opaque pixels quantized to 254
    ops = [(x, y) for x in range(x0, x1 + 1) for y in range(z0, z1 + 1) if solid[x][y]]
    strip = Image.new('RGB', (len(ops), 1))
    strip.putdata([px[x, y][:3] for x, y in ops])
    q = strip.quantize(colors=254, method=Image.Quantize.MEDIANCUT)
    qpal = (q.getpalette() or [])[:254 * 3]
    qpal += [0] * (254 * 3 - len(qpal))
    idx = list(q.getdata())
    col = {p: idx[i] for i, p in enumerate(ops)}
    D = MAXD
    k = Kvx()
    k.size = (W, D, H)
    for x in range(x0, x1 + 1):
        y = z0
        while y <= z1:
            if not solid[x][y]:
                y += 1
                continue
            r = y
            while r <= z1 and solid[x][r]:
                r += 1
            run = r - y
            d = max(1, min(MAXD, int(round(run * DEPTH_K))))
            lo = (D - d) // 2
            for zz in range(y, r):
                for yy in range(lo, lo + d):
                    k.vox[(x - x0, yy, zz - z0)] = col[(x, zz)]
            y = r
    pal = [(qpal[i * 3] >> 2, qpal[i * 3 + 1] >> 2, qpal[i * 3 + 2] >> 2) for i in range(254)]
    k.pal = pal + [(0, 0, 0)] * 2
    k.pivot = (W / 2.0, D / 2.0, float(H))
    return k


def skin(k, path):
    im = Image.new('RGB', (16, 16))
    im.putdata([tuple((c << 2) | (c >> 4) for c in rgb) for rgb in k.pal])
    im.save(path)


if __name__ == '__main__':
    k = build(sys.argv[2])
    k.write(sys.argv[3])
    skin(k, sys.argv[4])
    print('%s: %d x %d x %d voxels, %d filled, pivot %s' % (sys.argv[3], k.size[0], k.size[1], k.size[2], len(k.vox), k.pivot))
    if len(sys.argv) > 5:
        from voxrender import render
        shots = [render(Kvx.read(sys.argv[3]), yaw=yw, elev=el, scale=5)[0] for yw, el in ((0, 0), (35, 25), (90, 10), (200, 30))]
        Wd = max(s.width for s in shots)
        out = Image.new('RGBA', (Wd, sum(s.height + 8 for s in shots)), (90, 90, 120, 255))
        yy = 0
        for s in shots:
            out.alpha_composite(s, (0, yy))
            yy += s.height + 8
        out.save(sys.argv[5])
