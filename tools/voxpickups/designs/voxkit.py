# Small helpers for pickup designs in VOXELS (one CubeKit quarter cube = one voxel), shared by the designs here.
# A design works in whole voxels; these turn voxel numbers into CubeKit main units (V) and add the shapes the Forge
# lacks for small props: a capsule along any segment (handles, levers, barrels at an angle) and an ellipsoid in voxels.
import math
import forge

V = 1.0 / forge.FINE


def box(m, x0, x1, y0, y1, z0, z1, col, **kw):
    m.box(x0 * V, x1 * V, y0 * V, y1 * V, z0 * V, z1 * V, col, size=V, **kw)


def ellipsoid(m, xc, yc, zc, rx, ry, rz, col):
    m.fill(lambda x, y, z: ((x - xc * V) / (rx * V)) ** 2 + ((y - yc * V) / (ry * V)) ** 2 + ((z - zc * V) / (rz * V)) ** 2 <= 1.0,
           ((xc - rx) * V, (xc + rx) * V, (yc - ry) * V, (yc + ry) * V, (zc - rz) * V, (zc + rz) * V), col, size=V)


def capsule(m, a, b, r, col, carve=False):
    """A round bar of radius r (voxels) from point a to point b (voxels, (x, y, z))."""
    ax, ay, az = (c * V for c in a)
    bx, by, bz = (c * V for c in b)
    dx, dy, dz = bx - ax, by - ay, bz - az
    L2 = dx * dx + dy * dy + dz * dz or 1e-9
    rr = r * V

    def inside(x, y, z):
        t = max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy + (z - az) * dz) / L2))
        px, py, pz = ax + dx * t - x, ay + dy * t - y, az + dz * t - z
        return px * px + py * py + pz * pz <= rr * rr
    lo = [min(p, q) - rr for p, q in ((ax, bx), (ay, by), (az, bz))]
    hi = [max(p, q) + rr for p, q in ((ax, bx), (ay, by), (az, bz))]
    m.fill(inside, (lo[0], hi[0], lo[1], hi[1], lo[2], hi[2]), None if carve else col, size=V, carve=carve)


def paint(m, inside_vox, col, only=None):
    """Recolour by a test in voxel units."""
    m.recolour(lambda x, y, z: inside_vox(x / V, y / V, z / V), col, only=only)


def noise(x, y, z, seed=0):
    return forge.hash01(int(math.floor(x / V)), int(math.floor(y / V)), int(math.floor(z / V)), seed)
