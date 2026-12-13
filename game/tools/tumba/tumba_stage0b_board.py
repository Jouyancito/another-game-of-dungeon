"""tumba_stage0b_board.py -- STAGE 0b: refine look L3 in 2D. Run: .venv_tumba_s0/bin/python -I this.py (no Blender/Godot)."""
import json, sys, time
sys.path.insert(0, "/home/jouyan/proyectos/Juego/DungeonParty-A/game/tools/tumba")
sys.path.insert(0, "/home/jouyan/proyectos/motor-blender/recetas")
import numpy as np
from PIL import Image, ImageDraw
import hf_masonry as hf
import tumba_stage0_board as s0

OUT, REF, PPM, W, H, SEED = s0.OUT, s0.REF, s0.PPM, s0.W, s0.H, s0.SEED
L3B = dict(label="L3b small coursed, broken", plan=dict(course_h=0.26, length_range=(0.28, 0.75), ratio_range=(1.1, 3.4), irregularity=0.45),
           joint_mm=(10, 22), joint_var=0.6, joint_depth_mm=23.5, joint_slope_mm=6.0, edge_mm=(12, 28), chip_per_m2=11.0, chip_cm=(3, 11),
           wobble_mm=10.0, tilt_deg=1.3, face_mm=6.0, value_cv=0.04, value_cluster=0.6, joint_val=0.9, joint_by_sdf=True,
           yoff_mm=7.0, break_mm=12.0, cut_prob=0.6, cut_m=(0.05, 0.16), rad_m=(0.015, 0.05))
hf.LOOKS["L3b"] = L3B
LIGHT = dict(shadow_floor=0.4, fill=0.25, ambient=0.04)       # preview only
U1_MIN = 0.0                                     # set after measuring (see main)


def lit(m, new):
    return hf.preview_light(m, **(LIGHT if new else {}))


def gates(m, l):
    r = {}
    r.update(hf.h1_h2(m)); r.update(hf.h3(m)); r.update(hf.h4(m)); r.update(hf.h5(m))
    r.update(hf.h6(m)); r.update(hf.h7(m)); r.update(hf.h8(m)); r["U1_use_over_full"] = hf.u1(l)
    return r


def passes(r, u1min):
    p = s0.passes(dict(r, U1_use_over_full=1.0))
    p["U1"] = r["U1_use_over_full"] >= u1min
    return p


def macro(l, txt):
    return s0.label(s0.u8(l[:, :int(3.0 * PPM)]).resize((780, 624)), txt)


def use(l, txt):
    u = hf.resize_area(l, int(round(l.shape[0] * 85 / PPM)), int(round(l.shape[1] * 85 / PPM)))
    return s0.label(s0.u8(u), txt, True)


