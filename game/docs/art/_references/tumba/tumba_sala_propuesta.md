# tumba_sala_propuesta: room shape and set dressing of the title-screen tomb

Status: PROPOSAL, nothing built, no Blender/Godot run. Respects `tumba_preflight_v2.md` (hall 19 x 6 m, corbel vault 55 deg / 49 fallback, mouth at x 7.1 far right, fire (-0.6, 0.5, 0.6) as the only warm light, title volume x -2.85..2.45 y 1.3..3.3, menu column and mouth stay dark, L3 "before" wall look). References and URLs: `sala/sala_synthesis.md`. Tags: [W] web-verified this session, [K] my knowledge, unverified, [D] design choice, [E] estimate.

Use-size arithmetic (from the preflight): about 85 px/m, so 1 px = 11.7 mm. Anything under ~0.15 m is under 13 px: noise.

## 1. What is common (catalogue)

| Element | Real precedent | Game precedent | Fits our story? | Visible from title cam? |
|---|---|---|---|---|
| Corbel vault | [W] Pakal chamber single corbel roof, 13 corbel sections; Temple XX tomb vault 1.80 m high | [K] vaulted/arched halls are the catacomb default | Fixed (decided) | Yes, core |
| Piers / pilasters in a gallery | [K] Palenque Palace galleries use piers under vaults | [K] pillars dividing bays are the most common dungeon-hall device | Yes, hides the wall-module seams | Yes |
| Bench / platform along wall | [K] Maya palace and tomb benches (banquetas), not verified this session | [K] sarcophagus slab or altar dais | Yes, seat for the warrior, holds offerings | Yes |
| Sarcophagus / burial | [W] Palenque sarcophagus in the vaulted chamber | [W] Dark and Darker bone piles are props | Partly: this is an antechamber, not the burial | Only if large (not proposed) |
| Pottery and jade offerings | [W] pottery dishes on the floor of intact Maya chambers; [W] jade mask and bead collar (sala/ image) | [K] pots/urns in every catacomb | Yes | Vessel 0.3 m = 25 px: yes; beads: decal only |
| Stucco relief / painted walls | [W] stucco figures of the lords of the dead; painted walls in Temple XX | [K] wall decals/murals | Yes, already the greca frieze | Yes (frieze) |
| Niches | [K] unverified | [K] alcoves common | Optional, costs structure | Low value, skip |
| Ceiling crack, sediment cone | [K] dust and soil enter through cracks and pile as cones; physical reasoning | [K] debris piles in corners are the standard dressing | Yes, Joan asked for it | Yes if left-near, lit raking |
| Root curtain | [K] roots from the soil above penetrate masonry and hang; analogue photo only (Ta Prohm, Cambodia, `sala/`) | [K] roots through ceilings are common | Yes, Joan asked | Yes, silhouette against fire-lit vault |
| Efflorescence, damp, puddle | [K] seepage in buried chambers | [K] wet floor decals, specular puddles | Yes | Puddle reads through fire reflection |
| Cobwebs | n/a | [K] universal | Yes, corners | Marginal (2 tris cards, nearly free) |
| Bones | n/a in an antechamber | [W] Dark and Darker bone piles | Yes (adventurers' bones; see Q2) | Yes, small piles |
| Bats | [W] Maya structures are bat roosts (23 species, 12 in roosts, Biotropica 2024) | [K] bats are the stock cave critter | Yes, best fit | Silhouette 0.3 m wingspan = 25 px: yes |
| Scorpion, cave cricket, spider | [W] exist in Yucatan caves (Carnegie 1938); not shown to live in tombs | [K] spiders/rats are stock | Region fits | NO: 0.03-0.10 m is 3-8 px |
| Moths at the fire | [K] insects are drawn to light | [K] fire particles | Yes | Dots near fire; competes with the title |
| Braziers / wall torches | [K] | [K] common | NO: campfire is the only warm light (decided) | n/a |
| Drainage / ventilation duct | [K] Chavin galleries have them | rare | Possible: the dark mouth already is the duct | n/a |

Game-side gap: my web search found almost nothing on shipped-game critter frequency or dressing rules; the "leave empty" principle below is my design stance [D], not a cited rule.

## 2. Room shape: three options

Coordinates: x along the hall (-8.8 left .. +10.2 right), z depth (far wall z = -4.0, camera side z = +2..+4). Camera frontal, 6 deg off. T = title bay, M = mouth (x 7.1), F = fire.

### Option A: bayed gallery (pilasters + bench), cube broken by depth layers

Top-down:
```
z=-4  +-----+==P==+----------T-----------+==P==+----+  +M+--+   far wall
      |bench|     |                     |     |stub|  |  |
      |     |     |          .          |     |    |  | corridor runs north
      | cone|     |        (F)          |     |    |  |
z=+2  +-----+-----+---------------------+-----+----+--+
       x-8.8   -5.0                     +2.6   6.15 8.05  10.2
       bay 1 (dressed)   bay 2 = TITLE bay (clear)   bay 3 (dark)
```
Camera view (frontal):
```
 ___________________________ vault (corbel steps) ______________________
 \  roots   /                                         /
  \  hang  /   [ greca frieze y1.9-2.4 ........... ]
   | cone | P |            T I T L E            | P |   stub     MOUTH
   |bench |   |                                 |   |           (dark, eyes)
   |pots  |   |          ( fire )               |   |  
 ~~~puddle~~~~~~~~ floor, fallen blocks ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
```
What it does: 2 pilasters stand exactly on the existing module seams (x -5.0 and +2.6), so they hide the seams between texture panels and frame the title in a 7.6 m bay. Fire shadows of the pilasters cast real bays on the far wall (a normal-map-only wall cannot cast shadows: this answers preflight risk 2). Bench projects 0.6 m from the wall in bay 1, giving a plan that is not a straight line. Left-heavy dressing balances the mouth on the right; bay 3 stays dark for menu/eyes.
Cost: ~1,000 tris (pilasters + bench). Structure risk: low (thickenings, not supports).

### Option B: cruciform end wing (Mitla-style)
Top-down:
```
          +-----+
          | wing|  (z -4..-6, x -8.8..-6.3, transverse vault)
z=-4 +----+     +------------------------------------+
     |                      hall                      |
```
A side chamber at the left end, as in Mitla cruciform tombs [K]. Breaks the cube the most, but needs a second vault intersecting the barrel vault (groin/transverse corbel joins: the hardest structure in the set), is only partly visible from a frontal camera (it recedes into the wall), and adds ~2,500+ tris. Rejected for budget and #17 risk.

### Option C: collapse corner + level change
Top-down: left third of the floor sunk 0.4 m with 2 steps, ceiling collapse above it, big cone filling the corner.
```
|~~sunk~~|  step  |   hall level ...
|  cone  |========|
```
Strong story (the collapse that let the roots in), but the sunk floor adds a floor module and step geometry (~1,500 tris), complicates the character/fire floor contact zones, and a collapse of a corbel vault needs missing courses whose neighbours must still be held (#17). Keep only the cone and crack from C (inside A).

### Recommendation: A+ (A with C's crack and cone in bay 1)
Reasons: cheapest geometry that actually changes the read; seams become architecture instead of being hidden by luck; casts true shadows under the single fire (the most "pleasing" lighting gain); keeps the title bay and the right bay clean as the fixed layout demands; structurally trivial; faithful (piers in vaulted galleries, benches, offerings, roots, cones all appear in the catalogue). B and C are future variants, not for this pass.

## 3. Dressing list (option A+)

Position conventions: dressed zone = bay 1 (x -8.8..-5.0) and the left-front floor; fire at (-0.6, 0.5, 0.6). Reconcile with the v1 sockets (roots crack, warrior post) at stage 3; the crack in the preflight sits at the capstone row z -1.3 +- 0.3 with a 0.6 x 1.2 gap: I place it at x ~ -6.8, to be confirmed.

| Item | Geometry or decal | Tris | Recipe | Fire lighting |
|---|---|---|---|---|
| 2 pilasters (x -5.0, +2.6): footing 0.45 x 0.45, shaft 0.40 wide, projects 0.35, two stepped capital blocks meeting vault course 1; one variant broken at 1.4 m with the drum on the floor | geometry (shadow + silhouette) | 2 x 250 = 500 | `chunk_block` x N + new `pilaster` parametric (small, reuses chamfered box of `corbel_vault`) | raking light from F gives 2 hard shadow wedges on the wall: the main depth cue |
| Bench in bay 1: 3.2 x 0.6 x 0.45 m, chamfered, one broken end | geometry | 200 | `chunk_block` (slab variant) | top face catches F; front face in shadow |
| Sediment cone under the crack (1.4 m base radius, 0.9 m high, angle of repose ~33 deg) + 2 corner drifts (0.5 m) | geometry (silhouette) + soil texture | 300 + 2 x 120 = 540 | new `sediment_cone` (displaced cone, few tris, seeded jitter, stones sprinkled as `chunk_block` shards) | low light from F rakes the slope: good relief; texture dust-coloured, never baked AO |
| Root curtain: 5 tapered tube strands (0.03-0.08 m, 1.2-3 m long) + 3 alpha cards for fine roots; enters through the capstone gap; 2-3 strands run down the bay-1 wall | strands geometry (silhouette against lit vault), cards alpha | 200 + 6 + wall roots as decals = ~250 | new `root_curtain` (tube along jittered curve, alpha cards) | backlit by the fire from below: silhouette reads; sway very small via vertex shader (optional, off by default) |
| Wall vines / dry creeper | alpha decals (cards) | 10 | decal on wall texture (`hf_masonry` mask extension) | none needed |
| Pottery: tripod vessel (0.3 m), bowl (0.2 m), 3 sherds on the bench and by the cone | geometry (readable at 25 px) | 80 + 60 + 60 = 200 | `chunk_block`-style lathe (new tiny `vessel_lathe`) | specular highlight on glaze: tiny warm glints |
| Jade beads / offerings spill | decal (texture) | 0 | texture mask | emissive none; just a dull green fleck |
| Bones: 1 small pile (long bones + 1 skull) at the cone foot, 1 loose femur | geometry (silhouette, 0.2 m skull = 17 px) | 6 x 40 + 120 = 360 | new `bone_pile` (simple capsule-ish primitives, 40 tris each) | bone is the brightest material: keep albedo dark ivory to avoid stealing the title |
| Cobwebs: 4 corner cards | alpha cards | 8 | alpha texture | catch backlight as thin lines |
| Puddle at the low slab under the drip (0.9 x 0.6 m) | decal quad, glossy; + 1 drip particle | 2 | material (roughness 0.05, normal-less) | reflects the fire as a bright smear: reads from afar |
| Cracks, efflorescence, damp stains, dust drifts | decals/texture masks | 0 | `hf_masonry` masks M14 | texture only |
| Total | | **~1,820** (cap 2,600 with margin) | | |

Left empty on purpose [D]: floor centre and title bay (title and fire own it), right bay and mouth (menu column and eyes), ceiling above the title. Rule: at most ~3 readable clusters per half, each separated by dark floor.

## 4. Critter: 2-3 candidates

| Candidate | Fits | Readable? | Behaviour and frequency [D] | Cost | Cheapest way |
|---|---|---|---|---|---|
| **Bat (PICK)** | [W] bats roost in Maya structures | 0.3 m wingspan = 25 px silhouette against the fire-lit vault | hangs in the capstone crack near the roots; every 60-90 s (random) it drops, makes one flight across the hall over the bays 1 to 3 in ~2.5 s at vault height, lands again or exits down the corridor; never crosses the title volume (path kept y > 3.8 m or behind it) | 2 tris | one billboard quad, 6-frame flap sprite sheet (dark silhouette, warm rim), path by Tween/Path3D; no rig |
| Moths round the fire | insects to light | dots 3-6 px | 3-5 moths, continuous, slow loops r = 0.3 m around the flame | particle node | GPUParticles3D, 2-tri quads, additive: add only if the fire feels lifeless |
| Scorpion | [W] Centruroides in the peninsula | 0.08 m = 7 px: unreadable | rejected as a visible critter; would need a close camera | n/a | skip |

Chosen: the bat alone. It is rare, readable in silhouette, and the "something alive in here" beat; combined with the stalking eyes in the corridor it must not stack: the bat never flies in the 3 s after the eyes blink (a simple cooldown). The chameleon is already a fixed-layout character.

## 5. Structure (#17): what carries what

- Corbel vault: courses step 0.217 m per 0.31 m rise (55 deg), 13 courses, capstone row closes at the apex (M4). Load path: capstones, corbel courses (tail >= 2 x overhang), long walls (far wall z -4.0 is the loaded wall; the camera-side wall is open, a risk already accepted in the preflight), floor/foundation. The vault does NOT rest on the pilasters.
- Pilasters are decorative-structural: thickenings of the wall (footing wider than shaft, shaft sits on the floor slab, capital top at the springline bed = course 1 bed). They carry only the wall above them, so a broken pilaster (drum fallen) is still plausible because the wall mass above is carried by the wall itself; the break must leave >= 0.15 m bearing and not show a vault course hanging over a gap.
- Bench: free-standing slab on 2 end blocks, floor-supported; broken end rests on the floor.
- Cone sits under the crack and on the floor, angle of repose <= 35 deg; it must rise to the crack only in the loose-soil sense (soil falls; no solid column).
- Roots hang from the crack in the capstone row (0.6 x 1.2 m gap, which is already the structural opening: no missing course next to it).
- Anti-rules: no floating fallen block, no hanging debris, no pilaster without footing, no cone steeper than 35 deg. Gate candidates: slope-angle gate on the cone, footing gate on pilasters, bvh_glue seat check on all `chunk_block` (existing).

## 6. Triangle budget (updated)

| Module | Preflight cap | New cap | Note |
|---|---|---|---|
| Far wall + portal | 3,000 | 3,000 | pilaster seams removed from the stub budget below |
| Stub walls | in far wall (1,600) | 1,200 | trimmed 400 to pay for the pilasters |
| Vault | 7,000 | 7,000 | capital blocks meet course 1: no extra tris |
| Corridor | 1,000 | 1,000 | |
| Floor | 1,500 | 1,500 | |
| Rubble (fallen blocks) | 3,500 | 2,900 | -600 because the cone shares the shards |
| **Dressing (new)** | 0 | **2,600** | estimate 1,820 + margin |
| Total | 16,000 target | **17,600** [E] (the 4e items above sum to this when the far wall is 3,000 incl. the 1,200 stubs) | |
| Hard cap | 20,000 | 20,000 | unchanged |

The target moves 16,000 to ~17,600: I am asking Joan, not assuming (Q3). Draw calls +2 (dressing atlas, alpha cards) = 14 vs the 12 cap in 4e: needs one merge (pottery+bones+bench in one atlas) to stay at 13; flagged.

## 7. Point 8, honestly (what is still a visible risk)

1. Nothing here was built or looked at; all gains are reasoning. The first physical check must be a block-in with grey boxes (pilasters, bench, cone) lit by the fire only, before any detail (this is the look gate, like the preflight's Stage 0).
2. Root strands and alpha cards can read as "cardboard" or hair at 85 px/m; the proposal uses real tube silhouettes for the main strands to avoid it, but it is unproven.
3. Two hard pilaster shadows from a single low point light can also hide the title edges or darken the greca frieze: check G6/U2; pilaster positions may need to shift by ~0.3 m.
4. Pottery and bones sit near the 13-25 px readability limit: they might pay triangles for nothing; the 2 hero items (vessel, skull) carry the read.
5. The soil cone must not look like the same material as the wall; needs its own soil texture, otherwise it blurs into the L3 look.
6. Budget is already above the declared 16k target; draw calls 13-14 vs cap 12.
7. Evidence quality: web research on real tomb interiors found only Palenque (sarcophagus, pottery, vault); benches, niches, piers, cruciform tombs and all game dressing norms are [K], unverified. I found no photo of a sediment cone or tomb bench.
8. Position of the root crack and warrior post is assumed (x ~ -6.8); the v1 sockets may conflict.

Verdict per point 8: the plan can proceed to a grey-box block-in, not straight to full build.

## 8. Open questions for Joan (ranked)

1. Do you accept option A+ (two pilasters on the module seams, bench and dirt/roots in the left bay, right bay and mouth kept clean)? If yes, should one pilaster be broken (drum fallen) or both intact?
2. Is the bench a burial bench (bones, offerings, a fallen adventurer) or just an offering ledge with pottery only (cleaner, less morbid)?
3. Do you accept the triangle target going from 16,000 to ~17,600 (hard cap 20,000 unchanged), or should I keep 16,000 and drop the bones and one pilaster?
