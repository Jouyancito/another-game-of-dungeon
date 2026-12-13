# skyrim_faces — target face style for the tier 2 Warrior (2026-11-27)

**Joan said (2026-11-27):** "no me imagino un juego como el que quiero con un personaje como metin2, iría más por skyrim". The face target moves from contract §0 "mezcla" (anime-leaning) to Skyrim.

## Images

| # | File | What it shows | Vanilla or modded |
|---|---|---|---|
| 01 | `01_skyrim_pair_closeup.png` | Woman + bearded man, frontal close-ups, outdoor daylight | **Modded** (high-res skin, makeup, ENB-type grading) |
| 02 | `02_skyrim_two_women.png` | Two women, frontal, braided hair | Likely light mods (sharp eyeliner) |
| 03 | `03_skyrim_four_men.png` | Four men, warm torch/fire light, stubble and full beards | **Modded** (ENB lighting, hair mods) |
| 04 | `04_skyrim_npc_grid.png` | 25 named vanilla NPCs (Jofthor, Klimmek, Sigaar…) | **Vanilla** — the real in-game baseline |
| 05 | `05_skyrim_npc_grid2.png` | ~29 faces, mixed races/lighting | Mixed |

Source URLs were not recorded when the folder was created.

## (a) What makes a face read as "Skyrim"

1. **Real anatomical proportions.** Eyes ~life-size, no enlargement. Skull, jaw and nose at human ratios.
2. **Heavy brow ridge and deep-set eyes.** The brow casts a shadow band over the eyes in almost every image (most visible in 03 and 04).
3. **Strong planes, few soft curves.** Cheekbone, jaw corner and nose bridge are distinct planes that catch light (03, men).
4. **Detail lives in the texture, not the mesh.** Stubble, weathering, war paint (03 right) and scars are painted or normal-mapped. Mesh silhouettes are simple.
5. **Weathered, not clean.** Vanilla faces (04) are uneven in skin tone, slightly dirty, tired; no beauty-shot smoothness.
6. **Hair is cards** that fall in strands at the sides (01 man, 03), braids common (02 right, 03 right).

## (b) Vanilla vs modded — WHICH target

The close-ups that sell the "Skyrim look" (01, 03) are **modded**: high-res skin and cinematic lighting. Vanilla (04) is flatter: low texture resolution, blunt features, darker. For our game the target is the **vanilla shape language (04) + the lighting mood of 03** (fire light, deep brow shadow). The lighting is the title screen's job (fire), not the head's.

## (c) Implications for the head (E1 v2)

- The MPFB face is already realistic → v2 keeps proportions, adds **brow mass, cheek/jaw planes, weathered texture, stubble**. No eye enlargement.
- Budget 3,500 tris (cabeza = cara + pelo): MPFB face is 11,212 → retopology required; brow/cheek/scars go into a baked normal map (contract §3b "techo Skyrim").
- Beard: open decision for Joan (stubble in texture vs card beard; most male refs have at least stubble).