def main():
    t0 = time.time()
    scan = s0.load_scan("stone_block_wall")
    old = hf.generate("L3", scan, W=W, H=H, ppm=PPM, seed=SEED)
    new = hf.generate("L3b", scan, W=W, H=H, ppm=PPM, seed=SEED)
    lo, ln = lit(old, False), lit(new, True)
    res = {"L3_before": gates(old, lo), "L3b_after": gates(new, ln)}
    # new-light on old wall, to separate light effect from geometry effect
    res["L3_before_newlight"] = gates(old, lit(old, True))
    ctl = s0.controls(new, "L3b", scan)
    # controls use default preview light inside; recompute U1 ones on the new-light image
    ctl["blurred_6cm_U1"] = {"U1_use_over_full": hf.u1(ln, blur_sigma_cm=6.0)}
    ctl["blurred_3cm_U1"] = {"U1_use_over_full": hf.u1(ln, blur_sigma_cm=3.0)}
    ctl["blurred_1cm_U1"] = {"U1_use_over_full": hf.u1(ln, blur_sigma_cm=1.0)}
    ctl["perfect_rect"]["U1_use_over_full"] = ctl["perfect_rect"]["U1_use_over_full"]
    u_after = res["L3b_after"]["U1_use_over_full"]
    u1min = round(0.5 * u_after, 3)                          # fixed relative to the accepted look; blur must fall below it
    res["L3_before"]["pass"] = passes(res["L3_before"], u1min)
    res["L3b_after"]["pass"] = passes(res["L3b_after"], u1min)
    pr = ctl["perfect_rect"]
    expect = {
        "perfect_rect: H1 fail": pr["H1_std_deg"] < 3.0, "perfect_rect: H2 fail": pr["H2_straight_frac"] > 0.55,
        "perfect_rect: H3 cv is a real number (no NaN)": pr["H3_joint_cv"] == pr["H3_joint_cv"],
        "perfect_rect: H4 fail": pr["H4_face_std_mm"] < 6.0, "perfect_rect: H5 fail": pr["H5_chips_per_m2"] < 4,
        "flat_field: H3 depth fail": not (15 <= ctl["flat_field_H3"]["H3_depth_mm"] <= 25),
        "stage1 flat jitter: H6 intra fail": ctl["stage1_flat_jitter_0.18"]["H6_intra_std"] < 0.03,
        "confetti: H6 block_cv fail": ctl["confetti_0.35"]["H6_block_cv"] > 0.12,
        "tiled 2m: H7 fail": ctl["tiled_every_2m_H7"]["H7_autocorr_peak"] >= 0.5,
        "y-flipped normal: H8 convention fail": ctl["y_flipped_normal_H8"]["H8_convention"] <= 0.05,
        "albedo*AO: H8 r fail": ctl["albedo_times_AO_H8"]["H8_r_luma_cavity"] < -0.10,
        "blurred 6cm: U1 fail": ctl["blurred_6cm_U1"]["U1_use_over_full"] < u1min,
        "blurred 3cm: U1 fail": ctl["blurred_3cm_U1"]["U1_use_over_full"] < u1min,
    }
    json.dump(dict(H3_known_blind_spot="perfect_rect H3_joint_cv=%.3f is NOT < 0.25: constant 10 mm joint = 2.56 px, pixel quantisation alone gives cv~0.37 at 256 px/m, so H3-cv cannot reject a rectangular grid; H1/H2/H5 do. Do not rely on H3-cv alone." % pr["H3_joint_cv"], U1_threshold=u1min, U1_definition="fine-band (DoG 1px/3px at 85 px/m) share of use-size luminance std; threshold = 0.5 x accepted-look value (declared, not tuned on the verdict)",
                   looks=res, controls=ctl, controls_fire_as_expected=expect, seed=SEED, ppm=PPM, scan="stone_block_wall"),
              open(OUT + "tumba_stage0b_L3_gates.json", "w"), indent=1, default=float)
    # ---- board
    cw = 780
    dad = Image.open(REF + "juegos_darkanddarker_cellgrate_blocks.jpg").convert("RGB")
    dad = dad.resize((cw, int(dad.height * cw / dad.width)))
    top = [macro(lo, "L3 ANTES  256 px/m (3 m)  luz vieja"), macro(ln, "L3 DESPUES  256 px/m (3 m)  luz: calida + relleno frio (solo vista previa)"),
           s0.label(dad.crop((0, 0, cw, min(dad.height, 624))), "REF Dark and Darker (llave)", False)]
    use_row = [use(lo, "L3 ANTES  USO REAL 85 px/m, 9 m, 1:1"), use(ln, "L3 DESPUES  USO REAL 85 px/m, 9 m, 1:1")]
    tw, th = 2.4, 1.6
    cells = []
    for cp in (0.2, 0.6, 1.0):
        P = dict(L3B, cut_prob=cp)
        mm = hf.generate(P, scan, W=tw, H=th, ppm=PPM, seed=SEED)
        l = hf.preview_light(mm, light=(0.5 * tw, 0.30, 1.4), **LIGHT)
        cells.append(s0.label(s0.u8(l).resize((cw, int(cw * l.shape[0] / l.shape[1]))), "rampa cut_prob (esquinas rotas por sillar) = %.2f" % cp, True))
    gap = 12
    Wd = 3 * cw + 4 * gap
    Hd = 34 + top[0].height + gap + use_row[0].height + gap + cells[0].height + gap
    b = Image.new("RGB", (Wd, Hd), (8, 8, 8)); d = ImageDraw.Draw(b)
    d.text((gap, 8), "tumba STAGE 0b - look L3 refinado (2D). Juntas = hueco en altura/normal, albedo de mortero ~0.9 del bloque (no negro). Luz = vista previa, sin sombra horneada.", fill=(235, 235, 235), font=s0.FONTS)
    y = 34
    for i, t in enumerate(top):
        b.paste(t, (gap + i * (cw + gap), y))
    y += top[0].height + gap
    b.paste(use_row[0], (gap, y)); b.paste(use_row[1], (2 * gap + cw, y))
    d.text((3 * gap + 2 * cw, y + 4), "Rampa abajo: unico parametro mas incierto =", fill=(200, 200, 160), font=s0.FONTS)
    d.text((3 * gap + 2 * cw, y + 24), "cut_prob (prob. de esquina rota por sillar).", fill=(200, 200, 160), font=s0.FONTS)
    y += use_row[0].height + gap
    for i, c in enumerate(cells):
        b.paste(c, (gap + i * (cw + gap), y))
    b.save(OUT + "tumba_stage0b_L3.jpg", quality=82, optimize=True)
    b.save("/tmp/x/view.jpg", quality=80)
    print("U1 min", u1min, "size", b.size, "t=%.0fs" % (time.time() - t0))
    for k in res:
        if 'pass' in res[k]: print(k, {kk: (round(v, 3) if isinstance(v, float) else v) for kk, v in res[k].items() if kk not in ("H8_mean_n", "pass")}, [x for x, v in res[k]["pass"].items() if not v])
    print({k: v for k, v in expect.items() if not v})
    print({k: round(ctl[k]["U1_use_over_full"], 3) for k in ctl if "U1" in k}, "rect cv", pr["H3_joint_cv"])


if __name__ == "__main__":
    main()
