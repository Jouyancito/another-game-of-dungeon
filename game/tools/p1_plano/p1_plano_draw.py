"""p1_plano_draw -- top-down sketch of floor 1 (the prairie) for Joan to correct by hand.

A planning sheet, not the generator: positions here are proposals that Joan moves around in a
paint app. Once he approves a version, floor1_prairie.gd takes its layout from it.

Coordinates in metres, origin = map centre (the current entrance, floor1_prairie.gd MAP_CENTER),
+x = east (right), +z = south (down). Map radius ~300 m (600 m map).

    python3 game/tools/p1_plano/p1_plano_draw.py   -> game/docs/art/_references/p1_plano/p1_plano_vN.png
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFont

VERSION = 1
HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(HERE, "..", "..", "docs", "art", "_references", "p1_plano"))
PX_PER_M = 2.0
SIZE = 1400
C = SIZE / 2
FONT_DIR = "/usr/share/fonts/truetype/dejavu/"

GRASS = (196, 214, 160)
GRASS_WET = (150, 190, 120)
FOREST = (92, 130, 80)
WATER = (90, 150, 210)
WALL = (110, 104, 98)
INK = (40, 36, 32)
KING = (150, 70, 160)
POI = (200, 120, 40)


def font(size, bold=False):
    name = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
    try:
        return ImageFont.truetype(os.path.join(FONT_DIR, name), size)
    except OSError:
        return ImageFont.load_default()


def P(x, z):
    return (C + x * PX_PER_M, C + z * PX_PER_M)


def blob(cx, cz, rx, rz, seed, n=28, wobble=0.22):
    rng = random.Random(seed)
    phase = [rng.uniform(0, 6.28) for _ in range(3)]
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        k = 1 + wobble * (0.6 * math.sin(2 * a + phase[0]) + 0.3 * math.sin(3 * a + phase[1])
                          + 0.2 * math.sin(5 * a + phase[2]))
        pts.append(P(cx + rx * k * math.cos(a), cz + rz * k * math.sin(a)))
    return pts


def meander(pts, seed, amp=8.0, steps=10):
    """Polyline through control points with a gentle sideways wiggle (rivers are never straight)."""
    rng = random.Random(seed)
    out = []
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        dx, dz = x1 - x0, z1 - z0
        L = math.hypot(dx, dz) or 1
        nx, nz = -dz / L, dx / L
        ph = rng.uniform(0, 6.28)
        for s in range(steps):
            t = s / steps
            w = amp * math.sin(t * math.pi * 2 + ph) * math.sin(t * math.pi)
            out.append(P(x0 + dx * t + nx * w, z0 + dz * t + nz * w))
    out.append(P(*pts[-1]))
    return out


def label(d, xz, text, size=18, fill=INK, bold=False, anchor="mm"):
    x, y = P(*xz)
    f = font(size, bold)
    d.text((x, y), text, fill=fill, font=f, anchor=anchor, stroke_width=3, stroke_fill=(250, 248, 240))


def main():
    img = Image.new("RGB", (SIZE, SIZE), (235, 230, 218))
    d = ImageDraw.Draw(img)

    # Prairie inside an irregular tower wall (not a ring that rises: a wall you meet up close).
    wall = blob(0, 0, 295, 295, seed=3, n=72, wobble=0.05)
    d.polygon(wall, fill=GRASS)

    # Gentle swells (lomas) -- hand hint, the generator does the real relief.
    for (x, z, r) in [(-150, 60, 55), (90, -60, 45), (-40, -150, 50), (200, 40, 40), (-210, -60, 35)]:
        d.arc([P(x - r, z - r * 0.55), P(x + r, z + r * 0.55)], 200, 340, fill=(150, 165, 120), width=3)

    # Forests: patches, not a ring.
    forests = [(-180, -170, 70, 55, 11, "Bosque del noroeste"),
               (70, -190, 65, 50, 12, "Bosque del árbol gigante"),
               (-190, 140, 60, 45, 13, "Bosque del suroeste"),
               (190, 150, 55, 45, 14, "Monte del oso")]
    for (x, z, rx, rz, s, _) in forests:
        d.polygon(blob(x, z, rx, rz, s), fill=FOREST)

    # Wet ground around the pond (no outlet: water seeps -> greener, reeds, mud).
    pond = (115, 75)
    d.polygon(blob(pond[0], pond[1], 48, 36, 21, wobble=0.3), fill=GRASS_WET)

    # Rivers: born at waterfalls on the wall, all drain to the pond.
    rivers = [
        [(-215, -205), (-150, -120), (-60, -70), (40, 10), (pond[0] - 18, pond[1] - 6)],
        [(60, -285), (75, -200), (95, -110), (110, 0), (pond[0], pond[1] - 16)],
        [(-250, 170), (-150, 185), (-40, 150), (50, 110), (pond[0] - 20, pond[1] + 8)],
    ]
    for i, r in enumerate(rivers):
        d.line(meander(r, seed=30 + i), fill=WATER, width=7, joint="curve")
        x, y = P(*r[0])
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=(240, 250, 255), outline=WATER, width=3)
    d.polygon(blob(pond[0], pond[1], 16, 11, 22, wobble=0.25), fill=WATER)

    # The wall on top.
    d.line(wall + [wall[0]], fill=WALL, width=14, joint="curve")

    # Entrance (current code: map centre, hall trench running east).
    ex, ey = P(0, 0)
    d.rectangle([ex - 10, ey - 10, ex + 10, ey + 10], fill=INK)
    d.line([P(0, 0), P(32, 0)], fill=INK, width=5)

    # King Slime's small building (throne -> stairs down to floor 2), far from the entrance.
    kx, kz = 205, -175
    d.rectangle([P(kx - 16, kz - 12), P(kx + 16, kz + 12)], fill=KING, outline=INK, width=3)
    d.rectangle([P(kx - 6, kz - 22), P(kx + 6, kz - 12)], fill=KING, outline=INK, width=3)

    # Optional branches (POIs).
    pois = [((-110, -20), "Claro del Golem\n(dormido)"),
            ((-60, 215), "Campamento\nde bandidos"),
            ((70, -175), "Árbol gigante\n(lobos)"),
            ((190, 150), "Territorio del oso\n(subjefe)"),
            ((-200, -40), "Cascadas")]
    for (xz, _) in pois:
        x, y = P(*xz)
        d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=POI, outline=INK, width=2)

    # Labels last, on top.
    label(d, (0, -330), "P1 — Pradera (plano v%d, propuesta para corregir)" % VERSION, 26, bold=True)
    label(d, (0, 22), "ENTRADA", 18, bold=True)
    label(d, (kx, kz + 34), "Construcción del Rey Slime\ntrono → escalera al P2", 17, fill=KING, bold=True)
    label(d, (pond[0], pond[1] + 30), "POZÓN (oasis)\nlos ríos terminan aquí", 17, fill=(30, 80, 150), bold=True)
    for (xz, t) in pois:
        label(d, (xz[0], xz[1] + 26), t, 15)
    for (x, z, rx, rz, s, t) in forests:
        if t not in ("Monte del oso",):
            label(d, (x, z - rz - 10), t, 15, fill=(30, 60, 30))
    label(d, (-245, -235), "cascada", 13, fill=(30, 80, 150))
    label(d, (60, -300), "cascada", 13, fill=(30, 80, 150))
    label(d, (-270, 190), "cascada", 13, fill=(30, 80, 150))
    label(d, (0, 318), "Muralla de la torre: solo se ve de cerca (neblina)", 15, fill=WALL, bold=True)

    # Scale bar + north.
    sx, sy = 60, SIZE - 50
    d.line([sx, sy, sx + 100 * PX_PER_M, sy], fill=INK, width=4)
    for k in (0, 50, 100):
        d.line([sx + k * PX_PER_M, sy - 8, sx + k * PX_PER_M, sy + 8], fill=INK, width=3)
    d.text((sx + 100 * PX_PER_M + 10, sy), "100 m", fill=INK, font=font(16), anchor="lm")
    nx, ny = SIZE - 70, 80
    d.polygon([(nx, ny - 30), (nx - 12, ny + 8), (nx + 12, ny + 8)], fill=INK)
    d.text((nx, ny + 24), "N", fill=INK, font=font(20, True), anchor="mm")

    # Legend.
    lx, ly = SIZE - 330, SIZE - 190
    items = [(GRASS, "pradera (ondula, sin platillo)"), (FOREST, "bosque"), (GRASS_WET, "suelo húmedo"),
             (WATER, "río / pozón"), (POI, "rama opcional"), (KING, "jefe")]
    for i, (col, t) in enumerate(items):
        y = ly + i * 26
        d.rectangle([lx, y - 9, lx + 22, y + 9], fill=col, outline=INK)
        d.text((lx + 32, y), t, fill=INK, font=font(15), anchor="lm")

    os.makedirs(OUT_DIR, exist_ok=True)
    out = os.path.join(OUT_DIR, "p1_plano_v%d.png" % VERSION)
    img.save(out)
    print(out)


if __name__ == "__main__":
    main()
