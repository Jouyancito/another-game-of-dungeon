# tumba_preflight_v2 — title-screen tomb shell, REWRITTEN construction technique

Status: **PLAN ONLY. Nothing has been built, rendered, exported or committed by this document.** Written 2026-11-04. Base name `tumba_`. Replaces `tumba_preflight.md` (v1) as the build contract; v1 stays as history.

What changed and why: stage 1 (R1 `sillar_wall`, uncommitted) cost ~370k tokens and **38,842 triangles for one flat 19 x 2.4 m wall** (every block modelled), passed every gate, and Joan scored it **4/10**: perfect rectangular stones that read as "laser-cut modern tiles". v1 had flagged the regularity as a risk and built anyway (LECCIONES 16). What did NOT change: layout L1-L5, dimensions, and Joan's decisions of 2026-11-04. What changed: **the construction technique** (geometry vs texture), the budget (new 4e), the references (new 1b) and the build order (a 2D look gate before any 3D).

Certainty tags: **[F]** read in a source, **[S]** seen in an image saved in `juegos/`, **[E]** estimate, **[D]** derived from Godot constants (formulas in v1 section 2), **[?]** needs Joan, **[GAP]** looked, not found.

## Decisions kept (Joan, 2026-11-04) and layout constraints

1. Mouth width at the wall face **1.9 m**.
2. Corbel vault **55 deg** (apex ~6.3 m, span 6 m). Capture in headless Godot first; if the apex convergence falls out of frame, fall back to **49 deg** (apex 5.5 m).
3. Greca frieze at **y 1.9-2.4 on the lit far wall**, x -7.0..+5.0; the corridor lintel stays plain and dark.

Layout (hard, unchanged from v1 section 0): L1 camera and fire untouched (cam -0.3, 1.6, 7.4; yaw -6; fov 58); L2 corridor mouth in the FAR wall (z = -4.0) at x = +7.1, shaft runs -z; L3 mouth dark, no torch, menu column (u 0.70-0.82) over it; L4 ragged stub walls (<= 0.9 m) and rubble near the mouth; L5 hall 19 x 6 m, corbel vault, Chavin shaft, Mitla frieze. v1 section 2 (plan, projection table, why the dark side is dark) is unchanged and is incorporated by reference.

---

```
PREFLIGHT modelado full — tumba v2 (room shell: far wall, vault, corridor, frieze, floor, rubble, wear)
```

## 0. QUE ES (each sentence ends in a number or an orientation)

Unchanged from v1 section 0 in substance; restated with the numbers the build and the gates use:

- Funerary chamber of dry-fitted hand-cut stone: **pieces, not surfaces**. Course height 0.26-0.42 m, +-20 % between courses; block length 0.50-1.30 m (ratio 1.6-3.5); joint 6-14 mm on walls (mud), recess 15-25 mm; vertical joints of adjacent courses offset >= 0.12 m. [F/E, `_synthesis.md` table C]
- Vault: vertical wall to springline y = 2.4, then corbel courses of 0.31 m closing a 6.0 m span over a 0.60 m capstone, so each side must advance (6.0 - 0.6)/2 = 2.70 m. At 49 deg (run 0.27 m per course) that is **10 courses**, apex 5.5 m; at the decided **55 deg** (run 0.217 m per course) it is **12.4 -> 13 courses** (rise 3.86 m, apex ~6.3 m). The course count is derived from the slope at build (closure rule M4, `tumba_dims.py`), never typed. Axis +x.
- Corridor: clear 1.30 x 2.60 m behind the 1.9 m mouth, flat slab ceiling 0.25 m, slabs 1.70 m long, axis -z.
- Frieze: stepped fret, band 0.50 m, module 0.20 x 0.10 m, relief 0.04 m, 60 modules.
- Wear: top corbel course and capstone fall first, blocks fall to the FREE side (+z); moss low, efflorescence under ceiling joints.

**New in v2, the missing "what it is" for a game wall (this is what v1 never asked):** a game wall is not a model of a wall, it is **a flat surface that is lit like one**. At the real camera the far wall is 11.4 m away and 1920 px covers 22.5 m, so **1 px = 11.7 mm and 85 px per metre** [D: tan(29 deg) x 16/9 = 0.985; 2 x 0.985 x 11.4 = 22.5 m]. A 10 mm joint is **0.85 px**, a 0.34 m course is **29 px**, a 4 cm chip is **3.4 px**, a 5 cm greca step on a 0.20 m module is **17 px wide**. Consequences, all numbers:
1. Geometry below ~3 cm is **invisible** at use size; it only pays as light response (normal map), not as triangles.
2. What reads at 11 m is: block outline value/edge-light (29 px courses), large-scale value patches, stains and moss gradients, silhouettes (mouth, broken tops, stubs, fallen blocks, vault steps), and where the fire's raking light lands.
3. A wall is a **heightfield** (every point has one depth). A heightfield can be turned into a normal map by arithmetic (no ray-casting, no high-poly) and that normal map is *identical* to what a high-to-low bake would give for a flat face. Ray-cast baking is only needed for overhangs, and we do not want baked occlusion anyway (`la_luz_hace_la_sombra`).
4. "Laser-cut" is **specific and measurable**: straight outlines (every block edge a perfect line), constant joint width, 90 deg corners, constant bevel, per-block flat colour jitter. Stage 1 had all five. Section 4 has a gate for each.

## 0b. CON QUE TRUCO (techniques considered, one chosen, one fallback)

