"""Makes strive.otf smaller without a visible change: a 1024 grid instead of 2048 (far finer
than any size it is drawn at), curves joined where the join stays within a hair of the
original, and accented letters stored next to their plain ones so the zip can reuse them.

    python tools/shrink_font.py <in.otf> <out.otf>
"""
import sys, unicodedata
from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem
from fontTools.pens.recordingPen import RecordingPen
from fontTools.pens.t2CharStringPen import T2CharStringPen

TOLERANCE = 0.3  # in 1/1024 of the letter size: a twentieth of a pixel at 150 px


def at(c, t):
    u = 1 - t
    return tuple(u*u*u*a + 3*u*u*t*b + 3*u*t*t*d + t*t*t*e for a, b, d, e in zip(*c))


def unit(a, b):
    x, y = b[0]-a[0], b[1]-a[1]
    n = (x*x + y*y) ** 0.5
    return (x/n, y/n) if n > 1e-6 else None


def fit(run):
    """One cubic through a run of cubics, keeping both end directions, or None."""
    p0, p3 = run[0][0], run[-1][3]
    t0 = next((u for u in (unit(p0, q) for q in run[0][1:]) if u), None)
    t1 = next((u for u in (unit(p3, q) for q in run[-1][2::-1]) if u), None)
    if not t0 or not t1:
        return None
    pts = [at(c, i/8) for c in run for i in range(0 if c is run[0] else 1, 9)]
    d = [0.0]
    for a, b in zip(pts, pts[1:]):
        d.append(d[-1] + ((a[0]-b[0])**2 + (a[1]-b[1])**2) ** 0.5)
    if d[-1] < 1e-6:
        return None
    ts = [x/d[-1] for x in d]
    for _ in range(5):
        c00 = c01 = c11 = x0 = x1 = 0.0
        for p, t in zip(pts, ts):
            u = 1-t
            b0, b1, b2, b3 = u*u*u, 3*u*u*t, 3*u*t*t, t*t*t
            a0, a1 = (t0[0]*b1, t0[1]*b1), (t1[0]*b2, t1[1]*b2)
            r = [p[k] - p0[k]*(b0+b1) - p3[k]*(b2+b3) for k in (0, 1)]
            c00 += a0[0]**2 + a0[1]**2; c01 += a0[0]*a1[0] + a0[1]*a1[1]; c11 += a1[0]**2 + a1[1]**2
            x0 += a0[0]*r[0] + a0[1]*r[1]; x1 += a1[0]*r[0] + a1[1]*r[1]
        det = c00*c11 - c01*c01
        if abs(det) < 1e-9:
            return None
        l0, l1 = (x0*c11 - x1*c01)/det, (c00*x1 - c01*x0)/det
        if l0 < 0 or l1 < 0 or max(l0, l1) > 3*d[-1]:
            return None
        c = (p0, (p0[0]+t0[0]*l0, p0[1]+t0[1]*l0), (p3[0]+t1[0]*l1, p3[1]+t1[1]*l1), p3)
        new = []
        for p, t in zip(pts, ts):  # move each sample to its nearest spot on the curve
            q = at(c, t)
            v = [3*((1-t)**2*(c[1][k]-c[0][k]) + 2*(1-t)*t*(c[2][k]-c[1][k]) + t*t*(c[3][k]-c[2][k])) for k in (0, 1)]
            n = v[0]**2 + v[1]**2
            new.append(min(1, max(0, t - ((q[0]-p[0])*v[0] + (q[1]-p[1])*v[1])/n)) if n > 1e-9 else t)
        ts = new
    worst = max(((at(c, t)[0]-p[0])**2 + (at(c, t)[1]-p[1])**2) ** 0.5 for p, t in zip(pts, ts))
    return c if worst <= TOLERANCE else None


def smooth(a, b):
    """No corner between two curves: more than about 11 degrees counts as one."""
    u = next((u for u in (unit(q, a[3]) for q in a[2::-1]) if u), None)
    v = next((v for v in (unit(b[0], q) for q in b[1:]) if v), None)
    return u and v and u[0]*v[0] + u[1]*v[1] > 0.98


def simplify(ops):
    out, run, here = [], [], None
    def flush():
        i = 0
        while i < len(run):
            best, end = run[i], i + 1
            j = i + 2
            while j <= len(run) and smooth(run[j-2], run[j-1]):
                c = fit(run[i:j])
                if c:
                    best, end = c, j
                elif j - end > 3:
                    break
                j += 1
            out.append(("curveTo", best[1:]))
            i = end
        run.clear()
    for op, args in ops:
        if op == "curveTo":
            run.append((here,) + tuple(args))
        else:
            flush()
            out.append((op, args))
        if args:
            here = args[-1]
    flush()
    return out


def main(src, dst):
    font, full = TTFont(src), TTFont(src).getGlyphSet()
    small = 1024 / font["head"].unitsPerEm
    scale_upem(font, 1024)  # spacing and heights; it rounds outlines step by step, so those are redone below
    top = font["CFF "].cff.topDictIndex[0]
    before = after = 0
    for name in font.getGlyphOrder():
        pen = RecordingPen()
        full[name].draw(pen)
        ops = simplify([(op, tuple((x * small, y * small) for x, y in args)) for op, args in pen.value])
        before += len(pen.value); after += len(ops)
        old = top.CharStrings[name]
        t2 = T2CharStringPen(font["hmtx"][name][0], None)
        for op, args in ops:
            getattr(t2, op)(*args)
        new = t2.getCharString(old.private, old.globalSubrs)
        old.program, old.bytecode = new.program, None
    names = {n: chr(c) for c, n in font.getBestCmap().items()}
    base = lambda n: (unicodedata.normalize("NFD", names.get(n, "\0"))[0], names.get(n, ""))
    order = font.getGlyphOrder()
    font.reorderGlyphs(order[:1] + sorted(order[1:], key=base)) if hasattr(font, "reorderGlyphs") else None
    font.save(dst)
    print("outline steps %d -> %d" % (before, after))


main(*sys.argv[1:3])
