# The flamethrower's jerrycan (BD22 Gas, sprite GSLN A), built as a Voxel CubeKit design, not pushed out of the sprite.
# Owner 2026-12-19: "they need to look similar to the pickups we already have" (the BD voxel pack's hand-made voxels:
# clean shapes, a few flat colours, readable details). The sprite is the reference: grey worn steel, a rusty band at the
# foot, a red stripe, olive scuffs, three carry handles and a spout on top.
#
# One voxel = one quarter cube here (V), and one voxel is one world unit in game (MODELDEF Scale 1), as the pack's 1:1
# pickups (the flamethrower FLMTF beside it). Size from the sprite: 15 long, about 7 deep, 16 tall with its handles.
# Axes as every CubeKit model: x = length, y = depth, z = up.
import forge

V = 1.0 / forge.FINE           # one voxel, in CubeKit main units

# colours, picked from the sprite and cleaned to flat tones
STEEL = (92, 92, 90)           # the can's body
STEEL_HI = (118, 118, 114)     # the pressed X ribs catch the light
STEEL_LO = (58, 58, 58)        # seams and the handle's shadow side
OLIVE = (83, 87, 59)           # scuffed paint left on the steel
RUST = (96, 58, 26)            # the foot band
RUST_HI = (136, 86, 40)        # rust highlights
RED = (120, 12, 12)            # the stripe (the sprite's warning mark)
CAP = (34, 34, 34)             # the spout cap

L, D, H = 15, 7, 14            # body: length, depth, height (voxels); handles add 2 on top


def vbox(m, x0, x1, y0, y1, z0, z1, col, **kw):
    """A box in voxels."""
    m.box(x0 * V, x1 * V, y0 * V, y1 * V, z0 * V, z1 * V, col, size=V, **kw)


def build():
    m = forge.Model('jerrycan')
    y0, y1 = -D / 2.0, D / 2.0
    # the body: a block with its long edges rounded one voxel back, as the pack's boxes are
    vbox(m, 0, L, y0, y1, 0, H, STEEL, bevel=1.5 * V, bevel_x=1.5 * V)
    # the pressed X on each big face: raised ONE voxel, lighter (the classic jerrycan ribs), inside a darker rim painted
    # on the face. Lines are gathered first and raised once each: CubeKit's raised() builds on the outermost cube, so
    # where two lines cross (the X's middle, the X meeting the rim) a second call stacked a second voxel on the first.
    for side, sgn in (('+y', 1), ('-y', -1)):
        a0, a1, b0, b1 = 2 * V, (L - 2) * V, 5 * V, (H - 2) * V
        rim = [(a0, b0), (a1, b0), (a1, b1), (a0, b1), (a0, b0)]
        cells = {}
        for q in m._line_q(rim):
            cells[q] = STEEL_LO
        for line in ([(a0, b0), (a1, b1)], [(a0, b1), (a1, b0)]):
            for q in m._line_q(line):
                cells[q] = STEEL_HI
        for (qa, qb), col in cells.items():
            s = m.surface_q(side, qa, qb)
            if s is None:
                continue
            if col == STEEL_LO:
                m.put_q(*s, STEEL_LO)                     # the rim is painted, not raised
            else:
                m.put_q(s[0], s[1] + sgn, s[2], STEEL_HI)
    # a seam round the middle of the ends
    m.recolour(lambda x, y, z: abs(y) < 0.5 * V and (x < V or x > (L - 1) * V), STEEL_LO)
    # the rusty foot and the red stripe above it
    m.recolour(lambda x, y, z: z < 3 * V, lambda x, y, z: RUST_HI if forge.hash01(x * 8, y * 8, z * 8) > 0.72 else RUST)
    m.recolour(lambda x, y, z: 3 * V <= z < 5 * V and 2 * V <= x < (L - 2) * V, RED)
    # olive paint still on the upper steel, in patches (seeded, so a rebuild gives the same can)
    m.recolour(lambda x, y, z: z > 8 * V and forge.hash01(int(x * 2), int(z * 2), 7) > 0.66, OLIVE,
               only={STEEL})
    # three carry handles on top: bars with the gap under them, as on a real can
    for hx in (1, 5, 9):
        vbox(m, hx, hx + 3, -1, 1, H, H + 2, STEEL)
        vbox(m, hx + 1, hx + 2, -1, 1, H, H + 1, None, carve=True)
    m.recolour(lambda x, y, z: z >= H * V and y < 0, STEEL_LO)
    # the spout at the front corner, capped
    vbox(m, L - 3, L - 1, -1, 1, H, H + 2, CAP)      # (handles end at 12, the spout stands at 12-14)
    return m
