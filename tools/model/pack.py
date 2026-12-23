"""Треугольники -> модуль Luau, который собирает MeshKit. Общая часть для model.py и assets/models/sea_emperor/to_luau.py.

shells: список (сустав, покрытие, краска, [(x, y, z, тень 0..1), ...]) в осях модели: Z вверх, лицо в -Y, левая рука в +X.
joints: { сустав: (где он в модели, поворот 3x3, сдвиг внутри сустава) }.
"""
import base64, math, struct
from pathlib import Path

GRAIN = 12          # ступеней от тени к свету у каждой краски
FINISH = ("matte", "metal", "edge", "scar", "eye", "gem")   # что понимает MeshBody.luau
OWN = ("edge", "scar", "eye", "gem")                        # куски одного цвета: их может перекрасить сама игра
MAX_CHARS = 195000  # Studio не открывает скрипты длиннее 200 000 знаков

sub = lambda a, b: [p - q for p, q in zip(a, b)]
dot = lambda a, b: sum(p * q for p, q in zip(a, b))
cross = lambda a, b: [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
norm = lambda a: [p / math.sqrt(dot(a, a)) for p in a]
rig = lambda p: [-p[0], p[2], p[1]]       # модель -> Roblox (вверх Y, лицо в -Z)
FLAT = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]


def turn(a, b):
    """матрица, которая поворачивает направление a в b"""
    a, b = norm(a), norm(b)
    v, c = cross(a, b), dot(a, b)
    k = 1 / (1 + c)
    return [[v[0] * v[0] * k + c, v[0] * v[1] * k - v[2], v[0] * v[2] * k + v[1]],
            [v[1] * v[0] * k + v[2], v[1] * v[1] * k + c, v[1] * v[2] * k - v[0]],
            [v[2] * v[0] * k - v[1], v[2] * v[1] * k + v[0], v[2] * v[2] * k + c]]


def clip(poly, keep, above):
    """отрезать многоугольник по высоте. Точка: (x, y, z, тень)"""
    out = []
    side = lambda p: (p[2] - keep) * (1 if above else -1)
    for a, b in zip(poly, poly[1:] + poly[:1]):
        da, db = side(a), side(b)
        if da >= 0:
            out.append(a)
        if (da >= 0) != (db >= 0):
            k = da / (da - db)
            out.append(tuple(p + (q - p) * k for p, q in zip(a, b)))
    return out


def write(out, head, shells, joints, paints, build, unit=1.0):
    """записать модуль. paints: { краска: (свет, тень) }. build: готовые строки Luau. Возвращает (кусков, треугольников, байт)"""
    pieces = {}
    for joint, fin, paint, poly in shells:
        for i in range(1, len(poly) - 1):
            pieces.setdefault((joint, fin, paint if fin in OWN else ""), []).append((paint, (poly[0], poly[i], poly[i + 1])))
    names = sorted(paints)
    blob, index, tris = b"", [], 0
    for (joint, fin, _), list_ in sorted(pieces.items()):
        at, spin, move = joints[joint]

        def local(p):
            q = [c * unit for c in rig(sub(p, at))]
            return [dot(row, q) + o for row, o in zip(spin, move)]
        seen, vs, fs = {}, [], []
        for paint, tri in list_:
            ids = []
            for p in tri:
                key = tuple(round(c, 3) for c in p[:3]) + (round(p[3] * (GRAIN - 1)),)
                if key not in seen:
                    seen[key] = len(vs)
                    vs.append((local(p), key[3]))
                ids.append(seen[key])
            if len(set(ids)) == 3 and len({tuple(round(c, 3) for c in vs[i][0]) for i in ids}) == 3:
                fs.append((names.index(paint), ids))
        lo = [min(v[0][c] for v in vs) for c in range(3)]
        hi = [max(v[0][c] for v in vs) for c in range(3)]
        mid, half = [(a + b) / 2 for a, b in zip(lo, hi)], [(b - a) / 2 for a, b in zip(lo, hi)]
        data = b""
        for p, sh in vs:
            data += struct.pack("<HHHB", *(round((c - o) / (h or 1) * 32767 + 32768) for c, o, h in zip(p, mid, half)), sh)
        for paint, ids in fs:
            data += struct.pack("<BHHH", paint, *ids)
        f3 = lambda v: "{ " + ", ".join(f"{c:.4f}" for c in v) + " }"
        index.append(f'\t{{ joint = "{joint}", finish = "{fin}", at = {f3(mid)}, size = {f3([h * 2 for h in half])}, verts = {len(vs)}, faces = {len(fs)}, from = {len(blob)} }},')
        blob += data
        tris += len(fs)
    text = base64.b64encode(blob).decode().rstrip("=")
    rows = "\n".join(text[i:i + 160] for i in range(0, len(text), 160))
    colors = "\n".join(f'\t{{ "{v[0]}", "{v[1]}" }}, -- {k}' for k, v in sorted(paints.items()))
    Path(out).write_text(f"""{head.format(pieces=len(index), tris=tris)}
return {{
{build}
grain = {GRAIN},
-- краска: свет и тень
paints = {{
{colors}
}},
pieces = {{
{chr(10).join(index)}
}},
data = [[
{rows}
]],
}}
""", encoding="utf-8", newline="\n")
    return len(index), tris, Path(out).stat().st_size