Family `arquitectura` knowledge (v1 section 0b) still holds: dimensions pinned in one place (`tumba_dims.py`), one parametrised function per recipe, theme as data, kit-bash with hero pieces. Discarded techniques stay discarded: `unpinned_dimension`, `copy_paste_sibling`, `detail_what_will_be_covered`; and the motor anti-recipes (vertex-painted chips; sharp relief by vertex paint).

Capability check (verified for this doc):
- **Our motor today:** `bake_procedural.py` bakes **DIFFUSE only**, to a FLOAT_COLOR vertex attribute, refuses meshes under 600 vertices; it has `image_to_blender_srgb_verified` (numpy array -> sRGB image with read-back) and leaves an IMAGE TEXTURE feeding Base Color alone (gotcha 4). **No normal-map bake and no high-to-low bake exist anywhere in the motor or `game/tools`** (rg over every .py for NORMAL bake calls: 0 hits; control: the same rg style on `bake_procedural.py` finds its 30 `bake` mentions, so the probe sees). `glb_export.py` is a plain wrapper over the Blender exporter. Vertex colour resolves at the vertex (cannot carry detail finer than the mesh).
- **Godot 4.6 (docs.godotengine.org StandardMaterial3D, read for this doc):** normal maps supported, **OpenGL convention X+ Y+ Z+** (same as glTF); `vertex_color_use_as_albedo`; **Height (heightmap/parallax)** is a ray-marched illusion that "may not work for complex objects" and has no stated cost; detail albedo/normal with a mask; triplanar (local or world). No `rendering_method` override in `project.godot`, so the renderer is the default (Forward+). Decal node: **[not verified here]**, not needed by the chosen technique.
- **glTF carries** base colour texture (sRGB), normal texture, metallic-roughness texture (roughness in G), COLOR_0. It does **not** carry shader node graphs (the bake_procedural reason).

Candidates:

| # | Technique | Advantage | Risk / cost | Precedent |
|---|---|---|---|---|
| A | **True high-to-low bake**: high-poly sculpted/displaced blocks (frozen `sillar_wall` mesh as source) baked with Cycles to a low-poly panel: NORMAL + DIFFUSE | Max fidelity, handles overhangs, standard studio route | **Motor has no normal bake: a new recipe (+60-80k tokens)**; high-poly of 19 m at 256 px/m is ~5 M tris (must be chunked per module); GTX 1080 8 GB; Cycles bake time; AO must be kept out of albedo | Student Wayfinder-style kit: sculpt, cut tool to break bricks, chamfer, cracks, bake (Staffs breakdown, `juegos_synthesis.md`); Mocanu edge trim sheet baked from ZBrush |
| B | **Tileable CC0 scan** (Poly Haven / ambientCG: albedo + normal + roughness) on simple geometry, vertex-colour moss/dirt blend | Cheapest; real photographic irregularity for free; ~2 tris/m2 | **A 19 m wall vs a largest masonry tile of 3.5 m = 5-9 visible repeats** [F: Poly Haven API dimensions, `juegos_synthesis.md`]; no control over block layout, so the mouth, jambs and the frieze course would not align with joints; vertex colour cannot carry fine masks | Fab dungeon kits: tileable + 2/3-way vertex blend masters; PoE materials in Substance Designer; Dark and Darker walls [S] |
| C | **Trim sheet + unique silhouette pieces**: one atlas of strips (course band, jamb, lintel, capstone, floor slab, block face) mapped on simple modules; hero pieces for broken silhouettes | One material, few draw calls, standard for modular kits | Strips repeat along a 19 m run; does not give a unique wall, only unique pieces | Mocanu cathedral: walls from two trim sheets; edge trim sheet 512 px/m |
| **D** | **Heightfield-synthesised unique textures on a low-poly shell** (CHOSEN): our own course/block LAYOUT (`plan_wall`, already gated) becomes a 2D heightfield in numpy: block outlines with wobble and chipped corners, per-block face tilt/dome, joint depth that varies in width, pits; the **micro surface (grain, pitting, colour mottling) comes from a CC0 scan** sampled at 256 px/m with random per-block offsets; height -> **normal map by arithmetic**; albedo, roughness, moss/efflorescence masks all in image space; geometry only for silhouette (portal, stubs, broken top edge, vault courses, rubble, floor tilt) | Unique over the whole 19 m (no repeat), layout under our control (openings, frieze course, jambs align), **no Cycles bake, no high-poly in memory**, pure numpy = fast, deterministic, testable with controls on the arrays themselves; real photographic micro-detail; ~2 tris/m2 on flat parts | **New recipe** (`hf_masonry`), unproven end-to-end: numpy -> Blender image -> glTF -> Godot must be proven in a spike (stage S1); normal maps cast no shadow and have no parallax (mitigation in sections 4 and 8); if heightfield outlines look "painted", fallback A | numpy-array -> Blender image with read-back already exists (`image_to_blender_srgb_verified`, ran 5 assets); the Staffs breakdown is the same recipe done by hand (sculpt -> bake -> tile) |

**Choice: D.** Reasons: (1) it is the only one that gives a **unique, repeat-free 19 m wall whose layout we control**, which B cannot and C does not; (2) it keeps the stage-1 asset that DID work (the layout planner `plan_wall` and its gates M1/M2: courses, stagger, openings, lintel) and drops what failed (modelling every block as a closed shell); (3) it attacks each "laser-cut" cause directly and measurably (section 4, H1-H6); (4) tokens: no new bake recipe, no high-poly, ~1/3 of A's risk; (5) it is the same decomposition the games use (relief and wear in normal/albedo, geometry for silhouette) [S, F].

