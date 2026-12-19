# A hand grenade (BD22 GrenadeAmmo, sprite GRND I), a CubeKit design in the voxel pack's style (see jerrycan.py).
# From the sprite (32 x 16, the grenade about 20 x 10 lying on its side): an olive pineapple body in a grid of
# segments, a grey fuze at one end with the spoon (lever) along the body's top and the pull ring at its end.
# One voxel = one world unit at MODELDEF Scale 1 (the actor draws at 0.7, as its sprite).
import voxkit as k
import forge

OLIVE = (70, 82, 44)
OLIVE_HI = (98, 112, 62)       # each segment's top catches the light
OLIVE_LO = (40, 48, 26)        # the grooves between segments
STEEL = (120, 120, 116)
STEEL_LO = (72, 72, 70)


def body(m, flip=False):
    s = -1 if flip else 1
    cx = 9 if not flip else 11
    k.ellipsoid(m, cx, 0, 5, 7, 4, 4.5, OLIVE)
    # the pineapple grid: grooves every 3 voxels along and around, lighter segment tops
    k.paint(m, lambda x, y, z: (int(x) % 3 == 0) or (int(z) % 3 == 0), OLIVE_LO, only={OLIVE})
    k.paint(m, lambda x, y, z: z > 6.5 and int(x) % 3 == 1, OLIVE_HI, only={OLIVE})
    return cx, s


def build(flip=False, ring=True):
    m = forge.Model('grenade')
    cx, s = body(m, flip)
    fx = cx + s * 7                                   # the fuze end
    k.capsule(m, (fx, 0, 5), (fx + s * 3, 0, 5), 1.6, STEEL)                 # fuze
    k.capsule(m, (fx + s * 2, 0, 7), (cx - s * 3, 0, 9.5), 0.9, STEEL_LO)      # the spoon along the top
    if ring:
        for t in range(12):                           # the pull ring: a loop beside the fuze
            a = t / 12.0 * 6.2832
            import math
            k.box(m, round(fx + s * 2 + 2.2 * math.cos(a)), round(fx + s * 2 + 2.2 * math.cos(a)) + 1,
                  1, 2, round(9 + 2.2 * math.sin(a)), round(9 + 2.2 * math.sin(a)) + 1, STEEL)
    return m
