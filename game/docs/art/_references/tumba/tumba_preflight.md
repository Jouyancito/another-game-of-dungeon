# tumba_preflight — title-screen tomb shell (room, vault, corridor, grecas, rubble, wear)

Status: **DRAFT FOR JOAN'S APPROVAL. Nothing has been built, rendered or exported.** Written 2026-11-04.
Base name: `tumba_`. Scope: the ROOM SHELL only. Characters are a later step.
Replaces: the August blockout (`ts_floor, ts_walls, ts_walls_r, ts_ceiling, ts_corridor, ts_debris` inside `titlescreen_room.glb`). Kept untouched: `ts_props`, `ts_firering`, the logo, the camera, the fire light (no_romper_lo_validado).

Certainty tags follow `tumba_synthesis`: **[F]** read in a source, **[E]** estimate, **[D]** derived by me in this doc from the Godot constants (re-derivable, formulas in §2), **[?]** needs Joan.

---

## 0. Joan's layout, as hard constraints (2026-11-04)

| # | Constraint | How the shell meets it |
|---|---|---|
| L1 | Camera looks at the title (center); campfire low-center is the only warm light | Camera constants are NOT touched (pos -0.3,1.6,7.4; yaw -6; fov 58). Room is built around them. |
| L2 | Corridor opens in the FRONT wall (the wall facing the camera = the FAR wall in Godot, z = -4.0), at the FAR RIGHT, and runs FORWARD (away from camera, -z) | Mouth centre x = +7.1 on the far wall; shaft runs along -z. The v1.2 opening in the right SIDE wall is deleted. |
| L3 | Mouth dark, no torch; eyes live there; menu (anchors 0.70-0.82) sits over the dark | Mouth projects to u 0.71-0.805, almost exactly the menu column. Darkness is physical, not painted (see 2.3). |
| L4 | Small wall remains / rubble near the mouth add darkness | Two ragged stub walls (<= 0.9 m) flank the mouth, rubble pile in front. |
| L5 | Not a perfect cube; built from the research | 19 x 6 x 5.5 m gallery (Mitla Hall-of-Columns proportions), corbel vault (Palenque), Chavin shaft, Mitla frieze. Details in point 0 and §3. |

Naming note: Joan's "front wall" = the wall the camera FACES. In the Godot scene that is the far wall. The wall behind the camera does not exist (cut-away). I use "front (far) wall" below.

---

## 1. PREFLIGHT modelado full — tumba (room shell)

```
PREFLIGHT modelado full — tumba (room shell: front wall, vault, corridor, grecas, rubble, wear)
```

### 0. QUE ES (every sentence ends in a number or an orientation)

A funerary chamber of dry-fitted hand-cut stone: **pieces, not surfaces**. Three traits make it read as tomb [F, tumba_synthesis §Idea]:

1. **Blocks with fine but visible joints**: course height 0.26-0.42 m, varying +-20 % between courses; block length 0.50-1.30 m, length/height 1.6-3.5; joint 6-14 mm (mud) on walls, 2-4 mm on noble blocks (lintel, jambs); joint recess 15-25 mm deep [E]. Vertical joints of adjacent courses offset >= 0.12 m (running bond, never stacked).
2. **A ceiling that closes upward**: vertical wall to springline y = 2.4 m, then a corbel vault: 10 courses of 0.31 m, each projecting 0.27 m, closing over a 6.0 m clear span with a 0.60 m capstone row at apex y = 5.5 m, axis along +x. Mean slope ~49 deg from horizontal.
3. **One concentrated decorative register**: a stepped-fret (greca) frieze, band 0.50 m tall, module 0.20 m wide x 0.10 m high, relief 0.04 m, recessed ground; the rest of the wall plain.

Corridor (Chavin): clear width 1.30 m, height 2.60 m (h/w = 2.0), flat limestone slab ceiling 0.25 m thick, slabs 1.70 m long (0.20 m bearing each side), axis along -z, floor level with the hall floor.

Wear (what really falls first): top corbel course and capstone first; blocks fall toward the FREE side (+z, toward the hall), never into the wall mass; moss low (plinth), efflorescence streaks under ceiling joints.

**Hall height raised** from v1.2's 3.4 m to **5.5 m apex**. Reason, measured from the Godot camera [D]: the title spans y 1.3-3.3 m; a 3.4 m ceiling touched its top edge and visually pushed it down. At 5.5 m the title has ~0.8 m headroom below the first corbel course that crosses its depth plane (z = -2.5, course 6 at y ~ 4.1), and the apex row lands at v = 0.095 of the frame (top margin ~10 %).

### 0b. CON QUE TRUCO (established technique of the family)

Router family `arquitectura` (router_knowledge.py:399): *dimensions pinned against MANNEQUIN_H = 1.80 in ONE place; one shared parametrised function; repeated module (kit-bash) with a hero prop that breaks the repetition*. Applied:
- One file `tumba_dims.py` holds every dimension; the exporter, the showcase and the gates import it (no copies: `unpinned_dimension` is DISCARDED, CREATION_PROTOCOL.md:167-172).
- One parametrised function per recipe, theme passed as data (`copy_paste_sibling` DISCARDED; no copy of `village_gen` walls).
- Kit-bash module = the block pool (shared by R1, R2, R6); hero props that break repetition = the monolithic lintel 2.00 x 0.45 x 0.55 m (fallen/cracked beside the mouth) and one eroded inscription tablet 0.90 x 0.60 m on the far wall [F: Palenque, tumba_synthesis §Iconografia].
- `detail_what_will_be_covered` DISCARDED (TECNICAS.md:46-47): the corridor is only visible 2.2 m deep from this camera (see 2.3), so only the first ~3 m get full detail; the remaining shaft is a low-detail tube. No detail on the backs of walls or under rubble.
- Colour/materials: `bake_procedural_to_float_color` (node graph baked to FLOAT_COLOR, glTF-safe, RECETAS cosecha 2026-10-16). Blocks provide the >= 600 verts the recipe needs. **No flat fallback** is planned: if the recipe rejects a flat bake, the build stops.
- Not applicable / declared gap: the router has no tomb-specific family; `start_asset.py` will route `arquitectura` and I will declare R1/R2/R4/R6/R7 as new custom parts with a written reason per part (they are the harvest, §8), never `--allow-unknown` for the whole job.

### 1. REFS CARGADAS (cited by file and section)

