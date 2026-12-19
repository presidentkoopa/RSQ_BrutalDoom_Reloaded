# The Silvergun (BrutalRevolver, sprite RVMP A), a CubeKit design. Its pack relative is BD22's revolver voxel (REVPA,
# Scale 0.3: about three voxels a world unit), so this one is built at TWO voxels a world unit (MODELDEF Scale 0.5) on
# the sprite's 34 x 20 outline: 68 x 40 voxels. Bright polished steel, a darker cylinder, a black rubber grip.
# x = rear -> muzzle, z = up; the sprite's muzzle is at its right, grip down-left.
import voxkit as k
import forge

SILVER = (196, 198, 204)
SILVER_HI = (236, 238, 242)
SILVER_LO = (128, 130, 138)
CYL = (104, 106, 112)
GRIP = (34, 32, 32)
GRIP_HI = (58, 54, 52)
BORE = (18, 18, 20)


def build():
    m = forge.Model('silvergun')
    # barrel with its top rib, muzzle at x 66
    k.box(m, 38, 67, -3, 3, 29, 35, SILVER, bevel=1.5 * k.V)
    k.box(m, 38, 67, -1.5, 1.5, 35, 37, SILVER_HI)                      # rib
    k.box(m, 62, 65, -1, 1, 37, 39, SILVER_LO)                           # front sight
    k.box(m, 66, 67, -1.5, 1.5, 30.5, 33.5, BORE)                        # bore
    k.box(m, 40, 66, -2.5, 2.5, 25, 29, SILVER_LO, bevel=1.0 * k.V)    # ejector rod housing under the barrel
    # frame
    k.box(m, 16, 40, -3.5, 3.5, 21, 34, SILVER, bevel=1.0 * k.V)
    # cylinder: a fluted drum along x, a little proud of the frame
    k.capsule(m, (21, 0, 27.5), (36, 0, 27.5), 5.5, CYL)
    k.paint(m, lambda x, y, z: 21 <= x < 36 and (int(z) % 3 == 0) and abs(y) > 3.5, SILVER_LO, only={CYL})
    # hammer, cocked back over the frame's rear
    k.box(m, 13, 17, -1, 1, 33, 36, SILVER_LO)
    k.box(m, 11, 14, -1, 1, 35, 38, SILVER_LO)
    # trigger guard (a loop under the frame) and the trigger inside it
    k.box(m, 18, 31, -1, 1, 13, 15, SILVER)
    k.box(m, 29, 31, -1, 1, 15, 21, SILVER)
    k.box(m, 22, 24, -0.5, 0.5, 15, 21, SILVER_LO)
    # grip: angled down and back from the frame, rubber with a checker, rounded butt
    for t in range(0, 17):
        z = 21 - t
        x0 = 15 - t * 0.7
        k.box(m, round(x0), round(x0) + 12, -4, 4, z - 1, z, GRIP, bevel=1.2 * k.V)
    k.paint(m, lambda x, y, z: z < 20 and abs(y) >= 3 and (int(x) + int(z)) % 3 == 0, GRIP_HI, only={GRIP})
    # a highlight along the frame's top edge
    k.paint(m, lambda x, y, z: 32 <= z < 34 and 16 <= x < 40, SILVER_HI, only={SILVER})
    return m