**Fallback: A** (true bake), with the frozen high-poly `sillar_wall` as source, triggered by the rubric stop rule (J_pred(vN) < J_pred(vN-1) + 0.5, or Stage 0 look rejected twice). **Last-resort fallback: B + C** (2-3 CC0 tiles + vertex blend + trim strips) if tokens run out: cheapest, but repeats are visible and the 4/10 "tile" risk returns, so I would tell Joan before using it.

## 1. REFS CARGADAS

Read for this rewrite (opened, not counted):
- `_references/tumba/_synthesis.md` (Idea, Referencias elegidas, Tablas B/C/D, Contradicciones); v1 `tumba_preflight.md` (all, incl. decisions); the 10 `tumba_*.jpg` stay the **archaeology gates** (`tumba_inca_sacsayhuaman_muro.jpg` irregular masonry; `tumba_chavin_galerias_castillo.jpg` course rhythm under raking light; `tumba_palenque_boveda_maya.jpg` corbel; `tumba_mitla_grecas_*.jpg` frieze). Each is re-opened and cited in the header of the recipe it gates.
- **Stage-1 evidence** (looked at): `game/tools/tumba/out/tumba_showcase_default_godot_cam.png` (the 4/10 render, saved downscaled as `juegos/juegos_tumba_stage1_failed_4of10_contrast.jpg`): perfect rectangles, uniform bevels, per-block flat values = "LEGO wall"; `tumba_stage1_gates.json`: every gate PASS with controls firing (so the gates were blind to straight edges). Code: `motor-blender/recetas/sillar_wall.py` (711 lines), `stone_theme.py` (191), `tools/tumba/tumba_gen.py` (299).
- Godot: `scenes/ui/title_screen.gd` `_build_room()` (currently one triplanar noise `_stone` material for the room), `project.godot` [rendering].
- Canon index (CLAUDE.md): `motor-blender/LECCIONES.md` (all 16), `recetas/RECETAS.md` (all rows + anti-recipes), `RUBRICA.md`, `CREATION_PROTOCOL.md` section 3 (mannequin), `art/_art_canon.md` (Valheim model: simple geometry, rich materials, dramatic light).
- Memories: `repensar_antes_de_construir`, `investigar_tecnicas_de_replica` (this section 0b is its table), `la_luz_hace_la_sombra`, `proportion_rule_scale_ref`, plus those of v1 (no romper lo validado, orbitar, mirar la textura, mostrar etapa en Blender, godot en segundo plano, avisar costo de agentes).

### 1b. REFS DE JUEGO (full text and sources: `juegos/juegos_synthesis.md`)

| Game | What I could establish | Geometry vs texture | Wear | Triangles |
|---|---|---|---|---|
| **Dark and Darker** (UE5, first person) [S] `juegos_darkanddarker_cellgrate_blocks.jpg`, `_mummylair_brick.jpg`, `_torchroom.jpg`, `_ritualroom.jpg`, `_cave_rock.jpg` | closest match to our camera; blocks chunky, uneven depth (3-5 cm steps), broken rounded edges (not constant chamfer), deep dark joints of uneven width, courses not always horizontal; one warm light does the relief; narrow value range | wall faces = texture + normal; arches, niches, statue plinths, beams, rock outcrops = geometry | dark crust low, lighter chips near openings, no per-block colour confetti | [GAP] not published |
| **Path of Exile 1/2** [S] `juegos_poe_*`, `juegos_poe2_*`; [F] tiles assembled by designers, Substance Designer materials | top-down 11-14 m: walls are dark mass with lit silhouettes: same visibility problem as our 85 px/m | tileable materials per area + broken silhouettes (pillars, collapsed blocks) | area variants, one accent (rust/wet) | [GAP] |
| **Diablo IV** [F] per-region modular architecture kits + terrain blend materials (ArtStation titles; pages 403) | modular kit + blended materials | kit + materials | "in disrepair" art direction | [GAP] |
| **Elden Ring** [S] `juegos_eldenring_cave_torch.jpg`; analogue [F] fan cathedral: 2 trim sheets for walls, 512 px/m sculpted edge sheet, unique bakes "last resort" | light on big simple masses | trim + tileable; geometry edges beat normal-only chips near camera | chipped-edge sheet | [GAP] |
| Published numbers I found (third-party kit, not a shipped game) | POLYSTYLE Medieval Dungeons: simple 6 x 6 m wall **464 tris**, arched wall **1,400**, pillar **3,180**, typical wall ~450 | | | [F] |

Honest limit: I did not find any shipped-game triangle count; the only published numbers are the kit above. The budget below is therefore **mine [E]**, anchored on that kit and on the visibility arithmetic in point 0, and the table says so.

What the references change in the plan (rules, each testable): R-a relief and joints are texture, geometry is silhouette; R-b imperfection is **authored** (outline wobble, chips, tilt), never per-block random colour on perfect rectangles; R-c light makes the shading, narrow value range; R-d variety by masks, not modelling; R-e one dirty accent (moss/efflorescence) low on the wall.

## 2. LECCIONES APLICABLES (new line first)