def simple(faces, verts, at, fix, side):
    """оболочка -> обычные детали для запасного тела, строки "форма", размер, место.
    fix: None: не нужна, "box" | "egg" | "wedge": такая форма, список [x, y, z, sx, sy, sz] в осях модели: ровно эти бруски, "": выбери сам"""
    if fix is None:
        return []
    num = lambda v: ", ".join(f"{c:.3f}".rstrip("0").rstrip(".") if abs(c) > 5e-4 else "0" for c in v)
    if isinstance(fix, list):
        out = []
        for b in fix:
            mid = rig(sub((b[0] * side, b[1], b[2]), at))
            out.append(f'"{b[6] if len(b) > 6 else "box"}", {num([b[3], b[5], b[4]])}, {num(mid)}')
        return out
    pts = [rig(sub(verts[i], at)) for i in {i for f in faces for i in f}]
    # объём и середина тела
    vol, cen = 0, [0, 0, 0]
    for f in faces:
        q = [rig(sub(verts[i], at)) for i in f]
        for k in range(1, len(q) - 1):
            d = dot(q[0], cross(q[k], q[k + 1])) / 6
            vol += d
            cen = [c + d * (a + b + e) / 4 for c, a, b, e in zip(cen, q[0], q[k], q[k + 1])]
    if abs(vol) < 1e-6:
        return []
    cen, vol = [c / vol for c in cen], abs(vol)

    def fit(m):         # m: три оси, вернёт размеры и середину
        lo = [min(dot(a, p) for p in pts) for a in m]
        hi = [max(dot(a, p) for p in pts) for a in m]
        mid = [(a + b) / 2 for a, b in zip(lo, hi)]
        return [b - a for a, b in zip(lo, hi)], [sum(m[r][c] * mid[r] for r in range(3)) for c in range(3)], (hi[0] - lo[0]) * (hi[1] - lo[1]) * (hi[2] - lo[2])
    best = (FLAT, *fit(FLAT))
    # длинная ось тела: степенной метод по точкам
    c0 = [sum(p[k] for p in pts) / len(pts) for k in range(3)]
    cov = [[sum((p[i] - c0[i]) * (p[j] - c0[j]) for p in pts) for j in range(3)] for i in range(3)]
    v = [1, 0.9, 0.8]
    for _ in range(60):
        v = norm([dot(r, v) + 1e-12 for r in cov])
    for turn_ in range(6):
        a = turn_ * math.pi / 12
        side_ = [0, 0, 1] if abs(v[2]) < 0.8 else [1, 0, 0]
        x = norm(cross(v, side_))
        z = cross(x, v)
        x2 = [math.cos(a) * p + math.sin(a) * q for p, q in zip(x, z)]
        m = (x2, v, cross(x2, v))
        got = fit(m)
        if got[2] < best[3] * 0.8:
            best = (m, *got)
    m, size, mid, box = best
    if max(size) < 0.11:
        return []
    full = vol / max(box, 1e-9)
    form = fix or ("wedge" if full < 0.44 and max(size) > 2 * sorted(size)[1] else "egg" if full < 0.62 else "box")
    if form == "wedge":
        # острый конец у клина смотрит вверх (+Y): середина тяжести ближе к толстому концу
        if dot(m[1], sub(cen, mid)) > 0:
            m = ([-c for c in m[0]], [-c for c in m[1]], m[2])
        size = [size[0] * 0.85, size[1], size[2] * 0.85]
    elif form == "box" and full < 0.8:
        k = max(0.8, (full / 0.8) ** (1 / 3))
        size = [s * k if s > 0.2 else s for s in size]
    size = [max(0.03, s) for s in size]
    turned = "" if m is FLAT else ", " + num([m[c][r] for r in range(3) for c in range(3)])
    return [f'"{form}", {num(size)}, {num(mid)}{turned}']
