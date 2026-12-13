# juegos_synthesis — how finished dark-fantasy games build stone walls (tumba 1b)

Written 2026-11-04 for `tumba_preflight_v2.md` point 1b. Reality (archaeology, `../_synthesis.md`) says WHAT a tomb is; this file says HOW shipped games build the same kind of wall.

Certainty tags: **[F]** read in a cited source, **[S]** seen by me in a screenshot saved here (my reading of the image), **[E]** my estimate, **[GAP]** I looked and could not find it.

## Honesty box (read first)

- **No studio publishes per-wall triangle counts for these four games.** I searched Path of Exile / Dark and Darker / Diablo IV / Elden Ring art posts, 80.lv, ArtStation and GDC listings. ArtStation and Polycount returned HTTP 403 to my fetcher, so I could not read the artist posts they list. Every "triangles per module" number for these games is **[GAP]**. The only published numbers I found are for third-party dungeon kits (Unity Asset Store, below), and I label them as that.
- The images are **store-page marketing screenshots** (Steam store `store_item_assets`, 1920x1080). In PoE, PoE2, Diablo IV and Elden Ring the camera/composition almost never frames a wall, so only Dark and Darker (first person) shows wall construction up close. Copyright belongs to the studios; kept **for internal art reference only**, never shipped, never in the game build.
- The CC0 candidate sheet is Poly Haven preview spheres (CC0).

## Per game

### Dark and Darker (Ironmace, Unreal Engine 5, first person) — the closest match to our camera

