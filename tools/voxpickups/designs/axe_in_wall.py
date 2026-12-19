# The axe stuck in a wall (BrutalAxeOnWall, sprite AXEW A = BD22's AXET A side view, 64 x 46), a CubeKit design.
# From the sprite: a red fire-axe head at the upper left with a bright steel edge, a wooden handle running down to the
# lower right, darker toward the butt. Pack relative: its axe pickup (AXE1A0), one voxel a world unit, 5 thick: the same.
# The actor draws at 0.75 and hangs centred on its point (pivot in the middle: export with --centre).
import voxkit as k
import forge

RED = (148, 26, 24)
RED_HI = (186, 46, 40)
EDGE = (188, 188, 180)
WOOD = (148, 98, 54)
WOOD_LO = (82, 54, 28)
STEEL = (90, 90, 92)


def build():
    m = forge.Model('axe_in_wall')
    # the handle: from just under the head (x 12, z 36) to the butt (x 60, z 2), round, 2 voxels in radius
    k.capsule(m, (13, 0, 38), (60, 0, 3), 1.6, WOOD)
    k.paint(m, lambda x, y, z: x > 34, WOOD_LO, only={WOOD})
    k.capsule(m, (56, 0, 5), (61, 0, 1), 2.2, WOOD_LO)                   # the swelled butt
    # the head, as the sprite draws it: a short red wedge (about 11 x 9), the blade to the left with its ground edge
    # catching the light, the poll behind the handle
    k.box(m, 4, 15, -1.5, 1.5, 35, 44, RED, bevel=0.8 * k.V)
    k.box(m, 1, 5, -1, 1, 34, 45, EDGE)
    k.box(m, 14, 17, -1.5, 1.5, 37, 42, STEEL)
    k.paint(m, lambda x, y, z: z >= 42 and 5 <= x < 14, RED_HI, only={RED})
    return m