- **16 (new): reference games and declared budget before building; no building a plan with a visible defect.** This document is its application (1b, 4e, 8).
- 6: paint on a continuous surface fails -> still true, so geometry stays for silhouette (portal, vault courses, stubs, rubble, floor tilt); the wall **face** is a heightfield texture because it IS a continuous face with no silhouette at the camera angle (camera 6 deg off frontal: no grazing view of the wall, parallax unnecessary).
- 2/3/8/12/14/15 (blind metrics, controls, obsolete constants, NOT_TESTED != PASS, thresholds from controls): all gates carry must-fail controls; **the stage-1 failure is lesson 3 again** (every gate passed because none could see straight edges); section 4 adds the instrument that can (H5).
- 9: Godot is ground truth; the decisive gates run on the headless Godot capture at 1920x1080.
- `la_luz_hace_la_sombra`: no baked occlusion/shadow in albedo; relief enters only through the normal map; `bake_shading_check` with control gates it (H8).
- `no_romper_lo_validado`: camera, fire, title, menu, timings untouched; plan layout (`plan_wall` M1/M2) kept.
- `mirar_la_textura`: textures are generated as images, so the check is done **in image space first** (cheap), before any 3D.

## 3. RECETAS DEL MOTOR (new / changed vs stage 1)

Used as-is: `bake_procedural.image_to_blender_srgb_verified`, `glb_export`, `gltf_check`, `mesh_quality` (arquitectura), `material_swatch`, `bake_shading_check`, `scale_ref`, `views`, `use_size`, `rubric`, `verdict`, `probe_with_control`, `physics.py` (rubble settle), `bvh_glue` (seat pieces), `preflight_destructivo` (before any Boolean at the portal), `sample_base`, `tools/start_asset.py`, `verify_asset.py`, `motor_run.py`.

