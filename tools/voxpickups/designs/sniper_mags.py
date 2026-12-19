# Sniper magazines (BD22 SniperAmmo, sprites BRMG A and B), CubeKit designs in the voxel pack's style. From the sprites:
# A, two box magazines standing side by side, brass rounds showing at the top; B, two lying one on the other, their
# round tips at one end. One voxel = one world unit (actor 0.9). The pack's own clip (CLIPA) is the model: a dark box,
# a lighter rib, brass on top.
import voxkit as k
import forge

MAG = (30, 30, 32)
MAG_HI = (62, 62, 66)          # edges and the follower rib
BASE = (46, 46, 50)            # the base plate, a touch wider
BRASS = (176, 132, 52)
BRASS_HI = (222, 178, 86)


def mag(m, x0, z0, standing=True):
    if standing:
        k.box(m, x0, x0 + 6, -2, 2, z0 + 1, z0 + 13, MAG, bevel=0.6 * k.V)
        k.box(m, x0 - 0.0, x0 + 6, -2.5, 2.5, z0, z0 + 1.5, BASE)             # base plate
        k.paint(m, lambda x, y, z: x0 + 2 <= x < x0 + 4 and abs(y) >= 1.4 and z0 + 3 <= z < z0 + 11, MAG_HI)
        k.box(m, x0 + 1, x0 + 5, -1, 1, z0 + 13, z0 + 14, BRASS)              # the top round
        k.box(m, x0 + 4, x0 + 5, -1, 1, z0 + 13, z0 + 14, BRASS_HI)
    else:
        k.box(m, x0, x0 + 13, -2, 2, z0, z0 + 6, MAG, bevel=0.6 * k.V)
        k.box(m, x0 - 1.5, x0, -2.5, 2.5, z0, z0 + 6, BASE)
        k.paint(m, lambda x, y, z: abs(y) >= 1.4 and z0 + 2 <= z < z0 + 4 and x0 + 2 <= x < x0 + 10, MAG_HI)
        k.box(m, x0 + 13, x0 + 14, -1, 1, z0 + 1, z0 + 5, BRASS)
        k.box(m, x0 + 13, x0 + 14, -1, 1, z0 + 4, z0 + 5, BRASS_HI)


def build(frame='A'):
    m = forge.Model('sniper_mags')
    if frame == 'A':
        mag(m, 0, 0); mag(m, 7, 0)
    else:
        mag(m, 1, 0, standing=False); mag(m, 1, 6, standing=False)
    return m
