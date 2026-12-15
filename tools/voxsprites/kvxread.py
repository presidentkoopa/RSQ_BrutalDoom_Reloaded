"""The KVX reader of RSQ_UBQSeries lab/voxmd3/tools/kvx2md3.py (copied so this folder stands alone)."""
import struct
import numpy as np


class KVX:
    def __init__(self, data, name='?'):
        self.name = name
        nb, X, Y, Z, px, py, pz = struct.unpack_from('<7i', data, 0)
        self.size = (X, Y, Z)
        self.pivot = (px / 256.0, py / 256.0, pz / 256.0)
        o = 28
        xoff = np.frombuffer(data, '<i4', X + 1, o).astype(np.int64); o += 4 * (X + 1)
        xyoff = np.frombuffer(data, '<u2', X * (Y + 1), o).reshape(X, Y + 1).astype(np.int64); o += 2 * X * (Y + 1)
        base = o
        self.palette = np.frombuffer(data[-768:], np.uint8).reshape(256, 3).astype(np.int32)
        self.slabs = []				# (x, y, ztop, zleng, cull, colours)
        for x in range(X):
            for y in range(Y):
                p = base + xoff[x] - xoff[0] + xyoff[x, y]
                e = base + xoff[x] - xoff[0] + xyoff[x, y + 1]
                while p < e:
                    zt, zl, cull = data[p], data[p + 1], data[p + 2]
                    self.slabs.append((x, y, zt, zl, cull, data[p + 3:p + 3 + zl]))
                    p += 3 + zl

    def palette_rgb(self):
        p = self.palette
        return ((p << 2) | (p >> 4)).astype(np.uint8)

