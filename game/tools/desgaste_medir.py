#!/usr/bin/env python3
"""desgaste_medir — mide cobertura de desgaste en una foto de referencia.

Sale del estudio de desgaste por clima (`docs/art/_estudio_desgaste_climas.md` §4):
V1 (biológico), V6 (óxido/sal) se miden como fracción de área por máscara de tono.

Uso:
  desgaste_medir.py IMAGEN --modo moss|rust|salt [--zona x1,y1,x2,y2] [--json]
  desgaste_medir.py --autotest

Regla de la casa: sin control positivo no hay medición. `--autotest` construye
tres parches sintéticos (musgo, óxido, arena limpia) y exige que cada modo
dispare en el suyo y NO dispare en los otros; si un control no dispara, sale 1.

Nota honesta: es una máscara de tono, no un clasificador. Mide color, no relieve;
sirve para contar área, no para decidir si el moho "se ve bien". El ojo va aparte.
"""
import sys, json, argparse
import numpy as np
from PIL import Image

# rangos en grados de tono (0-360), 0-1 en saturación y valor
MODOS = {
    # musgo, liquen, hongo: verdes y verde-amarillos apagados
    "moss": dict(h=(55, 165), s=(0.18, 1.0), v=(0.05, 0.80)),
    # óxido: naranjas y marrones rojizos. v tope 0.68 a propósito: la arena del
    # desierto es más clara (v 0.75-0.90) y sin este tope se mide como óxido —
    # medido el 2026-12-08 en Ground054 (arena): daba 49 % de «óxido».
    "rust": dict(h=(5, 42), s=(0.30, 1.0), v=(0.08, 0.68)),
    # sal / eflorescencia: claro y desaturado
    "salt": dict(h=(0, 360), s=(0.0, 0.14), v=(0.72, 1.0)),
}


def medir(path, modo, zona=None):
    img = Image.open(path).convert("RGBA")
    if zona:
        img = img.crop(zona)
    a = np.asarray(img).astype(np.float32) / 255.0
    # Denominador = píxeles del OBJETO, no del lienzo. Los renders de material
    # (ambientCG, Fab, Megascans) vienen con el fondo transparente: si se cuenta,
    # la cobertura sale ~30 % más baja. Lección medida el 2026-12-08.
    objeto = a[:, :, 3] > 0.03
    rgb = a[:, :, :3]
    mx = rgb.max(axis=2); mn = rgb.min(axis=2)
    v = mx
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    d = np.maximum(mx - mn, 1e-6)
    h = np.zeros_like(mx)
    h = np.where(mx == r, ((g - b) / d) % 6, h)
    h = np.where(mx == g, (b - r) / d + 2, h)
    h = np.where(mx == b, (r - g) / d + 4, h)
    h = h * 60.0

    m = MODOS[modo]
    h0, h1 = m["h"]
    mask = objeto & (s >= m["s"][0]) & (s <= m["s"][1]) & (v >= m["v"][0]) & (v <= m["v"][1])
    if (h0, h1) != (0, 360):
        mask &= (h >= h0) & (h <= h1)
    total = int(objeto.sum())
    n = int(mask.sum())
    out = {
        "archivo": path, "modo": modo, "zona": zona,
        "pixeles_objeto": total, "pixeles_desgaste": n,
        "cobertura_pct": round(100.0 * n / total, 2) if total else None,
        "hsv_medio": [round(float(h[mask].mean()), 1), round(float(s[mask].mean()), 3),
                      round(float(v[mask].mean()), 3)] if n else None,
        "aviso": None if (zona or (a[:, :, 3] < 0.03).any()) else
                 "sin zona y sin alfa: se midió sobre todo el lienzo",
    }
    return out, mask


def autotest():
    """Control positivo: cada modo dispara en su parche y no en los otros."""
    import tempfile, os
    rng = np.random.default_rng(7)
    casos = {
        "moss": (np.array([70, 105, 55]), 40),   # verde musgo, 40 % del área
        "rust": (np.array([140, 80, 40]), 30),   # marrón rojizo, 30 %
        "salt": (np.array([215, 210, 200]), 35), # gris claro desaturado, 35 %
    }
    fondo = np.array([120, 118, 112])            # gris piedra neutro
    ok = True
    tmp = tempfile.mkdtemp()
    for modo, (color, pct) in casos.items():
        img = np.tile(fondo, (200, 200, 1)).astype(np.int16)
        filas = int(200 * pct / 100)
        img[:filas, :, :] = color
        img = np.clip(img + rng.integers(-12, 12, img.shape), 0, 255).astype(np.uint8)
        p = os.path.join(tmp, f"parche_{modo}.png")
        Image.fromarray(img).save(p)
        print(f"\n[control] parche {modo} (esperado ~{pct} % en '{modo}', ~0 % en los otros)")
        for m in MODOS:
            r, _ = medir(p, m)
            esperado = pct if m == modo else 0
            veredicto = "OK" if (esperado and r["cobertura_pct"] >= pct * 0.6) or \
                                (not esperado and r["cobertura_pct"] <= 5) else "FALLA"
            if veredicto == "FALLA":
                ok = False
            print(f"   {m:5s} {r['cobertura_pct']:6.2f} %  (esperado ~{esperado} %)  {veredicto}")
    print("\nAUTOTEST:", "OK — los tres controles disparan" if ok else "FALLA — hay un modo ciego")
    return 0 if ok else 1


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("imagen", nargs="?")
    ap.add_argument("--modo", choices=list(MODOS), default="moss")
    ap.add_argument("--zona", help="x1,y1,x2,y2 en píxeles")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--autotest", action="store_true")
    a = ap.parse_args()
    if a.autotest:
        sys.exit(autotest())
    if not a.imagen:
        ap.error("falta la imagen (o usa --autotest)")
    zona = tuple(int(x) for x in a.zona.split(",")) if a.zona else None
    r, _ = medir(a.imagen, a.modo, zona)
    print(json.dumps(r, ensure_ascii=False, indent=1) if a.json else
          f"{r['archivo']}  modo={r['modo']}  cobertura={r['cobertura_pct']}%  "
          f"({r['pixeles_desgaste']}/{r['pixeles_objeto']} px del objeto)")