Sources: [F] engine UE5 (https://en.wikipedia.org/wiki/Dark_and_Darker). Construction details: **[GAP]** (no artist breakdown found). What I can read from the screenshots [S]:

- `juegos_darkanddarker_cellgrate_blocks.jpg` (dad_14): the key frame. Blocks are **chunky, different sizes, different depths** (some protrude 3-5 cm, steps are visible on the lit left wall), edges are **broken and rounded, not chamfered with a constant bevel**, joints are **deep and dark and of uneven width**, courses are **not horizontal everywhere** (a stone wedges between two). One warm light does all the work: relief reads because of the light, not because of paint. Value range inside the wall is narrow (warm brown to near black), no per-block colour confetti.
- `juegos_darkanddarker_mummylair_brick.jpg` (dad_13): small-brick walls read at distance as a **texture with soft normal relief**; the arches, niches and the statue plinth are **geometry** (silhouette). Wear = dark crust in the lower third, lighter chipped patches around openings.
- `juegos_darkanddarker_torchroom.jpg`, `_ritualroom.jpg`, `_cave_rock.jpg`: large flat areas are in shadow; the eye gets **a few lit hero zones and silhouettes** (arches, beams, rock outcrops). The ritual-room floor is a **decal-like painted circle over a broken stone floor**.
- Inference [E]: modular kit, tileable PBR stone + normal, hero geometry only at openings and silhouettes. I did not see a repeating-tile tell on any wall in 21 screenshots, because the light only reaches a small area at a time.

### Path of Exile 1/2 (Grinding Gear Games, in-house engine, top-down)

- [F] Areas are assembled from **environment tiles** that level designers arrange (GGG environment-artist forum posts, via https://www.pathofexile.com/forum/view-thread/1833323). Materials are authored in **Substance 3D Designer** by GGG staff and contractors: "ground textures, cave interiors, bark, environmental decals" (https://80.lv/articles/take-closer-look-at-materials-from-path-of-exile) and a PoE2 material set by Stan Brown (https://80.lv/articles/a-look-at-materials-created-for-path-of-exile-2). Those articles do not give tile sizes, tri counts or the vertex-blend setup: **[GAP]**.
- [S] `juegos_poe_ruins_floor.jpg`, `juegos_poe2_forge_ruins.jpg`, `juegos_poe2_cavern_stone.jpg`, `juegos_poe_tiled_hall.jpg`: the camera is top-down at ~11-14 m, so walls are seen at a steep angle and **are mostly dark mass with lit tops**. What carries the look is **value separation by light and fog, broken silhouettes (pillars, collapsed blocks) and material variety by area**, not wall detail. This is the same visibility situation as our use size (1 px = 1.2 cm at the far wall).
- Lesson used: detail you cannot see at the camera distance is not built; "broken silhouette + one wet/rusty/dirty accent" is what the player reads.

### Diablo IV (Blizzard, Unreal-derived in-house tech)

- [F] Blizzard describes its structures as "built from whatever materials locals could find, in disrepair" (https://www.icy-veins.com/forums/topic/65080-diablo-4-quarterly-update-march-2022/ via search summary). ArtStation artists list **modular architecture kits per region** (Kehjistan, Fractured Peaks, Dry Steppes; e.g. https://nshade.artstation.com/projects/OGXRN6) and a **modular kit plus terrain-blending materials** for the Radiance Field Cemetery (https://joshevans.artstation.com/projects/XgQ96w). Both pages returned 403 to my fetcher: only titles, not numbers. **[GAP]** tri counts.
- [S] Store screenshots are overhead; none frames a dungeon wall. Not saved.

### Elden Ring (FromSoftware)

- [GAP] No official breakdown found. The closest verifiable material is a community "Elden Ring style" cathedral (80.lv, https://80.lv/articles/crafting-elden-ring-style-cathedral-environment-inspired-by-real-life-architecture) which states: walls built with **two trim sheets**; an **edge trim sheet at 512 px per metre sculpted in ZBrush, baked, sliced and placed along edges**, because geometry edges hold detail better than normal-only chips near the camera; tileable materials on UV0 at constant texel density, baked normal + mask on UV1 for large sculpted pieces. That is a fan project, so it is an **analogue, not a confirmation**.
- [S] `juegos_eldenring_cave_torch.jpg`: rock cave lit by one torch, relief carried by raking light on large simple masses.

### Third-party kits and a student breakdown that DO publish technique/numbers

- POLYSTYLE Medieval Dungeons (Unity Asset Store; https://assetstore.unity.com/packages/3d/environments/dungeons/polystyle-medieval-dungeons-206078): **a typical wall ~450 tris; simple 6 m x 6 m wall 464 tris; complex arched wall 1,400; medium full pillar 3,180; props ~200-2,000** [F, seller's listing via search result]. Not a shipped game, a stylised kit: used only as the only published per-module number I could find.
- Student breakdown of a Wayfinder-style stone kit (Staffordshire, PDF https://gradex.staffs.ac.uk/wp-content/uploads/2025/05/5274_s017460m_development_diary.pdf): "mixture of **geometry and tileable materials**"; the brick pattern **sculpted in ZBrush with the move tool, cut tool to break bricks, chamfered, cracks and dents added before export**, baked to a plane in Substance and tested for tileability; **parallax occlusion added to make the bricks pop**; custom collision for optimisation. This is the technique recipe closest to ours.
- Horia Mocanu cathedral (above): curved surfaces by bend/curve deformers, **unique texture bakes "only as a last resort"**.

## What the games agree on (the rules I take for tumba)

1. **A flat wall is a flat mesh.** Relief, joints, chips and wear live in the normal map and albedo (tileable PBR or baked from a sculpt). Geometry is spent on **silhouette**: openings, arches, broken tops, protruding stones, collapsed blocks. [F: Staffs breakdown, Mocanu cathedral; S: Dark and Darker frames]
2. **Imperfection is authored, not rolled per block.** Sculpt/cut/chamfer/crack before baking (Staffs); sculpted edge sheets (Mocanu); broken, uneven, protruding stones in dad_14. A per-block random colour on perfect rectangles is the thing none of these show.
3. **Light does the shading.** One warm source over dark, desaturated stone; narrow value range; relief visible only where light is raking. (Matches our `la_luz_hace_la_sombra` rule.)
4. **Variety by material variants and blends, not by modelling.** Standard/broken/mossy variants per material, vertex-paint or mask blending (Polycount thread on floor variants; Fab master materials with 2-way/3-way vertex blend, [F via search results]); PoE builds per-area materials in Substance Designer.
5. **Trim sheets for repeated structural strips**, unique pieces only for hero silhouettes (Mocanu: walls from two trim sheets).

## Numbers table (games vs us) — used by preflight 4e

| Item | Published reference | Source tag | Ours stage 1 (failed) |
|---|---|---|---|
| Flat 6 x 6 m stone wall | 464 tris (12.9 tris/m2) | [F] POLYSTYLE kit | 38,842 tris on 19 x 2.4 m (852 tris/m2, 66x denser) |
| Arched wall module | 1,400 tris | [F] POLYSTYLE kit | mouth jambs + lintel were inside the 38,842 |
| Pillar | 3,180 tris | [F] POLYSTYLE kit | n/a |
| Dark and Darker / PoE / Diablo IV / Elden Ring per wall module | not published | [GAP] | n/a |

## Texture sources checked (CC0, for technique B)

Poly Haven (CC0, https://polyhaven.com/textures, API https://api.polyhaven.com/assets?t=textures): 869 textures; masonry ones relevant to us and their real-world tile size from the API: `defense_wall` (20 m x 20 m, 8K), `defense_wall_02` (12 m), `large_sandstone_blocks` (3 m), `sandstone_blocks_05` / `_08` (3 m), `stone_block_wall` (2.1 m), `old_stone_wall` (2 m), `medieval_wall_02` (3.5 m), `castle_wall_varriation` (2 m), `rock_wall_13` (2 m). ambientCG (CC0) API answers with download links (146 results for "Bricks"). Preview sheet: `juegos_cc0_candidates_polyhaven_sheet.jpg`. Finding: **the largest masonry tiles are 3.5 m, ours is a 19 m wall, so any tile repeats 5-9 times** (this decides the technique; see `tumba_preflight_v2.md` section 0b).

## Image index

| File | What it shows | Why it is here |
|---|---|---|
| `juegos_darkanddarker_cellgrate_blocks.jpg` | close wall: chunky irregular blocks, deep dark joints, one warm light | THE reference for "not laser-cut" |
| `juegos_darkanddarker_mummylair_brick.jpg` | small-brick wall + arches + niches + statue | what is texture vs geometry |
| `juegos_darkanddarker_torchroom.jpg` | torch, shelves, dark mass | light budget, value range |
| `juegos_darkanddarker_ritualroom.jpg` | big room, floor decal, candles | floor treatment, hero zones |
| `juegos_darkanddarker_cave_rock.jpg` | rock cave, wet green glow | broken silhouette |
| `juegos_poe_ruins_floor.jpg`, `juegos_poe2_forge_ruins.jpg`, `juegos_poe2_cavern_stone.jpg`, `juegos_poe_tiled_hall.jpg` | top-down PoE/PoE2 ruins | visibility at distance: dark mass, lit silhouettes |
| `juegos_eldenring_cave_torch.jpg` | one torch, raking light on rock | light does the relief |
| `juegos_cc0_candidates_polyhaven_sheet.jpg` | 16 CC0 stone/masonry material previews | candidate surface sources |
| `juegos_tumba_stage1_failed_4of10_contrast.jpg` | our stage 1 render (Joan: 4/10) | the anti-reference |
