"""tumba_stage0_board.py -- STAGE 0 of tumba_preflight_v2: 2D look board + gates H1-H8/U1 with controls.
Run:  /home/jouyan/proyectos/.venv_tumba_s0/bin/python -I tumba_stage0_board.py   (no Blender, no Godot)
Scans (CC0, Poly Haven) are read from tools/tumba/scans_polyhaven/ (untrusted data, -I)."""
import json
import sys
import time

sys.path.insert(0, "/home/jouyan/proyectos/motor-blender/recetas")
import numpy as np                       # noqa: E402
from PIL import Image, ImageDraw, ImageFont   # noqa: E402
import hf_masonry as hf                  # noqa: E402

G = "/home/jouyan/proyectos/Juego/DungeonParty-A/game"
SC = G + "/tools/tumba/scans_polyhaven/"
OUT = G + "/tools/tumba/out/"
REF = G + "/docs/art/_references/tumba/juegos/"
SCANS = {"stone_block_wall": 2.1, "old_stone_wall": 2.0, "sandstone_blocks_05": 3.0, "medieval_wall_02": 3.5}
PPM, W, H, SEED = 256, 9.0, 2.4, 7
FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 19)
FONTS = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)


def load_scan(name):
    a = np.array(Image.open(SC + name + "_diff_2k.jpg").convert("RGB"))
    d = np.array(Image.open(SC + name + "_disp_2k.jpg").convert("L"))
    s = hf.prepare_scan(a, d, SCANS[name], PPM)
    s["name"] = name
    return s


def u8(img):
    return Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8))


def label(im, text, small=False):
    bar = Image.new("RGB", (im.width, 26 if not small else 22), (18, 18, 18))
    ImageDraw.Draw(bar).text((6, 2), text, fill=(235, 235, 235), font=FONTS if small else FONT)
    out = Image.new("RGB", (im.width, im.height + bar.height))
    out.paste(bar, (0, 0)); out.paste(im, (0, bar.height))
    return out


def lit_use(m):
    img = hf.preview_light(m)
    return img, hf.resize_area(img, int(round(img.shape[0] * 85 / PPM)), int(round(img.shape[1] * 85 / PPM)))


def gates(m, lit, tag):
    r = {}
    r.update(hf.h1_h2(m)); r.update(hf.h3(m)); r.update(hf.h4(m)); r.update(hf.h5(m))
    r.update(hf.h6(m)); r.update(hf.h7(m)); r.update(hf.h8(m)); r["U1_use_over_full"] = hf.u1(lit)
    return r


def passes(r):
    return {"H1": r["H1_std_deg"] >= 3.0, "H2": r["H2_straight_frac"] <= 0.55,
            "H3": r["H3_joint_cv"] >= 0.25 and 15 <= r["H3_depth_mm"] <= 25,
            "H4": r["H4_face_std_mm"] >= 6.0 and 0.5 <= r["H4_tilt_deg"] <= 2.0,
            "H5": 4 <= r["H5_chips_per_m2"] <= 12,
            "H6": r["H6_block_cv"] <= 0.12 and r["H6_intra_std"] >= 0.03,
            "H7": r["H7_autocorr_peak"] < 0.5,
            "H8": r["H8_unit_err"] < 1e-3 and r["H8_mean_n"][2] > 0.85 and abs(r["H8_mean_n"][0] - .5) < .03
            and r["H8_convention"] > 0.05 and r["H8_r_luma_cavity"] >= -0.10,
            "U1": r["U1_use_over_full"] >= 0.25}


def controls(m, look, scan):
    c = {}
    rect = hf.generate(look, scan, W=W, H=H, ppm=PPM, seed=SEED, overrides=dict(hf.PERFECT, joint_mm=(10, 10)))
    rl = hf.preview_light(rect)
    c["perfect_rect"] = gates(rect, rl, "rect")          # H1 H2 H3(cv) H4 H5 must FAIL
    flat = dict(m); flat["height"] = np.zeros_like(m["height"])
    c["flat_field_H3"] = hf.h3(flat)                     # depth 0
    ids = m["ids"]; rng = np.random.default_rng(3)
    for tag, cv in (("stage1_flat_jitter_0.18", 0.18), ("confetti_0.35", 0.35)):
        a = np.zeros_like(m["albedo"]); base = m["albedo"].mean((0, 1))
        for bid in m["bmeta"]:
            a[ids == bid] = base * (1 + cv * rng.standard_normal())
        a[ids < 0] = base * 0.9
        c[tag] = hf.h6(m, np.clip(a, 0, 1))                # intra 0 (flat) / block_cv 0.35 -> H6 FAIL
    t2 = int(2.0 * PPM); al = m["albedo"].copy()
    al = np.tile(al[:, :t2], (1, int(np.ceil(al.shape[1] / t2)), 1))[:, :al.shape[1]]
    c["tiled_every_2m_H7"] = hf.h7(m, al)                  # peak ~1
    n = m["normal"].copy(); n[..., 1] = 1 - n[..., 1]
    c["y_flipped_normal_H8"] = {k: v for k, v in hf.h8(m, normal=n).items()}
    cav = np.clip(hf.gblur(m["height"], 0.03 * PPM) - m["height"], 0, None)
    ao = np.exp(-cav / 0.004)[..., None]
    c["albedo_times_AO_H8"] = hf.h8(m, albedo=m["albedo"] * ao)
    c["blurred_6cm_U1"] = {"U1_use_over_full": hf.u1(hf.preview_light(m), blur_sigma_cm=6.0)}
    return c


