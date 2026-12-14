#!/usr/bin/env python3
"""XM21.md3 eyepiece rebuild (2026-12-14, playtest notes 17: "sniper scope texture is still bad").

WHAT WAS WRONG with the carved glass (surface 10 "ScopeGlass", kit md3_carve_surface.py --project-only):
  * the carve took 9 of the eyepiece RIM's own triangles (x = -1.422, r 0.13..0.15) into the glass, so the
    rim had dark slots in it, and LEFT a crescent of the real lens in surface 3 (leupold_scope, grey):
    the picture covered a jagged ~80% of the opening with a grey notch on one side;
  * its 0..1 UV was a bounding-box projection, and those stray rim triangles stretched the box to
    y -0.094..+0.140: the lens centre (y = 0) sat at u = 0.40, so the picture was off-centre and cropped.

WHAT THIS DOES (in place, refuses a model that already has 12 surfaces):
  * stray rim triangles go back to surface 3, UVs taken from the nearest surface-3 vertex (rim texture);
  * surface 10 is rebuilt as a clean disc at x = -89/64 (in front of every old lens triangle, behind the
    rim lip at -91/64), radius 0.15 so its edge tucks under the lip; planar UV, centred on the eyepiece
    axis (0, 63/64), u along +y, v along -z (same orientation as before, so scope_real.zs's 180 roll holds),
    0..1 across the visible aperture R_UV = 0.132; the band under the lip is pinned to the UV circle's edge;
  * NEW surface 11 "ScopeReticle": the same disc at x = -90/64, skinned scope_reticle.png (alpha-tested:
    a black duplex crosshair and a black field-stop ring from UV radius 0.45, clear elsewhere), made here too.
Winding as the old lens (faces -x, toward the eye); normal word copied from the old lens.

usage: xm21_eyepiece.py <XM21.md3> <scope_reticle.png out>
"""
import struct, sys
import numpy as np
from scipy.spatial import Delaunay
from PIL import Image, ImageDraw

Q = 64.0
X_PIC = -89 / Q
X_RET = -90 / Q
YC, ZC = 0.0, 63 / Q
R_UV = 0.132        # visible aperture at the picture plane (rim fit 0.132..0.137): UV 0..1 spans 2*R_UV
R_OUT = 0.145       # disc edge, hidden under the rim lip (lip face r 0.135..0.162)
R_GRID = 7.5 / Q    # interior grid points out to here


def read(path):
    d = open(path, 'rb').read()
    h = struct.unpack_from('<4si64s' + 'i' * 9, d, 0)
    ident, ver, name, flags, nF, nT, nS, nSk, oF, oT, oS, oE = h
    assert ident == b'IDP3' and nF == 1 and nT == 0
    frame = d[oF:oF + 56 * nF]
    surfs = []
    o = oS
    for _ in range(nS):
        sid, sname, sflags, snF, snSh, snV, snT, oTri, oSh, oST, oXyz, oEnd = struct.unpack_from('<4s64s' + 'i' * 10, d, o)
        surfs.append(dict(
            name=sname, flags=sflags,
            shader=d[o + oSh:o + oSh + 68],
            tris=np.frombuffer(d, '<i4', snT * 3, o + oTri).reshape(-1, 3).copy(),
            st=np.frombuffer(d, '<f4', snV * 2, o + oST).reshape(-1, 2).copy(),
            raw=np.frombuffer(d, '<i2', snV * 4, o + oXyz).reshape(-1, 4).copy()))
        o += oEnd
    return name, flags, frame, surfs


def write(path, name, flags, frame, surfs):
    blobs = []
    for s in surfs:
        V, T = len(s['raw']), len(s['tris'])
        oTri = 108; oSh = oTri + T * 12; oST = oSh + 68; oXyz = oST + V * 8; oEnd = oXyz + V * 8
        b = struct.pack('<4s64s' + 'i' * 10, b'IDP3', s['name'], s['flags'], 1, 1, V, T, oTri, oSh, oST, oXyz, oEnd)
        b += s['tris'].astype('<i4').tobytes() + s['shader'] + s['st'].astype('<f4').tobytes() + s['raw'].astype('<i2').tobytes()
        assert len(b) == oEnd
        blobs.append(b)
    body = b''.join(blobs)
    oF = 108; oT = oF + len(frame); oS = oT; oE = oS + len(body)
    h = struct.pack('<4si64s' + 'i' * 9, b'IDP3', 15, name, flags, 1, 0, len(surfs), 0, oF, oT, oS, oE)
    open(path, 'wb').write(h + frame + body)


def name64(s):
    return s.encode().ljust(64, b'\0')


def shader68(s):
    return s.encode().ljust(64, b'\0') + b'\0' * 4