| Recipe | Status | Content |
|---|---|---|
| `hf_masonry.py` | **NEW** (pure numpy; importable without Blender) | `layout -> heightfield`: block outlines with wobble + chipped corners, per-block tilt/dome, variable joint width/depth, pits; micro-detail from a CC0 scan with per-block offsets; `height -> normal` (OpenGL convention, unit length); albedo (value narrow, intra-block gradient, strata), roughness map; image-space wear (chips, moss mask by height, efflorescence streaks) and the **frieze stamp** (replaces R4 `greca_stamp`: relief 4 cm, recessed ground, 1/12 missing, no mirrored neighbours); measure functions H1-H8 that read the ARRAYS, importable by the gates |
| `bake_procedural.py` | **CHANGED, small** | add `image_to_blender_data_verified(arr, name)` (Non-Color, read-back, same pattern as the sRGB one) and `textured_pbr_material(obj, albedo, normal, rough)` (Image -> BaseColor, Image -> Normal Map node, Image -> Roughness so the glTF exporter writes the three textures). Colour is **not** baked to vertices any more for the walls |
| `sillar_wall.py` | **SPLIT** | **keep and reuse** `plan_wall` + `measure_*` M1 (course CV), M2 (stagger) as the LAYOUT source and its gates (they are valid; they only could not see outlines). **Freeze** `build_sillar_wall` / `make_stone_material` (38k-tri shell builder): header marked `RETIRED FROM BUILD PATH, kept as high-poly bake source for fallback A`; not imported by `tumba_gen_v2`. Its M3 raycast recess is replaced by H3 on the heightfield |
| `stone_theme.py` | **unchanged** + one `vary.hf` block in the schema (outline wobble, chip density, scan id) | theme contract proof stays: envelope identical, images differ |
| `corbel_vault.py` (R2) | **NEW**, smaller than v1 | course SEGMENTS (1.0-2.4 m, +-1.5 cm jitter in overhang/height, some missing at the top) as chamfered boxes, strip-UV windows into 2 vault atlases; gates M4-M6 as v1 |
| `chunk_block.py` | **NEW** (replaces R6's pieces, hero lintel and portal jambs) | one low-poly irregular block (jittered box, 1-2 subdivisions, broken corners) <= 250 tris, UV from a block-face tile; used by the portal, stubs, rubble, lintel |
| `fallen_block_scatter.py` (R6) | NEW as v1, placement only | settles `chunk_block`s by BVH/physics, from-hole ids, clear path |
| R3-lite / R8-lite | **dropped as separate items** | portal = `chunk_block` jambs + lintel |
| `wear_pass` (R7) | **folded** | image-space wear lives in `hf_masonry`; geometry deletions (top corbel segments, wall-top gaps) feed R6 |
| `gate/godot_roi_check.py` | NEW as v1 | headless Godot luma ROIs with injected-light control |
| `tri_budget` gate (in `tools/test_gates.py` + `verify_asset`) | **NEW** | counts evaluated triangles per module and total against the 4e caps; control: the stage-1 wall (38,842) must FAIL |

## 4. METRICA DE EXITO (defined BEFORE building; each says whether it can see the defect)

### 4.1 Texture gates (run on the arrays in stage 0, before any Blender), each with its must-fail control

| Id | Metric | Pass | Control that MUST fail | Can it see the stage-1 defect? |
|---|---|---|---|---|
| H1 | Corner angle deviation of block polygons (std, deg) | >= 3.0 | perfect rectangles (0.0) | yes: "90 deg corners" |
| H2 | **Straight-edge fraction**: share of outline pixels within 0.5 px of the best-fit line of their edge | <= 0.55 | the stage-1 layout rendered as rectangles (1.0) | yes: this is the "laser-cut" detector stage 1 lacked |
| H3 | Joint width CV along a joint, and median real depth from the heightfield | CV >= 0.25; median depth 15-25 mm (4-6 px at 256 px/m) | constant 10 mm joint (CV 0); flat field (0 mm) | yes: uniform joints |
| H4 | Per-block face height offset std and tilt | >= 6 mm; tilt 0.5-2 deg | all faces coplanar | yes: flat faces |
| H5 | Chipped-corner count per m2 and chip size distribution | 4-12 per m2, size 2-12 cm | zero chips | yes: constant bevel |
| H6 | Value statistics: block-to-block luma CV <= 0.12 AND intra-block luma gradient/std >= 0.03 (value variance **low and natural**) | both | stage-1 per-block flat jitter (intra = 0) and a "confetti" version (CV 0.35) | yes: flat per-block colour |
| H7 | Tile repetition: max autocorrelation peak of luma at lag >= 1 m | < 0.5 | the same image tiled every 2 m (peak ~1) | yes: guards technique B's weakness |
| H8 | Normal map valid (unit length, Z > 0, mean ~ (0.5, 0.5, 1)) **and** convention (lit from above, joint's upper lip is dark under top light) **and** `bake_shading_check` r(luma, occlusion) >= 0.05 | all | Y-flipped normal; albedo multiplied by AO (r strongly negative) | yes: inverted relief / painted shadow |
| U1 | **Use-size readability**: gradient energy of the lit image downsampled to 85 px/m, relative to its 256 px/m energy | >= 0.25 | the same image Gaussian-blurred (< 0.1) | yes: "looks fine in the macro, gone at 11 m" |
| U2 | Frieze visible at use size: RMS luma of the band under 22 deg raking light vs a flat band | >= 3x | flat band | as v1 M8/G6 |

All control values are measured with the same instrument (`probe_with_control`); thresholds above are **starting values to be set from the controls at the first run** (LECCIONES 15), not from the asset.

### 4.2 Geometry, structure and efficiency gates (Blender)

| Id | Metric | Pass | Control |
|---|---|---|---|
| T1 | Triangles per module and total vs 4e caps (evaluated mesh) | <= cap; total <= 16,000 target, **20,000 hard FAIL** | stage-1 wall, 38,842 |
| T2 | Flat-panel density | <= 5 tris/m2 | stage-1: 852 tris/m2 |
| T3 | Draw calls / materials | <= 12 | 40 per-block materials |
| M4-M6 | Vault closure, slope within 3 deg, corbel tail >= 2 x overhang | as v1 | 11 x 0.12 m table; slope + 8; overhang 0.5 |
| M10-M12 | No floating blocks; every fallen block maps to a hole; path 1.0 m clear | as v1 | lifted block; block behind wall; block at mouth |
| M16 | Mannequin 1.80 m + `require_scale_evidence` | present | missing post |
| S1 | glTF round trip: `gltf_check` 0 errors; Godot import renders the known colour patch within tolerance and the lit relief with the right sign | PASS | Y-flipped normal render differs; a patch of known colour mismatched |
| M1/M2 | course CV, stagger >= 0.12 m | as stage 1 (kept) | grid / stacked |
| M13/M14 | wear % per zone, moss decreasing with height | as v1 | uniform |

### 4.3 Decisive Godot gates (headless, `xvfb-run`, 1920x1080), unchanged from v1 section 6C
G1 mouth ROI <= 0.15 x lit wall (control: test light), G2 menu column dark, G3 title headroom >= 0.5 m, G4 landmarks vs the projection table (0.02), G5 vault bands >= 6 luma transitions (control: flat quad -> 0), G6 frieze legible, G7 eyes volume unoccluded. Plus **G8 (new)**: floor/wall texel-to-pixel ratio on screen <= 2 (no blur) via projecting texel density at the foreground floor (camera is 3.4 m from the apron).

## 4d. PARAMETROS

### MEDIDA (all in `tumba_dims.py`; Blender x = Godot x, Blender y = -Godot z)

| Item | Value | Tag |
|---|---|---|
| Hall footprint | x -8.8..+10.2 (19.0), z -4.0..+2.0 (6.0); apron floor to z = +4.0 | [D] |
| Far wall below springline | 19.0 x 2.4 m = 45.6 m2 (41.8 m2 after the mouth) | [D] |
| Far wall modules (texture/mesh) | W1 x -8.8..-5.0 (3.8), W2 -5.0..-1.2 (3.8), W3 -1.2..+2.6 (3.8), W4 +2.6..+6.15 (3.55), W5 +8.05..+10.2 (2.15); lintel strip x 6.15..8.05, y 2.0..2.4 | [D] |
| Texture density | **256 px/m** (3 texels per screen pixel at 85 px/m); W1-W3 = 973 x 614 px -> 1024 x 640 each; ramp 192 / 256 / 384 | [E] |
| Mouth | centre x 7.1, width 1.9 (decided), trapezoid top 0.30 narrower, height 2.0 at the face, lintel 2.00 x 0.45 x 0.55 m, jambs depth 0.90 | decided/[E] |
| Shaft | 1.30 x 2.60 m, first 3 m detailed, rest a tube to z = -16 with `tumba_socket_next_room` | [E] |
| Vault | span 6.0, springline 2.4, courses x 0.31 (13 at 55 deg, 10 at the 49 deg fallback), capstone 0.60 wide, overhang per course = 0.31/tan(slope), closure checked by M4; 2 vault atlases | decided/[D] |
| Courses (wall) | height 0.26-0.42 m, CV 0.12-0.20; block length 0.50-1.30 m | [F/E] |
| Joints | 6-14 mm width with CV >= 0.25; depth 15-25 mm in the heightfield | [E] |
| Frieze | y 1.90-2.40, x -7.0..+5.0, module 0.20 x 0.10, relief 0.04 (ramp 3/4/5 cm), 1/12 missing | decided |
| Floor | 3 modules, ~192 px/m, tilted slab regions 0.3-0.8 deg, one sunken slab at the mouth (0.04 m) | [E] |
| Fallen blocks | 12 default, `chunk_block`, <= 2.0 m from the wall, from holes | [E] |
| Stub walls | 2 x (1.6 x 0.9 x 0.4) at x ~5.0 and ~8.6, ragged tops | [?] |
| Sockets / mannequins | as v1 section 4d (roots crack, wallremain warrior, chameleon, eyes, next-room; posts at (0.9, 1.9) and (7.1, -3.5)) | v1 |

### ESTRUCTURA (plane, angle, limit)

| Part | Plane | Angle / orientation | Limit |
|---|---|---|---|
| Wall face W1-W5 | flat quad(s) in z = -4.0, normal +z | 0 deg (camera 6 deg off frontal) | texture holds all relief; mouth cut as a hole in W4/W5 edges; support by the floor/vault |
| Jambs | planes x = 6.15..8.05 at the face, lean 5.7 deg inward (portal only) | 5.7 deg | `chunk_block` stack seated by `bvh_glue`; bearing under the lintel >= 0.15 m |
| Lintel | horizontal | broken/cracked, resting right of the mouth in one variant | span 1.9 + 2 x 0.15 bearing |
| Stub walls, rubble | floor y = 0 | random yaw, tilt <= 25 deg, resting on a face | free side +z, <= 2.0 m from wall |
| Corbel courses | horizontal slabs stepping 0.217 m (55 deg) per 0.31 m, 13 courses | 55 deg mean | tail >= 2 x overhang; closure at the capstone (M4) |
| Capstone row | y = apex, z -1.3 +- 0.3 | flat | gap 0.6 x 1.2 for the roots crack |
| Shaft walls / roof | planes x = 6.45 / 7.75; slabs horizontal | vertical / flat | bearing >= 0.15 |
| Frieze | band inside the wall texture W1-W4 | relief toward +z | stays between two course boundaries; module never cut by a block joint (frieze is its own course) |
| Moss/efflorescence masks | image space | density decreasing with height | M14 |

## 4b. COMPOSICION
Respects the title volume (x -2.85..2.45, y 1.3..3.3, z -2.5, ~0.8 m clear under the vault at 49 deg; **re-measured for 55 deg at stage 3**), the fire (-0.6, 0.5, 0.6), character zones, the menu column (stays dark), the eyes volume in the first 2.2 m of the shaft. Hides: the shaft beyond 2.2 m depth, the near vault half above ~5 m, wall backs.

## 4c. PRESUPUESTO (not modelled because not seen)
Everything below 3 cm (1/3 of a use-size pixel x 3.4) is texture. No block shells, no joint geometry, no backfaces, no interior of blocks, no detail on the near vault half beyond coarse segments, no shaft beyond 3 m, no high-poly mesh of the wall. The vault undersides above 5 m on the near side are coarse.

## 4e. EFICIENCIA (declared before building; cap = FAIL)

| Module | Our cap (tris) | Why geometry | Game / kit number beside it |
|---|---|---|---|
| Far wall panels W1-W5 (41.8 m2) | **100** (2.4 tris/m2) | flat quads, everything else is texture | POLYSTYLE simple 6 x 6 m wall: 464 (12.9 tris/m2) [F] |
| Portal: 2 jambs + lintel + broken chips | 1,200 | silhouette | POLYSTYLE arched wall: 1,400 [F] |
| 2 stub walls, ragged tops, broken wall-top line | 1,600 | silhouette | n/a |
| **Far wall total** | **3,000** | | stage 1: **38,842** (13x over) |
| Vault: 13 courses x 2 sides x ~9 segments (~2.1 m) x ~30 tris + capstone (49 deg fallback: 10 courses, ~5,500) | **7,000** | stepped silhouette is the CORE read | POLYSTYLE pillar: 3,180 [F] |
| Corridor: shaft walls, 8 slabs, tube | 1,000 | silhouette | n/a |
| Floor: 3 modules + sunken slab + ragged apron | 1,500 | edge + sunken slab only | n/a |
| Rubble: 12 `chunk_block` x 250 + hero lintel 400 + margin | 3,500 | silhouette | n/a |
| **Room total** | **16,000 target / 20,000 hard cap** | | v1 cap was 120,000 (too loose: it allowed this failure) |
| Draw calls | <= 12 (5 wall, 2 vault, 3 floor, 1 pieces, 1 corridor) | | |
| Textures | <= 12 MB in repo (PNG), VRAM-compressed by Godot | | |

Honesty: no shipped-game number exists in my sources. The caps are my estimate, anchored on one published kit and on the visibility arithmetic; the table must not be read as "games do 16k".

## 5. RAMPA (Joan chooses; defaults low-middle)

**Stage 0 look board (2D, no Blender, no 3D) comes first.** A contact sheet of the wall rendered by numpy (virtual raking light from the fire direction), at 256 px/m and downsampled to the 85 px/m use size, beside `juegos_darkanddarker_cellgrate_blocks.jpg` and the 4/10 render:

| Parameter | Variants | Default |
|---|---|---|
| Look | L1 "chunky irregular" (blocks 0.30-0.60 m, deep joints, big chips, like dad_14); L2 "fitted ashlar, worn" (tight joints, rounded edges, closer to Mitla); L3 "small coursed, heavy wear" | L1 |
| Surface scan (CC0) | `sandstone_blocks_05` / `stone_block_wall` / `old_stone_wall` / `medieval_wall_02` (previews in `juegos_cc0_candidates_polyhaven_sheet.jpg`) | `stone_block_wall` or `old_stone_wall`, picked from the board |
| Chip density | 4 / 8 / 12 per m2 | 8 |
| Outline wobble | 3 / 6 / 10 mm (RMS) | 6 |
| Value range | narrow / mid | narrow |
| Moss/dirt at the base | x0.5 / x1.0 / x1.5 | x1.0 |
Later ramps (stage 3+): frieze relief 3 / 4 / 5 cm (module 0.16 / 0.20 / 0.26), fallen blocks 6 / 12 / 20, wear x0.5 / x1.0 / x1.5, texture density 192 / 256 / 384. The slope is already decided (55, fallback 49).

## 6. VISTAS DE JUICIO
Stage 0: look board (above). Blender stages: `views.orbit_capture` 7 canonical views incl. `bajo` and `cenital`, plus `godot_cam_match`, `vault_under`, `shaft_axis`, `far_wall_graze` (15 deg), `mouth_macro`, `frieze_macro`, mannequins in all. **Judged at use size (1920x1080 and the 85 px/m downsample) first**, then macro. Godot headless capture (section Verification of v1, unchanged). Zone orbit before any report. Texture defects are checked in image space (UV) before the render.

## 7. LECTURA DEL RESULTADO (is it fused, does it fit)
Questions answered in writing beside each image: (1) at 11 m does the wall read as hand-cut stone laid by hand, or as a photo/tile/LEGO? Any straight machine edge left? (2) is value variance low and natural, with no block-by-block confetti? (3) does the relief react to the fire (ledges lit from below, joints dark) or is it flat? (4) do jambs, lintel, stubs and fallen blocks SIT on the mass and each fallen block have a hole it came from? (5) vault: stepped bands lit from below or a smooth cylinder? (6) does the frieze appear at use size under the real light? (7) is the mouth black and the menu legible, title unobstructed? (8) is any rubble hiding the mouth or the eyes volume? (9) does the texture seam between W1..W5 show? Cohesion is not approval.

## Theming contract, per-recipe spec, pipeline
- **Theme contract** unchanged (v1 section 3): one `tumba_theme_<name>.json`; `default` ships, `jungle` proves the contract (envelope identical, images differ, gate with a changed `hall.L` must FAIL); `city` blocked until researched.
- **Per-recipe spec**: `hf_masonry` (inputs: plan, theme, scan id, seed, density; outputs: albedo/normal/rough arrays + masks + `holes` list; gates H1-H8, U1, U2), `corbel_vault` (M4-M6), `chunk_block` (tri <= 250, tilt/seat gates), `fallen_block_scatter` (M10-M12). Every recipe: dims passed in as data, `motor_part` stamp, `Report`, header cites its photo, fixture with an adversarial case.
- **Pipeline** (motor road, no raw bpy export, no flat fallback): (0) `hf_masonry` look board in plain Python; (S1) spike: ONE panel W4 + one `chunk_block`, `start_asset.py` manifest, `textured_pbr_material`, `glb_export`, `gltf_check`, Godot import test; (2-5) build in the order wall -> vault -> floor/pieces -> corridor, each stage: gates, orbit views, open the stage in Blender for Joan (`mostrar_etapa_en_blender`); (6) Godot hookup: `title_screen.gd` `_build_room()` stops overriding the room materials with the triplanar `_stone` and uses the glTF materials (this is the only game file touched; the v1 vertex-colour override plan is dropped); (7) Godot gates, `verify_asset.py` all PASS (a `NOT_TESTED` does not approve), rubric ledger.
- **Colour**: albedo is in the textures (not vertex colour). Moss/dirt are pigment (image-space masks by height), not shadow.

## 8. (HARVEST) New recipes entering the motor
At close: `hf_masonry`, `corbel_vault`, `chunk_block`, `fallen_block_scatter`, the `bake_procedural` additions, `tri_budget` gate and `godot_roi_check` go into `RECETAS.md` after passing gate + eye on the real tomb; `router_knowledge.py` `arquitectura_piedra` gets: established technique (heightfield-synth textures + silhouette geometry), discarded (per-block modelled shells on flat walls; normal-map bricks on a plane for silhouettes; vertex-painted chips; tile-only on runs > 3 m), the visibility arithmetic (1 px = 11.7 mm). LECCIONES: candidate lesson 17: "a gate suite can pass 100 % and miss the defect the client sees; add a detector named after the defect (straight-edge fraction)".

## 9. Risks (ranked) and open questions

1. **Unproven round trip**: numpy -> Blender image -> glTF -> Godot material (normal convention, sRGB tag, roughness channel). Cheap to prove (spike S1, one panel) and scheduled before any room geometry.
2. **Normal-map relief casts no shadow and has no parallax**: under the fire's low raking light the wall can read flatter than dad_14. Mitigation in order: stronger normal intensity within the ramp; Godot `Height` on the wall material (small depth, camera nearly frontal so artifacts are low); geometry only for the frieze band (<= 6,000 tris) if G6/U2 fail; then fallback A.
3. **Scan micro-detail repeats**: scans are 2-3.5 m tiles; only micro-detail (no layout) is repeated, with random per-block offsets; H7 gates it.
4. Light/camera not controlled by the shell (v1 risk 1) and the mouth reading narrow from this camera (v1 risk 2): unchanged.

Open questions for Joan (max 3, I stop at each):
1. **Which look on the Stage 0 board (L1 chunky / L2 fitted / L3 small coursed)** and which surface scan? (Nothing in 3D starts until you approve a look.)
2. Stage 1 files (`tumba_wall_stage1.blend`, `out/`): keep uncommitted as fallback-A source, or discard? (I will not delete anything without your word.)
3. Accept dropping the "frieze as real displaced geometry" of v1 in favour of normal-map relief with geometry as fallback?

## 8 (template). ¿SE CONSTRUYE? — answered honestly

**Not yet, and not in one go.** What I can say with evidence:

- **No known visible defect remains in the plan itself.** The two defects of stage 1 are addressed by design and each has a detector with a must-fail control: laser-cut straight edges (H1, H2, H5), constant joints (H3), flat per-block colour (H6), flat faces (H4), 38k triangles (T1/T2, 16k target, 20k hard fail), tiling (H7), invisible-at-11 m (U1).
- **Three risks are still unresolved and I mark them instead of hiding them:** (1) the texture round trip is unproven (S1); (2) normal-map-only relief may read flat under the fire, especially the frieze (U2/G6; fallbacks listed); (3) the look itself: heightfield outlines can still look "drawn". By the rule of point 8, these are NOT resolved by building the room; they are resolved by **two cheap steps that come first and cost no 3D**: Stage 0 (numpy look board, no Blender) judged by Joan, and Spike S1 (one panel through the motor into Godot). **If either fails, the plan is rethought (fallback A), not built through.**
- **Premortem** (imagine it already failed): (a) Joan says "it looks like a photo pasted on a plane" -> relief too weak / no shadow: caught at U2/G6 and by the dad_14 side-by-side; (b) Joan says "the blocks are still too perfect" -> H2 threshold set from controls and the look board approved before the build; (c) the vault reads as a smooth cylinder -> G5 control; (d) tokens blow past the estimate -> stage gates stop the spend (below).
- The remaining plain visible weakness: at 85 px/m the wall is read by value and edge light more than by detail; this is true of the reference games too [S], but it means **Joan's eye on the use-size image, not the macro, decides**.

Authorisation requested: Stage 0 only (no Blender). Everything after waits for Joan's look choice and a passing S1.

## Rubric (RUBRICA.md) — instance for tumba

CORE (absence => "that is not the tomb"): C1 corbel vault with visible stepped courses; C2 greca frieze band at y 1.9-2.4; C3 dark 1.9 m mouth far right with a lintel; C4 masonry that reads as hand-cut stone (no laser-cut, no tile). SECONDARY: rubble/stubs, moss low, floor slabs, sockets.

| Family | W | Rows (checked with) |
|---|---|---|
| A Silhouette/proportion | 25 | vault steps + apex vs G3/G5; mouth trapezoid; broken top lines (silhouette crop at use size, EYE + G4) |
| B Recognition | 25 | C1-C4 (each >= 5 weight); frieze crop vs `tumba_mitla_grecas_*.jpg`; wall vs dad_14 side by side |
| C Layout/pose | 10 | landmarks G4, mouth/menu overlap, eyes volume |
| D Attachment | 15 | jambs/lintel seated (`bvh_glue`), fallen block to hole, wall-floor contact, seams W1..W5 (probes with controls) |
| E Surface | 10 | H1-H8, U1, `bake_shading_check`; image-space inspection |
| F Colour | 10 | `sample_base` palette vs refs (`#47372C/#725D4D/#C0A79E`), value range narrow |
| G Scale | 5 | mannequin 1.80, corridor 2.60 |

Targets (RUBRICA section 4, budget 3-4 versions): **v1 (stage 2: wall + portal in the Godot capture) J_pred >= 5.0; v2 (+ vault + frieze) >= 6.5; v3 (+ floor, rubble, wear) >= 8.0; v4 fix-up only**. Stop rule: J_pred(vN) < J_pred(vN-1) + 0.5 -> change technique (fallback A), do not tune parameters. Caps C1 (a CORE feature < 0.5 -> 6.0), C2 (family A), C3 (regression) apply. Eye-only rows capped 0.75 until Joan sees them. The Stage 0 look approval is not a version.

## Token estimate (build stages; stage-1 baseline: ~370k for ONE wall)

| Stage | Content | Tokens |
|---|---|---|
| 0 | `hf_masonry` heightfield + look board (numpy only), gates H1-H8/U1/U2 with controls | 35-50k |
| S1 | glTF/Godot round-trip spike (1 panel + 1 chunk), `tri_budget` gate, hook-up test | 30-45k |
| 2 | far wall W1-W5 + portal + stubs, Godot hookup, G-gates, v1 rubric | 70-100k |
| 3 | vault `corbel_vault` + frieze + v2 rubric | 55-75k |
| 4 | floor, `chunk_block` rubble, corridor, wear masks, v3 rubric | 50-70k |
| 5 | Godot ROI gates final, harvest into RECETAS, ledger | 35-50k |
| Reserve | one fix round (v4) or the fallback-A switch (+60-80k if used) | 60-90k |
| **Total** | whole room, 3-4 versions | **~335-480k** (~340k expected) |

Spend gates: Stage 0 + S1 cost <= ~95k and decide whether the rest is built; if either fails the plan is rewritten before stage 2. Sub-agents: none planned; if used, I announce count and tokens first.

## What this document did NOT do
No Blender, no numpy run, no Godot run, no export, no commit. Research done: shipped-game references (`juegos/`), Godot 4.6 material docs, motor capability check, CC0 source check (Poly Haven API: licence CC0 per the site, to be re-confirmed and recorded in `tumba_textures_LICENSE.md` at download time). Stage-1 artifacts untouched.