Read for this draft:
- `_references/tumba/_synthesis.md`: §Idea, §Colores, §Forma (A pasillo, B salon, C mamposteria, D desgaste, E relieve), §Que falta para una receta (R1-R10), §Contradicciones 1-6, §Huecos.
- `_references/tumba/tumba_*.jpg` (10 photos): the ones that matter here are `tumba_palenque_boveda_maya.jpg` (corbel), `tumba_chavin_galerias_castillo.jpg` and `tumba_chavin_ingreso_galeria.jpg` (shaft, mouth), `tumba_mitla_grecas_*.jpg` (frieze), `tumba_inca_sacsayhuaman_muro.jpg` (irregular masonry). **Before building each recipe the photo it is gated against is opened again and cited in that recipe's header comment.**
- `_references/titlescreen/_synthesis.md`: §Forma-composicion, §La antorcha (SUPERSEDED: no torch), §Como vive el titulo (title cold, floating, shadow on the wall), §Como se sostiene (roots from a ceiling crack), plus `titlescreen_sketch_hand_scene.jpg` (opened: corridor at far right with red eyes, chameleon upper-left, fire low-center, title upper-center).
- Code: `game/scenes/ui/title_screen.gd` (CAM_POS/CAM_ROT/fov, TITLE_POS/SCALE, _fire_pos, omni_range 7.5, menu anchors 0.70/0.82), `game/tools/titlescreen/titlescreen_export.py`, `titlescreen_showcase.py`, `_motor/manifest.json`.
- Canon index (CLAUDE.md): `motor-blender/LECCIONES.md` (all 15), `recetas/RECETAS.md`, `CREATION_PROTOCOL.md` §3 (mannequin), `TECNICAS.md` §2 kitbash, `art/_art_canon.md` (Valheim model: simple geometry, rich materials, dramatic light).
- Memories: proportion rule + scale ref, la luz hace la sombra, no romper lo validado, orbitar antes de reportar, mirar la textura no el render, mostrar etapa en Blender, avisar costo de agentes, godot en segundo plano.

**Contract finding while reading (must be resolved before R2):** `_synthesis.md` §B proposes 11 courses x 0.12 m overhang "closing at the capstone". 11 x 0.12 = 1.32 m, but a 6.0 m span needs (6.0 - 0.6)/2 = 2.70 m per side. Its own proposed gate ("accumulated overhang = width/2") would FAIL its own numbers. The 67 deg slope in that table is only reachable at ~2.6 m spans (real Maya vaults are 2-4 m). Resolution in this doc: keep the 6.0 m span (characters + fire need it), accept ~49 deg, make steepness a ramp (point 5). This is a [D] correction of a [E] value, flagged for Joan (Q2).

### 2. LECCIONES APLICABLES (see the full table in §7)

The ones that bite this asset hardest:
- LECCIONES 6 (paint structure on continuous surface = nothing): build the wall FROM blocks, the vault FROM courses, the frieze as displaced geometry. No normal-map bricks on a plane.
- LECCIONES 2/8 (value right in data, invisible on screen; obsolete constants in gates): every parametric value gets a visibility condition measured in the Godot render; gate thresholds derive from live geometry (`tumba_dims.py`), not copied numbers.
- LECCIONES 3/12/14 (blind metrics, test benches that cannot express the defect, NOT_TESTED != PASS): every gate below ships with a control that MUST fail.
- LECCIONES 9 (Godot is ground truth): shell gates in Blender are necessary, not sufficient; the decisive gates run on the headless Godot capture at 1920x1080.
- Memory la luz hace la sombra: joint depth is real geometry; no AO/shading baked into vertex colour; `bake_shading_check.py` gates it.
- Memory no romper lo validado: logo, fire, camera, placeholders, menu, timings (T_*) unchanged; only the room glb and the material hookup in `_build_room()` change.

### 3. RECETAS DEL MOTOR

Used as-is: `bake_procedural.py`, `glb_export.py`, `gltf_check.py`, `mesh_quality.py` (family arquitectura), `material_swatch.py`, `bake_shading_check.py`, `scale_ref.py`, `views.py`, `use_size.py`, `rubric.py`, `verdict.py`, `physics.py` (settle/floating/interpenetration for R6), `bvh_glue.py` (seat blocks and jambs on the mass, offset by normal), `preflight_destructivo.py` (before any Boolean that cuts the mouth into the wall), `probe_with_control.py` (every gate), `tools/start_asset.py`, `tools/verify_asset.py`, `motor_run.py`.

New (do not exist; this is the build): **R1 `sillar_wall`, R2 `corbel_vault`, R4 `greca_stamp`, R6 `fallen_block_scatter`, R7 `wear_pass`** per `_synthesis.md` §Que falta, suggested order R1 -> R2 -> R4 -> R6 -> R7.

Needed but NOT in the suggested order (found while planning, risk 3): **R3 `slab_ceiling`** (corridor roof) and **R8 `trapezoid_portal`** (mouth jambs + monolithic lintel). I plan "lite" versions: R8-lite = R1 with tilted jamb columns + one lintel block; R3-lite = one row of R1-sized slabs. They are folded into R1/R2's modules, not separate recipes, unless Joan prefers otherwise.

### 4. METRICA DE EXITO (defined BEFORE building; each can see its defect; control in brackets)

Shell metrics (Blender, `probe_with_control`):

| Id | Metric | Pass | Control that MUST fail |
|---|---|---|---|
| M1 | Course-height CV (std/mean) | 0.10-0.20 | perfect grid (CV = 0) |
| M2 | Min offset of vertical joints between adjacent courses | >= 0.12 m for >= 95 % of joints | stacked-joint grid |
| M3 | Real joint recess depth (raycast at joint vs block face) | >= 15 mm on >= 95 % of joints | flat plane (0 mm) |
| M4 | Vault closure: sum of overhangs = (span - capstone)/2 | within 0.02 m | synthesis numbers (11 x 0.12) |
| M5 | Vault slope vs requested | within 3 deg | slope + 8 deg |
| M6 | Corbel stability: embedded tail >= 2 x overhang | all courses | course with overhang 0.5 m |
| M7 | Frieze relief depth, real displacement | >= 30 mm, median | flat band |
| M8 | Frieze visible under grazing light (render 15 deg): band RMS luma vs flat control | >= 3 x control | flat band under same light |
| M9 | Adjacent frieze modules not mirrored/duplicated (hash) | 0 identical neighbours | mirrored stamp |
| M10 | Floating blocks (min z vs floor after settle) | 0, tolerance 2 mm | block lifted 5 cm |
| M11 | Every fallen block maps to a hole in R1 (same size class) and lies on the free side, <= 2.0 m from its wall | 100 % | block behind the wall |
| M12 | Path clearance: no block inside the shaft centre line 1.0 m wide | 0 | block dropped at mouth |
| M13 | Wear % per zone vs table D | +-3 pt | uniform wear |
| M14 | Moss coverage decreasing with height (rank corr.) | < -0.5 | uniform moss |
| M15 | Baked colour not shading (`bake_shading_check`) | r >= R_MIN | painted-shadow copy |
| M16 | Mannequin 1.80 m + `require_scale_evidence` | present, renders exist | missing post |

