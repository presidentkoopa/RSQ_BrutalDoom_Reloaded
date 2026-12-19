"""voxlight.py -- the pack's look on any voxel dict {(x, y, z_up): rgb}: colours lifted (--bright) and every voxel with
nothing above it lightened (--top), so a dark pickup reads on Doom's dark floors the way the BD voxel pack's do (its
shell box and clip carry light top edges). Owner 2026-12-19, in game: the grenades and magazines were black lumps."""


def light(vox, bright=1.0, top=1.0):
    out = {}
    for (x, y, z), c in vox.items():
        k = bright * (top if (x, y, z + 1) not in vox else 1.0)
        out[(x, y, z)] = tuple(max(0, min(255, int(ch * k))) for ch in c)
    return out