def disc(x, nrm_word):
    """A disc of quantised vertices facing -x, with UVs, as (raw, st, tris)."""
    pts = set()
    n = int(np.ceil(R_GRID * Q))
    for iy in range(-n, n + 1):
        for iz in range(-n, n + 1):
            if np.hypot(iy, iz) <= R_GRID * Q + 1e-6:
                pts.add((iy, iz + int(round(ZC * Q))))
    outer = set()
    for k in range(40):
        a = 2 * np.pi * k / 40
        outer.add((int(round(R_OUT * Q * np.cos(a))), int(round(ZC * Q + R_OUT * Q * np.sin(a)))))
    outer -= pts
    P = sorted(pts) + sorted(outer)
    yz = np.array(P, float) / Q
    tri = Delaunay(yz).simplices
    dy, dz = yz[:, 0] - YC, yz[:, 1] - ZC
    r = np.hypot(dy, dz)
    k = np.where(r > R_UV, R_UV / np.maximum(r, 1e-9), 1.0)    # the band under the lip: pinned to the edge
    u = 0.5 + dy * k / (2 * R_UV)
    v = 0.5 - dz * k / (2 * R_UV)
    raw = np.zeros((len(P), 4), np.int16)
    raw[:, 0] = int(round(x * Q))
    raw[:, 1] = [p[0] for p in P]
    raw[:, 2] = [p[1] for p in P]
    raw[:, 3] = nrm_word
    X = raw[:, :3].astype(float) / Q
    out = []
    for t in tri:
        a, b, c = X[t]
        n_ = np.cross(b - a, c - a)
        if abs(n_[0]) < 1e-12:
            continue
        out.append(t if n_[0] < 0 else t[[0, 2, 1]])     # face -x, toward the eye, as the old lens did
    return raw, np.c_[u, v].astype(np.float32), np.array(out, np.int32)


def reticle(path, size=512):
    """Black duplex crosshair + black field-stop ring; clear (alpha 0, black) elsewhere."""
    S = size * 4   # supersample, then reduce: crisp edges, alpha thresholded hard for the alpha test
    im = Image.new('L', (S, S), 0)
    d = ImageDraw.Draw(im)
    c = S / 2
    R = S / 2                      # UV radius 0.5
    stop_in = 0.45 / 0.5 * R       # field stop from UV radius 0.45 to the edge
    d.ellipse([c - R, c - R, c + R, c + R], fill=255)
    d.ellipse([c - stop_in, c - stop_in, c + stop_in, c + stop_in], fill=0)
    thin = S * 4 / 512 / 2
    thick = S * 12 / 512 / 2
    post_in = 0.12 / 0.5 * R
    d.rectangle([c - stop_in, c - thin, c + stop_in, c + thin], fill=255)
    d.rectangle([c - thin, c - stop_in, c + thin, c + stop_in], fill=255)
    for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        if sx:
            x0, x1 = sorted((c + sx * post_in, c + sx * stop_in))
            d.rectangle([x0, c - thick, x1, c + thick], fill=255)
        else:
            y0, y1 = sorted((c + sy * post_in, c + sy * stop_in))
            d.rectangle([c - thick, y0, c + thick, y1], fill=255)
    a = im.resize((size, size), Image.LANCZOS).point(lambda p: 255 if p >= 128 else 0)
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    out.putalpha(a)
    out.save(path)


def main():
    src, ret_png = sys.argv[1], sys.argv[2]
    name, flags, frame, surfs = read(src)
    if len(surfs) != 11:
        sys.exit('expected the 11-surface carved XM21.md3 (already rebuilt?)')
    scope, glass = surfs[3], surfs[10]
    assert glass['name'].rstrip(b'\0') == b'ScopeGlass'
    gX = glass['raw'][:, :3].astype(float) / Q
    gr = np.hypot(gX[:, 1] - YC, gX[:, 2] - ZC)
    stray = [t for t in glass['tris'] if (gX[t, 0] < -1.41).any() or (gr[t] > 0.125).any()]
    # stray rim triangles back to surface 3, UV of the nearest surface-3 vertex
    sX = scope['raw'][:, :3].astype(float) / Q
    base = len(scope['raw'])
    used = sorted({int(i) for t in stray for i in t})
    remap = {i: base + k for k, i in enumerate(used)}
    nn = [int(np.argmin(np.linalg.norm(sX - gX[i], axis=1))) for i in used]
    scope['raw'] = np.vstack([scope['raw'], np.c_[glass['raw'][used, :3], scope['raw'][nn, 3]]]).astype(np.int16)
    scope['st'] = np.vstack([scope['st'], scope['st'][nn]]).astype(np.float32)
    scope['tris'] = np.vstack([scope['tris'], np.array([[remap[int(i)] for i in t] for t in stray], np.int32).reshape(-1, 3)])
    # the old lens's normal word (the commonest one on it)
    vals, cnt = np.unique(glass['raw'][:, 3], return_counts=True)
    nw = int(vals[np.argmax(cnt)])
    raw, st, tris = disc(X_PIC, nw)
    surfs[10] = dict(name=name64('ScopeGlass'), flags=0, shader=shader68('scope_glass.png'), tris=tris, st=st, raw=raw)
    raw, st, tris = disc(X_RET, nw)
    surfs.append(dict(name=name64('ScopeReticle'), flags=0, shader=shader68('scope_reticle.png'), tris=tris, st=st, raw=raw))
    write(src, name, flags, frame, surfs)
    reticle(ret_png)
    print('stray rim tris returned to surface 3:', len(stray), '| disc verts', len(raw), 'tris', len(tris))


if __name__ == '__main__':
    main()