Decisive metrics (Godot, headless, 1920x1080, section 6): G1 mouth ROI luma; G2 menu-column ROI luma; G3 title headroom; G4 layout landmarks vs the table in §2.2; G5 vault bands visible; G6 frieze legible at use size. Thresholds are set relative to controls (e.g. G1: mouth <= 0.15 x lit-wall luma, and a control with a test light inside the mouth must exceed that), never tuned on the asset (LECCIONES 15).

Note on [E] values: the synthesis forbids an [E] inside an assert without a control. These gates assert that the OUTPUT matches the REQUESTED parameter (recipe self-consistency), not that the [E] number is historically true. The [E] values are only ramp starting points that Joan chooses.

### 4d. PARAMETROS

**MEDIDA** (all in meters, shared in `tumba_dims.py`, Blender datum = Godot scene axes: Blender x = Godot x, Blender y = -Godot z, so `ROOM_OFFSET = (0,0,0)`):

| Item | Value | Tag |
|---|---|---|
| Hall inner footprint | x -8.8 .. +10.2 (L = 19.0), z -4.0 .. +2.0 (D = 6.0) | [D] from camera, mouth, Mitla 36.6 x 6.4 [F] |
| Floor apron toward camera | to z = +4.0 (floor only, ragged edge) | v1.2 floor reach |
| Wall below springline | y 0 .. 2.4 | [E] synthesis |
| Corbel | 10 courses x 0.31 m, overhang 0.27, capstone 0.60 wide; apex y = 5.5; axis +x | [D] closes M4 |
| Wall thickness (visible at mouth jambs) | 0.90 | [E] |
| Mouth at wall face | centre x = 7.1; width ramp 1.3 / 1.9 / 2.4; trapezoid, top 0.30 narrower; height 2.4 (lintel broken up to 3.0) | [D]/[E] |
| Shaft | 1.30 x 2.60, length 12 (-z from z=-4 to z=-16); full detail first 3 m, tube after; sealed dark end cap marker `tumba_socket_next_room` | [E] Chavin |
| Vent duct | 1 x diam 0.40 in shaft roof at 4 m | [F-sec] |
| Frieze (greca) | band 0.50 high, y 1.90-2.40, x -7.0 .. +5.0 (60 modules of 0.20), relief 0.04, recess ground | [E], placement changed, see Q3 |
| Hero lintel | 2.00 x 0.45 x 0.55, cracked, resting at the right of the mouth | [E] |
| Stub walls | 2 x (1.6 long x 0.9 high x 0.4 thick), ragged top, at x ~5.0 and ~8.6, z ~ -3.3 | [?] |
| Fallen blocks | default 12, from the R1 pool, <= 2.0 m from the wall (z <= -2.0), x 4.9 .. 9.5 | table D [E] |
| Floor slabs | 0.90-1.40 x 0.60-0.90 x 0.15, random tilt 0.3-0.8 deg, one sunken slab at the mouth (0.04 m) | [E] |
| Sockets (empty transforms, exported) | `tumba_socket_roots_crack` at (-0.2, 5.5, -1.3): the capstone row has a 0.6 x 1.2 gap here so title roots can hang; `tumba_socket_wallremain_warrior` at (2.5, 0, -0.9); `tumba_socket_chameleon_wall` (-4.7, 2.9, -3.85); `tumba_socket_eyes_*` (corridor, first 2.2 m) | titlescreen _synthesis |
| Mannequin | 1.80 m posts at (0.9, 0, 1.9) (v1.2 ScaleRef) and (7.1, 0, -3.5) in the mouth | scale_ref.py |

**ESTRUCTURA** (per part: plane, angle, what limits it):

| Part | Plane | Angle / orientation | Limit |
|---|---|---|---|
| Far wall courses | vertical plane z = -4.0 face; courses horizontal | 0 deg; face plumb; vertical joints staggered >= 0.12 | openings (mouth cut) and R7 holes |
| Corbel courses | each course advances toward +z (and -z from the near side) 0.27 m | rises 0.31 per step = ~49 deg | tail embedded >= 2 x overhang into 0.90 m wall mass; closure at capstone |
| Capstone row | horizontal slab row at y = 5.5, z = -1.3 +-0.3 | flat | crack socket gap |
| Shaft walls | planes x = 6.45 / 7.75, vertical | jamb lean 5.7 deg inward at portal only [E] | slab roof bearing 0.20 |
| Shaft roof | horizontal slabs 1.70 x 0.25 across the 1.30 span | flat | bearing >= 0.15 m |
| Frieze | in the far-wall plane, relief toward +z | steps horizontal ledges (catch grazing light from the fire below) | band confined between courses, 5 rows |
| Fallen blocks | on floor y = 0 | random yaw, tilt <= 25 deg, resting on a face | lie on +z side; <= 2.0 m |
| Moss mask | alpha by height | density decreasing with y | zone table D |

### 4b. COMPOSICION

Respects: the title volume (x -2.85..2.45, y 1.3..3.3, z -2.5): clear of the corbel (the first course reaching z = -2.5 is course 6 at y ~ 4.1; title top 3.3, so ~0.8 m clear), stays 1.5 m in front of the wall so its shadow reads; fire (-0.6, 0.5, 0.6) and its ring; character zones (§2.1); the menu column (stays dark); eyes volume at the shaft. Hides: the shaft beyond 2.2 m depth, the near (camera-side) vault half above ~5 m, backs of walls.

### 4c. PRESUPUESTO (not modelled because not seen)

