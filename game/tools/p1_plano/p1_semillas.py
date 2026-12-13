"""p1_semillas -- N seeds of floor 1 generated from the rules in game/docs/p1_generacion.md.

A planning sheet in pure Python (no numpy on the system interpreter): it proves the RULES give
good, varied maps before anything is written into floor1_prairie.gd. Every map prints which rules
it passed; a failing rule is a rule to fix, not a map to hand-edit.

    python3 game/tools/p1_plano/p1_semillas.py [seed ...]
        -> game/docs/art/_references/p1_plano/p1_semillas_vN.png

Coordinates in metres, origin = map centre, +x east, +z south. Grid cell CELL m.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFont

VERSION = 2
HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(HERE, "..", "..", "docs", "art", "_references", "p1_plano"))
FONT_DIR = "/usr/share/fonts/truetype/dejavu/"

R = 295.0            # map radius (600 m map)
CELL = 4.0
N = int(2 * R / CELL) + 1
# rules (game/docs/p1_generacion.md §2-3)
KING_R = 0.86        # king near the wall
ENTRY_SECTOR = math.radians(45)
ENTRY_R = (0.35, 0.85)
OASIS_MAX_R = 0.45   # "tercio central"
OASIS_OFF_AXIS = 60.0
GAP = 80.0           # MIN_POI_GAP
OFF_AXIS_2 = 100.0   # at least 2 landmarks this far from the entrance -> king line
GOLEM_CLEAR = 30.0
BEAR_FROM_ENTRY = 200.0
BANDIT_RIVER = 40.0
MAX_EMPTY_ARC = math.radians(120)   # balance: no empty sector wider than this
BALANCE_TRIES = 60
SLOPE = 0.07        # general fall toward the oasis, m per m
SWELL = 7.0          # rolling relief amplitude, m
FOREST_T = 0.645     # forest noise threshold: patches, ~20-25 % of the floor


def font(size, bold=False):
    try:
        return ImageFont.truetype(os.path.join(FONT_DIR, "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"), size)
    except OSError:
        return ImageFont.load_default()


class ValueNoise:
    def __init__(self, seed, scale):
        self.seed = seed & 0xFFFFFFFF
        self.scale = scale
        self.cache = {}

    def _v(self, i, j):
        k = (i, j)
        if k not in self.cache:
            h = (i * 374761393 + j * 668265263 + self.seed * 2246822519) & 0xFFFFFFFF
            h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
            self.cache[k] = ((h ^ (h >> 16)) & 0xFFFFFF) / float(0xFFFFFF)
        return self.cache[k]

    def __call__(self, x, z):
        x, z = x / self.scale, z / self.scale
        i, j = math.floor(x), math.floor(z)
        fx, fz = x - i, z - j
        sx, sz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
        a, b = self._v(i, j), self._v(i + 1, j)
        c, d = self._v(i, j + 1), self._v(i + 1, j + 1)
        return (a + (b - a) * sx) * (1 - sz) + (c + (d - c) * sx) * sz   # 0..1


def fbm(noises, x, z):
    s, amp, tot = 0.0, 1.0, 0.0
    for n in noises:
        s += amp * n(x, z)
        tot += amp
        amp *= 0.5
    return s / tot


def dist_to_segment(p, a, b):
    ax, az = a
    bx, bz = b
    px, pz = p
    dx, dz = bx - ax, bz - az
    L2 = dx * dx + dz * dz or 1.0
    t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / L2))
    return math.hypot(px - (ax + t * dx), pz - (az + t * dz))


def side_of(p, a, b):
    return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])


def off_axis_count(m, line):
    return sum(1 for k in ("oasis", "bear", "golem", "bandits")
               if m.get(k) and dist_to_segment(m[k], *line) >= OFF_AXIS_2)


def balanced(m, line):
    """Joan 2026-11-27: the landmarks must not bunch on one side of the map.
    (1) golem, bear and bandits are not all on the same side of the entrance -> king axis;
    (2) around the centre, no empty arc wider than MAX_EMPTY_ARC among entrance, king and the 3."""
    opt = [m.get(k) for k in ("golem", "bear", "bandits")]
    if not all(opt):
        return False
    sides = {side_of(p, *line) > 0 for p in opt}
    if len(sides) < 2:
        return False
    angs = sorted(math.atan2(p[1], p[0]) for p in opt + [m["entry"], m["king"]])
    gaps = [b - a for a, b in zip(angs, angs[1:])] + [angs[0] + 2 * math.pi - angs[-1]]
    return max(gaps) <= MAX_EMPTY_ARC


def generate(seed):
    rng = random.Random(seed)
    wall_ph = [rng.uniform(0, 6.28) for _ in range(3)]

    def wall_r(a):
        return R * (1 + 0.045 * math.sin(3 * a + wall_ph[0]) + 0.03 * math.sin(7 * a + wall_ph[1])
                    + 0.015 * math.sin(13 * a + wall_ph[2]))

    def inside(x, z, margin=0.0):
        return math.hypot(x, z) < wall_r(math.atan2(z, x)) - margin

    m = {"seed": seed, "wall_r": wall_r}
    # 1. king near the wall, 2. entrance in the opposite sector
    ak = rng.uniform(0, 2 * math.pi)
    m["king"] = (KING_R * wall_r(ak) * math.cos(ak), KING_R * wall_r(ak) * math.sin(ak))
    for _ in range(200):          # the entrance must also keep BOSS_MIN_DISTANCE from the king
        ae = ak + math.pi + rng.uniform(-ENTRY_SECTOR, ENTRY_SECTOR)
        re = rng.uniform(*ENTRY_R) * wall_r(ae)
        m["entry"] = (re * math.cos(ae), re * math.sin(ae))
        if math.hypot(m["king"][0] - m["entry"][0], m["king"][1] - m["entry"][1]) >= 350:
            break
    m["ak"] = ak
    line = (m["entry"], m["king"])
    # 3. oasis: central third, off the straight line
    for _ in range(500):
        a, r = rng.uniform(0, 2 * math.pi), R * OASIS_MAX_R * math.sqrt(rng.random())
        p = (r * math.cos(a), r * math.sin(a))
        if dist_to_segment(p, *line) >= OASIS_OFF_AXIS:
            m["oasis"] = p
            break
    else:
        m["oasis"] = (0.0, 0.0)
    # relief: rolling noise + general fall toward the oasis; oasis is a closed low
    swell = [ValueNoise(seed * 7 + k, s) for k, s in enumerate((160.0, 70.0, 30.0))]
    ox, oz = m["oasis"]

    def height(x, z):
        d = math.hypot(x - ox, z - oz)
        return SWELL * (fbm(swell, x, z) - 0.5) * 2 + SLOPE * d - 3.0 * math.exp(-(d / 25.0) ** 2)

    H = [[height(-R + i * CELL, -R + j * CELL) for i in range(N)] for j in range(N)]
    m["H"] = H
    # 4. rivers: 2-4 springs on the wall, away from king and entrance; steepest descent to the oasis
    rivers = []
    n_riv = rng.randint(2, 4)
    tries = 0
    while len(rivers) < n_riv and tries < 200:
        tries += 1
        a = rng.uniform(0, 2 * math.pi)
        if min(abs((a - ak + math.pi) % (2 * math.pi) - math.pi),
               abs((a - ae + math.pi) % (2 * math.pi) - math.pi)) < math.radians(30):
            continue
        if any(abs((a - b + math.pi) % (2 * math.pi) - math.pi) < math.radians(40) for b in [r[1] for r in rivers]):
            continue
        rr = wall_r(a) - 6.0
        path = [(rr * math.cos(a), rr * math.sin(a))]
        x, z = path[0]
        stall = 0.0
        last = math.hypot(x - ox, z - oz)
        for k in range(900):
            dist = math.hypot(x - ox, z - oz)
            if dist < 12.0:
                break
            # a river caught in a hollow fills it and spills over the lowest rim: modelled as a
            # pull toward the oasis that grows while the river makes no progress
            if k % 20 == 19:
                stall = stall + 0.15 if last - dist < 15.0 else max(0.0, stall - 0.1)
                last = dist
            # gradient of height + a pull toward the oasis (a stuck river cuts through its saddle)
            e = 3.0
            gx = (height(x + e, z) - height(x - e, z)) / (2 * e)
            gz = (height(x, z + e) - height(x, z - e)) / (2 * e)
            tx, tz = ox - x, oz - z
            tl = math.hypot(tx, tz)
            vx, vz = -gx + (0.035 + stall) * tx / tl, -gz + (0.035 + stall) * tz / tl
            vl = math.hypot(vx, vz) or 1.0
            x, z = x + 3.0 * vx / vl, z + 3.0 * vz / vl
            path.append((x, z))
        path.append((ox, oz))
        rivers.append((path, a))
    m["rivers"] = [r[0] for r in rivers]
    river_pts = [p for r in m["rivers"] for p in r[::3]]

    def near_river(p, d):
        return any(math.hypot(p[0] - q[0], p[1] - q[1]) < d for q in river_pts)

    # 5. forests: patches from noise, never on the entrance or the oasis
    fn = [ValueNoise(seed * 13 + k, s) for k, s in enumerate((90.0, 40.0))]

    def forest_at(x, z):
        if not inside(x, z, 8):
            return False
        if math.hypot(x - m["entry"][0], z - m["entry"][1]) < 40 or math.hypot(x - ox, z - oz) < 45:
            return False
        return fbm(fn, x, z) > FOREST_T

    m["forest_at"] = forest_at
    # 6. landmarks with their biome rules
    placed = [m["king"], m["entry"], m["oasis"]]

    def free(p):
        return all(math.hypot(p[0] - q[0], p[1] - q[1]) >= GAP for q in placed)

    def pick(test, n=4000):
        for _ in range(n):
            a, r = rng.uniform(0, 2 * math.pi), R * 0.92 * math.sqrt(rng.random())
            p = (r * math.cos(a), r * math.sin(a))
            if inside(*p, 25) and free(p) and test(p):
                return p
        return None

    base = list(placed)
    for _attempt in range(BALANCE_TRIES):
        placed[:] = list(base)
        m["bear"] = pick(lambda p: forest_at(*p) and math.hypot(p[0] - m["entry"][0], p[1] - m["entry"][1]) >= BEAR_FROM_ENTRY)
        if m["bear"]:
            placed.append(m["bear"])
        m["golem"] = pick(lambda p: all(not forest_at(p[0] + GOLEM_CLEAR * math.cos(t), p[1] + GOLEM_CLEAR * math.sin(t))
                                        for t in [k * math.pi / 4 for k in range(8)]) and not forest_at(*p)
                          and not near_river(p, 15))
        if m["golem"]:
            placed.append(m["golem"])
        m["bandits"] = pick(lambda p: near_river(p, BANDIT_RIVER) and not near_river(p, 12) and not forest_at(*p))
        if m["bandits"]:
            placed.append(m["bandits"])
        if balanced(m, line) and off_axis_count(m, line) >= 2:
            break
    # rule check
    checks = {}
    checks["5 hitos"] = all(m[k] for k in ("king", "entry", "oasis", "bear", "golem", "bandits"))
    checks["rey-entrada >= 350 m"] = math.hypot(m["king"][0] - m["entry"][0], m["king"][1] - m["entry"][1]) >= 350
    checks["2+ hitos fuera del eje"] = off_axis_count(m, line) >= 2
    checks["reparto equilibrado"] = balanced(m, line)
    checks["ríos llegan al oasis"] = all(math.hypot(r[-2][0] - ox, r[-2][1] - oz) < 20 for r in m["rivers"])
    m["checks"] = checks
    return m


COL = dict(bg=(235, 230, 218), grass=(196, 214, 160), forest=(88, 126, 76), water=(90, 150, 210),
           wet=(150, 190, 120), wall=(110, 104, 98), ink=(40, 36, 32), king=(150, 70, 160),
           poi=(200, 120, 40), entry=(30, 30, 30))


def render(m, size=620):
    img = Image.new("RGB", (size, size + 70), COL["bg"])
    d = ImageDraw.Draw(img)
    s = (size - 40) / (2 * R)
    c = size / 2

    def P(x, z):
        return (c + x * s, c + z * s)

    H = m["H"]
    hmin = min(min(r) for r in H)
    hmax = max(max(r) for r in H)
    step = 2
    for j in range(0, N - 1, step):
        for i in range(0, N - 1, step):
            x, z = -R + i * CELL, -R + j * CELL
            if math.hypot(x, z) >= m["wall_r"](math.atan2(z, x)):
                continue
            # hillshade from the NW + height tint
            dzx = H[j][min(i + step, N - 1)] - H[j][i]
            dzz = H[min(j + step, N - 1)][i] - H[j][i]
            shade = max(-1.0, min(1.0, (-dzx - dzz) * 0.18))
            t = (H[j][i] - hmin) / ((hmax - hmin) or 1)
            ox, oz = m["oasis"]
            if m["forest_at"](x, z):
                base = COL["forest"]
            elif math.hypot(x - ox, z - oz) < 40:
                base = COL["wet"]
            else:
                base = tuple(int(g * (0.92 + 0.12 * t)) for g in COL["grass"])
            col = tuple(max(0, min(255, int(v * (1 + 0.18 * shade)))) for v in base)
            x0, y0 = P(x, z)
            d.rectangle([x0, y0, x0 + step * CELL * s + 1, y0 + step * CELL * s + 1], fill=col)
    for r in m["rivers"]:
        d.line([P(*p) for p in r], fill=COL["water"], width=3)
        x, y = P(*r[0])
        d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(240, 250, 255), outline=COL["water"], width=2)
    ox, oz = m["oasis"]
    x, y = P(ox, oz)
    d.ellipse([x - 9, y - 7, x + 9, y + 7], fill=COL["water"])
    wall = [P(m["wall_r"](a) * math.cos(a), m["wall_r"](a) * math.sin(a))
            for a in [k * 2 * math.pi / 120 for k in range(121)]]
    d.line(wall, fill=COL["wall"], width=7)
    # entrance sector (where the entrance may fall) + the straight line
    ak = m["ak"] + math.pi
    sec = [P(0, 0)] + [P(ENTRY_R[1] * R * math.cos(a), ENTRY_R[1] * R * math.sin(a))
                       for a in [ak - ENTRY_SECTOR + k * ENTRY_SECTOR / 10 for k in range(21)]]
    d.line(sec + [P(0, 0)], fill=(190, 90, 80), width=1)
    d.line([P(*m["entry"]), P(*m["king"])], fill=(120, 110, 100), width=1)
    f = font(13, True)

    def mark(key, col, text, shape="o"):
        p = m.get(key)
        if not p:
            return
        x, y = P(*p)
        if shape == "s":
            d.rectangle([x - 8, y - 8, x + 8, y + 8], fill=col, outline=COL["ink"], width=2)
        else:
            d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=col, outline=COL["ink"], width=2)
        d.text((x, y + 16), text, fill=COL["ink"], font=f, anchor="mm", stroke_width=3, stroke_fill=(250, 248, 240))

    mark("king", COL["king"], "REY", "s")
    mark("entry", COL["entry"], "ENTRADA", "s")
    mark("oasis", COL["water"], "OASIS")
    mark("golem", COL["poi"], "Golem")
    mark("bear", COL["poi"], "Oso")
    mark("bandits", COL["poi"], "Bandidos")
    ok = all(m["checks"].values())
    d.text((10, size - 4), "semilla %d — %s" % (m["seed"], "reglas OK" if ok else "FALLA"), fill=(30, 110, 40) if ok else (180, 40, 30),
           font=font(16, True))
    bad = [k for k, v in m["checks"].items() if not v]
    d.text((10, size + 20), ("falla: " + ", ".join(bad)) if bad else "%d ríos, todos al oasis" % len(m["rivers"]),
           fill=COL["ink"], font=font(13))
    d.text((10, size + 40), "rey–entrada %.0f m" % math.hypot(m["king"][0] - m["entry"][0], m["king"][1] - m["entry"][1]),
           fill=COL["ink"], font=font(13))
    return img


def main(argv):
    seeds = [int(a) for a in argv[1:]] or [11, 23, 37, 41, 58, 64]
    tiles = []
    for sd in seeds:
        m = generate(sd)
        print("seed %d: %s" % (sd, ", ".join("%s=%s" % (k, "ok" if v else "FALLA") for k, v in m["checks"].items())))
        tiles.append(render(m))
    tw, th = tiles[0].size
    cols = 3
    rows = math.ceil(len(tiles) / cols)
    sheet = Image.new("RGB", (cols * tw, rows * th + 50), COL["bg"])
    ImageDraw.Draw(sheet).text((20, 14), "P1 — %d semillas con las reglas de p1_generacion.md (v%d). Línea roja fina = zona donde puede caer la entrada."
                               % (len(tiles), VERSION), fill=COL["ink"], font=font(20, True))
    for k, t in enumerate(tiles):
        sheet.paste(t, ((k % cols) * tw, 50 + (k // cols) * th))
    os.makedirs(OUT_DIR, exist_ok=True)
    out = os.path.join(OUT_DIR, "p1_semillas_v%d.png" % VERSION)
    sheet.save(out)
    print(out)


if __name__ == "__main__":
    main(sys.argv)