def main():
    t0 = time.time()
    scans = {k: load_scan(k) for k in SCANS}
    default_scan = "stone_block_wall"
    res, walls = {}, {}
    for L in ("L1", "L2", "L3"):
        m = hf.generate(L, scans[default_scan], W=W, H=H, ppm=PPM, seed=SEED)
        lit, use = lit_use(m)
        walls[L] = (m, lit, use)
        res[L] = gates(m, lit, L); res[L]["pass"] = passes(res[L])
    ctl = controls(walls["L1"][0], "L1", scans[default_scan])
    ctl_pass_expect = {
        "perfect_rect: H1 fail": ctl["perfect_rect"]["H1_std_deg"] < 3.0,
        "perfect_rect: H2 fail (must)": ctl["perfect_rect"]["H2_straight_frac"] > 0.55,
        "perfect_rect: H3 cv fail": ctl["perfect_rect"]["H3_joint_cv"] < 0.25 or ctl["perfect_rect"]["H3_joint_cv"] != ctl["perfect_rect"]["H3_joint_cv"],
        "perfect_rect: H4 fail": ctl["perfect_rect"]["H4_face_std_mm"] < 6.0,
        "perfect_rect: H5 fail": ctl["perfect_rect"]["H5_chips_per_m2"] < 4,
        "flat_field: H3 depth fail": not (15 <= ctl["flat_field_H3"]["H3_depth_mm"] <= 25),
        "stage1 flat jitter: H6 intra fail": ctl["stage1_flat_jitter_0.18"]["H6_intra_std"] < 0.03,
        "confetti: H6 block_cv fail": ctl["confetti_0.35"]["H6_block_cv"] > 0.12,
        "tiled 2m: H7 fail": ctl["tiled_every_2m_H7"]["H7_autocorr_peak"] >= 0.5,
        "y-flipped normal: H8 convention fail": ctl["y_flipped_normal_H8"]["H8_convention"] <= 0.05,
        "albedo*AO: H8 r fail": ctl["albedo_times_AO_H8"]["H8_r_luma_cavity"] < -0.10,
        "blurred: U1 fail": ctl["blurred_6cm_U1"]["U1_use_over_full"] < 0.25,
    }
    json.dump(dict(looks=res, controls=ctl, controls_fire_as_expected=ctl_pass_expect, scan=default_scan, seed=SEED,
                   ppm=PPM, note="U2 (frieze) not run in stage 0: no frieze stamp built yet"),
              open(OUT + "tumba_stage0_gates.json", "w"), indent=1, default=float)
    # ---- maps (L1, default look) for later stages
    import os
    os.makedirs(OUT + "stage0_maps", exist_ok=True)
    m1 = walls["L1"][0]
    u8(hf.srgb(m1["albedo"])).save(OUT + "stage0_maps/tumba_stage0_L1_albedo.png")
    u8(m1["normal"]).save(OUT + "stage0_maps/tumba_stage0_L1_normal.png")
    hh = np.clip((m1["height"] + 0.04) / 0.08, 0, 1)
    Image.fromarray((hh * 65535).astype(np.uint16)).save(OUT + "stage0_maps/tumba_stage0_L1_height16_-40to+40mm.png")
    # ---- board 1
    cw = 765
    cols = []
    for L in ("L1", "L2", "L3"):
        m, lit, use = walls[L]
        macro = label(u8(lit[:, : int(3.0 * PPM)]).resize((768, 614)).crop((0, 0, cw, 614)), "%s  |  256 px/m (3 m), luz de vista previa" % m["params"]["label"] if "label" in m["params"] else L)
        usei = label(u8(use), "%s  |  USO REAL 85 px/m (9 m, 1:1)" % L, True)
        cols.append((macro, usei))
    dad = Image.open(REF + "juegos_darkanddarker_cellgrate_blocks.jpg").convert("RGB").resize((cw, 430))
    bad = Image.open(REF + "juegos_tumba_stage1_failed_4of10_contrast.jpg").convert("RGB").resize((cw, 430))
    m1, lit1, _ = walls["L1"]
    close = hf.resize_area(lit1, int(round(H * 170)), int(round(W * 170)))
    close_i = u8(close).crop((0, 0, cw, 408))
    third = label(close_i, "L1 a 2x el uso (170 px/m): zoom de la escena", True)
    refrow = [label(dad, "REF: Dark and Darker (llave)", True), label(bad, "NUESTRO 4/10 (stage 1, 38.8k tris)", True), third]
    Wd, Hd = 3 * cw + 4 * 15, 70
    macro_h, use_h = cols[0][0].height, cols[0][1].height
    ref_h = max(r.height for r in refrow)
    board = Image.new("RGB", (Wd, Hd + macro_h + use_h + ref_h + 40), (8, 8, 8))
    d = ImageDraw.Draw(board)
    d.text((15, 8), "tumba STAGE 0 - tablero de looks (2D, numpy). Luz = UNA fogata calida baja, solo VISTA PREVIA: el albedo no tiene sombra horneada.", fill=(240, 240, 240), font=FONT)
    d.text((15, 36), "Arriba: macro 256 px/m. Medio: el muro entero al tamano real de pantalla (85 px/m). Abajo: referencias. Textura: scan CC0 Poly Haven stone_block_wall.", fill=(190, 190, 190), font=FONTS)
    y = Hd
    for i, (a, b) in enumerate(cols):
        board.paste(a, (15 + i * (cw + 15), y)); board.paste(b, (15 + i * (cw + 15), y + macro_h + 10))
    y += macro_h + use_h + 25
    for i, r in enumerate(refrow):
        board.paste(r, (15 + i * (cw + 15), y))
    board.save(OUT + "tumba_stage0_lookboard.jpg", quality=84, optimize=True)
    # ---- board 2: ramps (look L1, seed fixed; one parameter changes per tile)
    tw, th = 1.7, 1.6
    def tile(txt, scan=default_scan, **kw):
        m = hf.generate("L1", scans[scan], W=tw, H=th, ppm=PPM, seed=SEED, **kw)
        return label(u8(hf.preview_light(m, light=(0.5 * tw, 0.30, 1.25))), txt, True)
    rows = [
        ("A  SCAN (CC0)  - S1 stone_block_wall (default) | S2 old_stone_wall | S3 sandstone_blocks_05 | S4 medieval_wall_02",
         [tile("S%d %s" % (i + 1, k), scan=k) for i, k in enumerate(SCANS)]),
        ("B  CHIPS por m2  - C4 | C8 (default) | C12", [tile("C%d" % v, chip_per_m2=v) for v in (4, 8, 12)]),
        ("C  WOBBLE de contorno (mm RMS)  - W3 | W6 (default) | W10", [tile("W%d" % v, wobble_mm=v) for v in (3, 6, 10)]),
        ("D  VALOR  - V-narrow (default) | V-mid      MUSGO base  - M0.5 | M1.0 (default) | M1.5",
         [tile("V-narrow", value_mid=False), tile("V-mid", value_mid=True), tile("M0.5", moss=0.5), tile("M1.0", moss=1.0), tile("M1.5", moss=1.5)]),
    ]
    tw_px = rows[0][1][0].width
    bw = 5 * (tw_px + 12) + 12
    bh = 40 + sum(rows[0][1][0].height + 34 for _ in rows)
    b2 = Image.new("RGB", (bw, bh), (8, 8, 8)); d = ImageDraw.Draw(b2)
    d.text((12, 8), "tumba STAGE 0 - rampas (look L1, misma semilla, cambia UN parametro por fila). Luz de vista previa, no horneada.", fill=(240, 240, 240), font=FONT)
    y = 40
    for title, tiles in rows:
        d.text((12, y), title, fill=(200, 200, 160), font=FONTS)
        for i, t in enumerate(tiles):
            b2.paste(t, (12 + i * (tw_px + 12), y + 22))
        y += tiles[0].height + 34
    b2.save(OUT + "tumba_stage0_ramps.jpg", quality=84, optimize=True)
    print(json.dumps(dict(looks={k: {kk: vv for kk, vv in v.items() if kk != "H8_mean_n"} for k, v in res.items()}), indent=1, default=float))
    print(json.dumps(ctl, indent=1, default=float))
    print(json.dumps(ctl_pass_expect, indent=1))
    print("board sizes", board.size, b2.size, "t=%.1fs" % (time.time() - t0))


if __name__ == "__main__":
    main()