- Shaft beyond ~3 m depth: low-detail tube (sightline from the camera exits through the shaft's right wall after 2.2 m depth, see 2.3).
- Left end cap and near ceiling half: coarse; at u 0.03 and the top edge.
- No interior of blocks (single shell with recess), no backfaces behind rubble, no ceiling-side detail above the capstone.
- Triangle budget target (GTX 1080, canon perf): shell <= 120k tris total, 4 draw calls (wall, vault, floor, rubble) with vertex-colour materials [E, to be measured].

### 5. RAMPA (Joan chooses; defaults sit at the LOW-middle because hand-picked values always came out over-cooked, 5 of 5 in the warrior session)

| Parameter | Variants | Default |
|---|---|---|
| Mouth width at wall face (R8-lite) | 1.3 / 1.9 / 2.4 m | 1.9 |
| Vault slope (R2) | 45 deg (apex ~5.2) / 49 deg (5.5) / 55 deg (apex ~6.4) | 49 |
| Block scale (R1) | x0.85 / x1.0 / x1.2, course-height irregularity 10 / 20 / 30 % | 1.0 / 20 % |
| Joint recess (R1) | 15 / 20 / 25 mm | 20 |
| Frieze relief x module (R4) | 3 cm x 0.16 / 4 cm x 0.20 / 5 cm x 0.26 | 4 / 0.20 |
| Fallen blocks (R6) | 6 / 12 / 20 | 12 |
| Wear amount (R7) | x0.5 / x1.0 / x1.5 of table D | x1.0 |

Each ramp is rendered as a contact sheet from the Godot camera at 1920x1080 plus one orbit view of the affected zone, then shown to Joan.

### 6. VISTAS DE JUICIO

Blender (via `views.orbit_capture`, 7 canonical views incl. the ungrateful `bajo` and `cenital`, each verified on disk) plus tomb-specific: `godot_cam_match` (Blender camera at Godot pose), `vault_under` (from y = 1.6 looking up the corbel), `shaft_axis` (down the corridor), `far_wall_graze` (light at 15 deg), `mouth_macro`, `frieze_macro`. Mannequin posts in all of them. Godot: headless capture at use size (section 6, B). Zone orbit with `preview_zone` style views before ANY report.

### 7. LECTURA DEL RESULTADO (is it fused, does it fit; not "is it placed")

Questions asked of every render, answered in writing next to the image:
- Does the wall read as masonry (staggered joints, varied courses) or as a grid? Does it read as stone laid by hand at 6 m (use size), not just in the macro?
- Do jambs, lintel, stub walls and fallen blocks SIT on the mass (no floating, no interpenetration beyond tolerance), and does each fallen block have a hole it came from?
- Does the vault read as stepped bands lit from below by the fire, or as a smooth cylinder?
- Does the frieze appear at 1920x1080 under the real fire light, or vanish (frontal light)?
- Is the mouth black, and is the menu legible over it, with the title unobstructed?
- Is any rubble hiding the mouth from the camera or the eyes volume?
Cohesion is never approval: "all blocks are there" is not an answer.

---

## 2. Geometry, plan and camera view

### 2.1 Top-down plan (x right, camera at bottom; 1 char ~ 0.5 m in x; rows ~1 m in z, shaft compressed)

```
 x:  -8.8        -4          0 (-0.2)        4        ~7.1 (mouth)   10.2
 z=-16                                                  ?  ?   <- next room (sealed dark end,
        .                                                |  |      socket_next_room)
        .  (shaft 1.30 x 2.60, axis -z, 12 m,            |  |
        .   first 3 m detailed, rest low-detail tube)    |  |
 z=-7                                                    |  |
 z=-4  +-------------------------------------------------+  +-------+  FRONT (FAR) WALL
       | ##greca frieze y1.9-2.4, x-7..+5###########     [portal 1.9]  |  (courses + frieze)
       |  ~chameleon wall socket (-4.7, y2.9)            o stub walls  |
 z=-2.5|            [  T I T L E  ] (x -2.85..2.45, y1.3-3.3)  oo rubble|
       |                                                  oo  o        |
 z=-0.9|                              | shield/sword wall-remain (2.5)  |
 z= 0.6|    A  [mimic] m         (*)fire(-0.6)    W                     |
 z= 1.9|                          ! 1.8 m post (0.9,1.9)               |
 z= 2.0 +- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -+ near edge (cut-away, vault ends)
 z= 4.0   ragged floor apron
 z= 7.4                  (cam) at x -0.3, y 1.6, yaw -6 deg (looks slightly right), fov 58 v
```
Vault axis along x; corbel starts on the far wall (z=-4) and the near edge (z=+2) and closes at the capstone row z ~ -1.3..-1.0 (the apex line sits 0.3 m toward the far wall because the visible hall is cut at z = +2).

### 2.2 Camera view (what Godot will show at 1920x1080; positions projected from the real camera constants [D])

Projection used: `u = 0.5 + 0.5*tan(a)/tan(Hfov/2)`, `a = atan((x-cam.x)/(cam.z-z)) - 6 deg`, `tan(Hfov/2) = tan(29 deg)*16/9 = 0.985`; `v = 0.5 - 0.5*((y-1.6)/d)/tan(29 deg)`.

| Landmark | u | v |
|---|---|---|
| Capstone/apex row (y 5.5, z -1.3) | -- | 0.10 |
| Springline on far wall (y 2.4) | -- | 0.44 |
| Title box (x -2.85..2.45, y 3.3..1.3 at z -2.5) | 0.31 .. 0.585 | 0.345 .. 0.527 |
| Far-wall floor line | -- | 0.63 |
| Fire | 0.42 | 0.66 |
| Left end cap / right end of far wall | 0.03 / 0.88 | -- |
| Mouth, width 2.4 at wall face | 0.710 .. 0.805 | 0.40 .. 0.62 |
| Mouth, width 1.3 | 0.732 .. 0.784 | -- |
| Menu column (anchors) | 0.70 .. 0.82 | 0.34 .. 0.66 |
| Chameleon socket | 0.24 | 0.40 |

```
 u: 0         10        20        30        40        50        60        70        80        90      100
 v 0.00 +----------------------------------------------------------------------------------------------+
        |==============================  vault courses, rising to the capstone  ======================|
 0.10   |        ============ capstone row (apex y 5.5) + roots-crack gap above the title ===========    |
        |  ----------- ---------------- corbel courses (stepped bands, lit from below) ----------- ---  |
        |  -----------------------------------------------------------------------------------------   |
 0.30   | ------------------------------------------------------------------------------------------ -- |
        |                         +-----------------------------+                .  .  .  .  .  .  .  |
 0.35   |                         |                             |                .  MENU COLUMN  .  |  |
        |      ~cham~             |      T   I   T   L   E      |                .  (anchors .70-.82) .  |
 0.44   |=========springline======|=============================|=========greca frieze y1.9-2.4=====.==|
        |  |                      |                             |                .  [  M O U T H  ]  .  |
        |  |                      +-----------------------------+                .  [  (dark, eyes) ]  .  |
 0.50   |  |   greca frieze continues behind/around the title      !1.8m post     .  [   oo    oo    ]  .  |
        |  |                                                        !              .  [          ]  .  |
 0.60   |  |          A    m [mimic]            (*)     W /#\        !   ___ o o  _.__[_____]__o__o__ |
 0.63   |  |________________________________________________________!___rubble/stub walls____________|
        |      left end                    fire-lit floor slabs                                        |
 0.80   |                                                                                              |
        |   foreground floor (sunken slab, tilted lajas, ragged apron edge)                            |
 1.00   +----------------------------------------------------------------------------------------------+
```
Reading rule: the right ~25 % of the frame is the dark side (fire range 7.5 m, see 2.3); the mouth, stub walls and rubble all sit inside the menu column's footprint.

### 2.3 Why the dark side is dark and the corridor shows only 2 m (derived from the code, [D])

- Fire at (-0.6, 0.5, 0.6), `omni_range = 7.5`. Distance to the mouth centre on the wall (7.1, 1.5, -4): sqrt(7.7^2 + 1.0^2 + 4.6^2) = 9.0 m > 7.5. The mouth is outside the fire's reach; only the weak cold fill (0.6, behind the camera) and ambient (0.05) reach it. No light inside the shaft = nothing to repaint.
- Sightline from the camera into the shaft: slope dx/dz = (6.45+0.3)/11.4 = 0.59. The ray crosses the shaft width 1.30 in ~2.2 m, then hits the right inner wall. So from this camera only the first ~2.2 m of the shaft is ever visible; the "other room ahead" is implied, not seen. (Hence 4c: shaft beyond ~3 m = low-detail.)
- Frieze placement consequence (deviation from the approved synthesis, Q3): the synthesis puts the frieze on the lintel over the mouth and a plinth band. The lintel is in the dark side (above), and a plinth band at y 0-0.8 is hit frontally by a fire at y 0.5 (relief vanishes, the synthesis itself warns "con luz frontal desaparece"). Fire-to-wall elevation at y 1.9-2.4 is ~20-25 deg, shadow length of a 4 cm step = 0.04/tan(22) = 10 cm = half a 0.20 m module: it reads. So the frieze moves to y 1.9-2.4 on the lit part of the far wall, x -7 .. +5.

---

## 3. Theming contract (one recipe set, many tombs)

A theme is ONE data file `tumba_theme_<name>.json` read by all recipes. The theme NEVER changes topology or dimensions.

**FIXED across all themes** (change = a different asset, not a theme):
hall footprint 19 x 6, apex 5.5 band (only via the slope ramp), corbel closure rule (M4), springline 2.4, corridor 1.30 x 2.60 + mouth position x = 7.1 on the far wall, shaft axis -z, sockets (roots crack, chameleon, eyes, wall-remain, next-room), frieze band height 0.50 and its y position, node/glb naming (`tumba_wall`, `tumba_vault`, `tumba_floor`, `tumba_rubble`, `tumba_corridor`), vertex-colour = albedo only (no baked shading), camera, fire.

**VARIES per theme** (data only):

| Parameter | default tomb | jungle tomb | city tomb |
|---|---|---|---|
| Source of values | `_synthesis.md` palette + tables | Palenque photos (`#88775B #6F5A3B #A1957D`), verdin `#535846 #6E725E` | **provisional, unresearched** |
| Stone ramp (3 stops) | `#47372C / #725D4D / #C0A79E` | ochre limestone ramp | cool grey-granite `#6F6A60 / #8B867C` (Mitla grey) |
| Joint colour / width | `#1C1815` / 6-14 mm | `#1C1815` / 8-14 mm | `#1C1815` / 2-4 mm (fine ashlar) |
| Block regularity | semi-regular, course CV 0.20 | irregular, CV 0.25-0.30 | regular ashlar, CV 0.08, longer blocks (x1.2) |
| Block scale | x1.0 | x0.9 | x1.2 |
| Moss / verdin coverage | table D (plinth 35-50 %) | x1.6 (plinth 55-80 %, mid 25 %, floor 45 %), tint `#535846` | x0.15 |
| Efflorescence | table D | table D x1.5 | table D x0.7 |
| Wear multiplier (R7) | x1.0 | x1.3 | x0.7 |
| Frieze motif (R4 matrix) | stepped fret (Mitla) | stepped fret, 18 % missing pieces, root intrusion | needs research (Andean step-cross? Tiwanaku?) **[?]** |
| Stucco accent | `#6B2A22` in fret ground only (<= 8 % of wall) | same | none |
| Rubble count default | 12 | 14 | 8 |

Honesty note: only `default` and `jungle` have values traceable to `_synthesis.md`. The `city` column is a placeholder shape: before building it a research pass is mandatory (feedback sin precedente -> investigar), including what "city tomb" is in the world canon. The contract ships with `default`; `jungle` is the second theme built to PROVE the contract (same recipes, different JSON, topology diff = 0). `city` is deferred.

Contract proof (a gate): build default and jungle; assert identical vertex counts of the structural groups (walls without blocks' colour), identical socket transforms, identical bounding boxes (+-5 mm); colour distributions differ (palette stat). Control: a theme file that alters `hall.L` must make the gate FAIL.

---

## 4. Per-recipe spec

Common to all: lives in `motor-blender/recetas/`, reads dims from `tumba_dims.py` passed in as data (the recipe itself takes a dict, it does not import game code), stamps every object with `motor_part`, returns a `Report` (verdict.py states), has a header comment citing the photo it is gated against, and a fixture in `tools/test_gates.py` with an adversarial case.

### R1 `sillar_wall`
- Inputs: rectangle W x H, opening list (mouth, niches), course height range (0.26-0.42), length range (0.50-1.30), joint width + recess depth, edge radius (4-10 mm walls, 1-2 mm noble blocks), seed, irregularity %, theme palette, per-block value jitter.
- Outputs: one mesh group per wall zone with per-block island, attributes `block_id`, `course_idx`, `zone`; unique UV per block (box-projected, texel density fixed); FLOAT_COLOR via `bake_procedural`; a `holes` list (blocks deleted by R7) that R6 consumes.
- Gates: M1, M2, M3 (+ no block intersects an opening, BVH), every block is supported (>= 60 % of its bottom face overlaps the course below), `mesh_quality` (arquitectura), UV overlap, `material_swatch` on cubes (stone varies).
- Joan's ramp: block scale, irregularity, joint recess.

### R2 `corbel_vault`
- Inputs: length, span S (6.0), springline, course height, overhang or target slope, wall thickness, capstone width, gap list (roots crack), seed.
- Outputs: stacked slab courses with `course_idx`, capstone row, optional cross-beams (off by default), vault underside correct for backface/normal (single-sided), sockets.
- Gates: M4, M5, M6, no interpenetration between courses > 5 mm, courses legible from the Godot camera (G5: >= 6 luma transitions in a vertical profile; control: planar sloped vault -> 0 transitions), apex height reported and checked against title headroom (G3).
- Joan's ramp: slope 45 / 49 / 55 deg (apex 5.2 / 5.5 / 6.4).

### R4 `greca_stamp`
- Inputs: pattern matrix (stepped fret), module size, rhythm, relief depth, recess ground, % missing pieces, no-mirror flag, band mask on a wall zone, seed.
- Outputs: DISPLACED geometry (not a normal map) on the band, recessed ground; `module_id`; stucco-red tint on the ground only.
- Gates: M7 (real depth, not a sphere radius: LECCIONES 3), M8 (visible under 15 deg light; with positive control), M9, missing pieces 1/12 +-2 modules, relief aligned to R1 block joints or placed on a dedicated frieze course (decision made at build: frieze = its own course of blocks so joints do not cut a module).
- Joan's ramp: relief x module.

### R6 `fallen_block_scatter`
- Inputs: source wall + holes list (R1), fall zone (free side), count, max distance 2.0 m, same block pool (shared size classes with R1), seed.
- Outputs: blocks with natural rotation seated on the floor by raycast + `physics.py` settle; each carries `from_hole_id`.
- Gates: M10, M11, M12, no interpenetration > 5 mm (`physics.py` BVH), distribution not lined up (nearest-neighbour spacing CV > 0.3; control: regular row).
- Joan's ramp: count.

### R7 `wear_pass`
- Inputs: table D per zone (chip %, missing %, moss %), zones by height and slot, theme multiplier, seed.
- Outputs: geometric chips on edges (never vertex paint: anti-recipe), deleted blocks written to `holes`, moss alpha-by-height as albedo tint, efflorescence streak geometry/tint under ceiling joints (width 0.05-0.12, length 0.30-0.80).
- Gates: M13, M14, M15, chips are geometry (vertex count increases at chipped blocks; control: paint-only variant fails), nothing deleted that unsupports a block above (R1 support gate re-run after wear).
- Joan's ramp: wear amount.

---

## 5. Pipeline (motor road, no raw bpy export, no flat-colour fallback)

1. `start_asset.py <game/tools/tumba> "tumba architecture hall vault corridor frieze" --generator tumba_gen.py:wall,vault,frieze,rubble,wear --output tumba_room.blend --helper tumba_showcase.py` writes the manifest (technique per part, custom reasons for R1/R2/R4/R6/R7); the PreToolUse hook then allows Blender.
2. Build in the order R1 -> R2 -> R8-lite/R3-lite -> R4 -> R6 -> R7. After EACH stage: gates, orbit views, open the stage in Blender with the GUI so Joan can confirm my verdict before the next (feedback mostrar etapa en Blender).
3. Colour: `bake_procedural_to_float_color` per object (theme node graph), `bake_shading_check` (no baked shadow), `material_swatch` on cubes. If the bake is rejected as flat -> the build stops; it is not worked around.
4. Export `tumba_room_<theme>.glb` via `glb_export.export_glb`, `gltf_check.validate` (Khronos) must be 0 errors; `stamp_object` on everything.
5. Godot: `_build_room()` hookup changed minimally: load `tumba_room_<theme>.glb`; material per node-name prefix (wall/vault/floor/rubble) with `vertex_color_use_as_albedo`, keep a triplanar detail normal only (the v1.2 override replaced ALL colours with one albedo, which would erase the bake). `title_screen.gd` is the only game file touched; v1.2 constants stay.
6. Verification (below), `verify_asset.py` verdict all PASS (a `NOT_TESTED` does not approve), rubric.

---

## 6. Verification plan

**A. Blender showcase (evidence, not decoration).** `tumba_showcase.py` adapts `titlescreen_showcase.py`: `views.orbit_capture` (7 views) + `godot_cam_match` + `vault_under` + `shaft_axis` + `far_wall_graze` + two macros, mannequins at (0.9, 1.9) and in the mouth, res 900 for judgement and 1920x1080 for use size. All through the motor; sizes via `use_size.require_use_size`.

**B. Headless Godot capture, never a visible window:**

```
xvfb-run -a -s "-screen 0 1920x1080x24" \
  godot --path /home/jouyan/proyectos/Juego/DungeonParty-A/game \
        res://tools/tumba/tumba_capture.tscn -- --theme default --t 4.0 --out <dir>
```
`tumba_capture` (new, verification-only helper) instantiates `title_screen`, steps `advance(delta)` to the idle state (T_INTRO_END = 4.0), saves viewport PNGs: (1) real idle, (2) `show_scale_ref = true`, (3) a flat-white-light debug pass for geometry readability, (4) positive-control renders (test OmniLight in the mouth; vault replaced by a flat quad; frieze replaced by a flat band). First check: the capture of a KNOWN scene (v1.2, kept in git) matches its old screenshot, proving xvfb + driver render what we think (the Godot Forward+ path under xvfb is the unknown to prove first, LECCIONES 3/12).

**C. Gates on the capture (G1-G6), numbers set from the controls:**
- G1 mouth ROI mean luma <= 0.15 x lit-far-wall ROI; control with a test light in the mouth must exceed it.
- G2 menu-column ROI: max luma below a level that keeps button text readable (measured from the existing button style on the v1.2 frame as baseline) and below 0.25 x lit wall.
- G3 title headroom: title top to first corbel course crossing the title plane >= 0.5 m world, apex row v in 0.06-0.14.
- G4 landmarks: project 3D landmark points with the Godot camera and compare to the table in 2.2: tolerance 0.02 for geometry I built, 0.05 for comparison with the hand sketch (which is only an intention, not a measurement). The sketch is overlaid for Joan's eyes only; I will not claim an SSIM against a pencil drawing.
- G5 vault bands: >= 6 luma transitions along a vertical profile above the springline; control flat quad -> 0.
- G6 frieze visible at use size: band RMS luma >= 3 x flat control.
- G7 no eye volume occluded by rubble (ray test from the camera).

**D. Look before reporting.** Every image is opened and described in writing against the 7 reading questions of point 7. Zone orbit before any report. For surface defects that survive two passes (streaks, tiling, joint banding) the check moves to UV space (feedback mirar la textura no el render): unwrap each block island and look at the baked colour in UV.

**E. Cost.** Blender render + Godot capture are heavy; Namikat (llama-server, ~4.5 GB VRAM) is checked and reported before renders (feedback chequear recursos). No sub-agents are launched without telling Joan how many and the estimated tokens.

---

## 7. Motor compliance (nothing blank)

### 7.1 LECCIONES.md (all of them)

| # | Lesson | How the tomb applies it / why not |
|---|---|---|
| 1 | Rules that need remembering already failed | The manifest/hook (`start_asset.py` + modeling gate) is the road; this preflight is written BEFORE generating; sockets and gates live in code, not in a doc. |
| 2 | Value correct in data but invisible on screen is not done | Each structural param has a visibility gate on the Godot capture: joint recess -> G6-style grazing render; corbel -> G5; frieze -> M8/G6; mouth darkness -> G1. |
| 3 | Blind metrics | Every metric (M1-M16, G1-G7) lists "can it see the defect?" and a control that must fail; joint depth measured as real displacement, not a parameter. |
| 4 | Prose that never reaches geometry | Point 0 ends every sentence in a number/orientation; "corbel closes" -> M4 with the arithmetic; "grecas appear" -> relief 0.04 m + 15 deg gate. |
| 5 | Measure params vs STRUCTURE params | 4d has both halves; each part (courses, corbel, capstone, frieze, jambs, fallen blocks, moss) has plane + angle + limit. Parts without a row are not modelled. |
| 6 | Painting structure on a continuous surface fails | Wall built from blocks, vault from courses, frieze as displaced geometry, chips as geometry. No brick normal map on a plane. |
| 7 | A half fix is a bug | Sockets and holes are enumerated sets: every hole -> must have fallen block or be a deliberate void; every stage re-runs the support gate on the full set; theme-contract gate compares ALL structural groups. |
| 8 | Obsolete constants inside gates | Thresholds derive from `tumba_dims.py` live; no copied numbers; contract-proof control (changed `hall.L` must fail). |
| 9 | Godot is ground truth | Decisive gates G1-G7 run on the headless Godot capture, not Blender. Hook-up (vertex colour material) verified in Godot because glTF drops node graphs. |
| 10 | Client's eye on movement over a paper reading | Static shell, but the fire flicker moves light on joints/frieze/vault: judged on a short frame strip (not a still) at three flicker phases; Joan's reading overrides mine. |
| 11 | When the subject exists in reality, missing structure is a research failure | Sources are Palenque/Chavin/Mitla with photos; [E] items listed; `city` theme blocked until researched; no invented glyph text (synthesis note). |
| 12 | The test bench needs a positive control | Swatches are cubes (`material_swatch`); all gates have a must-fail control; xvfb capture proven first on a known scene; ROI controls with test lights. |
| 13 | The agent's eye fails in BOTH directions | Measure before deciding what to fix: frame luma/ROIs vs numbers; I do not "fix" a defect I only see, I check the number and the matching window (same content in both samples). |
| 14 | NOT_MEASURED != APPROVED; written != gated | `verdict.py` four states; any `NOT_TESTED` blocks approval; NOT_APPLICABLE rows carry a written reason (e.g. `rubric` face/eye questions: not applicable, reason: no creature). |
| 15 | A distance alone cannot see fat vs thin; thresholds from controls, not from the asset | Landmark checks use width AND position (block size distributions + stagger offsets, not one mean); thresholds from controls (grid, flat, uniform). `landmark_likeness` (human/creature landmarks): not applicable, reason: architecture; replaced by the Godot landmark table G4. |

### 7.2 RECETAS.md (every row)

| Recipe / gate | Use in tomb |
|---|---|
| `sample_base.py` | Applies: sample the REAL palette of the new meshes before writing theme numbers into gates; also re-sample the 10 reference photos to confirm `#725D4D` etc. |
| `paint_por_geometria.py` | Applies to moss/efflorescence masks by height/normal (R7), numpy-vectorised. |
| `elipsoide_apex.py` | Not applicable: facial zone anchoring. |
| `contorno_2d.py` | Possible use: extract the silhouette of the vault/mouth from the sketch to check G4 outlines; optional. |
| `warp_perfil.py` | Not applicable: re-proportioning a creature body. (If the camera retune forces a hall re-proportion, regenerate instead of warping: anti-recipe about banded scaling.) |
| `material_swatch.py` | Applies: stone materials proved varying on cubes before use; exemptions need a reason. |
| `verdict.py` | Applies: all gates return 4-state reports. |
| `asset_spec.py` | Applies: the 4d structure table is fed to it; a moving/structural part without a row stops the build. (No articulated parts, so "moving_parts" = [] with reason: static shell.) |
| `preflight_router.py` / `router_knowledge.py` | Applies: family `arquitectura`; discarded techniques honoured (0b). Gap declared: no tomb family; harvest adds one (§8). |
| `scale_ref.py` | Applies: 1.80 m mannequin in every Blender render and in the Godot capture (`show_scale_ref`), `require_scale_evidence`. |
| `views.py` | Applies: `orbit_capture`, `require_views` (perfil + bajo + cenital/tresq kept). |
| `../motor_run.py` | Applies: single entry. |
| `mesh_quality.py` | Applies (limits for `arquitectura`; needs UV: unique block islands). Limits are "initial, uncalibrated": declared, not tuned to pass. |
| `gltf_check.py` | Applies: Khronos validator on every exported glb. Fails loudly if not installed. |
| `physics.py` | Applies to R6 (settle, floating, interpenetration). COM/drop test of the building itself: not applicable (fixed architecture), reason from the family policy. |
| `rubric.py` | Applies: 5 dimensions scored by looking; eye/face derived questions N/A. |
| `ribbon_tinta.py` | Not applicable: ink line ribbon. |
| `nails_asentados.py` | Not applicable: nails. |
| `bvh_glue.py` | Applies: jambs, lintel, stub walls and fallen blocks seated on the mass with a normal offset; no gaps. |
| `pose_swing.py` | Not applicable: bone pose. |
| `preflight_destructivo.py` | Applies before cutting the mouth (Boolean) and before any Solidify/Remesh. Open edges -> choose the safe mode first. |
| `corporeo_glance.py` | Not applicable: mascot probes. Its pattern (fast numeric probes + offscreen render per step) is copied for the stage glance. |
| `bake_procedural.py` | Applies (colour). FLOAT_COLOR only; rejects flat bakes; mesh >= 600 verts. |
| `probe_with_control.py` | Applies to every gate (control MEASURED with the same instrument). |
| `evaluated_mesh.py` | Not applicable: no shape keys. Re-check at build: if any modifier stack feeds the gate, measure the EVALUATED mesh. |
| `surface_decal.py` | Possible for the eroded inscription tablet (graphic painted ON the surface); decision at build, otherwise displaced geometry. |
| `bake_shading_check.py` | Applies: M15 (memory: la luz hace la sombra). |
| `mpfb_human.py`, `reproportion_humanoid.py`, `pose_solver.py`, `canon/humano.py`, `canon/mpfb_landmarks.py`, `landmarks.py`, `gate/landmark_likeness.py` | Not applicable: humanoid body/landmarks; reason: shell has no body. Characters (later step) will use them. |
| `use_size.py` | Applies: judged at 1920x1080 and at the menu/title sizes. |
| `glb_export.py` | Applies. |
| `harvest.py` / `tools/harvest_asset.py` | Applies: harvest section filled (§8), not left `none`. |
| `tools/start_asset.py`, `verify_asset.py` | Applies (manifest, verdict). |

### 7.3 Memory rules Joan listed

| Rule | How it is applied |
|---|---|
| Scale ref 1.80 m | Post in the hall (0.9, 1.9) and in the mouth; every Blender view and Godot capture (2); corridor 2.60 vs 1.80 = ratio 1.44 checked by eye and by number. |
| No baked shadows in colour | Joint depth, courses and chips are geometry; albedo-only vertex colour; M15 gate with control; if shadow is missing, fix geometry. |
| Orbit before reporting | Zone orbits plus the 7 canonical views incl. `bajo` and `cenital` before any statement; "one view" is a discarded technique. |
| Show each stage in the Blender GUI | After R1, R2, R4, R6, R7 the stage .blend is opened with the interface for Joan to confirm before advancing (not done in THIS draft: no Blender was run). |
| Look at the texture in UV space for surface defects | Triggered when a surface defect survives 2 passes (streaks, joint banding, tiling): inspect per-block UV islands and the baked colour in UV, never assume symmetric inputs give symmetric output. |
| Verify by view | Every number is paired with an opened image; the Godot capture is looked at, not only measured. |
| No romper lo validado | Camera, logo, fire, timings, menu, placeholders untouched; the previous room glb stays in git; regression: v1.2 capture vs new capture only differ inside the room mesh zones. |
| Godot en segundo plano | Only `xvfb-run -a -s "-screen 0 1920x1080x24"`; `--position` off-screen is not enough. |
| Chequear recursos antes de Blender | VRAM/CPU check (Namikat) reported before the renders. |
| Avisar costo de agentes | Any 2+ sub-agents announced with count and token estimate first. |
| Sin precedente -> investigar | Applied to the `city` theme (blocked) and to the glyph tablet (no legible text). |
| Entregable con graficas | The frieze/greca is part of the object and is delivered in the same pass (no "v2"). |

---

## 8. Harvest (new recipes entering `motor-blender/recetas/`)

Entry rule (RECETAS.md): a recipe is admitted only after it passed gate + eye on a real case; the real case is this tomb. At close, `tools/harvest_asset.py` fills the manifest `harvest` section (file:line + why), and `RECETAS.md` gets one row each (new table block "Cosecha tumba"). `router_knowledge.py` gains the `arquitectura_piedra` sub-knowledge (established technique, discarded: grid walls, normal-map bricks, vertex-painted chips; mannequin; views; use size; sources) and `technique_registry.py` the technique ids.

| New recipe | File | One-line description for RECETAS.md | Reuse beyond the tomb |
|---|---|---|---|
| R1 | `recetas/sillar_wall.py` | Masonry wall from individual blocks: staggered courses, real joint recess, per-block ids/UV/colour, openings, holes list | houses, village walls, gate, dungeon floors 2-5 |
| R2 | `recetas/corbel_vault.py` | Corbel vault with closure + stability gates, any span/slope; capstone and gaps | other halls, crypts, ruins of other themes |
| R4 | `recetas/greca_stamp.py` | Pattern relief as displaced geometry with recessed ground, missing pieces, no-mirror; visibility gate under grazing light | friezes, gate ornament, logo-engraving on walls |
| R6 | `recetas/fallen_block_scatter.py` | Fallen blocks traced to wall holes, settled by BVH/physics, clear-path guard | ruins, collapsed bridges, any floor debris |
| R7 | `recetas/wear_pass.py` | Zone wear table: edge-chip geometry, deletions, height-driven moss/efflorescence | any hard-surface asset (rocks, mechanical) |
| (shared) | `recetas/stone_theme.py` | Loads a theme JSON, validates the fixed/varying split, proves topology invariance across themes | every context-themed environment |
| (shared) | `gate/godot_roi_check.py` | Controls-first ROI luma probes on a headless Godot capture (positive control = injected light) | any scene where darkness/legibility matters; menu-over-art |

Tests: fixtures in `tools/test_gates.py` for each gate with its must-fail control (grid wall, planar vault, flat band, floating block, uniform wear, uniform moss, mouth with a test light). Docs: `LECCIONES.md` entry only if a NEW way of being wrong is found during the build (for example the 11 x 0.12 closure error is a candidate: "a table's own derived gate disagrees with its numbers"; candidate for lesson 16), not before.

---

## 9. Risks and open questions (max 3, ranked)

### Risks (ranked)

1. **The decisive result depends on Godot light and camera that this shell does not control.** Mouth darkness (fire range 7.5 vs 9.0 m), frieze legibility (fire elevation 22 deg) and vault banding are properties of the lit render, not of the mesh. If `omni_range`, `fire_energy` or the camera change, G1/G6 change. Mitigation: gates run on the Godot capture; the `_build_room()` material override (single albedo noise on all meshes) MUST be replaced or the baked colour/theme is erased. This is the only game-code change and is called out.
2. **The corridor barely shows from this camera** (2.2 m of the shaft, mouth 100-155 px wide, narrower than the menu column 230 px wide x 340 px tall). "Runs forward toward another room" is implied by darkness and eyes, not visible. Mitigation: mouth-width ramp (Q1); eyes placed in the visible 2.2 m; if still weak, a small camera yaw change is the cheaper fix than a bigger hole (but it touches validated constants, so it is Joan's call).
3. **Recipe scope.** R1/R2/R4/R6/R7 are 5 new recipes, plus R3-lite/R8-lite the suggested order omitted, plus the Godot ROI gate. Heavy for one asset; `city` theme is unresearched and [E] values drive defaults. Mitigation: build default first, jungle second (contract proof), city deferred; ramps instead of trusting [E].

### Open questions for Joan (max 3, in order; I stop at each decision)

1. **Mouth width at the wall face: 1.3 / 1.9 / 2.4 m?** 2.4 m covers the menu column exactly (u 0.710-0.805 vs 0.70-0.82) but is a collapsed-jamb opening, not the Chavin 1.3 m shaft (which starts ~2 m inside). I default to 1.9.
2. **Hall = 19 x 6 x 5.5 m gallery with a ~49 deg corbel?** The synthesis' 67 deg only closes at ~2.6 m span (its 11 x 0.12 m numbers do not close a 6 m span at all). Accept 6 m span and ~49 deg (ramp 45/49/55), or narrow the hall (then fire + characters do not fit)?
3. **Move the greca frieze from the lintel + plinth to a band at y 1.9-2.4 on the lit far wall (x -7..+5)?** The lintel is unlit and the plinth is lit frontally (relief vanishes). It deviates from the approved synthesis, so it needs your yes.

---

## 10. What this draft did NOT do

No Blender, no export, no Godot run, no commit. Everything marked [D] is arithmetic from the Godot constants in `title_screen.gd` and is reproducible; the first build step re-derives it with `Camera3D.unproject_position` and corrects this table if any value is off.

## Decisions (Joan, 2026-11-04)

1. Corridor mouth width at the wall face: **1.9 m**.
2. Corbel vault: **build at 55°** (apex rises to ~6.3 m, span stays 6 m). Capture in headless Godot first; if the apex convergence falls out of frame and the "A" does not read, fall back to **49°** (apex 5.5 m).
3. Greca frieze: **moved to the y 1.9–2.4 band of the lit far wall**, under the vault springline. The corridor lintel stays plain and dark.
