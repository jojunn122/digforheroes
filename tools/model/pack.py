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
