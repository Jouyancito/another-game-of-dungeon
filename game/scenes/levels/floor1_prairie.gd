extends Node3D

## Floor 1 — Pradera Interior
## Mundo abierto 600×600m con borde orgánico, techo de caverna,
## diamante de luz, vegetación procedural y spawn escalado.

@export var world_seed: int = 12345

# ── Proc-lab parameterization (defaults preserve the curated demo map EXACTLY) ──
# The alpha demo (floor1_prairie.tscn) is ONE curated deterministic map. With
# proc_bounds = (600, 600) and all active_layers true, every value below resolves
# to the historical constants and the map renders byte-identical to before.
# The dev harness (proc_lab) overrides these to iterate small cells fast.

## Bounds del mundo procedural en metros. Default (600, 600) = mapa demo.
## proc_lab usa celdas chicas (~120x120) para iterar rápido.
## 2026-08-07: 600 -> 780 (área ×1.69). Joan, tras caminar el mapa: *"la pradera
## debería ser por lo menos un 50% más grande, para generar ese ambiente de
## exploración, sino veo lo que hay al otro lado del mapa altiro y zzz, se
## identifica muy rápido que hay un lugar de jefe o escenario alternativo"*.
## OJO: agrandar esto SOLO no cumple ese objetivo — ver la nota de frecuencia en
## _setup_terrain_noise() y P1_SWELL_AMP. El tamaño da la caminata; la
## oclusión da la exploración.
@export var proc_bounds: Vector2 = Vector2(780.0, 780.0)

## Capas activas. Permite generar solo lo que interesa al iterar.
## TODO true = pipeline completo (idéntico al demo).
@export var active_layers: Dictionary = {
	"ceiling": true,
	"crystals": true,
	"pillars": true,
	"border": true,
	"terrain": true,
	"pois": true,
	"vegetation": true,
	"grass": true,
	"player": true,
	"enemies": true,
	"hud": true,
}

## Multiplicador de densidad del tapiz de hierba. 1.0 = presupuesto nominal (≤120k blades a 600m).
## Reduce para iterar más rápido o en hardware débil.
## Default 1.0 = ~120k blades en el mapa completo (70m cull makes rendered count ~13k max).
@export var grass_density: float = 2.2

## Distancia de culling de la hierba en metros. Los MultiMeshInstance3D de hierba usan
## visibility_range_end = este valor con fade SELF para que desaparezcan suavemente.
@export var grass_cull_distance: float = 70.0

## Si true, omite el setup de UI compartida (pausa/inventario/etc).
## proc_lab lo desactiva: es un banco de pruebas visual, no una partida.
@export var skip_game_ui: bool = false

## Vacío = comportamiento normal. Con un tipo de POI ("camp", "ruins", etc.), proc_lab
## genera SOLO ese POI a escala real (600m, tamaño canon) y lo recentra al origen —
## ve el asset a su tamaño verdadero sin caminar el mapa completo. Ver generate().
@export var lab_poi_focus: String = ""

## ── Crystal glass material tweaks ────────────────────────────────────────────
## Alpha 0-1: 0 = invisible, 1 = opaque. ~0.65 = translucent gem look (Danmachi F18).
@export var crystal_alpha: float = 0.65
## Emission energy multiplier for crystal MultiMeshes. Lowered 2.0->1.2: at 2.0 the
## glow + env bloom blew the crystals to pure white and the per-color tint was lost.
## Wave1.5 audit: 1.2 keeps colored body visible while cores still exceed glow_hdr_threshold=0.85.
@export var crystal_emission_energy: float = 0.9

# ── Map dimensions ────────────────────────────────────────────────────────────
# MAP_SIZE conservado como const de referencia histórica (600x600 base de calibración).
# El código vivo usa proc_bounds; con default == MAP_SIZE no hay cambio de comportamiento.
const MAP_SIZE: Vector2 = Vector2(600.0, 600.0)
const MAP_CENTER: Vector3 = Vector3.ZERO

## Factor de escala respecto al mapa demo de 600m. 1.0 en el demo, <1 en proc_lab.
## Escala las constantes geométricas absolutas (borde, vía de cristales, POIs) para
## que la celda chica de proc_lab no quede con el borde o los cristales fuera de cuadro.
func _proc_scale() -> float:
	return proc_bounds.x / MAP_SIZE.x

# Border
const BORDER_RADIUS_BASE: float = 250.0
const BORDER_NOISE_AMP: float = 45.0
const BORDER_NOISE_FREQ: float = 4.0
const BORDER_WALL_HEIGHT: float = 32.0  # Task 1 (2026-07-20): 25->32 — extra margin above the taller/rugged mountain-slope terrain now leading up to it
const BORDER_WALL_SEGMENTS: int = 64
## Judgment Day fix (2026-07-21): min gap kept between a border wall segment's
## TOP and CEILING_HEIGHT. At high-ridge azimuthal sections the flat
## BORDER_WALL_HEIGHT addition on top of real terrain height could reach/exceed
## the roof plane — see the per-segment clamp in _build_organic_border().
const BORDER_WALL_CEILING_MARGIN: float = 4.0

# Ceiling — NO projeta sombras para evitar oscuridad invertida
# Task 3 (2026-07-20, Joan): 45->68 — taller ceiling so the light source reads as
# ambiguous/deep rather than "obviously one flat plane up there" (crystal_ceiling_
# lightning gap doc). Every CEILING_HEIGHT-relative system (crystal field, landmark
# pillars, biolum) scales up automatically with this constant.
const CEILING_HEIGHT: float = 68.0

# Crystal field — Task 3 (2026-07-20): "lightning bolt" branching distribution
# across MULTIPLE height bands (see _build_lightning_branch_points +
# CRYSTAL_BAND_RANGES) replaces the old single sine-curve path at one narrow band.
## Joan (2026-07-20): the crystals must read as "un cúmulo de cristales de
## diferentes tamaños y formas como techo, y de ahí sale la iluminación" — a
## sparse scatter of a few small shards does not sell that. Doubled the
## cluster count and raised light output since the key light is now gone and
## these are the prairie's ONLY light source.
const CRYSTAL_PATH_CLUSTERS: int = 70       # clusters a lo largo de las ramas
const CRYSTAL_SCATTER_WIDTH: float = 60.0    # ancho de dispersión lateral
const CRYSTAL_MIN_HEIGHT: float = 20.0       # altura mínima (banda más baja)
const CRYSTAL_MAX_HEIGHT: float = 66.0       # altura máxima (banda más alta, casi al techo)
## Distinct height bands a lightning-branch point can land in — index = branch
## `band` (its generation/fork depth). Overlap a little at the edges so clusters
## blend naturally instead of showing a hard seam between tiers.
const CRYSTAL_BAND_RANGES: Array[Vector2] = [
	Vector2(20.0, 32.0),
	Vector2(30.0, 45.0),
	Vector2(42.0, 56.0),
	Vector2(54.0, 66.0),
]
const CRYSTAL_LIGHT_RANGE: float = 22.0      # quick-win: 10→22 for visible colored ground pools (clamp raised below)
# 3.0->4.5 (2026-07-20): crystals now carry the WHOLE scene's illumination
# (key light removed) — the old value was tuned as a fill light alongside a
# directional sun, not as the sole light source.
const CRYSTAL_LIGHT_ENERGY: float = 4.5
const CRYSTAL_AMBIENT_ENERGY: float = 0.25   # legacy — ya no se usa (flood gigante eliminado; fill en WorldEnv)
## false = no floating mid-air shards (Joan round 3: confetti). The ceiling formations
## (_build_ceiling_crystals) and the ground clusters (_build_ground_crystals) replace them.
const CRYSTAL_FLOATING_FIELD: bool = false
## Pale blue-white palette shared by the vault, the hanging formations and the ground clusters.
const CRYSTAL_PALE: Array[Color] = [
	Color(0.50, 0.74, 1.0), Color(0.62, 0.82, 1.0), Color(0.42, 0.66, 0.97), Color(0.80, 0.92, 1.0),
]
const CRYSTAL_GROUND_CLUSTERS: int = 16
const CRYSTAL_MONARCH_COUNT: int = 3         # cristales gigantes "príncipe"
const CRYSTAL_LIGHTS_EVERY: int = 2          # 3->2: more real lights per cluster now that they're the only source
const CEILING_BIOLUM_PATCHES: int = 50       # parches bioluminiscentes en el techo
const CEILING_BIOLUM_COLOR: Color = Color(0.4, 0.7, 0.55)  # verde azulado orgánico

# Landmarks
const PILLAR_COUNT: int = 6
const PILLAR_RADIUS_MIN: float = 6.0
const PILLAR_RADIUS_MAX: float = 9.0

# Vegetation
const TREE_COUNT: int = 200
const ROCK_COUNT: int = 120
## Ground flora is placed as single-species masses (see _scatter_clumps). These
## count CLUMPS, not plants: at the 780 m map _area_count multiplies by 1.69, so
## ~372 masses of 5-11 plants each land on the field.
##
## Replaces TALL_GRASS_COUNT (80, of which the connective-tissue pass used 70% =
## 56 plants for the ENTIRE map — one every 4 400 m², against 192 718 carpet
## blades). That single number is most of why Joan's reference photos and the game
## do not look like the same kind of place.
const GROUND_CLUMP_COUNT: int = 220
## Metres. A mass has to be wide enough to read as a patch of colour from walking
## distance and tight enough not to dissolve back into scatter.
const GROUND_CLUMP_RADIUS: float = 3.2

# Enemies
const FIELD_ENEMY_COUNT: int = 35
const PATROL_ENEMY_COUNT: int = 8

# Terrain (heightmap)
## 2026-08-07: 96 -> 128. La resolución era FIJA mientras `proc_bounds` es @export, así
## que al pasar el mapa de 600 a 780 m el paso de grilla saltó de 6.25 a 8.125 m sin que
## nada avisara. La trinchera de entrada quedó más angosta que la celda que la describe y
## la interpolación metió tierra sin excavar DENTRO del corredor: el vano mide 6 m y el
## paso libre real eran 3 m, corridos hacia el norte. Joan quedó trabado saliendo
## ("se bloquea con suelo y me deja pegado", medido con el barrido de cápsula de
## scenes/dev/entrance_capture.gd).
##
## 128 sobre 780 m = 6.09 m por celda, apenas mejor que los 6.25 originales. Cuesta
## 16 641 vértices contra 9 409 (+77%) en un heightmap estático, y de paso le da
## definición a las colinas de 16 m que se subieron en el mismo commit.
##
## REGLA: esta constante y `proc_bounds` están acopladas. Si el mapa vuelve a cambiar de
## tamaño, recalcular para mantener el paso en ~6 m o la entrada se vuelve a tapar.
const TERRAIN_RESOLUTION: int = 128      # grid cells por lado (128*128 = 16384 verts)
## P1 relief (game/docs/p1_generacion.md §3, 2026-11-27). There is NO radial bowl: the terrain
## is rolling noise plus ONE general fall toward the oasis, which is the closed low point every
## river ends in. Heights are metres at the demo scale; the fall term grows with the map
## (distances do), the swell does not. Replaces the 2026-07-20 radial bowl + border mountain
## (BOWL_RISE / BOWL_LIP / MOUNTAIN_EXTRA / MOUNTAIN_JAG) on purpose: reality has no rim.
const P1_BASE_Y: float = 4.0            # lifts the oasis floor to ~+1 so the whole map is >= 0
const P1_SWELL_AMP: float = 7.0         # rolling relief, +-metres (3 noise octaves 160/70/30 m)
const P1_SLOPE: float = 0.07            # general fall toward the oasis, m per m
const P1_OASIS_DIP: float = 4.0         # the oasis basin, gaussian depth (3.0 -> 4.0, 2026-11-28: a real pond, not a puddle at a river junction)
const P1_OASIS_DIP_R: float = 32.0      # 25 -> 32: shoreline ~16 m out
const P1_OASIS_WATER_LIFT: float = 2.0  # the sheet rides this far above the un-carved basin floor
const P1_OASIS_CALM_R: Vector2 = Vector2(10.0, 60.0)  # swell fades out near the oasis (a still pond)
const P1_FALL_MAX_DIST_BASE: float = 410.0  # farthest wall point from the oasis, demo scale
const FLAT_RADIUS_BASE: float = 0.0      # the centre is no longer a spawn bowl (entrance moved); kept so the scatter guards read 0
## Round-A #2 dirt/rock outcrop bump — threshold + max added metres (unscaled).
const TERRAIN_OUTCROP_THRESHOLD: float = 0.7    # top ~15% of noise values trigger an outcrop
const TERRAIN_OUTCROP_MAX_ADD: float   = 2.5    # max added metres; ~1.5m/6m slope ≈ 14° — climbable
## No outcrop bump this close to the oasis: the basin must stay a clean bowl for the water.
const P1_OUTCROP_MIN_OASIS_DIST: float = 40.0

## Theoretical ceiling of _compute_height_at() at _scale=1.0, the sum of every additive term's
## maximum. DERIVED, not a magic number: the colour ramp cannot drift from the generator.
## The fall term re-scales per map in generate() as _terrain_color_max_height.
const TERRAIN_COLOR_MAX_HEIGHT: float = (
	P1_BASE_Y + P1_SWELL_AMP + P1_SLOPE * P1_FALL_MAX_DIST_BASE + TERRAIN_OUTCROP_MAX_ADD
)

# ── Round-B: Streams ──────────────────────────────────────────────────────────
# 2-4 stream channels (P1 rivers, see _build_stream_polylines), deterministic from world_seed (no _rng).
# Each stream is a polyline of control points (Vector2 xz); the channel is
# a smoothstep-sided trench STREAM_DEPTH deep, STREAM_HALF_WIDTH either side.
# SPAWN BOWL SACRED: carve is clamped to dist_center > FLAT_RADIUS_BASE * _scale + STREAM_HALF_WIDTH.
## Every P1 river is wet (they all end in the oasis); the old dry watercourse (index 2) is gone.
const DRY_STREAM_INDEX: int = -1
const STREAM_HALF_WIDTH: float = 4.0    # metres either side of centreline (8m channel > 6.25m grid step → carve reliably lands on vertices)
# 1.3 m + flat inner floor: 0.8 m spread over a full-width smoothstep dish was
# invisible at eye level — the channel read as a grass hollow, not a cut
# (Joan, 2026-08-31: "quiero que se vea el hueco en la malla de la pradera").
# The flat inner STREAM_FLOOR_FRAC keeps the bed walkable; the interpolated
# wall slope on the 6.25 m grid stays well under the CharacterBody3D limit.
const STREAM_DEPTH: float = 1.3         # trench floor below rim on level ground
# Cross-section shape. A channel must be CONCAVE — a flat floor has no lowest
# line, so nothing makes the water pick one path and it would wander off the
# bed (Joan, 2026-08-31: "una U debería ser, no plano, si no el agua se iría a
# otro lado"). Round 8 flattened the floor to widen the sheet and broke exactly
# that. A parabola gives both: it holds a wide sheet AND every point of it
# drains toward the centre.
#   depth factor = (1 - t^BOWL_POWER) + a central thalweg notch
const STREAM_BOWL_POWER: float = 2.2
# The low-flow groove inside the broad U — the line the water keeps to when it
# runs thin. Fraction of the trench depth, tapering out by NOTCH_WIDTH.
const STREAM_THALWEG_NOTCH: float = 0.16
const STREAM_THALWEG_NOTCH_WIDTH: float = 0.30
const STREAM_SEGMENTS: int = 5          # control points per stream (interpolated)
# Minimum fall of the graded bed, metres per metre. Real lowland streams run
# 0.5-2%; 0.8% is a visible flow without cutting a canyon on flat ground.
const STREAM_MIN_GRADE: float = 0.008
# Water depth over the GRADED bed. Pools are scour below the grade, so this is
# the shallow-riffle depth, not the average.
# 0.78: with the U in place, 0.45 filled only the bottom half of the trough and
# the exposed gravel bar dominated the channel from the air. Channel width is
# set by discharge — ours was a bankfull trough carrying a trickle. Freeboard to
# the rim stays ~0.8 m, so it never spills onto the grass.
const STREAM_WATER_FILL: float = 0.78
# Extra scour below the grade at pool centres — where the bed dips, the level
# surface stays put and the water simply gets deeper.
const STREAM_POOL_SCOUR: float = 0.62

# ── Colors ────────────────────────────────────────────────────────────────────
# D2-ACT-1 HYBRID palette: dominant dark-grounded, cool cavern fill, warm key.
# Procedural greens/browns desaturated ~28% vs Wave1 — Kimetsu rule: biome is quiet,
# skills and crystals are the saturated pixels. Crystals remain as jewel accents only.
const COLOR_FLOOR: Color       = Color(0.286, 0.406, 0.220)  # olive-green, -28% sat
const COLOR_CANOPY: Color      = Color(0.214, 0.302, 0.176)  # cavern leaf, -28% sat
const COLOR_CANOPY_DARK: Color = Color(0.165, 0.240, 0.131)  # dark understory, -27% sat
const COLOR_TALL_GRASS: Color  = Color(0.173, 0.252, 0.118)  # dim grass, -27% sat
const COLOR_ROCK: Color        = Color(0.502, 0.502, 0.502)  # neutral rock (keep)
const COLOR_ROCK_DARK: Color   = Color(0.380, 0.380, 0.380)  # dark rock (keep)
const COLOR_RUIN: Color        = Color(0.627, 0.627, 0.627)  # ruin stone (keep)
const COLOR_BOSS_WALL: Color   = Color(0.314, 0.314, 0.314)  # boss arena (keep)
const COLOR_PATH: Color        = Color(0.362, 0.253, 0.172)  # dirt path, -25% sat
const COLOR_BORDER: Color      = Color(0.345, 0.290, 0.235)  # cave stone (already muted)
const COLOR_CEILING: Color     = Color(0.250, 0.220, 0.200)  # ceiling rock (keep)
# JEWEL ACCENTS — crystals are the ONLY saturated pixels on floor 1.
# ~1/3 warm amber (echoes the warm key), ~1/3 cold cyan, ~1/3 violet.
const COLOR_CRYSTAL_WARM: Color = Color(1.0, 0.82, 0.45)   # cuarzo ámbar cálido (contrasta con cyan)
const COLOR_CRYSTAL_COOL: Color = Color(0.37, 0.85, 1.0)   # cyan frío #5FD8FF
const COLOR_CRYSTAL_ROSE: Color = Color(0.69, 0.44, 1.0)   # violeta #B06FFF
const COLOR_PILLAR: Color      = Color(0.400, 0.380, 0.340)  # stone pillar (already muted)
const COLOR_WATER: Color       = Color(0.2, 0.4, 0.6, 0.6)
const COLOR_ALTAR: Color       = Color(0.635, 0.603, 0.548)  # stone altar, -25% sat
const COLOR_TIMBER: Color      = Color(0.318, 0.216, 0.129)  # pit prop, rough-sawn
const COLOR_TIMBER_DARK: Color = Color(0.224, 0.149, 0.090)  # lagging planks, in shadow
const COLOR_GIANT_TRUNK: Color = Color(0.270, 0.210, 0.155)  # old bark, -26% sat
const COLOR_GIANT_CANOPY: Color = Color(0.172, 0.262, 0.136)  # dense canopy, -27% sat

# ── Monarcas: spotlight con sombra dinámica (solo los 3 cristales grandes) ───────
@export var monarch_shadows: bool = false      # true = sombra dinámica (perf red-line; off by default)
@export var monarch_light_energy: float = 2.6  # 1.5->2.6 (2026-07-20): monarchs are the "sun" now that the key light is gone
@export var monarch_spot_angle: float = 52.0

# ── Scene references ──────────────────────────────────────────────────────────
var SCENE_PLAYER: PackedScene
const SCENE_ENEMY_BASIC: PackedScene = preload("res://scenes/enemy/enemy_basic.tscn")
const SCENE_SLIME: PackedScene       = preload("res://scenes/enemy/slime.tscn")
const SCENE_BIRD: PackedScene        = preload("res://scenes/enemy/bird.tscn")
const SCENE_HUD: PackedScene         = preload("res://scenes/hud/hud.tscn")

# Nuevos enemigos — load() en vez de preload() para debugging
var SCENE_RAT: PackedScene
var SCENE_SNAKE: PackedScene
var SCENE_FOX: PackedScene
var SCENE_WOLF: PackedScene
var SCENE_BANDIT_MELEE: PackedScene
var SCENE_BANDIT_ARCHER: PackedScene
var SCENE_GOLEM: PackedScene
var SCENE_SCORPION: PackedScene
var SCENE_HAWK: PackedScene
var SCENE_GOAT: PackedScene
var SCENE_WASP: PackedScene
var SCENE_FROG: PackedScene
var SCENE_JABALI: PackedScene
var SCENE_SPIDER: PackedScene
var SCENE_BANDIT_LEADER: PackedScene
var SCENE_TURTLE: PackedScene

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _border_noise_offsets: Array[float] = []

# Terrain state
## P1 layout of this seed (POISystem.landmarks() + the biome landmarks placed by
## _place_biome_landmarks()): Vector2 (x, z) under king / entry / oasis / golem / bear /
## bandits, plus ak / ae angles. The single source for relief, rivers, POIs and enemies.
var _p1: Dictionary = {}
## Rolling-relief octaves (160 / 70 / 30 m) and forest-patch octaves (90 / 40 m).
var _relief_noises: Array[FastNoiseLite] = []
var _forest_noises: Array[FastNoiseLite] = []
## The king's building sits on a level plateau at this height (set before the carve).
var _king_floor_y: float = 0.0
var _king_plateau_valid: bool = false
## Dedicated noise for terrain color variation — color patch frequencies are independent of _scale and always match the documented
## sizes: ~40m large patches (sample * 0.025) and ~8m fine grain (sample * 0.125).
var _color_noise: FastNoiseLite
## Dedicated noise for dirt/rock outcrops (Feature Round-A #2).
## Frequency 0.05 is scale-independent (sampled in world coords, not divided by _scale).
## Cells where this > OUTCROP_THRESHOLD AND dist_center > flat_radius get a height bump.
var _outcrop_noise: FastNoiseLite
## Round-B: micro-jitter for stream centrelines. Low frequency so curves are gentle,
## not jagged. Seeded from world_seed+71 to stay independent of all other noise layers.
var _stream_jitter_noise: FastNoiseLite

## Width/depth modulation along the run (Joan 2026-08-31: "los anchos varían
## mucho, varios niveles de profundidad randoms" — a constant half-width and
## depth read as a PERFECT CORRIDOR, not a river). Sampled at the query point
## so every consumer (carve, color, beds, ribbons, banks, rocks) agrees.
var _stream_width_noise: FastNoiseLite
var _stream_depth_noise: FastNoiseLite

## Convex shapes for climbable kit rocks, cached per kit-mesh index.
var _kit_convex_cache: Dictionary = {}

## GRADED BED PROFILE — the thalweg (2026-08-31). One PackedFloat32Array per
## stream, parallel to its polyline: the elevation the channel FLOOR is cut to
## at each control point. Hydrology, not decoration:
##   · a water surface is LEVEL across the channel and MONOTONICALLY DESCENDING
##     downstream — it never climbs, and it does not copy the terrain's bumps;
##   · a river GRADES its own bed: where the ground resists it cuts deeper,
##     it does not drape over the relief.
## The old code did `water = terrain(x,z) + k·depth` per vertex, so the surface
## rippled with every bump and dived under the gravel — the disconnected teal
## patches Joan photographed. Now the profile is built once (smoothed, forced
## to fall at MIN_GRADE) and everything reads FROM it: the carve cuts down to
## it, the water sits a fixed fill above it, pools are scour BELOW it.
var _stream_bed_profile: Array = []
## Precomputed stream polylines (xz pairs). Built once by _build_stream_polylines()
## which is called from _setup_terrain_noise(). Each stream is an Array[Vector2].
var _stream_polylines: Array = []
var _terrain_heights: PackedFloat32Array
var _terrain_stride: int = 0  # TERRAIN_RESOLUTION + 1

# Scaled geometry (resueltos en generate() a partir de proc_bounds).
# En el demo (scale 1.0) coinciden con las constantes históricas.
var _scale: float = 1.0
var _border_radius_base: float = BORDER_RADIUS_BASE
## Color-ramp normalisation ceiling for THIS map's _scale — bowl/mountain terms
## scale with _scale (same as _compute_height_at), noise/swell/outcrop don't.
## Recomputed in generate(); defaults to the _scale=1.0 value (TERRAIN_COLOR_MAX_HEIGHT)
## so any code reading it before generate() runs still gets a sane number.
var _terrain_color_max_height: float = TERRAIN_COLOR_MAX_HEIGHT

# Snapshot de hijos pre-generación: lo que NO está acá se considera generado
# y se libera en regenerate() para un reseed limpio.
var _baseline_children: Array[Node] = []

## Round-A #1: Material memo cache for _make_cave_material.
## Keyed by Color so repeated calls with the same color share one StandardMaterial3D
## (and therefore one NoiseTexture2D pair) instead of allocating a new one per CSG node.
## Reset in regenerate() to avoid holding stale materials across reseeds.
var _cave_mat_cache: Dictionary = {}
var _timber_mat_cache: Dictionary = {}

## Task 3 (2026-07-20): the single CrystalCeiling instance for this floor — either
## the one declared in floor1_prairie.tscn (the real 600m demo map) or one
## instantiated on demand (proc_lab's bare Floor1Prairie root has no pre-declared
## child nodes). Set once per generate() call by _get_or_build_crystal_ceiling().
var _crystal_ceiling: CrystalCeiling = null

# ── Ready ─────────────────────────────────────────────────────────────────────

func _ready() -> void:
	add_to_group("p1_water")   # water_depth_at() provider for the player / mobs
	# --finish=N picks the stone/timber finish level (see ENTRANCE_FINISH). Read here
	# as well as in the capture harness so the ramp can be walked in the real game,
	# not only shot from fixed cameras — a still hides what a step through the doorway
	# shows. The harness sets the static directly and this parse is then a no-op.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--finish="):
			ENTRANCE_FINISH = clampi(int(a.split("=", true, 1)[1]), 0, 3)
		elif a.begins_with("--rocksat="):
			ROCK_SAT = clampi(int(a.split("=", true, 1)[1]), 0, ROCK_SAT_STEPS.size() - 1)
		elif a.begins_with("--seed="):
			# Dev: open a given world seed straight from the command line (playtests).
			GameManager.world_seed = maxi(int(a.split("=", true, 1)[1]), 0)

	# Cargar escenas de enemigos nuevos
	SCENE_RAT = load("res://scenes/enemy/rat.tscn")
	SCENE_SNAKE = load("res://scenes/enemy/snake.tscn")
	SCENE_FOX = load("res://scenes/enemy/fox.tscn")
	SCENE_WOLF = load("res://scenes/enemy/wolf.tscn")
	SCENE_BANDIT_MELEE = load("res://scenes/enemy/bandit_melee.tscn")
	SCENE_BANDIT_ARCHER = load("res://scenes/enemy/bandit_archer.tscn")
	SCENE_GOLEM = load("res://scenes/enemy/golem.tscn")
	SCENE_SCORPION = load("res://scenes/enemy/scorpion.tscn")
	SCENE_HAWK = load("res://scenes/enemy/hawk.tscn")
	SCENE_GOAT = load("res://scenes/enemy/goat.tscn")
	SCENE_WASP = load("res://scenes/enemy/wasp.tscn")
	SCENE_FROG = load("res://scenes/enemy/frog.tscn")
	SCENE_JABALI = load("res://scenes/enemy/jabali.tscn")
	SCENE_SPIDER = load("res://scenes/enemy/spider.tscn")
	SCENE_BANDIT_LEADER = load("res://scenes/enemy/bandit_leader.tscn")
	SCENE_TURTLE = load("res://scenes/enemy/turtle.tscn")

	var class_path: String = GameManager.selected_class_scene
	if not ResourceLoader.exists(class_path):
		class_path = "res://scenes/player/player.tscn"
	SCENE_PLAYER = load(class_path)

	# Snapshot de los hijos declarados en el .tscn (techo de cristal, fauna ambiental,
	# vegetación curada, props). Todo lo que generate() agregue queda FUERA de este set
	# y por tanto se puede liberar limpio en regenerate() sin tocar la escena base.
	_baseline_children = get_children()

	# Seed del mundo elegido en el world select (modelo Valheim). Si no hay mundo
	# activo (world_seed < 0), se conserva el world_seed por defecto del .tscn.
	if GameManager.world_seed >= 0:
		world_seed = GameManager.world_seed

	generate()


## Pipeline de generación completo. Idempotente: regenerate() lo re-invoca tras limpiar.
## Cada fase está protegida por active_layers para que proc_lab itere subconjuntos.
## Per-step wall-clock of generate() in ms, filled by _lap(). Read by dev perf benches.
var gen_timings: Array = []
var _lap_t0: int = 0


func _lap(step: String) -> void:
	var now: int = Time.get_ticks_usec()
	gen_timings.append([step, (now - _lap_t0) / 1000.0])
	_lap_t0 = now


func generate() -> void:
	gen_timings.clear()
	_water_depth_cache.clear()
	_lap_t0 = Time.get_ticks_usec()
	_rng.seed = world_seed
	_scale = _proc_scale()
	_border_radius_base = BORDER_RADIUS_BASE * _scale
	# Color-ramp ceiling for _height_to_color: same additive terms as _compute_height_at; the
	# fall toward the oasis grows with the map (distances do), swell/outcrop do not.
	_terrain_color_max_height = (
		P1_BASE_Y + P1_SWELL_AMP + P1_SLOPE * P1_FALL_MAX_DIST_BASE * _scale + TERRAIN_OUTCROP_MAX_ADD
	)
	_precalculate_border()
	_p1 = POISystem.landmarks(world_seed, proc_bounds, _wall_radius_at)
	_setup_terrain_noise()
	_lap("setup_noise")

	# 1. Atmósfera — CrystalCeiling ahora es el dueño único del techo: geometría del
	# techo de roca + AMBAS luces ambientales (sus propias CeilingLight/FocusLight,
	# más el ex CavernKeyLight fusionado adentro) — Task 3 (2026-07-20) reconciliación
	# de los 4 sistemas antes independientes descritos en _prairie_environment_rework.md
	# §4. Reemplaza los antiguos _build_ceiling()/_build_key_light() duplicados.
	_crystal_ceiling = _get_or_build_crystal_ceiling()
	_crystal_ceiling.size = Vector2(proc_bounds.x, proc_bounds.y)
	# CEILING_HEIGHT is intentionally NOT scaled by _scale — it never was (the old
	# _build_ceiling() used it unscaled too), so proc_lab's small cells keep the same
	# absolute roof height as the full 600m map instead of squashing it down to a
	# few metres.
	_crystal_ceiling.height = CEILING_HEIGHT
	_crystal_ceiling.build_rock_roof = active_layers.get("ceiling", true)
	# DAYLIGHT canon (2026-07-27, Joan): the prairie is a REAL open biome inside
	# the tower (DanMachi 18F model) — full daylight applies. This supersedes the
	# 2026-07-20 "crystals replace the sun" cavern-night model: the sun key light
	# is back ON with hard shadows (Valheim fidelity: dramatic directional light),
	# and the crystal monarchs downgrade from sole light source to accents.
	_crystal_ceiling.build_key_light = true
	# Caverna-DIA retune (2026-08-27): 1.25 still read as dusk against Joan's
	# daylight prairie photos — full-day key with the sky ambient at ~2:1, and
	# the ceiling plane switches to the luminous day-sky mode (the dark rock
	# roof overhead was capping the histogram at p95 0.60 vs the photos' 0.90).
	_crystal_ceiling.key_light_energy = 1.9
	_crystal_ceiling.key_light_shadow = true
	_crystal_ceiling.daylight_sky = true
	# Judgment Day fix (2026-07-21): the rock roof (build_rock_roof above) is now
	# the ceiling's real visible geometry — the legacy tinted PlaneMesh is
	# redundant and z-fights it. floor1_prairie.tscn's pre-declared CrystalCeiling
	# already sets show_ceiling_plane=false statically, but _get_or_build_crystal_
	# ceiling() also instantiates a FRESH CrystalCeiling for proc_lab (bare root,
	# no pre-declared child) that keeps the export's `true` default — set it here
	# so both paths agree.
	_crystal_ceiling.show_ceiling_plane = false
	_lap("ceiling_setup")
	if active_layers.get("crystals", true):
		_build_crystal_field()
		_lap("crystal_field")
		_build_ceiling_crystals()
		_build_ground_crystals()
		_lap("ceiling_crystals")
	if active_layers.get("pillars", true):
		_build_landmark_pillars()
		_lap("pillars")

	# 2. Borde orgánico
	if active_layers.get("border", true):
		_build_organic_border()
		_lap("border")

	# 2.5. Terreno con relieve — siempre se genera (todo lo demás lee su altura).
	if active_layers.get("terrain", true):
		_generate_terrain_mesh()
		_hide_flat_ground()
		_lift_ambient_fauna()
		_lap("terrain")

	# 2.6. Round-B: Stream water ribbons + dry-channel pebble scatter.
	# Placed after terrain so get_terrain_height is valid; before POIs so the
	# channels read as existing waterways the POIs are situated around.
	if active_layers.get("terrain", true):
		_build_stream_beds()
		# Bank profiles (tanda 3): the 6.25 m terrain grid cannot express a
		# bank cross-section, so banks are dedicated geometry over the carve.
		_build_stream_bank_profiles()
		_cull_buried_bank_nodes()
		_build_stream_ribbons()
		_build_waterfalls()
		# Fix 2: Riparian bank scatter — wet-edge environment just outside stream channel.
		# Gated on vegetation layer so it toggles with the rest of scatter.
		if active_layers.get("vegetation", true):
			_scatter_stream_banks()
			# river_pack wiring (2026-07-27, _references/prairie_rivers/_synthesis.md):
			# _scatter_stream_banks() above only populates the bank OUTSIDE the channel.
			# These two passes fill the gap the synthesis called out - rocks INSIDE the
			# wet/dry channel bed, and reeds rooted right at the waterline.
			_scatter_stream_channel_rocks()
			_scatter_stream_reeds()
			# 2026-08-31 (Joan: no trees near the river) — riparian trees: real
			# rivers concentrate the biome's trees at the water line, tanda-3
			# refs (_references/prairie_rivers) call it "life at the bank".
			_scatter_stream_trees()
		_lap("streams")

	# 3. POIs — ajustar al terreno antes de construir
	var pois: Array = []
	if active_layers.get("pois", true):
		var poi_system: POISystem = POISystem.new()
		if lab_poi_focus != "":
			# proc_lab mode: POISystem's sizes/margins/BOSS_MIN_DISTANCE are absolute
			# metres tuned for the 600m map and do NOT scale with proc_bounds (unlike
			# terrain height, fixed above). Feeding it a shrunk map_size breaks anchor
			# POIs (boss is 80x80m with a 350m min-distance rule — inside a 120m cell
			# it overflows the map itself). So: generate at TRUE 600m scale (real POI
			# size/position, matches the actual game 1:1), keep only the requested
			# type, and recenter it to local origin so it lands inside the small
			# terrain cell without the player having to walk to find it.
			var raw_pois: Array = poi_system.generate_pois(world_seed, Vector2(600.0, 600.0), Callable())
			for poi in raw_pois:
				var p: POISystem.POI = poi as POISystem.POI
				if p.type == lab_poi_focus:
					p.position = Vector3.ZERO
					pois = [p]
					break
			if pois.is_empty():
				push_warning("[floor1_lab] lab_poi_focus='%s' no salió con seed=%d — reseed (R)" % [lab_poi_focus, world_seed])
		else:
			pois = poi_system.generate_pois(world_seed, proc_bounds, _is_inside_border, _wall_radius_at, _landmark_pois())
		for poi in pois:
			var p: POISystem.POI = poi as POISystem.POI
			# La entrada se corrió al vértice de grilla más cercano antes de tallar el
			# terreno. El POI tiene que seguir ese ajuste o la sala de piedra se
			# construye a metros del hueco que se excavó para ella.
			if p.is_entrance and _entrance_anchor_valid:
				p.position.x = _entrance_anchor.x
				p.position.z = _entrance_anchor.z
			p.position.y = get_terrain_height(p.position.x, p.position.z)
			match p.type:
				"entrance":   _build_entrance(p)
				"ruins":      _build_ruins(p)
				"boss":       _build_boss_arena(p)
				"camp":       _build_camp(p)
				"giant_tree": _build_giant_tree(p)
				"altar":      _build_altar(p)
				"well":       _build_well(p)
				"pond":       _build_pond(p)
		_lap("pois")

	# 4. Vegetación
	if active_layers.get("vegetation", true):
		_generate_vegetation(pois)
		_lap("vegetation")

	# 4.5. Tapiz de hierba densa — MultiMeshInstance3D chunkeado (S3 perf red-line #3)
	if active_layers.get("grass", true):
		_build_grass_carpet()
		_lap("grass")

	# 4.55. Far tree LOD: impostors for every placed tree, so the distance has trees
	# (real trees cull at ~120 m and used to pop in only when approached).
	_build_far_trees()
	_lap("far_trees_sync_part")

	# 4.6. Ground detail scatter — sparse pebbles + small rocks + clover clumps.
	# No colliders, low count, RNG-wrapped so enemy placement stays deterministic.
	if active_layers.get("vegetation", true):
		_scatter_ground_detail(pois)
		_lap("ground_detail")

	# 5. Jugador — ajustar a la altura del terreno
	var entrance_pos: Vector3 = _find_entrance_pos(pois)
	# Defensive: a procedural entrance can land out of bounds (or terrain may be
	# absent), which spawns the player into the void. Never trust it blindly — fall
	# back to the always-safe, flattened map center so a new world is always playable.
	if _terrain_heights.is_empty() or not _is_inside_border(entrance_pos):
		entrance_pos = MAP_CENTER
	entrance_pos.y = get_terrain_height(entrance_pos.x, entrance_pos.z)
	if active_layers.get("player", true):
		var player: CharacterBody3D = SCENE_PLAYER.instantiate() as CharacterBody3D
		add_child(player)
		# Dentro de la antesala, no sobre ella: la superficie en el ancla es ahora el
		# TECHO de la sala, así que el spawn de superficie de antes dejaba al jugador
		# parado sobre el techo o embutido en la tierra. Se lo pone frente al portal,
		# mirando hacia el vano del este, para que salga caminando hacia la pradera.
		var spawned_at_entrance: bool = is_equal_approx(entrance_pos.x, _entrance_anchor.x) \
			and is_equal_approx(entrance_pos.z, _entrance_anchor.z)
		if spawned_at_entrance:
			player.global_position = Vector3(
				entrance_pos.x - ENTRANCE_HALL_LEN * 0.5 + 3.0,
				_entrance_floor_y + 1.0,
				entrance_pos.z)
			player.rotation.y = -PI * 0.5   # mirando al este, hacia la salida
		else:
			# Fallback del centro del mapa (entrada fuera de borde): sin sala, superficie.
			player.global_position = entrance_pos + Vector3(0, 2.0, 0)

		# 7. HUD — depende del player
		if active_layers.get("hud", true):
			var hud: CanvasLayer = SCENE_HUD.instantiate() as CanvasLayer
			add_child(hud)
			if hud.has_method("connect_to_player"):
				hud.connect_to_player(player)

	# 6. Enemigos
	if active_layers.get("enemies", true):
		_spawn_poi_enemies(pois)
		_spawn_field_enemies(pois, entrance_pos)
		_lap("enemies")

	# 6.4. Ground mobs never start in deep water (slimes sat at the bottom of the oasis/rivers).
	_relocate_submerged_spawns()

	# 6.5. Ajustar todos los enemigos y vegetación al terreno
	_snap_all_to_terrain()
	_start_enemy_sleep_tick()
	if lab_poi_focus == "" and not skip_game_ui:
		_warm_runtime_fx.call_deferred()

	# 8 + 9. UI compartida — starter items + pausa/inventario/diario.
	# proc_lab la omite: es banco de pruebas visual, no una partida.
	if not skip_game_ui:
		GameUISetup.grant_starter_items(GameManager.selected_class_scene)
		# Va DESPUÉS del player y starter items porque inventory_ui usa GameManager.player_inventory
		GameUISetup.setup_ui(self)
	_lap("ui_end")


## Round 3 hitch fix (Joan: "a veces se laggea"): ~170 mobs ran full AI + move_and_slide every physics
## tick wherever they stood; with them frozen the p1_hitch_probe drops from 14 frames over 25 ms to 1.
## Far, undisturbed mobs now sleep (process disabled) and wake when a player comes within range.
## Sliced over ENEMY_SLEEP_SLICES ticks so the pass itself never spikes. Mobs that are provoked,
## dead, or bosses stay awake (every mob keeps the player as `target` from spawn, so target is no signal).
const ENEMY_SLEEP_DIST: float = 90.0
const ENEMY_WAKE_DIST: float = 72.0
const ENEMY_SLEEP_SLICES: int = 4
var _enemy_sleep_slice: int = 0


func _start_enemy_sleep_tick() -> void:
	if lab_poi_focus != "" or get_node_or_null("EnemySleepTimer") != null:
		return
	var tm := Timer.new()
	tm.name = "EnemySleepTimer"
	tm.wait_time = 0.15
	tm.timeout.connect(_enemy_sleep_tick)
	add_child(tm)
	tm.start()


func _enemy_sleep_tick() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	_enemy_sleep_slice = (_enemy_sleep_slice + 1) % ENEMY_SLEEP_SLICES
	var sleep_sq: float = ENEMY_SLEEP_DIST * ENEMY_SLEEP_DIST
	var wake_sq: float = ENEMY_WAKE_DIST * ENEMY_WAKE_DIST
	for i in range(_enemy_sleep_slice, enemies.size(), ENEMY_SLEEP_SLICES):
		var e := enemies[i] as Node3D
		if e == null or not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var best: float = INF
		for p in players:
			var pn := p as Node3D
			if pn != null:
				best = minf(best, e.global_position.distance_squared_to(pn.global_position))
		var asleep: bool = e.process_mode == Node.PROCESS_MODE_DISABLED
		if asleep:
			if best < wake_sq:
				e.process_mode = Node.PROCESS_MODE_INHERIT
		elif best > sleep_sq and e.get("is_provoked") != true and not e.is_in_group("bosses"):
			e.process_mode = Node.PROCESS_MODE_DISABLED


## Round 3 hitch fix: the first hit / first drop of a session paid for font-glyph rasterisation (the
## damage-number Label3D), the ground-item label + aura light and first draw of their materials in the
## middle of a fight (90-100 ms frame in p1_hitch_probe --combat). Draw one of each, tiny, a few metres
## in front of the player for a few frames right after the level is up, then free them.
func _warm_runtime_fx() -> void:
	await get_tree().create_timer(0.6).timeout
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or not is_inside_tree():
		return
	var root := Node3D.new()
	root.name = "FxWarmup"
	add_child(root)
	var fwd: Vector3 = -player.global_basis.z
	root.global_position = player.global_position + fwd * 4.0 + Vector3.UP * 1.2
	root.scale = Vector3.ONE * 0.05
	var fdn_scene := load("res://scenes/fx/floating_damage_number.tscn") as PackedScene
	if fdn_scene != null:
		var fdn := fdn_scene.instantiate()
		root.add_child(fdn)
		if fdn.has_method("setup"):
			fdn.call("setup", 1234567890, true, "fire")
	var item_ids: Array = ItemDatabase._items.keys() if ItemDatabase != null else []
	if not item_ids.is_empty():
		var gi := (load("res://scenes/loot/ground_item.tscn") as PackedScene).instantiate() as GroundItem
		gi.setup(String(item_ids[0]), 1)
		root.add_child(gi)
	for _i in range(4):
		await get_tree().process_frame
	root.queue_free()


## The bandit landmark as a camp POI (VillageBuilder dresses it, the POI table fills it).
func _landmark_pois() -> Array:
	var out: Array = []
	if _p1.get("bandits") != null:
		var def: Dictionary = POISystem.POI_CATALOG["camp"]
		var camp := POISystem.POI.new("camp", def["size"] as Vector2, Vector3(_p1["bandits"].x, 0.0, _p1["bandits"].y))
		camp.enemy_count = def["enemy_count"]
		out.append(camp)
	return out


## Limpia los nodos generados (todo lo que no estaba en el .tscn) y regenera con
## una nueva semilla. Usado por proc_lab (hotkey R) para ver variaciones en segundos.
func regenerate(new_seed: int = -1) -> void:
	if new_seed >= 0:
		world_seed = new_seed
	# Liberar SOLO los hijos generados; preservar los declarados en el .tscn.
	for child in get_children():
		if child in _baseline_children:
			continue
		child.queue_free()
	# Reset de acumuladores de cristales (se rellenan de cero en cada generate).
	_crystal_warm_transforms.clear()
	_crystal_cool_transforms.clear()
	_crystal_rose_transforms.clear()
	# Reset tree positions (refilled during _generate_vegetation for understory fungi).
	_tree_positions.clear()
	_far_trees.clear()
	# Reset cave material cache — new generation allocates fresh materials.
	_cave_mat_cache.clear()
	_timber_mat_cache.clear()
	# Reset stream polylines — rebuilt by _setup_terrain_noise() → _build_stream_polylines().
	# The graded profile MUST clear with them, or a regenerate carves the new
	# channels down to the old world's bed elevations.
	_stream_polylines.clear()
	_sd_ready = false
	_stream_bed_profile.clear()
	# queue_free es diferido: esperar un frame para que el árbol quede limpio
	# antes de re-poblar (evita nombres duplicados y dobles colisiones).
	await get_tree().process_frame
	generate()

# ── Border system ─────────────────────────────────────────────────────────────

func _precalculate_border() -> void:
	_border_noise_offsets.clear()
	for i in range(360):
		var angle_rad: float = deg_to_rad(float(i))
		var noise_val: float = (
			sin(angle_rad * BORDER_NOISE_FREQ) * 0.5 +
			sin(angle_rad * BORDER_NOISE_FREQ * 2.3 + 1.7) * 0.3 +
			sin(angle_rad * BORDER_NOISE_FREQ * 0.7 + 3.1) * 0.2
		)
		# La amplitud del ruido también escala con el mundo; en demo (_scale 1.0) idéntico.
		_border_noise_offsets.append(noise_val * BORDER_NOISE_AMP * _scale)

func _get_border_radius_at_angle(angle_deg: float) -> float:
	var idx: int = wrapi(int(angle_deg), 0, 360)
	var idx_next: int = wrapi(idx + 1, 0, 360)
	var frac: float = angle_deg - floor(angle_deg)
	var noise: float = lerp(_border_noise_offsets[idx], _border_noise_offsets[idx_next], frac)
	return _border_radius_base + noise

func _is_inside_border(pos: Variant) -> bool:
	var world_pos: Vector3
	if pos is Vector3:
		world_pos = pos
	else:
		return false
	var dx: float = world_pos.x - MAP_CENTER.x
	var dz: float = world_pos.z - MAP_CENTER.z
	var dist: float = sqrt(dx * dx + dz * dz)
	var angle_deg: float = rad_to_deg(atan2(dz, dx))
	if angle_deg < 0:
		angle_deg += 360.0
	return dist < _get_border_radius_at_angle(angle_deg) - 10.0

# ── Terrain (heightmap con relieve) ──────────────────────────────────────────

## Golem, bear and bandits (p1_generacion.md §2): each needs its biome, all keep MIN_POI_GAP from
## the others, and the trio is re-rolled until the layout is balanced (POISystem.balanced) with 2+
## landmarks off the entrance -> king axis. Same rules as the oracle (tools/p1_plano/p1_semillas.py).
## Runs once the rivers exist (bandits need water) and the forest noise is built.
const GOLEM_CLEAR: float = 30.0
const BEAR_FROM_ENTRY: float = 200.0
const BANDIT_RIVER: float = 40.0
func _place_biome_landmarks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 9173
	var base: Array[Vector2] = [_p1["king"], _p1["entry"], _p1["oasis"]]
	var placed: Array[Vector2] = []
	var free := func(p: Vector2) -> bool:
		for q in placed:
			if p.distance_to(q) < POISystem.MIN_POI_GAP:
				return false
		return true
	var pick := func(test: Callable) -> Variant:
		for _t in range(4000):
			var a: float = rng.randf_range(0.0, TAU)
			var p: Vector2 = Vector2(cos(a), sin(a)) * _border_radius_base * 0.92 * sqrt(rng.randf())
			if p.length() < _wall_radius_at(atan2(p.y, p.x)) - 25.0 and free.call(p) and test.call(p):
				return p
		return null
	var near_river := func(p: Vector2, d: float) -> bool:
		return sqrt(float(_dist_sq_to_streams(p.x, p.y)[0])) < d
	for _attempt in range(POISystem.BALANCE_TRIES):
		placed.assign(base)
		for k in ["bear", "golem", "bandits"]:
			_p1.erase(k)
		_p1["bear"] = pick.call(func(p: Vector2) -> bool:
			return _forest_at(p.x, p.y) and p.distance_to(_p1["entry"]) >= BEAR_FROM_ENTRY)
		if _p1["bear"] != null:
			placed.append(_p1["bear"])
		_p1["golem"] = pick.call(func(p: Vector2) -> bool:
			if _forest_at(p.x, p.y) or near_river.call(p, 15.0):
				return false
			for i in range(16):   # the oracle samples 8; 16 leaves no sliver of forest between samples
				var t: float = float(i) * PI / 8.0
				if _forest_at(p.x + GOLEM_CLEAR * cos(t), p.y + GOLEM_CLEAR * sin(t)):
					return false
			return true)
		if _p1["golem"] != null:
			placed.append(_p1["golem"])
		_p1["bandits"] = pick.call(func(p: Vector2) -> bool:
			return near_river.call(p, BANDIT_RIVER) and not near_river.call(p, 12.0) and not _forest_at(p.x, p.y))
		if _p1["bandits"] != null:
			placed.append(_p1["bandits"])
		if POISystem.balanced(_p1) and POISystem.off_axis_count(_p1) >= 2:
			break


## The p1_generacion.md §2-3 acceptance rules for THIS layout (true = passes). Used by the
## layout test and by the seed-sweep dump; rivers pass when every one reached the oasis.
func p1_rule_report() -> Dictionary:
	var r: Dictionary = POISystem.check(_p1)
	var ok: bool = not (_p1.get("rivers_ok", []) as Array).is_empty()
	for v in _p1.get("rivers_ok", []):
		ok = ok and v
	r["ríos llegan al oasis"] = ok
	return r


## Wall radius at an angle in radians (the callable POISystem.landmarks() wants).
func _wall_radius_at(a: float) -> float:
	return _get_border_radius_at_angle(fposmod(rad_to_deg(a), 360.0))


## Smooth value noise with ~`feature_m` metre features (output -1..1).
func _make_value_noise(p_seed: int, feature_m: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = p_seed
	n.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
	n.frequency = 1.0 / feature_m
	return n


## Forest patches (p1_generacion.md §3.5): noise above FOREST_T, never on the entrance or the
## oasis, never past the wall. THE one definition: tree scatter, the bear's habitat check and
## the golem's clearing check all read it, so "bear in a forest" is true in the render too.
## 0.545 = the top ~22% of the (narrow) noise distribution, measured over 80k samples: patches
## covering a fifth of the floor, as in the approved oracle sheet.
const FOREST_T: float = 0.545
const FOREST_NO_ENTRANCE_R: float = 40.0
const FOREST_NO_OASIS_R: float = 45.0
func _forest_at(x: float, z: float) -> bool:
	if not _is_inside_border(Vector3(x, 0.0, z)):
		return false
	var p := Vector2(x, z)
	if p.distance_to(_p1["entry"]) < FOREST_NO_ENTRANCE_R or p.distance_to(_p1["oasis"]) < FOREST_NO_OASIS_R:
		return false
	var v: float = 0.0
	var amp: float = 1.0
	var amp_sum: float = 0.0
	for n in _forest_noises:
		v += amp * (n.get_noise_2d(x, z) + 1.0) * 0.5
		amp_sum += amp
		amp *= 0.5
	return v / amp_sum > FOREST_T


func _setup_terrain_noise() -> void:
	# Rolling relief (octaves 160 / 70 / 30 m) and forest patches (90 / 40 m), sampled in raw
	# world metres so the look does not depend on _scale. See _compute_height_at / _forest_at.
	_relief_noises.clear()
	for k in range(3):
		_relief_noises.append(_make_value_noise(world_seed * 7 + k, [160.0, 70.0, 30.0][k]))
	_forest_noises.clear()
	for k in range(2):
		_forest_noises.append(_make_value_noise(world_seed * 13 + k, [90.0, 40.0][k]))

	# Dedicated color noise — frequency=1.0 (neutral base); actual spatial frequencies
	# are applied at the call site via coordinate scaling (*0.025 = ~40m patches,
	# *0.125 = ~8m fine grain). This keeps color patches independent of _scale,
	# so proc_lab and the full 600m map produce the same documented patch sizes.
	_color_noise = FastNoiseLite.new()
	_color_noise.seed = world_seed + 11
	_color_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	_color_noise.frequency = 1.0
	_color_noise.fractal_octaves = 2
	_color_noise.fractal_lacunarity = 2.0
	_color_noise.fractal_gain = 0.5

	# Round-A #2: Outcrop noise — sampled in raw world coords so frequency is always
	# 0.05 regardless of _scale. ~20m feature size. Two octaves for crinkled edges.
	_outcrop_noise = FastNoiseLite.new()
	_outcrop_noise.seed = world_seed + 37
	_outcrop_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_outcrop_noise.frequency = 0.05
	_outcrop_noise.fractal_octaves = 2
	_outcrop_noise.fractal_lacunarity = 2.0
	_outcrop_noise.fractal_gain = 0.5

	# Round-B: Stream jitter noise — gentle lateral perturbation of stream centrelines.
	# Low frequency (0.008) = ~125m wave, so curves look organic but not jagged.
	# seed=world_seed+71 is independent of all terrain/color/outcrop/swell noises.
	_stream_jitter_noise = FastNoiseLite.new()
	_stream_jitter_noise.seed = world_seed + 71
	_stream_jitter_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	_stream_jitter_noise.frequency = 0.008
	_stream_jitter_noise.fractal_octaves = 1
	_stream_jitter_noise.fractal_lacunarity = 2.0
	_stream_jitter_noise.fractal_gain = 0.5

	# Channel width/depth wander — low frequency so a reach stays coherent for
	# 20-40 m before narrowing into a fast stretch or opening into a pool.
	_stream_width_noise = FastNoiseLite.new()
	_stream_width_noise.seed = world_seed + 72
	_stream_width_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	_stream_width_noise.frequency = 0.022
	_stream_depth_noise = FastNoiseLite.new()
	_stream_depth_noise.seed = world_seed + 73
	_stream_depth_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	_stream_depth_noise.frequency = 0.016

	# The king's building stands on a level plateau at the natural height of its spot.
	_king_plateau_valid = false
	_king_floor_y = _compute_height_at(_p1["king"].x, _p1["king"].y)
	_king_plateau_valid = true

	# Build stream polylines ONCE here, so _compute_height_at can use them without
	# any _rng calls. polylines reference only _stream_jitter_noise + world_seed hashes.
	_build_stream_polylines()
	_place_biome_landmarks()
	# Then grade their beds. Order matters: the router walks the un-carved
	# ground, and the grader samples it too — the carve only switches on once
	# _stream_bed_profile is populated.
	_build_stream_bed_profiles()


## P1 rivers (p1_generacion.md §3.4): 2-4 springs at waterfalls on the wall, each one walking
## DOWNHILL on the pre-carve terrain to the oasis (steepest descent, as water does). A river caught
## in a hollow fills it and spills over the lowest rim: modelled as a pull toward the oasis that
## GROWS while the river makes no progress (the oracle's "fill and spill", p1_semillas.py).
## Springs keep >= 30 deg from the king and the entrance and >= 40 deg from each other.
## NO _rng — own generator seeded from world_seed; _stream_polylines is EMPTY while this runs, so
## _compute_height_at has no stream carve term yet.
func _build_stream_polylines() -> void:
	_stream_polylines.clear()
	_sd_ready = false
	var oasis: Vector2 = _p1["oasis"]
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 4243
	var n_rivers: int = rng.randi_range(2, 4)
	var springs: Array[float] = []
	var rivers_ok: Array = []
	for _try in range(200):
		if springs.size() >= n_rivers:
			break
		var a: float = rng.randf_range(0.0, TAU)
		if absf(angle_difference(a, _p1["ak"])) < deg_to_rad(30.0) or absf(angle_difference(a, _p1["ae"])) < deg_to_rad(30.0):
			continue
		var too_close: bool = false
		for b in springs:
			too_close = too_close or absf(angle_difference(a, b)) < deg_to_rad(40.0)
		if too_close:
			continue
		springs.append(a)

	const STEP: float = 3.0
	const KEEP_EVERY: int = 5   # 15 m control spacing: _dist_sq_to_streams runs per terrain vertex
	for a in springs:
		var p: Vector2 = Vector2(cos(a), sin(a)) * (_wall_radius_at(a) - 6.0)
		var walked: Array[Vector2] = [p]
		var stall: float = 0.0
		var last: float = p.distance_to(oasis)
		for k in range(900):
			var dist: float = p.distance_to(oasis)
			if dist < 12.0:
				break
			if k % 20 == 19:
				stall = stall + 0.15 if last - dist < 15.0 else maxf(0.0, stall - 0.1)
				last = dist
			var e: float = 3.0
			var grad := Vector2(
				_compute_height_at(p.x + e, p.y) - _compute_height_at(p.x - e, p.y),
				_compute_height_at(p.x, p.y + e) - _compute_height_at(p.x, p.y - e)) / (2.0 * e)
			var v: Vector2 = -grad + (0.035 + stall) * (oasis - p) / maxf(dist, 0.001)
			p += v.normalized() * STEP
			walked.append(p)
		rivers_ok.append(p.distance_to(oasis) < 20.0)
		walked.append(oasis)
		var polyline: Array[Vector2] = []
		for i in range(0, walked.size(), KEEP_EVERY):
			polyline.append(walked[i])
		if polyline[polyline.size() - 1] != oasis:
			polyline.append(oasis)
		_stream_polylines.append(polyline)
		_sd_ready = false
	_p1["rivers_ok"] = rivers_ok


## Grade the bed of every stream — the hydrology step (2026-08-31).
## MUST run after _build_stream_polylines() and before any carve: it samples
## _compute_height_at, whose carve branch is gated on _stream_bed_profile
## being non-empty, so the terrain it reads is still un-carved.
##
## Three passes, in the order water actually shapes a channel:
##   1. sample the raw ground along the centreline;
##   2. SMOOTH it — a streambed is graded, not a copy of the hillside noise;
##   3. force it to FALL: walking downstream, each point sits at least
##      MIN_GRADE × distance below the previous one. Where the ground refuses
##      to drop, the bed cuts into it (a gorge); where it falls away faster,
##      the bed just follows it and the trench stays shallow.
## The result descends monotonically by construction, so the water surface
## resting on it cannot climb — which is the whole point.
func _build_stream_bed_profiles() -> void:
	# Accumulate in a LOCAL array and publish once at the end. Appending to the
	# member as we go left it half-populated, which flipped the carve on for
	# already-graded streams and then indexed the missing ones — the grader must
	# see a fully un-carved world for every stream, not just the first.
	_stream_bed_profile.clear()
	var built: Array = []
	for si in range(_stream_polylines.size()):
		var poly: Array = _stream_polylines[si]
		var n: int = poly.size()
		var raw := PackedFloat32Array()
		raw.resize(n)
		for i in range(n):
			var p: Vector2 = poly[i] as Vector2
			raw[i] = _compute_height_at(p.x, p.y)

		# Smoothing: 3 passes of a 3-tap average, endpoints pinned.
		for _pass in range(3):
			var prev: float = raw[0]
			for i in range(1, n - 1):
				var cur: float = raw[i]
				raw[i] = (prev + cur * 2.0 + raw[i + 1]) * 0.25
				prev = cur

		var bed := PackedFloat32Array()
		bed.resize(n)
		bed[0] = raw[0] - STREAM_DEPTH
		for i in range(1, n):
			var a: Vector2 = poly[i - 1] as Vector2
			var b: Vector2 = poly[i] as Vector2
			var ceiling: float = bed[i - 1] - STREAM_MIN_GRADE * a.distance_to(b)
			bed[i] = minf(raw[i] - STREAM_DEPTH, ceiling)
		built.append(bed)
	_stream_bed_profile = built


## Channel cross-section as a depth factor: 1 at the thalweg, 0 at the rim.
## t = 0 on the centreline, 1 at the local half-width. Concave everywhere, so
## the surface always drains toward the middle — that is what keeps the water
## IN the channel instead of letting it find another way down. Slightly over 1
## in the notch, which deepens the low-flow groove below the graded bed.
## Shared by the carve and the ground colour so the two can never disagree.
func _stream_cross_profile(t: float) -> float:
	var bowl: float = 1.0 - pow(clampf(t, 0.0, 1.0), STREAM_BOWL_POWER)
	var notch: float = STREAM_THALWEG_NOTCH * (1.0 - smoothstep(0.0, STREAM_THALWEG_NOTCH_WIDTH, t))
	return bowl + notch


## Local half-width: 2.2-5.2 m (0.55-1.30 × base). Narrow fast stretches,
## wide beach-like reaches. Pure noise math — no _rng, seed-stable.
func _stream_hw_at(x: float, z: float) -> float:
	if _stream_width_noise == null:
		return STREAM_HALF_WIDTH
	var n01: float = (_stream_width_noise.get_noise_2d(x, z) + 1.0) * 0.5
	return STREAM_HALF_WIDTH * (0.55 + 0.75 * n01)


## Pool scour: how far the bed dips BELOW the graded line here, 0..POOL_SCOUR.
## This is what makes deep pools and shallow riffles WITHOUT tilting the water
## surface — the level stays where the grade says, the floor drops away.
func _stream_scour_at(x: float, z: float) -> float:
	if _stream_depth_noise == null:
		return 0.0
	var n01: float = (_stream_depth_noise.get_noise_2d(x, z) + 1.0) * 0.5
	return STREAM_POOL_SCOUR * smoothstep(0.35, 1.0, n01)


## Where the water plane meets the bank — the waterline, solved instead of
## guessed. Walks outward from the centreline and returns the half-width at
## which the ground rises to the water level. A fixed fraction of the channel
## width could not know that a scoured pool holds a wider sheet than a riffle;
## this does, because it asks the geometry.
func _stream_waterline_hw(cx: float, cz: float, perp: Vector2, water_y: float, hw: float) -> float:
	const STEPS: int = 14
	var last_wet: float = 0.0
	for i in range(1, STEPS + 1):
		var d: float = hw * float(i) / float(STEPS)
		# Both banks: the sheet ends at the nearer one.
		var hl: float = _compute_height_at(cx + perp.x * d, cz + perp.y * d)
		var hr: float = _compute_height_at(cx - perp.x * d, cz - perp.y * d)
		if maxf(hl, hr) >= water_y:
			break
		last_wet = d
	# Never a hairline, never over the rim.
	return clampf(last_wet, hw * 0.30, hw * 0.95)


## Water-surface elevation at a point, or -INF if it is not over a stream.
## Reads the graded profile — never the local ground.
func _stream_water_y_at(x: float, z: float) -> float:
	if _stream_bed_profile.is_empty():
		return -INF
	var q: Array = _dist_sq_to_streams(x, z)
	if q[1] < 0:
		return -INF
	return float(q[2]) + STREAM_WATER_FILL


## Oasis water level: the un-carved basin floor sits at P1_BASE_Y - P1_OASIS_DIP, the sheet rides
## 1 m above it (same number _build_pond() uses for the sheet).
var _riverbed_mat: ShaderMaterial = null

## One shared river-bed / beach material (p1_riverbed.gdshader, procedural pebbles + stones).
func _make_riverbed_material() -> ShaderMaterial:
	if _riverbed_mat != null:
		return _riverbed_mat
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/levels/p1_riverbed.gdshader") as Shader
	m.set_shader_parameter("gravel_alb", load("res://assets/art/piso1_pradera/props/water/river_gravel_fine_wet_albedo.png"))
	m.set_shader_parameter("stone_alb", load("res://assets/art/piso1_pradera/props/water/river_limestone_wet_albedo.png"))
	_riverbed_mat = m
	return m


func _oasis_water_y() -> float:
	return P1_BASE_Y - P1_OASIS_DIP + P1_OASIS_WATER_LIFT


## Metres of water above the ground at a world point, 0.0 when dry. Public contract used by the
## player (swimming) and ground mobs (they refuse deep water): this node is in group "p1_water".
## Streams: the point is inside the channel (half-width) and the ground there is below the graded
## water level. Oasis: the ground is below the sheet within the basin.
func water_depth_at(world_pos: Vector3) -> float:
	if lab_poi_focus != "" or _terrain_heights.is_empty():
		return 0.0
	# Memoised on a 0.5 m grid: the exact query costs ~70 us (stream polyline scan + noise) and every
	# moving ground mob probes it each physics tick, which ate the whole frame with ~170 mobs.
	var key: int = (int(floor(world_pos.x * 2.0)) + 100000) * 200003 + (int(floor(world_pos.z * 2.0)) + 100000)
	var hit: Variant = _water_depth_cache.get(key)
	if hit != null:
		return hit
	var d: float = _water_depth_exact(Vector3((floor(world_pos.x * 2.0) + 0.5) * 0.5, world_pos.y, (floor(world_pos.z * 2.0) + 0.5) * 0.5))
	_water_depth_cache[key] = d
	return d


var _water_depth_cache: Dictionary = {}


func _water_depth_exact(world_pos: Vector3) -> float:
	var x: float = world_pos.x
	var z: float = world_pos.z
	var ground: float = get_terrain_height(x, z)
	var depth: float = 0.0
	if _p1.get("oasis") != null:
		var o: Vector2 = _p1["oasis"]
		if Vector2(x - o.x, z - o.y).length() < OASIS_WATER_SEARCH_R:
			depth = maxf(depth, _oasis_water_y() - ground)
	if not _stream_bed_profile.is_empty():
		var q: Array = _dist_sq_to_streams(x, z)
		if int(q[1]) >= 0 and sqrt(float(q[0])) <= _stream_hw_at(x, z):
			depth = maxf(depth, float(q[2]) + STREAM_WATER_FILL - ground)
	return maxf(depth, 0.0)


const OASIS_WATER_SEARCH_R: float = 45.0


## Ground inside the oasis basin (below the sheet + a small wet margin), within the search radius.
func _in_oasis_basin(x: float, z: float) -> bool:
	if _p1.get("oasis") == null or lab_poi_focus != "" or _terrain_heights.is_empty():
		return false
	var o: Vector2 = _p1["oasis"]
	return Vector2(x - o.x, z - o.y).length() < OASIS_WATER_SEARCH_R \
		and get_terrain_height(x, z) < _oasis_water_y() + 0.2

## Keep scatter out of the water: stream channels (half-width + margin) and the oasis basin (ground
## below the sheet + a wet-bank margin). Vegetation that LIVES at the water (reeds, bank dressing)
## does not call this - it asks for the band outside the channel on purpose.
func _in_water_zone(x: float, z: float, margin: float = 1.0) -> bool:
	if lab_poi_focus != "":
		return false
	if not _stream_bed_profile.is_empty():
		var q: Array = _dist_sq_to_streams(x, z)
		var hw: float = _stream_hw_at(x, z) + margin
		if int(q[1]) >= 0 and float(q[0]) < hw * hw:
			return true
	if _p1.get("oasis") != null and not _terrain_heights.is_empty():
		var o: Vector2 = _p1["oasis"]
		if Vector2(x - o.x, z - o.y).length() < OASIS_WATER_SEARCH_R \
				and get_terrain_height(x, z) < _oasis_water_y() + 0.35 + margin * 0.25:
			return true
	return false


## Round-B: Returns the squared distance from world-xz point (px, pz) to the nearest
## stream segment across all polylines, the stream index, and the GRADED BED
## elevation at that closest point (interpolated along the segment; -INF while
## the profile has not been built yet).
## Returns [dist_sq, stream_index, bed_y].  Pure math, no _rng.
func _dist_sq_to_streams(px: float, pz: float) -> Array:
	if _stream_polylines.is_empty():
		return [1e18, -1, -INF]
	if not _sd_ready:
		_sd_build()
	var gx: int = int(floor((px - _sd_x0) / _sd_cell))
	var gz: int = int(floor((pz - _sd_z0) / _sd_cell))
	if gx < 0 or gz < 0 or gx >= _sd_nx or gz >= _sd_nz:
		return _dist_sq_to_streams_brute(px, pz)
	var best_dist_sq: float = 1e18
	var best_seg: int = -1
	var best_t: float = 0.0
	var segs: PackedFloat32Array = _sd_segs
	for k in (_sd_cands[gx * _sd_nz + gz] as PackedInt32Array):
		var o: int = k * 4
		var ax: float = segs[o]
		var az: float = segs[o + 1]
		var abx: float = segs[o + 2] - ax
		var abz: float = segs[o + 3] - az
		var len2: float = abx * abx + abz * abz
		var dpx: float = px - ax
		var dpz: float = pz - az
		var t_seg: float = 0.0
		if len2 > 0.0001:
			t_seg = clampf((dpx * abx + dpz * abz) / len2, 0.0, 1.0)
		var dx: float = px - (ax + t_seg * abx)
		var dz: float = pz - (az + t_seg * abz)
		var d2: float = dx * dx + dz * dz
		if d2 < best_dist_sq:
			best_dist_sq = d2
			best_seg = k
			best_t = t_seg
	if best_seg < 0:
		return _dist_sq_to_streams_brute(px, pz)
	var best_bed: float = -INF
	if not _stream_bed_profile.is_empty():
		var prof: PackedFloat32Array = _stream_bed_profile[_sd_seg_si[best_seg]]
		var pi: int = _sd_seg_pi[best_seg]
		best_bed = lerpf(prof[pi], prof[pi + 1], best_t)
	return [best_dist_sq, _sd_seg_si[best_seg], best_bed]


## Spatial index for _dist_sq_to_streams (exact, not approximate). Every grid cell keeps only the
## segments that can still be its nearest one: any point in the cell is within U of the nearest
## segment (U = centre distance + half diagonal), so a segment whose bounding box is further than U
## from the whole cell can never win. The brute scan walked ~every segment per query and
## get_terrain_height() calls it for every sample, which made terrain + grass ~34 s of the load.
var _sd_ready: bool = false
var _sd_cell: float = 20.0
var _sd_x0: float = 0.0
var _sd_z0: float = 0.0
var _sd_nx: int = 0
var _sd_nz: int = 0
var _sd_segs: PackedFloat32Array = PackedFloat32Array()
var _sd_seg_si: PackedInt32Array = PackedInt32Array()
var _sd_seg_pi: PackedInt32Array = PackedInt32Array()
var _sd_cands: Array = []


func _sd_build() -> void:
	_sd_segs = PackedFloat32Array()
	_sd_seg_si = PackedInt32Array()
	_sd_seg_pi = PackedInt32Array()
	for si in range(_stream_polylines.size()):
		var poly: Array = _stream_polylines[si]
		for pi in range(poly.size() - 1):
			var a: Vector2 = poly[pi] as Vector2
			var b: Vector2 = poly[pi + 1] as Vector2
			_sd_segs.append_array(PackedFloat32Array([a.x, a.y, b.x, b.y]))
			_sd_seg_si.append(si)
			_sd_seg_pi.append(pi)
	var nseg: int = _sd_seg_si.size()
	var hx: float = proc_bounds.x * 0.5 + 40.0
	var hz: float = proc_bounds.y * 0.5 + 40.0
	_sd_x0 = -hx
	_sd_z0 = -hz
	_sd_nx = int(ceil(2.0 * hx / _sd_cell))
	_sd_nz = int(ceil(2.0 * hz / _sd_cell))
	_sd_cands = []
	_sd_cands.resize(_sd_nx * _sd_nz)
	var half_diag: float = _sd_cell * 0.7072
	for gx in range(_sd_nx):
		var rx0: float = _sd_x0 + float(gx) * _sd_cell
		for gz in range(_sd_nz):
			var rz0: float = _sd_z0 + float(gz) * _sd_cell
			var cxm: float = rx0 + _sd_cell * 0.5
			var czm: float = rz0 + _sd_cell * 0.5
			var best: float = 1e18
			for k in range(nseg):
				var o: int = k * 4
				var ax: float = _sd_segs[o]
				var az: float = _sd_segs[o + 1]
				var abx: float = _sd_segs[o + 2] - ax
				var abz: float = _sd_segs[o + 3] - az
				var len2: float = abx * abx + abz * abz
				var t: float = 0.0
				if len2 > 0.0001:
					t = clampf(((cxm - ax) * abx + (czm - az) * abz) / len2, 0.0, 1.0)
				var ddx: float = cxm - (ax + t * abx)
				var ddz: float = czm - (az + t * abz)
				best = minf(best, ddx * ddx + ddz * ddz)
			var u: float = sqrt(best) + half_diag
			var u2: float = u * u
			var list := PackedInt32Array()
			for k in range(nseg):
				var o2: int = k * 4
				var sminx: float = minf(_sd_segs[o2], _sd_segs[o2 + 2])
				var smaxx: float = maxf(_sd_segs[o2], _sd_segs[o2 + 2])
				var sminz: float = minf(_sd_segs[o2 + 1], _sd_segs[o2 + 3])
				var smaxz: float = maxf(_sd_segs[o2 + 1], _sd_segs[o2 + 3])
				var gapx: float = maxf(0.0, maxf(sminx - (rx0 + _sd_cell), rx0 - smaxx))
				var gapz: float = maxf(0.0, maxf(sminz - (rz0 + _sd_cell), rz0 - smaxz))
				if gapx * gapx + gapz * gapz <= u2:
					list.append(k)
			_sd_cands[gx * _sd_nz + gz] = list
	_sd_ready = true


func _dist_sq_to_streams_brute(px: float, pz: float) -> Array:
	var best_dist_sq: float = 1e18
	var best_si: int = -1
	var best_bed: float = -INF
	var have_profile: bool = not _stream_bed_profile.is_empty()
	for si in range(_stream_polylines.size()):
		var poly: Array = _stream_polylines[si]
		for pi in range(poly.size() - 1):
			var a: Vector2 = poly[pi] as Vector2
			var b: Vector2 = poly[pi + 1] as Vector2
			# Closest point on segment ab to (px, pz)
			var abx: float = b.x - a.x
			var abz: float = b.y - a.y
			var len2: float = abx * abx + abz * abz
			var dpx: float = px - a.x
			var dpz: float = pz - a.y
			var t_seg: float = 0.0
			if len2 > 0.0001:
				t_seg = clampf((dpx * abx + dpz * abz) / len2, 0.0, 1.0)
			var cx: float = a.x + t_seg * abx
			var cz: float = a.y + t_seg * abz
			var dx: float = px - cx
			var dz: float = pz - cz
			var d2: float = dx * dx + dz * dz
			if d2 < best_dist_sq:
				best_dist_sq = d2
				best_si = si
				if have_profile:
					var prof: PackedFloat32Array = _stream_bed_profile[si]
					best_bed = lerpf(prof[pi], prof[pi + 1], t_seg)
	return [best_dist_sq, best_si, best_bed]


## Calcula la altura en una coordenada world (x, z).
## P1 relief (p1_generacion.md §3): rolling swell + ONE general fall toward the oasis (the closed
## low point) + the oasis basin + dirt/rock outcrops, then the stream carve, the king's plateau
## and the entrance antechamber. No radial rise, no rim: the wall is a fence, not a mountain.
func _compute_height_at(x: float, z: float) -> float:
	if lab_poi_focus != "":
		# lab mode: the focused POI is recentred at the origin at its real size; neutral flat ground.
		return _entrance_shape(x, z, 0.0)
	var oasis: Vector2 = _p1["oasis"]
	var d: float = Vector2(x - oasis.x, z - oasis.y).length()

	# Rolling relief: 3 octaves, amplitude halving, fading out inside the oasis (a still pond).
	var swell: float = 0.0
	var amp: float = 1.0
	var amp_sum: float = 0.0
	for n in _relief_noises:
		swell += amp * n.get_noise_2d(x, z)
		amp_sum += amp
		amp *= 0.5
	swell = swell / amp_sum * P1_SWELL_AMP * smoothstep(P1_OASIS_CALM_R.x, P1_OASIS_CALM_R.y, d)

	var h: float = P1_BASE_Y + swell + P1_SLOPE * d - P1_OASIS_DIP * exp(-pow(d / P1_OASIS_DIP_R, 2.0))

	# Dirt/rock outcrops (scale-independent noise, freq 0.05 ≈ 20 m features).
	if _outcrop_noise != null and d > P1_OUTCROP_MIN_OASIS_DIST:
		var on: float = (_outcrop_noise.get_noise_2d(x, z) + 1.0) * 0.5  # 0..1
		if on > TERRAIN_OUTCROP_THRESHOLD:
			var ramp: float = (on - TERRAIN_OUTCROP_THRESHOLD) / (1.0 - TERRAIN_OUTCROP_THRESHOLD)
			h += smoothstep(0.0, 1.0, ramp) * TERRAIN_OUTCROP_MAX_ADD

	# Stream channel carve: cut DOWN TO THE GRADED BED (never a fixed offset from the local ground,
	# which is what stops the water rippling with the hillside). Gated on the PROFILE, not the
	# polylines: _build_stream_bed_profiles() samples this function to read the un-carved ground.
	if not _stream_bed_profile.is_empty():
		var stream_result: Array = _dist_sq_to_streams(x, z)
		var sd2: float = stream_result[0]
		var hw_l: float = _stream_hw_at(x, z)
		if sd2 < hw_l * hw_l:
			var t_ch: float = sqrt(sd2) / hw_l   # 0..1
			var profile: float = _stream_cross_profile(t_ch)
			var floor_y: float = float(stream_result[2]) - _stream_scour_at(x, z)
			h = minf(h, lerpf(h, floor_y, profile))

	# Safety clamp: never poke through the roof plane (CEILING_HEIGHT is not terrain-aware).
	h = minf(h, CEILING_HEIGHT - 10.0)

	# King's plateau: the building needs level ground (80 m arena on a 4-5 deg slope would float
	# one side and bury the other). Blends back to the natural relief over 44..84 m.
	if _king_plateau_valid:
		var kd: float = Vector2(x - _p1["king"].x, z - _p1["king"].y).length()
		h = lerpf(_king_floor_y, h, smoothstep(44.0, 84.0, kd))

	# Antesala de entrada: va DESPUÉS del clamp y de la meseta — excavar nunca empuja nada contra
	# el techo, y cualquier término aditivo posterior volvería a rellenar la trinchera.
	return _entrance_shape(x, z, h)


## Is this cell inside the stream refinement band? Centre-distance test with a
## margin of one cell, so the band is contiguous and its OUTER edge always sits
## on un-carved prairie — that is what lets the stitched border be welded to
## the coarse corners without a visible ridge.
func _is_stream_cell(cx: float, cz: float, step: float) -> bool:
	if _stream_bed_profile.is_empty():
		return false
	var reach: float = STREAM_HALF_WIDTH * 1.30 + step * 1.5
	var q: Array = _dist_sq_to_streams(cx, cz)
	return float(q[0]) < reach * reach


## Retessellate one grid cell at SUB×SUB and emit it.
## Interior sub-vertices sample the true height function. Sub-vertices lying on
## an edge shared with a COARSE neighbour are welded by interpolating that
## edge's two corner heights, so the two meshes meet exactly — no crack, no
## T-junction gap. Edges shared with another refined cell are sampled truly on
## both sides and therefore agree by construction.
func _emit_refined_cell(st: SurfaceTool, ix: int, iz: int, x0: float, z0: float,
		step: float, h00: float, h10: float, h01: float, h11: float) -> void:
	const SUB: int = 5
	const UV_SCALE: float = 0.22
	var half_c: float = step * 0.5
	# Which sides border a coarse cell and must be welded?
	var weld_zmin: bool = not _is_stream_cell(x0 + half_c, z0 - half_c, step)
	var weld_zmax: bool = not _is_stream_cell(x0 + half_c, z0 + step + half_c, step)
	var weld_xmin: bool = not _is_stream_cell(x0 - half_c, z0 + half_c, step)
	var weld_xmax: bool = not _is_stream_cell(x0 + step + half_c, z0 + half_c, step)

	var hs: PackedFloat32Array = PackedFloat32Array()
	hs.resize((SUB + 1) * (SUB + 1))
	for a in range(SUB + 1):
		var u: float = float(a) / float(SUB)
		for b in range(SUB + 1):
			var v: float = float(b) / float(SUB)
			var wx: float = x0 + u * step
			var wz: float = z0 + v * step
			var hv: float
			if b == 0 and weld_zmin:
				hv = lerpf(h00, h10, u)
			elif b == SUB and weld_zmax:
				hv = lerpf(h01, h11, u)
			elif a == 0 and weld_xmin:
				hv = lerpf(h00, h01, v)
			elif a == SUB and weld_xmax:
				hv = lerpf(h10, h11, v)
			else:
				hv = _compute_height_at(wx, wz)
			hs[a * (SUB + 1) + b] = hv

	for a in range(SUB):
		for b in range(SUB):
			var sx0: float = x0 + float(a) / float(SUB) * step
			var sx1: float = x0 + float(a + 1) / float(SUB) * step
			var sz0: float = z0 + float(b) / float(SUB) * step
			var sz1: float = z0 + float(b + 1) / float(SUB) * step
			var q00: float = hs[a * (SUB + 1) + b]
			var q10: float = hs[(a + 1) * (SUB + 1) + b]
			var q01: float = hs[a * (SUB + 1) + (b + 1)]
			var q11: float = hs[(a + 1) * (SUB + 1) + (b + 1)]
			var w00 := Vector3(sx0, q00, sz0)
			var w10 := Vector3(sx1, q10, sz0)
			var w01 := Vector3(sx0, q01, sz1)
			var w11 := Vector3(sx1, q11, sz1)
			var k00: Color = _height_to_color_at(q00, sx0, sz0)
			var k10: Color = _height_to_color_at(q10, sx1, sz0)
			var k01: Color = _height_to_color_at(q01, sx0, sz1)
			var k11: Color = _height_to_color_at(q11, sx1, sz1)
			var j00: Vector2 = _zone_uv2(sx0, sz0)
			var j10: Vector2 = _zone_uv2(sx1, sz0)
			var j01: Vector2 = _zone_uv2(sx0, sz1)
			var j11: Vector2 = _zone_uv2(sx1, sz1)
			# Same v00-v11 diagonal as the coarse path, so
			# get_render_surface_height's triangle rule still describes it.
			st.set_color(k00); st.set_uv(Vector2(sx0, sz0) * UV_SCALE); st.set_uv2(j00); st.add_vertex(w00)
			st.set_color(k10); st.set_uv(Vector2(sx1, sz0) * UV_SCALE); st.set_uv2(j10); st.add_vertex(w10)
			st.set_color(k11); st.set_uv(Vector2(sx1, sz1) * UV_SCALE); st.set_uv2(j11); st.add_vertex(w11)
			st.set_color(k00); st.set_uv(Vector2(sx0, sz0) * UV_SCALE); st.set_uv2(j00); st.add_vertex(w00)
			st.set_color(k11); st.set_uv(Vector2(sx1, sz1) * UV_SCALE); st.set_uv2(j11); st.add_vertex(w11)
			st.set_color(k01); st.set_uv(Vector2(sx0, sz1) * UV_SCALE); st.set_uv2(j01); st.add_vertex(w01)


func _precompute_terrain_heights() -> void:
	_terrain_stride = TERRAIN_RESOLUTION + 1
	_terrain_heights = PackedFloat32Array()
	_terrain_heights.resize(_terrain_stride * _terrain_stride)

	var step: float = proc_bounds.x / float(TERRAIN_RESOLUTION)
	var half: float = proc_bounds.x * 0.5
	for ix in range(_terrain_stride):
		for iz in range(_terrain_stride):
			var wx: float = -half + float(ix) * step
			var wz: float = -half + float(iz) * step
			_terrain_heights[ix * _terrain_stride + iz] = _compute_height_at(wx, wz)


## Consulta la altura del terreno en cualquier coordenada world.
## Usado por POIs, enemigos y vegetación para ajustarse al terreno.
## Height of the RENDERED terrain surface at (x,z) — exact, not bilinear.
## _generate_terrain_mesh splits every grid quad along the v00-v11 diagonal;
## get_terrain_height's bilinear read disagrees with those triangles by up to
## ~0.3 m on steep cells (stream walls), which floated scatter rocks and buried
## the gravel beds (Joan's 2026-08-31 screenshots). Anything PLACED ON the
## visible ground must use this sampler.
func get_render_surface_height(x: float, z: float) -> float:
	if _terrain_heights.is_empty():
		return 0.0
	var half: float = proc_bounds.x * 0.5
	var step: float = proc_bounds.x / float(TERRAIN_RESOLUTION)
	# Inside the stream band the mesh is retessellated at ~0.9 m from the height
	# function itself, so the function IS the rendered surface there. Reading
	# the coarse grid instead would put every seated rock and gravel bed back on
	# the tent the refinement just removed.
	if _is_stream_cell(x, z, step):
		return _compute_height_at(x, z)
	var fx: float = (x + half) / step
	var fz: float = (z + half) / step
	var ix: int = clampi(int(fx), 0, TERRAIN_RESOLUTION - 1)
	var iz: int = clampi(int(fz), 0, TERRAIN_RESOLUTION - 1)
	var tx: float = clampf(fx - float(ix), 0.0, 1.0)
	var tz: float = clampf(fz - float(iz), 0.0, 1.0)
	var h00: float = _terrain_heights[ix * _terrain_stride + iz]
	var h10: float = _terrain_heights[(ix + 1) * _terrain_stride + iz]
	var h01: float = _terrain_heights[ix * _terrain_stride + (iz + 1)]
	var h11: float = _terrain_heights[(ix + 1) * _terrain_stride + (iz + 1)]
	if tx >= tz:
		# Triangle v00-v10-v11
		return h00 + (h10 - h00) * tx + (h11 - h10) * tz
	# Triangle v00-v11-v01
	return h00 + (h11 - h01) * tx + (h01 - h00) * tz


func get_terrain_height(x: float, z: float) -> float:
	# 2026-08-31: was bilinear. The rendered mesh (and its trimesh collision)
	# triangulates each cell along the v00-v11 diagonal, and on steep cells
	# (stream walls: 0.8 m drop across a 6.25 m cell) bilinear disagrees with
	# the visible surface by up to ~0.3 m — every consumer placing things ON
	# the ground floated or buried them there (kit rocks, gravel beds, POI
	# props stranded mid-air over the dry wash). Exact triangle interpolation
	# costs the same and always matches what the player sees.
	return get_render_surface_height(x, z)


# ── Antesala de entrada: excavación del terreno ───────────────────────────────
# El jugador emerge desde el subsuelo, así que hace falta un hueco en el terreno
# ANTES de que se calculen las alturas. Los POI se generan después del terreno, así
# que la posición de la entrada se adelanta con POISystem.entrance_position() — la
# MISMA función que después usa el generador de POI, para que el pozo y la sala no
# puedan terminar en lugares distintos.
#
# NO es un pozo: el piso de un pozo ES la superficie, así que todo lo construido
# dentro queda POR ENCIMA del terreno y no habría tierra sobre la cabeza. Para estar
# bajo tierra hace falta un túnel metido en la ladera. Entonces se excava solo la
# TRINCHERA de acceso, que baja desde la pradera hacia el oeste, y la sala se apoya
# al oeste de su boca, bajo terreno que no se toca.
#
# La trinchera es ancha y suave a la fuerza: con TERRAIN_RESOLUTION=96 sobre 600 m
# hay un vértice cada 6.25 m, y una zanja angosta simplemente no cae sobre vértices.
# Las aristas las pone la geometría de piedra de _build_entrance().
const ENTRANCE_DEPTH: float = 7.0        # metros bajo pradera en la boca
const ENTRANCE_TRENCH_RUN: float = 32.0   # largo total hacia el este
const ENTRANCE_TRENCH_FLAT: float = 12.0  # fondo plano frente al vano (>> 6.25 m de grilla)
const ENTRANCE_TRENCH_HALF_W: float = 13.0
const ENTRANCE_TRENCH_FLAT_W: float = 6.0 # mitad del ancho a profundidad completa
const ENTRANCE_HALL_LEN: float = 16.0    # profundidad de la sala hacia el oeste
## Halved from 7.0 on 2026-08-19 (owner: "que se sienta más como un túnel, quizás de
## un ancho se debía el cincuenta por ciento... que deje un poquito más grande que la
## puerta"). 7 m of room around a 6 m doorway.
##
## It also repairs an argument I got wrong earlier: I rejected the classic wall-to-wall
## mine set because a three-piece frame is for a narrow drift and this was a 14 m
## chamber. At 7 m it IS a drift, and the set shape is right again — which is the point
## of narrowing it, not a side effect. A tunnel and a hall want different carpentry.
const ENTRANCE_HALL_HALF_W: float = 3.5
const ENTRANCE_HALL_H: float = 4.5       # 2.5x la altura del jugador

var _entrance_anchor: Vector3 = Vector3.ZERO
var _entrance_anchor_valid: bool = false
## Cota del piso de la sala. Se fija ANTES de tallar, leyendo el terreno natural en
## el ancla, y después la usan el tallado, la geometría y el spawn — un solo número
## para los tres, o el piso de piedra y el fondo de la trinchera no coinciden.
var _entrance_floor_y: float = 0.0
var _terrain_material: Material = null


## Altura del terreno SIN la excavación de la antesala.
##
## La loma tiene que reconstruir la superficie original sobre la sala, y el mapa de
## alturas real está excavado justamente para que no se meta adentro del cuarto.
func _natural_height_at(x: float, z: float) -> float:
	var was: bool = _entrance_anchor_valid
	_entrance_anchor_valid = false
	var h: float = _compute_height_at(x, z)
	_entrance_anchor_valid = was
	return h


## Boca del túnel: donde la trinchera se encuentra con la fachada de piedra.
## La sala va al OESTE de este punto, el cielo abierto al ESTE.
func _entrance_mouth() -> Vector3:
	return _entrance_anchor + Vector3(ENTRANCE_HALL_LEN * 0.5, 0.0, 0.0)


## ¿Cae (x,z) dentro de la antesala o de su trinchera?
##
## El scatter descarta posiciones por distancia al CENTRO del POI, y al pasto se le
## pidieron 7 m de despeje contra una sala que mide 8 m desde el centro: los matojos
## aparecían DENTRO de la habitación y clavados en los muros. Un radio no describe
## una sala rectangular con un corredor pegado; esto sí.
func _inside_entrance_footprint(x: float, z: float) -> bool:
	if not _entrance_anchor_valid:
		return false
	var mouth: Vector3 = _entrance_mouth()
	var west: float = _entrance_anchor.x - ENTRANCE_HALL_LEN * 0.5 - 2.0
	var east: float = mouth.x + ENTRANCE_TRENCH_RUN
	if x < west or x > east:
		return false
	# La trinchera es más ancha que la sala: cada tramo usa su propio semiancho.
	var half_w: float = ENTRANCE_TRENCH_HALF_W if x > mouth.x else ENTRANCE_HALL_HALF_W + 2.0
	return absf(z - mouth.z) <= half_w


## Talla la trinchera de acceso: devuelve la altura corregida en (x,z).
##
## Talla hacia una COTA OBJETIVO (el piso de la sala) en vez de restar una cantidad
## fija. La diferencia no es cosmética: acá el terreno natural ya baja unos 7.5 m
## hacia el este, así que restar una profundidad constante cavaba cuesta abajo y
## dejaba el vano de la puerta enterrado casi un metro. Contra una cota objetivo, la
## excavación se adapta sola a la pendiente que le toque a cada semilla.
func _entrance_shape(x: float, z: float, h: float) -> float:
	if not _entrance_anchor_valid:
		return h
	var mouth: Vector3 = _entrance_mouth()
	var along: float = x - mouth.x
	# La excavación cubre TAMBIÉN la huella de la sala, hacia el oeste. La versión
	# anterior cortaba en seco en la boca para dejar tierra sobre el techo, y el
	# vértice de al lado quedaba a altura de pradera: el terreno interpolaba en recta
	# entre ese vértice alto y el fondo de la boca, y ese plano diagonal cruzaba por
	# DENTRO de la habitación (reportado 2026-08-01, el jugador chocaba con la ladera
	# adentro de la sala). Con 6.25 m entre vértices la transición no puede caer
	# dentro de un cuarto de 16 m: se la empuja fuera de la huella construida, y la
	# tierra sobre el techo pasa a ser geometría, no terreno.
	if along < -(ENTRANCE_HALL_LEN + 4.0) or along > ENTRANCE_TRENCH_RUN:
		return h
	var lateral: float = absf(z - mouth.z)
	if lateral >= ENTRANCE_TRENCH_HALF_W:
		return h
	# Al oeste de la boca la profundidad es plena y constante: es el piso de la sala.
	#
	# El margen era 0.30 m, para que el terreno no asomara por encima de la losa. Y
	# creaba EXACTAMENTE el bug que costó la noche del 2026-08-07: la cara superior de
	# la losa queda en `_entrance_floor_y` y el terreno 30 cm más abajo, así que donde
	# termina la losa —en la boca, justo al salir— hay un escalón vertical de 0.30 m.
	# Godot trata como PARED toda superficie de más de `floor_max_angle` (45 grados) y
	# ese canto mide **71.6 grados**: barrera invisible, ni se sube ni se salta.
	# Medido con la sonda de pendiente de `entrance_capture.gd`, que fue la única que
	# lo vio porque las demás preguntaban "¿hay espacio?" en vez de "¿se puede
	# caminar?" — no es lo mismo.
	#
	# 0.02 m mantiene el margen contra z-fighting y desaparece como obstáculo: 2 cm
	# los sube cualquier cuerpo. Joan lo puso como regla de diseño: *"si haces una
	# puerta, lo lógico es que pueda pasar por ella"*.
	if along <= 0.0:
		return minf(h, _entrance_floor_y - 0.02)
	# smoothstep en los dos ejes: una caída lineal deja un pliegue visible justo
	# donde el jugador sale caminando.
	# Meseta antes de la rampa. Sin ella el peso solo vale 1 en el punto exacto de la
	# boca, y con un vértice cada 6.25 m ese punto casi nunca cae sobre uno: la
	# interpolación dejaba el vano enterrado 2 m aunque la fórmula fuera correcta.
	# Un fondo plano garantiza varios vértices a profundidad completa.
	var u: float = smoothstep(ENTRANCE_TRENCH_FLAT, ENTRANCE_TRENCH_RUN, along)
	var v: float = smoothstep(ENTRANCE_TRENCH_FLAT_W, ENTRANCE_TRENCH_HALF_W, lateral)
	var weight: float = (1.0 - u) * (1.0 - v)
	if weight <= 0.0:
		return h
	# minf: donde el terreno natural YA está por debajo del objetivo, no se rellena.
	# Excavar nunca debe levantar tierra.
	return lerpf(h, minf(h, _entrance_floor_y - 0.3), weight)


func _generate_terrain_mesh() -> void:
	# Dos fases, y el orden importa: la cota del piso se lee del terreno NATURAL en el
	# ancla, así que hay que medir con el tallado apagado. Si se midiera con el
	# tallado ya activo, la excavación se alimentaría de sí misma.
	_entrance_anchor = POISystem.entrance_position(
		world_seed, proc_bounds, _wall_radius_at)
	# La BOCA se alinea a un vértice del terreno. El tallado se corta en seco al oeste
	# de la boca (esa tierra es el techo de la sala), así que el vértice de al lado
	# queda a altura de pradera; si la boca cae ENTRE dos vértices, la interpolación
	# contra ese vecino alto deja el vano enterrado ~1.8 m aunque el tallado esté
	# perfecto. Sobre un vértice, la cota del vano es la tallada, sin promediar.
	var grid_step: float = proc_bounds.x / float(TERRAIN_RESOLUTION)
	var grid_half: float = proc_bounds.x * 0.5
	var mouth_x: float = _entrance_anchor.x + ENTRANCE_HALL_LEN * 0.5
	mouth_x = -grid_half + roundf((mouth_x + grid_half) / grid_step) * grid_step
	_entrance_anchor.x = mouth_x - ENTRANCE_HALL_LEN * 0.5
	_entrance_anchor.z = -grid_half + roundf((_entrance_anchor.z + grid_half) / grid_step) * grid_step
	_entrance_anchor_valid = false
	_entrance_floor_y = _compute_height_at(_entrance_anchor.x, _entrance_anchor.z) - ENTRANCE_DEPTH
	_entrance_anchor_valid = true
	_lap("terr_pre")
	_precompute_terrain_heights()
	_lap("terr_heights")

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step: float = proc_bounds.x / float(TERRAIN_RESOLUTION)
	var half: float = proc_bounds.x * 0.5

	for ix in range(TERRAIN_RESOLUTION):
		for iz in range(TERRAIN_RESOLUTION):
			var x0: float = -half + float(ix) * step
			var x1: float = x0 + step
			var z0: float = -half + float(iz) * step
			var z1: float = z0 + step

			var h00: float = _terrain_heights[ix * _terrain_stride + iz]
			var h10: float = _terrain_heights[(ix + 1) * _terrain_stride + iz]
			var h01: float = _terrain_heights[ix * _terrain_stride + (iz + 1)]
			var h11: float = _terrain_heights[(ix + 1) * _terrain_stride + (iz + 1)]

			# A 4.7 m grid cannot hold a 4-10 m channel: with one vertex per
			# cross-section at best, the cell interpolates rim-to-rim and tents
			# OVER the carve — the water then surfaces as disconnected patches
			# (Joan, 2026-08-31; probe: floor above water on 2/3 of samples).
			# Cells near a stream are retessellated at ~0.9 m instead. Refining
			# the whole map would quadruple 16k verts for a channel that covers
			# ~3% of it, so the refinement is local and stitches to the coarse
			# neighbours along their shared edge.
			if _is_stream_cell(x0 + step * 0.5, z0 + step * 0.5, step):
				_emit_refined_cell(st, ix, iz, x0, z0, step, h00, h10, h01, h11)
				continue

			var v00 := Vector3(x0, h00, z0)
			var v10 := Vector3(x1, h10, z0)
			var v01 := Vector3(x0, h01, z1)
			var v11 := Vector3(x1, h11, z1)

			# Color por altura + noise XZ variation (parches suelo/musgo/tiza)
			var c00: Color = _height_to_color_at(h00, x0, z0)
			var c10: Color = _height_to_color_at(h10, x1, z0)
			var c01: Color = _height_to_color_at(h01, x0, z1)
			var c11: Color = _height_to_color_at(h11, x1, z1)

			# World-scaled UVs — required for detail_albedo to sample correctly.
			# uv1_triplanar does NOT apply to the detail layer; explicit per-vertex
			# UVs are the only way Godot 4 drives detail_albedo on a SurfaceTool mesh.
			const UV_SCALE: float = 0.22
			var uv00 := Vector2(x0, z0) * UV_SCALE
			var uv10 := Vector2(x1, z0) * UV_SCALE
			var uv01 := Vector2(x0, z1) * UV_SCALE
			var uv11 := Vector2(x1, z1) * UV_SCALE
			var z00: Vector2 = _zone_uv2(x0, z0)
			var z10: Vector2 = _zone_uv2(x1, z0)
			var z01: Vector2 = _zone_uv2(x0, z1)
			var z11: Vector2 = _zone_uv2(x1, z1)

			# Triángulo 1: v00 - v10 - v11
			st.set_color(c00); st.set_uv(uv00); st.set_uv2(z00); st.add_vertex(v00)
			st.set_color(c10); st.set_uv(uv10); st.set_uv2(z10); st.add_vertex(v10)
			st.set_color(c11); st.set_uv(uv11); st.set_uv2(z11); st.add_vertex(v11)
			# Triángulo 2: v00 - v11 - v01
			st.set_color(c00); st.set_uv(uv00); st.set_uv2(z00); st.add_vertex(v00)
			st.set_color(c11); st.set_uv(uv11); st.set_uv2(z11); st.add_vertex(v11)
			st.set_color(c01); st.set_uv(uv01); st.set_uv2(z01); st.add_vertex(v01)

	_lap("terr_cells")
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	_lap("terr_normals_commit")

	# Material: vertex colors + procedural detail texture for surface micro-relief.
	# Mirrors _make_cave_material() pattern: NoiseTexture2D detail_albedo MUL +
	# triplanar world mapping. Fine frequency (0.35) = ~3m texture tiles = visible
	# ground grain up close without competing with vertex color patches at distance.
	# vertex_color_use_as_albedo stays ON — the detail layer multiplies on top.
	# 2026-11-28 (Joan: "plasticina", same blotches over the whole map): the ground is now a
	# ShaderMaterial (p1_terrain.gdshader) - anti-tiled detail, world-space macro variation, dirt
	# patches from vertex alpha, rock on slopes, no plasticine sheen. Vertex RGB carries the zone
	# colour (see _height_to_color_at: lush near water, straw far from it).
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scenes/levels/p1_terrain.gdshader") as Shader
	mat.set_shader_parameter("detail_tex", load("res://assets/art/piso1_pradera/textures/grass_mod_01.png"))
	mat.set_shader_parameter("detail_nrm", load("res://assets/art/piso1_pradera/textures/grass_normal_01.png"))
	mat.set_shader_parameter("dirt_tex", load(FINISH_TEX_DIR + "brown_mud_dry_diff_512.jpg"))
	mat.set_shader_parameter("rock_tex", load(FINISH_TEX_DIR + "rocky_trail_diff_512.jpg"))
	mat.set_shader_parameter("rock_nrm", load(FINISH_TEX_DIR + "rocky_trail_nor_512.jpg"))

	_terrain_material = mat

	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "TerrainMesh"
	terrain_mi.mesh = mesh
	terrain_mi.material_override = mat
	add_child(terrain_mi)

	# Colisión
	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	add_child(body)
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.data = mesh.get_faces()
	col.shape = shape
	body.add_child(col)
	_lap("terr_collision")


func _height_to_color(h: float) -> Color:
	# Bugfix 2026-07-30: normalising by TERRAIN_MAX_HEIGHT (9.0, base hill-noise
	# amplitude only) clamped ~82% of the playable disc to t=1.0 (top-of-ramp
	# "dry mud" brown) because the bowl/mountain rise added since Round-C pushes
	# real terrain to ~40m+ near the border — see game/docs/art/_references/
	# biome_landscape/_synthesis.md and game/scenes/dev/_height_probe.gd (measured
	# fraction before/after). Normalise against _terrain_color_max_height instead —
	# derived from the SAME constants that generate the height, so it tracks any
	# future change to the bowl/mountain/outcrop terms automatically.
	var t: float = clampf(h / _terrain_color_max_height, 0.0, 1.0)
	# Verdes DESATURADOS (oliva/apagado) — descansan la vista y respetan el
	# principio Kimetsu del _art_canon: bioma desaturado para que las skills
	# (color saturado) resalten. Evita la fatiga/after-images del verde chillón.
	# Bajo: verde-oliva pradera — Medio: oliva claro — Alto: tierra/roca.
	# Round 2 (2026-11-28, Joan: "milico"/camouflage): natural prairie greens, not the dark olive.
	var base_color: Color
	if t < 0.4:
		base_color = Color(0.20, 0.56, 0.11).lerp(Color(0.26, 0.58, 0.13), t / 0.4)   # round 3: vivid prairie green
	elif t < 0.75:
		base_color = Color(0.26, 0.58, 0.13).lerp(Color(0.38, 0.56, 0.17), (t - 0.4) / 0.35)
	else:
		base_color = Color(0.38, 0.56, 0.17).lerp(Color(0.50, 0.46, 0.30), (t - 0.75) / 0.25)
	# Base height-only color; see _height_to_color_at() for the world-XZ noise-varied wrapper.
	return base_color


## Noise-varied terrain color. Call this instead of _height_to_color when you
## have the XZ world position available (i.e. from _generate_terrain_mesh).
## Blends the height-based color toward 3 nearby earthy tones:
##   dark_soil  — darker, slightly cooler (damp cavity soil)
##   mossy      — muted green-grey (lichen patches near walls)
##   pale_chalk — lighter warm beige (mineral surface breaks)
## Uses _color_noise (frequency=1.0, seed=world_seed+11) with coordinate scaling:
##   x * 0.025 → ~40m large patches  |  x * 0.125 → ~8m fine grain
## Decoupled from _terrain_noise so patch sizes are independent of _scale.
## All tones are desaturated to respect Kimetsu canon.
func _height_to_color_at(h: float, x: float, z: float) -> Color:
	var base: Color = _height_to_color(h)
	if _color_noise == null:
		return base

	# Round 2: the 40 m / 8 m noise blobs (dark soil / moss / chalk) were the "military camouflage".
	# Colour now comes from wetness, dryness and slope only (below) - smooth gradients, no blobs.
	const PALE_CHALK: Color  = Color(0.46, 0.43, 0.35)   # outcrop rock tone
	var result: Color = base

	# Zones (2026-11-28, Joan: a real prairie varies): greener and taller near rivers and the
	# oasis, dry straw far from water, bare-dirt patches mostly in the dry zones. Driven by the
	# same wetness/dryness fields the flora uses, so ground and vegetation agree.
	const LUSH_TONE: Color = Color(0.10, 0.52, 0.09)
	const DRY_TONE: Color  = Color(0.46, 0.60, 0.17)   # round 3: dry = yellow-GREEN, never khaki
	const DIRT_TONE: Color = Color(0.42, 0.33, 0.22)
	var wet: float = _wetness_at(x, z)
	var dry: float = _dryness_at(x, z, wet)
	result = result.lerp(LUSH_TONE, wet * 0.72)
	result = result.lerp(DRY_TONE, dry * 0.5)
	# No bald/dirt blotches (round 2): bare soil will come from the zone texture slots (mud) later.
	var dirt: float = 0.0

	# Round-A #2: Outcrop color bias — raised cells get an extra chalk/rock shift.
	# Gated by flat_radius EXACTLY like the geometry bump in _compute_height_at, so the
	# chalk tint only appears where the terrain actually bumps — never on the flat spawn
	# bowl (also skips the redundant noise sample for in-bowl cells).
	const OUTCROP_THRESHOLD_C: float = 0.7
	if _outcrop_noise != null and sqrt(x * x + z * z) > FLAT_RADIUS_BASE * _scale:
		var on: float = _outcrop_noise.get_noise_2d(x, z)
		on = (on + 1.0) * 0.5
		if on > OUTCROP_THRESHOLD_C:
			var ramp: float = (on - OUTCROP_THRESHOLD_C) / (1.0 - OUTCROP_THRESHOLD_C)
			ramp = smoothstep(0.0, 1.0, ramp)
			# Blend toward chalk/mineral tone (desaturated, slightly warm)
			result = result.lerp(PALE_CHALK, ramp * 0.55)

	# Oasis wet edge: ground just above the sheet turns to dark damp mud, tapering into the lush ring.
	if _p1.get("oasis") != null:
		var oo: Vector2 = _p1["oasis"]
		if Vector2(x - oo.x, z - oo.y).length() < OASIS_WATER_SEARCH_R:
			var above: float = h - _oasis_water_y()
			if above < 0.9:
				result = result.lerp(Color(0.17, 0.15, 0.11), clampf(1.0 - above / 0.9, 0.0, 1.0) * 0.85)

	# Wet river margin (round 2): the ground darkens and greens in a band along the whole river.
	if not _stream_polylines.is_empty():
		var rq: Array = _dist_sq_to_streams(x, z)
		var rd: float = sqrt(float(rq[0]))
		var rhw: float = _stream_hw_at(x, z)
		var wet_band: float = 1.0 - smoothstep(rhw + 0.5, rhw + 10.0, rd)
		result = result.lerp(Color(0.12, 0.2, 0.08), wet_band * 0.5)

	# Round-B: Streambed color — wet dark mud / pebble tone inside channel.
	# Uses the same spawn-bowl guard as the geometry carve (FLAT_RADIUS_BASE * _scale).
	# WET_MUD is a dark, cool, desaturated tone (Kimetsu canon: desaturated biome).
	const WET_MUD: Color = Color(0.18, 0.17, 0.14)  # dark damp streambed
	var dist_c2: float = sqrt(x * x + z * z)
	var safe_r2: float = FLAT_RADIUS_BASE * _scale + STREAM_HALF_WIDTH
	if not _stream_polylines.is_empty() and dist_c2 > safe_r2:
		var sr2: Array = _dist_sq_to_streams(x, z)
		var sd2c: float = sr2[0]
		var hw_lc: float = _stream_hw_at(x, z)
		var fringe_r: float = hw_lc * 1.7
		if sd2c < fringe_r * fringe_r:
			var t_ch2: float = sqrt(sd2c) / hw_lc
			if t_ch2 <= 1.0:
				# Same cross-section as the geometry carve so the mud tint
				# tracks the actual trench shape (thalweg wettest, walls fade).
				var profile2: float = minf(_stream_cross_profile(t_ch2), 1.0)
				result = result.lerp(WET_MUD, profile2 * 0.75)
			else:
				# Transition fringe: grass wears to bare earth in NOISY patches
				# outside the rim — a razor grass/gravel border read as "un río
				# con delimitación perfecta" (Joan, 2026-08-31).
				const DRY_EARTH: Color = Color(0.42, 0.37, 0.28)
				var fall: float = 1.0 - (t_ch2 - 1.0) / 0.7   # 1 at rim → 0
				var fn: float = (_stream_width_noise.get_noise_2d(x * 3.0, z * 3.0) + 1.0) * 0.5
				if fn > 0.35:
					result = result.lerp(DRY_EARTH, clampf(fall * (fn - 0.35) * 2.0, 0.0, 0.55))

	result.a = 1.0 - clampf(dirt, 0.0, 1.0)
	return result


## (wet, dry) per vertex, written to UV2 so the terrain shader can pick a texture set per zone.
func _zone_uv2(x: float, z: float) -> Vector2:
	var w: float = _wetness_at(x, z)
	return Vector2(w, _dryness_at(x, z, w))


## 0 = dry prairie, 1 = at the water. Falls off ~48 m from a river, ~110 m from the oasis.
func _wetness_at(x: float, z: float) -> float:
	var w: float = 0.0
	if not _stream_polylines.is_empty():
		var d: float = sqrt(float(_dist_sq_to_streams(x, z)[0]))
		w = maxf(w, 1.0 - clampf(d / 48.0, 0.0, 1.0))
	if _p1.get("oasis") != null:
		var o: Vector2 = _p1["oasis"]
		w = maxf(w, 1.0 - clampf(Vector2(x - o.x, z - o.y).length() / 110.0, 0.0, 1.0))
	return w * w * (3.0 - 2.0 * w)


## 0..1: how dry the prairie is here - far from water, modulated by a ~170 m regional noise so
## some far zones stay green and others go to straw.
func _dryness_at(x: float, z: float, wet: float = -1.0) -> float:
	if wet < 0.0:
		wet = _wetness_at(x, z)
	if _color_noise == null:
		return 0.0
	var zn: float = (_color_noise.get_noise_2d(x * 0.006 + 90.0, z * 0.006 - 40.0) + 1.0) * 0.5
	return pow(1.0 - wet, 1.5) * (0.30 + 0.70 * smoothstep(0.30, 0.70, zn))


## Round 2 (2026-11-28): the ambient-fauna spawners are declared in the .tscn at y=0-10 while the
## terrain sits at +1..+16, so butterflies/rabbits/birds spawned INSIDE the ground (20+20+12 buried
## creatures on seed 58, all running AI + animation for nothing). Lift each spawner to the surface.
## Moves every non-aerial enemy standing in deep water (> 0.6 m) to the nearest dry spot (< 0.2 m).
## Spawn tables / camps / the pond POI drop mobs by offset from a centre, with no idea where the water is.
func _relocate_submerged_spawns() -> void:
	if lab_poi_focus != "" or _terrain_heights.is_empty():
		return
	var moved: int = 0
	for child in get_children():
		var e := child as CharacterBody3D
		if e == null or not e.is_in_group("enemies") or _is_aerial_enemy(e):
			continue
		var p: Vector3 = e.global_position
		if water_depth_at(p) <= 0.6:
			continue
		var done: bool = false
		var r: float = 2.0
		while r <= 60.0 and not done:
			for k in range(12):
				var a: float = TAU * float(k) / 12.0
				var c := Vector3(p.x + cos(a) * r, p.y, p.z + sin(a) * r)
				if water_depth_at(c) < 0.2 and _is_inside_border(c):
					e.global_position = Vector3(c.x, get_terrain_height(c.x, c.z) + 0.5, c.z)
					moved += 1
					done = true
					break
			r += 2.0
	if moved > 0:
		print("[Spawns] %d submerged ground mobs moved to dry land" % moved)


func _lift_ambient_fauna() -> void:
	var fauna: Node = get_node_or_null("AmbientFauna")
	if fauna == null or _terrain_heights.is_empty():
		return
	for sp in fauna.get_children():
		var n3 := sp as Node3D
		if n3 == null:
			continue
		var lift: float = 1.2
		var nm: String = String(sp.name)
		if nm.begins_with("Bird"):
			lift = 12.0
		elif nm.begins_with("Rabbit"):
			lift = 0.2
		n3.position.y = get_terrain_height(n3.position.x, n3.position.z) + lift
		# The creatures were instantiated (in the spawner's _ready) before the terrain existed, at a
		# fixed height over the spawner: on a slope part of them are still underground. Snap each.
		if not nm.begins_with("Bird"):
			for cr in sp.get_children():
				var c3 := cr as Node3D
				if c3 != null:
					var gp: Vector3 = c3.global_position
					c3.global_position.y = get_terrain_height(gp.x, gp.z) + lift


## Bank boulders/slabs whose whole AABB ended below the render surface are invisible and still cost
## a node + a collider each (197 on seed 58). Free them.
func _cull_buried_bank_nodes() -> void:
	var container: Node = get_node_or_null("StreamBankProfiles")
	if container == null:
		return
	var culled: int = 0
	for n in container.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var ab: AABB = mi.global_transform * mi.get_aabb()
		var c: Vector3 = ab.get_center()
		if ab.end.y < get_render_surface_height(c.x, c.z) - 0.15:
			culled += 1
			mi.queue_free()
	print("[StreamBankProfiles] %d buried bank nodes culled" % culled)


func _hide_flat_ground() -> void:
	var old: Node = get_node_or_null("GroundFloor")
	if old:
		old.visible = false
		# Mantener la colisión del CSG como fallback en caso de huecos
		if old.has_method("set_use_collision"):
			old.call("set_use_collision", false)


# Tipos de fauna que vuelan: su offset vertical es intencional, NO se aplastan al suelo.
const AERIAL_ENEMY_SCRIPTS: Array[String] = ["bird.gd", "hawk.gd", "wasp.gd"]


## Clasifica una entidad de combate como aérea (vuela) según su script.
func _is_aerial_enemy(node: Node) -> bool:
	var scr: Script = node.get_script()
	if scr == null:
		return false
	var path: String = str(scr.resource_path)
	for aerial in AERIAL_ENEMY_SCRIPTS:
		if path.ends_with(aerial):
			return true
	return false


## Ajusta la Y de todos los enemigos al terreno y los etiqueta por intención.
## La ARITMÉTICA de snap se conserva idéntica al demo (offset > 2.5 = volador) para
## no mover ni un cm el mapa curado. ENCIMA se añade tagging semántico: fauna que
## vuela (bird/hawk/wasp, por script) → grupo "aerial"; el resto → "grounded".
## Ese tag es la señal que consulta GroundSnapUtility (no adivina por altura).
func _snap_all_to_terrain() -> void:
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for node: Node in enemies:
		if not is_instance_valid(node):
			continue
		var body: CharacterBody3D = node as CharacterBody3D
		if body == null:
			continue
		var terrain_y: float = get_terrain_height(body.global_position.x, body.global_position.z)
		# Tagging por intención (no altera la posición).
		if _is_aerial_enemy(body):
			body.add_to_group("aerial")
		else:
			body.add_to_group("grounded")
		# Snap — aerials keep their spawn height; ground enemies land on terrain.
		# Branch on the aerial tag already set above (semantic, not heuristic height).
		if _is_aerial_enemy(body):
			# Preserve the absolute spawn offset set in _on_enemy_ready (e.g. fly_height).
			# The enemy's own _apply_gravity keeps it at that height at runtime.
			pass  # no ground snap for aerial enemies
		else:
			body.global_position.y = terrain_y + 1.0


const WALL_TEX_PERIOD_M: float = 6.0


var _wall_material: ShaderMaterial = null

func _build_organic_border() -> void:
	for i in range(BORDER_WALL_SEGMENTS):
		var angle1: float = float(i) / float(BORDER_WALL_SEGMENTS) * 360.0
		var angle2: float = float(i + 1) / float(BORDER_WALL_SEGMENTS) * 360.0
		var r1: float = _get_border_radius_at_angle(angle1)
		var r2: float = _get_border_radius_at_angle(angle2)
		var rad1: float = deg_to_rad(angle1)
		var rad2: float = deg_to_rad(angle2)

		var p1: Vector3 = Vector3(cos(rad1) * r1, 0, sin(rad1) * r1)
		var p2: Vector3 = Vector3(cos(rad2) * r2, 0, sin(rad2) * r2)
		var mid: Vector3 = (p1 + p2) * 0.5
		var seg_len: float = p1.distance_to(p2)
		var seg_angle: float = atan2(p2.z - p1.z, p2.x - p1.x)

		var wall: CSGBox3D = CSGBox3D.new()
		wall.name = "BorderWall%d" % i
		wall.use_collision = true
		# FIX #5: cave stone material — roughness + triplanar noise instead of flat color
		# Caverna-dia (2026-08-27, idea de Joan): la muralla APARECE al acercarte
		# (PixelDither con min>max = visible de cerca) — de lejos se desvanece y
		# el horizonte lo hace la ladera-montaña del anillo que ya existe detras.
		# La colision CSG no depende de lo visual: el limite sigue bloqueando.
		# Round 3 (canon: crystal_ceiling_prairie_key.png): the wall is PALE grey-white with vertical
		# streaks, lit by the vault's bounce - never dark/brown. One shared world-space shader material
		# (no per-segment seams: it is keyed on the angle around the tower and on world height).
		if _wall_material == null:
			_wall_material = ShaderMaterial.new()
			_wall_material.shader = load("res://scenes/levels/p1_wall.gdshader") as Shader
		var wall_mat: ShaderMaterial = _wall_material
		# 2026-11-28 (Joan: blue void behind the wall, terrain reads as a floating plate): the
		# pixel-dither fade is gone - it left a patchy half-wall and let the world's edge show.
		# The wall is now solid and runs floor-to-roof (below); the depth fog of the Environment
		# is what hides it from afar, so it only reads once you are close (p1_generacion.md §1).
		wall.material_override = wall_mat
		# Task 1 (2026-07-20): anchor the wall's BASE to the local terrain height
		# instead of assuming y=0. This is THE actual non-climbable guarantee for the
		# new border-ring mountain slope (see _compute_height_at's Task 1 comment) —
		# a CSGBox3D with collision blocks movement regardless of terrain gradient.
		# Before this fix the wall's base silently assumed flat ground at y=0; with
		# the reshaped ring rising well above that near the edge, an unanchored wall
		# would end up partially buried with a shrinking exposed height wherever the
		# terrain is tall. _compute_height_at is safe to call here: _setup_terrain_noise()
		# already ran earlier in generate(), so every noise/stream input it needs exists.
		var ground_y: float = _compute_height_at(mid.x, mid.z)
		# Judgment Day fix (2026-07-21): clamp the wall's effective height so its
		# top never exceeds CEILING_HEIGHT (minus a small margin) — at high-ridge
		# azimuthal sections (common by construction of the terrain rework) the flat
		# BORDER_WALL_HEIGHT addition on top of real ground_y could reach/exceed the
		# roof plane. Clamped PER-SEGMENT using the real ground height at that
		# segment; BORDER_WALL_HEIGHT's own constant is untouched. Floored at 1.0 so
		# a pathological ground_y (already at/above the ceiling) never collapses the
		# CSGBox3D to a zero/negative-size degenerate shape.
		# Floor-to-roof (2026-11-28): the tower's inner wall touches the ceiling slab, so from
		# inside you never see past it (no sky-blue void above a 32 m fence).
		var actual_wall_height: float = maxf(CEILING_HEIGHT - ground_y + 1.0, 1.0)
		wall.size = Vector3(seg_len + 0.5, actual_wall_height, 3.0)
		wall.position = mid + Vector3(0, ground_y + actual_wall_height * 0.5, 0)
		wall.rotation.y = -seg_angle
		add_child(wall)

# ── Atmosphere ────────────────────────────────────────────────────────────────

const CRYSTAL_CEILING_SCENE: PackedScene = preload("res://scenes/levels/components/crystal_ceiling.tscn")

## Task 3 (2026-07-20): finds the floor's CrystalCeiling child, or instantiates one
## if none exists. The real 600m demo (floor1_prairie.tscn) already declares one
## statically — reused as-is (never duplicated). proc_lab's bare Floor1Prairie root
## (proc_lab.tscn only wires WorldEnvironment + ProcLabController as children, no
## CrystalCeiling) gets one created here; being outside _baseline_children, it is
## freed and rebuilt every regenerate() cycle exactly like the other procedural
## nodes (crystal field, pillars) — no special-casing needed at the cleanup site.
func _get_or_build_crystal_ceiling() -> CrystalCeiling:
	var existing: CrystalCeiling = get_node_or_null("CrystalCeiling") as CrystalCeiling
	if existing != null:
		return existing
	var inst: CrystalCeiling = CRYSTAL_CEILING_SCENE.instantiate() as CrystalCeiling
	inst.name = "CrystalCeiling"
	add_child(inst)
	return inst

## Task 3 (2026-07-20): recursive branching walk producing a "lightning bolt"
## silhouette instead of the old single sine-curve path — Joan's verbal brief
## (crystal_ceiling_lightning gap doc): "generación más tipo rayo... cristales de
## diferentes altura". 2-3 independent trunks branch outward and occasionally fork;
## each returned point carries a `band` (0 = trunk, higher = deeper into a fork)
## that _build_crystal_field() maps to a distinct CRYSTAL_BAND_RANGES height tier,
## so clusters land at genuinely varied heights along the branch instead of one
## narrow shared range. Bounded to `target_count` points (matches the old
## CRYSTAL_PATH_CLUSTERS budget — same perf envelope, no extra multimesh cost).
func _build_lightning_branch_points(target_count: int) -> Array:
	var points: Array = []
	var stack: Array = []
	var trunk_count: int = _rng.randi_range(2, 3)
	for t in range(trunk_count):
		var start_angle: float = (TAU / float(trunk_count)) * float(t) + _rng.randf_range(-0.4, 0.4)
		stack.append({
			"pos": Vector2.ZERO, "angle": start_angle,
			"len": 220.0 * _scale, "band": 0,
		})
	while points.size() < target_count:
		if stack.is_empty():
			# Judgment Day fix (2026-07-21): the walk used to stop as soon as the
			# initial 2-3 trunks + their forks drained, stalling well short of
			# target_count (~48/70 realized) — forking alone can't be relied on
			# to reach the budget since it's capped by CRYSTAL_BAND_RANGES depth
			# and a 30% roll per step. Keep seeding fresh trunks with the SAME
			# pattern as the initial loop above until points.size() >= target_count.
			stack.append({
				"pos": Vector2.ZERO, "angle": _rng.randf_range(0.0, TAU),
				"len": 220.0 * _scale, "band": 0,
			})
		var branch: Dictionary = stack.pop_front()
		var pos: Vector2 = branch["pos"]
		var angle: float = branch["angle"]
		var remaining: float = branch["len"]
		var band: int = branch["band"]
		var steps: int = _rng.randi_range(3, 6)
		var seg_len: float = remaining / float(steps)
		for s in range(steps):
			if points.size() >= target_count:
				break
			angle += _rng.randf_range(-0.55, 0.55)   # jagged kink — reads as "lightning"
			pos += Vector2(cos(angle), sin(angle)) * seg_len
			points.append({"pos": pos, "band": band})
			# Fork occasionally, one generation deeper (taller/shorter band) —
			# capped depth via band so it can't recurse past the last band tier.
			if s > 0 and band < CRYSTAL_BAND_RANGES.size() - 1 and _rng.randf() < 0.3:
				var fork_sign: float = 1.0 if _rng.randf() < 0.5 else -1.0
				var fork_angle: float = angle + _rng.randf_range(0.6, 1.4) * fork_sign
				stack.append({
					"pos": pos, "angle": fork_angle,
					"len": remaining * 0.5, "band": band + 1,
				})
	return points


func _build_crystal_field() -> void:
	# NOTE: el flood OmniLight gigante (omni_range=350, CRYSTAL_AMBIENT_ENERGY) fue ELIMINADO (2026-06-06).
	# Era el anti-patrón raíz del lighting plano/quemado. Fill global ahora viene del WorldEnvironment
	# ambient_light_energy (0.13 cool tint) — oscuridad domina, cristales son los héroes de luz.

	var crystal_colors: Array[Color] = [COLOR_CRYSTAL_WARM, COLOR_CRYSTAL_COOL, COLOR_CRYSTAL_ROSE]

	# ── 1. Cristales monarca — los "príncipes" del techo ──────────────────────
	var monarch_positions: Array[Vector3] = []
	for m in range(CRYSTAL_MONARCH_COUNT):
		var t: float = float(m + 1) / float(CRYSTAL_MONARCH_COUNT + 1)
		var mx: float = lerp(-160.0 * _scale, 160.0 * _scale, t) + _rng.randf_range(-30.0, 30.0) * _scale
		var mz: float = sin(t * PI * 1.6 + 0.3) * 110.0 * _scale + _rng.randf_range(-20.0, 20.0) * _scale
		if not _is_inside_border(Vector3(mx, 0, mz)):
			continue

		monarch_positions.append(Vector3(mx, 0, mz))
		var monarch_color: Color = crystal_colors[m % crystal_colors.size()]   # only used for the (disabled) shards
		var monarch_light_col: Color = Color(0.82, 0.92, 1.0)

		# Cristal central gigante
		_spawn_crystal_shard("Monarch%d_Core" % m,
			Vector3(mx, CEILING_HEIGHT - 3.0, mz), monarch_color,
			8.0, 18.0, 3.0, 5.0)  # ENORME

		# 8-12 cristales medianos/grandes alrededor
		var escort_count: int = _rng.randi_range(8, 12)
		for e in range(escort_count):
			var angle: float = float(e) / float(escort_count) * TAU + _rng.randf_range(-0.3, 0.3)
			var dist: float = _rng.randf_range(3.0, 10.0)
			var epos: Vector3 = Vector3(
				mx + cos(angle) * dist,
				_rng.randf_range(CEILING_HEIGHT - 8.0, CEILING_HEIGHT - 1.0),
				mz + sin(angle) * dist
			)
			# Mezcla de tamaños: algunos grandes, algunos chiquitos
			if _rng.randf() < 0.3:
				_spawn_crystal_shard("Monarch%d_Big%d" % [m, e], epos, monarch_color,
					3.0, 10.0, 1.5, 3.0)
			else:
				_spawn_crystal_shard("Monarch%d_Sm%d" % [m, e], epos, monarch_color,
					0.5, 3.0, 0.2, 0.8)

		# 5-8 cristales diminutos esparcidos (fragmentos)
		for f in range(_rng.randi_range(5, 8)):
			var fpos: Vector3 = Vector3(
				mx + _rng.randf_range(-12.0, 12.0),
				_rng.randf_range(CEILING_HEIGHT - 10.0, CEILING_HEIGHT - 2.0),
				mz + _rng.randf_range(-12.0, 12.0)
			)
			_spawn_crystal_shard("Monarch%d_Frag%d" % [m, f], fpos, monarch_color,
				0.2, 1.5, 0.1, 0.4)

		# Luz del monarca — SPOTLIGHT hacia abajo (la luz BAJA del cristal del techo).
		# Sombra dinámica SOLO en los 3 monarcas: spot = 1 shadow map (barato vs el
		# cubemap de un omni). monarch_shadows=false la apaga para co-op pesado.
		var ml: SpotLight3D = SpotLight3D.new()
		ml.name = "MonarchLight%d" % m
		ml.light_color = monarch_light_col
		ml.light_energy = monarch_light_energy
		ml.spot_range = CEILING_HEIGHT + 25.0
		ml.spot_angle = monarch_spot_angle
		ml.spot_attenuation = 1.2
		ml.shadow_enabled = monarch_shadows
		ml.shadow_bias = 0.05
		ml.position = Vector3(mx, CEILING_HEIGHT - 8.0, mz)
		ml.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		add_child(ml)

		# (sin luz up secundaria — el techo ya tiene emisión propia)

	# Task 3 (2026-07-20): two-tier hierarchy formalization — monarch 0 is the
	# designated CORE (brightest, "sun") and anchors CrystalCeiling's FocusLight so
	# the two independently-authored systems (this field's crystals + the
	# component's ambient lights) agree on where the "sun" actually is, instead of
	# each picking its own unrelated position. SKY accents are the regular cluster
	# field below — already trends cooler by construction (2 of 3 crystal_colors —
	# cool cyan + violet — outweigh the 1 warm amber in the random draw).
	if _crystal_ceiling != null:
		# Round 3: the white "sun" core of the vault sits at the centre of the map (the sky seen from the
		# spawn bowl), not wherever monarch 0 landed; the focus light agrees with it.
		_crystal_ceiling.anchor_focus_light(CEILING_CORE_XZ)

	# ── 2. Clusters — "lightning bolt" branching distribution across MULTIPLE
	# height bands (Task 3, 2026-07-20 — Joan: DanMachi's crystal-sky is one
	# mostly-flat layer; ours should read taller/deeper, with clusters at varying
	# heights along a branching path so the light source stops reading as one flat
	# plane — see crystal_ceiling_lightning gap doc). Replaces the old single
	# sine-curve path + flat [MIN,MAX] height roll shared by the whole field.
	# Judgment Day fix (2026-07-21): border/monarch-proximity rejections below
	# (both `continue`) used to drop points with no replacement, so the
	# REALIZED cluster count landed ~30% short of CRYSTAL_PATH_CLUSTERS even
	# with a one-shot over-generated batch (measured: some seeds still landed
	# ~50/70 with a flat 1.3x margin). Index-driven loop: once the current
	# batch is exhausted and the target isn't met yet, top up with another
	# batch sized to the remaining shortfall instead of stopping — bounded by
	# MAX_TOPUP_TRIES so a pathological seed can't loop forever.
	const MAX_TOPUP_TRIES: int = 4
	var branch_points: Array = _build_lightning_branch_points(int(ceil(float(CRYSTAL_PATH_CLUSTERS) * 1.3)))
	var realized_clusters: int = 0
	var topup_tries: int = 0
	var idx: int = 0
	while realized_clusters < CRYSTAL_PATH_CLUSTERS:
		if idx >= branch_points.size():
			if topup_tries >= MAX_TOPUP_TRIES:
				break
			var shortfall: int = CRYSTAL_PATH_CLUSTERS - realized_clusters
			var before_size: int = branch_points.size()
			branch_points.append_array(_build_lightning_branch_points(int(ceil(float(shortfall) * 1.5))))
			topup_tries += 1
			if branch_points.size() <= before_size:
				break  # generator produced nothing new — bail out safely
		var i: int = idx
		var bp: Dictionary = branch_points[idx]
		idx += 1
		var p2: Vector2 = bp["pos"]
		var band: int = bp["band"]
		var band_range: Vector2 = CRYSTAL_BAND_RANGES[band % CRYSTAL_BAND_RANGES.size()]

		var path_x: float = p2.x
		var path_z: float = p2.y

		var cluster_pos: Vector3 = Vector3(path_x, 0, path_z)
		if not _is_inside_border(cluster_pos):
			continue

		# Evitar solapamiento con monarcas
		var too_close: bool = false
		for mp in monarch_positions:
			if Vector2(path_x - mp.x, path_z - mp.z).length() < 30.0:
				too_close = true
				break
		if too_close:
			continue
		realized_clusters += 1

		var cluster_color: Color = crystal_colors[_rng.randi_range(0, crystal_colors.size() - 1)]

		# Tipo de cluster: variedad real
		var cluster_type: float = _rng.randf()
		if cluster_type < 0.2:
			# Tipo A: Un cristal grande dominante + muchos chiquitos
			var cy: float = _rng.randf_range(band_range.x, band_range.y)
			_spawn_crystal_shard("Crystal%d_Dom" % i,
				Vector3(path_x, cy, path_z), cluster_color,
				4.0, 10.0, 1.5, 3.0)
			for s in range(_rng.randi_range(6, 10)):
				_spawn_crystal_shard("Crystal%d_%d" % [i, s],
					Vector3(path_x, cy, path_z), cluster_color,
					0.3, 2.0, 0.15, 0.6)
		elif cluster_type < 0.5:
			# Tipo B: Formación densa — muchos medianos agrupados
			var cy: float = _rng.randf_range(band_range.x, band_range.y)
			for s in range(_rng.randi_range(5, 9)):
				_spawn_crystal_shard("Crystal%d_%d" % [i, s],
					Vector3(path_x, cy, path_z), cluster_color,
					1.0, 5.0, 0.4, 1.5)
		elif cluster_type < 0.75:
			# Tipo C: Disperso — pocos cristales sueltos esparcidos
			var cy: float = _rng.randf_range(band_range.x, band_range.y)
			for s in range(_rng.randi_range(2, 4)):
				var spread: float = 8.0
				_spawn_crystal_shard("Crystal%d_%d" % [i, s],
					Vector3(
						path_x + _rng.randf_range(-spread, spread),
						cy + _rng.randf_range(-3.0, 3.0),
						path_z + _rng.randf_range(-spread, spread)
					), cluster_color,
					1.5, 6.0, 0.5, 1.8)
		else:
			# Tipo D: Cascada — desciende DENTRO de la banda del propio punto de
			# rama, en vez de arrancar siempre desde el techo — así hay cascadas
			# en cada altura, no solo cerca del techo.
			var cascade_top: float = band_range.y
			for s in range(_rng.randi_range(4, 7)):
				var step_y: float = cascade_top - float(s) * _rng.randf_range(1.5, 3.0)
				var drift: float = float(s) * _rng.randf_range(0.5, 1.5)
				_spawn_crystal_shard("Crystal%d_%d" % [i, s],
					Vector3(path_x + drift, step_y, path_z + drift * 0.5),
					cluster_color,
					0.8, 4.5, 0.3, 1.2)

		# Luz real solo cada N clusters — Wave1.5: tight pool (range 7-12m) at energy 3.0
		# so cluster omnis actually reach the ground below the ceiling.
		if i % CRYSTAL_LIGHTS_EVERY == 0:
			var cy_light: float = _rng.randf_range(band_range.x, band_range.y)
			var cl: OmniLight3D = OmniLight3D.new()
			cl.name = "CrystalLight%d" % i
			# Tint-matched to crystal color (saturated, not washed toward white)
			cl.light_color = Color(0.82, 0.92, 1.0)
			cl.light_energy = CRYSTAL_LIGHT_ENERGY + _rng.randf_range(-0.3, 0.3)
			cl.omni_range = clampf(CRYSTAL_LIGHT_RANGE + _rng.randf_range(-3.0, 2.0), 14.0, 26.0)
			cl.omni_attenuation = 1.5
			cl.shadow_enabled = false
			cl.position = Vector3(path_x, cy_light, path_z)
			# Round 3: these mid-air omnis (y 20-66 m, range <= 26 m) never reached the ground; they only
			# cost clustered-light slots. Dropped together with the floating shards.
			if CRYSTAL_FLOATING_FIELD:
				add_child(cl)
			else:
				cl.free()

	# ── 3. Flush cristales acumulados a MultiMesh ────────────────────────────
	_flush_crystal_multimeshes()

	# ── 4. Bioluminiscencia del techo — DISABLED ────────────────────────────
	# Rendered as flat parallelograms floating 1.5-4m BELOW the ceiling, reading as
	# "random floating tiles" rather than glow on the roof. Removed per art direction;
	# ceiling interest comes from the crystal shards. Re-enable FLUSH to the ceiling
	# (drop_h = 0) if a proper glowing-roof effect is wanted later.
	# _build_ceiling_bioluminescence()

func _build_ceiling_bioluminescence() -> void:
	var biolum_transforms: Array[Transform3D] = []

	for i in range(CEILING_BIOLUM_PATCHES):
		var angle: float = _rng.randf() * TAU
		var dist: float = _rng.randf_range(10.0 * _scale, _border_radius_base - 40.0 * _scale)
		var bx: float = cos(angle) * dist
		var bz: float = sin(angle) * dist

		if not _is_inside_border(Vector3(bx, 0, bz)):
			continue

		var patch_w: float = _rng.randf_range(5.0, 20.0)
		var patch_d: float = _rng.randf_range(4.0, 16.0)
		var drop_h: float = _rng.randf_range(1.5, 4.0)
		var rot_y: float = _rng.randf_range(0, TAU)

		var pos := Vector3(bx, CEILING_HEIGHT - drop_h, bz)
		var basis := Basis.from_euler(Vector3(0, rot_y, 0))
		basis = basis.scaled(Vector3(patch_w, 0.15, patch_d))
		biolum_transforms.append(Transform3D(basis, pos))

	_create_multimesh_emissive("BiolumPatches", biolum_transforms,
		CEILING_BIOLUM_COLOR, 1.0)

# World-space base positions of every placed tree trunk — filled by _place_instance
# ("trunk") and consumed by _scatter_understory_mushrooms() to grow fungi in shade.
var _tree_positions: Array[Vector3] = []

# Acumuladores de cristales — se flushean con _flush_crystal_multimeshes()
var _crystal_warm_transforms: Array[Transform3D] = []
var _crystal_cool_transforms: Array[Transform3D] = []
var _crystal_rose_transforms: Array[Transform3D] = []

# Faceted crystal model — BESPOKE bpy-generated (game/tools/blender/gen_crystal.py),
# 26 tris vs the old TRELLIS amethyst's 98,809. The crystal MultiMeshes instance
# THIS mesh (tinted + glowing via material_override); the field's many rotated
# instances form the clusters. Falls back to the box if the .glb isn't imported yet.
const SCENE_CRYSTAL_GLB: String = "res://assets/art/piso1_pradera/crystals/crystal_dp_single_01.glb"
## Uniform size multiplier for the GLB crystals (they were too small for the light
## they cast). Tunable from the inspector.
@export var crystal_glb_size_mult: float = 2.0
var _crystal_mesh_cache: Mesh = null
var _crystal_mesh_norm: float = 1.0     # 1 / max AABB extent → treats the model as ~unit
var _crystal_mesh_tried: bool = false

func _spawn_crystal_shard(_shard_name: String, center: Vector3, base_color: Color,
		min_len: float = 1.5, max_len: float = 6.0,
		min_width: float = 0.3, max_width: float = 1.2) -> void:
	var length: float = _rng.randf_range(min_len, max_len)
	var width: float = _rng.randf_range(min_width, max_width)
	var depth: float = width * _rng.randf_range(0.5, 1.0)

	var spread: float = max_len * 0.6
	var pos: Vector3 = center + Vector3(
		_rng.randf_range(-spread, spread),
		_rng.randf_range(-length * 0.3, length * 0.3),
		_rng.randf_range(-spread, spread)
	)

	# A4: clamp so the shard's bottom tip (pos.y - length*0.5) stays below
	# CEILING_HEIGHT - 1, i.e. pos.y + length*0.5 <= CEILING_HEIGHT - 1.
	# Also skip shards placed outside the playable border.
	var shard_top: float = pos.y + length * 0.5
	if shard_top > CEILING_HEIGHT - 1.0:
		pos.y -= shard_top - (CEILING_HEIGHT - 1.0)
	if not _is_inside_border(Vector3(pos.x, 0.0, pos.z)):
		return

	# Construir transform con rotación + escala
	var rot_x: float = _rng.randf_range(deg_to_rad(150), deg_to_rad(210))
	var rot_y: float = _rng.randf_range(0, TAU)
	var rot_z: float = _rng.randf_range(deg_to_rad(-30), deg_to_rad(30))
	var basis := Basis.from_euler(Vector3(rot_x, rot_y, rot_z))
	basis = basis.scaled(Vector3(width, length, depth))
	var xform := Transform3D(basis, pos)

	# Round 3 (2026-11-28): the mid-air shards read as multi-colour confetti. The RNG draws above are
	# kept so the rest of the world generation stays identical per seed; nothing is spawned.
	if not CRYSTAL_FLOATING_FIELD:
		return
	# Acumular por color
	if base_color == COLOR_CRYSTAL_COOL:
		_crystal_cool_transforms.append(xform)
	elif base_color == COLOR_CRYSTAL_ROSE:
		_crystal_rose_transforms.append(xform)
	else:
		_crystal_warm_transforms.append(xform)


func _flush_crystal_multimeshes() -> void:
	# emission_energy arg is ignored when gem_mode=true (uses crystal_emission_energy export).
	_create_multimesh_emissive("CrystalsWarm", _crystal_warm_transforms,
		COLOR_CRYSTAL_WARM, 1.2, true)
	_create_multimesh_emissive("CrystalsCool", _crystal_cool_transforms,
		COLOR_CRYSTAL_COOL, 1.2, true)
	_create_multimesh_emissive("CrystalsRose", _crystal_rose_transforms,
		COLOR_CRYSTAL_ROSE, 1.2, true)


## gem_mode=true: aplica material vidrio/gema translucente + emisivo (cristales).
## gem_mode=false (default): opaco con emisión (biolum patches, etc).
func _create_multimesh_emissive(mm_name: String, transforms: Array[Transform3D],
		color: Color, emission_energy: float, gem_mode: bool = false) -> void:
	if transforms.is_empty():
		return

	var mat := StandardMaterial3D.new()
	if gem_mode:
		# Translucent gem / crystal glass — Danmachi Floor 18 style.
		# TRANSPARENCY_ALPHA enables alpha blending; alpha ~0.65 = see-through but
		# clearly present. CULL_DISABLED shows back faces through the front face,
		# giving the "solid glass block" look. Low roughness = glassy specular.
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(color.r, color.g, color.b, crystal_alpha)
		mat.roughness = 0.12
		mat.metallic = 0.05
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.emission_enabled = true
		mat.emission = Color(color.r * 0.95, color.g * 0.9, color.b * 0.85)
		mat.emission_energy_multiplier = crystal_emission_energy
	else:
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = Color(color.r * 0.95, color.g * 0.9, color.b * 0.85)
		mat.emission_energy_multiplier = emission_energy

	# Use the real faceted crystal model when gem_mode AND the .glb is imported;
	# otherwise fall back to a unit box (also covers the opaque biolum patches).
	var crystal_mesh: Mesh = _get_crystal_mesh() if gem_mode else null
	var use_glb: bool = crystal_mesh != null
	var mesh: Mesh
	if use_glb:
		mesh = crystal_mesh        # shared GLB resource — tint/glow via MMI material_override
	else:
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		box.material = mat
		mesh = box

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()

	for i in range(transforms.size()):
		var t: Transform3D = transforms[i]
		if use_glb:
			# The model is a CLUSTER — apply a UNIFORM scale (no per-axis stretch),
			# sized from the shard's original scale, normalized to the model AABB and
			# bumped by crystal_glb_size_mult so crystals are big enough for their light.
			var sc: Vector3 = t.basis.get_scale()
			var uniform: float = ((sc.x + sc.y + sc.z) / 3.0) * _crystal_mesh_norm * crystal_glb_size_mult
			t = Transform3D(t.basis.orthonormalized().scaled(Vector3(uniform, uniform, uniform)), t.origin)
		mm.set_instance_transform(i, t)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = mm_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if use_glb:
		mmi.material_override = mat
	add_child(mmi)


## Lazily loads + caches the TRELLIS crystal model's mesh, normalized to ~unit via
## its AABB (so the existing per-shard scaling stays sane). Returns null if Godot
## hasn't imported the .glb yet → callers fall back to the box.
func _get_crystal_mesh() -> Mesh:
	if _crystal_mesh_tried:
		return _crystal_mesh_cache
	_crystal_mesh_tried = true
	if not ResourceLoader.exists(SCENE_CRYSTAL_GLB):
		return null
	var m: Mesh = _extract_mesh_from_gltf(SCENE_CRYSTAL_GLB)
	if m == null:
		return null
	var ab: AABB = m.get_aabb()
	var maxext: float = maxf(ab.size.x, maxf(ab.size.y, ab.size.z))
	if maxext > 0.0001:
		_crystal_mesh_norm = 1.0 / maxext
	_crystal_mesh_cache = m
	return m

## Hanging crystals that make the roof read as a CRYSTAL ceiling (Joan, 2026-11-28; canon: the
## floor is inside a tower under a crystal roof). Round 2: under a third of the count, much shorter,
## hung from the roof so the eye still sees the whole prairie; two LODs (detailed prism near, 4-sided
## pyramid far) in 100 m chunks with visibility ranges + fade. Own RNG: does not touch _rng.
const CEILING_CORE_XZ: Vector2 = Vector2(0.0, 0.0)
const CEILING_SPIKE_CLUSTERS: int = 80
const CEILING_SPIKE_LEN_MIN: float = 2.5
const CEILING_SPIKE_LEN_MAX: float = 14.0
const CEILING_SPIKE_CHUNK: float = 110.0
const CEILING_SPIKE_LOD_M: float = 120.0


## sides >= 5: shouldered prism with a pointed tip; `ridged` adds an upper bevel ring (near LOD).
func _ceiling_spike_mesh(sides: int, ridged: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Array[Vector3] = []
	var mid: Array[Vector3] = []
	var low: Array[Vector3] = []
	for i in range(sides):
		var a: float = TAU * float(i) / float(sides) + 0.3
		var rj: float = 1.0 if not ridged else (1.0 + 0.08 * sin(float(i) * 2.7))
		top.append(Vector3(cos(a) * 0.82, 0.0, sin(a) * 0.82))
		mid.append(Vector3(cos(a) * 1.0 * rj, -0.5, sin(a) * 1.0 * rj))
		low.append(Vector3(cos(a) * 0.72 * rj, -0.78, sin(a) * 0.72 * rj))
	var tip := Vector3(0.05, -1.0, -0.03)
	var quads: Array = [[top, mid, 0.0, 0.5]]
	if ridged:
		quads = [[top, mid, 0.0, 0.5], [mid, low, 0.5, 0.78]]
	for q in quads:
		var r0: Array = q[0]
		var r1: Array = q[1]
		for i in range(sides):
			var j: int = (i + 1) % sides
			for tri in [[r0[i], r1[j], r1[i], q[2], q[3], q[3]], [r0[i], r0[j], r1[j], q[2], q[2], q[3]]]:
				for k in range(3):
					st.set_uv(Vector2(0.0, tri[3 + k]))
					st.add_vertex(tri[k])
	var last: Array = low if ridged else mid
	var last_v: float = 0.78 if ridged else 0.5
	for i in range(sides):
		var j: int = (i + 1) % sides
		for pt in [[last[i], last[j], tip]]:
			st.set_uv(Vector2(0.0, last_v)); st.add_vertex(pt[0])
			st.set_uv(Vector2(0.0, last_v)); st.add_vertex(pt[1])
			st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(pt[2])
	st.generate_normals()
	return st.commit()


func _build_ceiling_crystals() -> void:
	var vrng := RandomNumberGenerator.new()
	vrng.seed = world_seed + 9001
	var roof_y: float = CEILING_HEIGHT - 1.6
	var radius: float = _border_radius_base + 40.0
	var chunks: Dictionary = {}   # Vector2i -> [Transform3D[], Color[]]
	# Round 3: FORMATIONS growing from the roof (a dominant prism + a crowd of smaller ones leaning
	# out of the same base), all pale blue-white. The densest, whitest formation hangs at the core.
	var centres: Array = []   # [Vector2 centre, float scale, bool core]
	centres.append([CEILING_CORE_XZ, 1.7, true])
	for _c in range(int(CEILING_SPIKE_CLUSTERS * _scale * _scale)):
		var ca: float = vrng.randf() * TAU
		var cr: float = radius * sqrt(vrng.randf())
		centres.append([Vector2(cos(ca) * cr, sin(ca) * cr), vrng.randf_range(0.7, 1.25), false])
	for entry in centres:
		var centre: Vector2 = entry[0]
		var k: float = entry[1]
		var is_core: bool = entry[2]
		var n_spikes: int = vrng.randi_range(18, 28) if is_core else vrng.randi_range(8, 16)
		for m in range(n_spikes):
			var tier: float = vrng.randf()
			# One dominant (tallest) spike, a few mid ones, the rest short shards.
			var len: float
			if m == 0:
				len = CEILING_SPIKE_LEN_MAX * 1.3 * k
			elif tier < 0.3:
				len = vrng.randf_range(CEILING_SPIKE_LEN_MAX * 0.45, CEILING_SPIKE_LEN_MAX * 0.8) * k
			else:
				len = vrng.randf_range(CEILING_SPIKE_LEN_MIN, CEILING_SPIKE_LEN_MAX * 0.45) * k
			var wid: float = len * vrng.randf_range(0.16, 0.26)
			var off := Vector2(vrng.randfn(0.0, 3.0 * k), vrng.randfn(0.0, 3.0 * k)) if m > 0 else Vector2.ZERO
			if is_core:
				off *= 2.2
			# Lean away from the formation centre (they fan out of a common base).
			var lean_dir: float = atan2(off.y, off.x) if m > 0 else vrng.randf() * TAU
			var lean_amt: float = vrng.randf_range(0.05, 0.38) if m > 0 else 0.06
			var lean := Basis(Vector3.UP, lean_dir) * Basis(Vector3.FORWARD, lean_amt) * Basis(Vector3.UP, vrng.randf() * TAU)
			var pos := Vector3(centre.x + off.x, roof_y + 0.6, centre.y + off.y)
			var base_col: Color = Color(0.85, 0.94, 1.0) if is_core else CRYSTAL_PALE[vrng.randi() % CRYSTAL_PALE.size()]
			var key := Vector2i(int(floor(pos.x / CEILING_SPIKE_CHUNK)), int(floor(pos.z / CEILING_SPIKE_CHUNK)))
			if not chunks.has(key):
				chunks[key] = [[], []]
			chunks[key][0].append(Transform3D(lean * Basis.from_scale(Vector3(wid, len, wid)), pos))
			chunks[key][1].append(base_col)
	var mesh_near: ArrayMesh = _ceiling_spike_mesh(6, true)
	var mesh_far: ArrayMesh = _ceiling_spike_mesh(4, false)
	_crystal_spike_mat_near = ShaderMaterial.new()
	_crystal_spike_mat_near.shader = load("res://scenes/levels/p1_crystal_spike.gdshader") as Shader
	var mat_near: ShaderMaterial = _crystal_spike_mat_near
	var mat_far := ShaderMaterial.new()
	mat_far.shader = mat_near.shader
	mat_far.set_shader_parameter("detailed", false)
	var holder := Node3D.new()
	holder.name = "CeilingCrystals"
	add_child(holder)
	for key in chunks:
		var xf: Array = chunks[key][0]
		var cols: Array = chunks[key][1]
		for lod in range(2):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mesh_near if lod == 0 else mesh_far
			mm.instance_count = xf.size()
			for i in range(xf.size()):
				mm.set_instance_transform(i, xf[i])
				mm.set_instance_color(i, cols[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Chunk%d_%d_%s" % [key.x, key.y, "near" if lod == 0 else "far"]
			mmi.multimesh = mm
			mmi.material_override = mat_near if lod == 0 else mat_far
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if lod == 0:
				mmi.visibility_range_end = CEILING_SPIKE_LOD_M
				mmi.visibility_range_end_margin = 20.0
			else:
				mmi.visibility_range_begin = CEILING_SPIKE_LOD_M
				mmi.visibility_range_begin_margin = 20.0
			holder.add_child(mmi)


## Material shared by every spike (vault formations and ground clusters), created in _build_ceiling_crystals.
var _crystal_spike_mat_near: ShaderMaterial = null


## Ground-level crystal clusters (canon: crystal_ceiling_prairie_key.png - a tall dominant spike with
## smaller ones, pale blue, same material as the vault). Tall on purpose (4-10 m): they must read as
## landmarks, not as shards within hand's reach. Solid (one cylinder per cluster). Own RNG.
func _build_ground_crystals() -> void:
	if _crystal_spike_mat_near == null:
		return
	var vrng := RandomNumberGenerator.new()
	vrng.seed = world_seed + 9101
	var mesh: ArrayMesh = _ceiling_spike_mesh(6, true)
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var body := StaticBody3D.new()
	body.name = "GroundCrystalBodies"
	var placed: int = 0
	var tries: int = 0
	while placed < CRYSTAL_GROUND_CLUSTERS and tries < 600:
		tries += 1
		var a: float = vrng.randf() * TAU
		var r: float = _border_radius_base * 0.82 * sqrt(vrng.randf())
		var x: float = cos(a) * r
		var z: float = sin(a) * r
		if r < 45.0 * _scale or not _is_inside_border(Vector3(x, 0.0, z)):
			continue
		if _wetness_at(x, z) > 0.55:
			continue   # keep them off the banks and the oasis shore
		var gy: float = _compute_height_at(x, z)
		var dom: float = vrng.randf_range(7.0, 15.0)
		var n: int = vrng.randi_range(4, 8)
		for m in range(n):
			var len: float = dom if m == 0 else dom * vrng.randf_range(0.22, 0.6)
			var wid: float = len * vrng.randf_range(0.17, 0.25)
			var off := Vector2(vrng.randfn(0.0, 2.6), vrng.randfn(0.0, 2.6)) * (1.0 if m > 0 else 0.0)
			var ang: float = atan2(off.y, off.x)
			var lean_amt: float = vrng.randf_range(0.1, 0.42) if m > 0 else 0.05
			# Mesh hangs from y=0 down to y=-1: flip it over so it grows up out of the ground.
			var basis := Basis(Vector3.UP, ang) * Basis(Vector3.FORWARD, lean_amt) * Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, vrng.randf() * TAU)
			var gh: float = _compute_height_at(x + off.x, z + off.y)
			xfs.append(Transform3D(basis * Basis.from_scale(Vector3(wid, len, wid)), Vector3(x + off.x, gh - len * 0.12, z + off.y)))
			cols.append(CRYSTAL_PALE[vrng.randi() % CRYSTAL_PALE.size()].lerp(Color(1, 1, 1), 0.15))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = dom * 0.2
		cyl.height = dom * 0.8
		cs.shape = cyl
		cs.position = Vector3(x, gy + dom * 0.4, z)
		body.add_child(cs)
		placed += 1
	if xfs.is_empty():
		body.free()
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in range(xfs.size()):
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GroundCrystals"
	mmi.multimesh = mm
	mmi.material_override = _crystal_spike_mat_near
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	add_child(body)


func _build_landmark_pillars() -> void:
	for i in range(PILLAR_COUNT):
		var angle: float = (float(i) / float(PILLAR_COUNT)) * TAU + _rng.randf_range(-0.2, 0.2)
		# Task 1 (2026-07-20): the first half of the pillars now crown the new
		# rugged mountain rim (per the spec's own "_build_landmark_pillars() is the
		# natural hook" suggestion) instead of all 6 scattering at the old mid-ring
		# distance — reinforces the border-ring reshape visually. The rest stay at
		# the old distance so the floor doesn't read as ringed-by-pillars-only.
		var crown: bool = i < int(PILLAR_COUNT / 2)
		var dist: float = _rng.randf_range(190.0, 235.0) * _scale if crown \
			else _rng.randf_range(100.0, 200.0) * _scale
		var base_x: float = cos(angle) * dist
		var base_z: float = sin(angle) * dist
		var pos: Vector3 = Vector3(base_x, 0, base_z)
		if not _is_inside_border(pos):
			continue
		# Snap the pillar's BASE to the actual terrain height instead of assuming
		# y=0 — with the mountain-slope rework the ring terrain is no longer near-
		# flat out here, so an unsnapped base used to end up partially buried.
		# _compute_height_at is safe here: _setup_terrain_noise() already ran.
		var ground_y: float = _compute_height_at(base_x, base_z)
		# Piso-a-techo: el pilar SIEMPRE llega al techo de la cueva (Joan, 2026-07-18 —
		# antes la altura era aleatoria 30-50m contra un techo fijo en 45m, así que la
		# mayoría de las tiradas quedaban cortas y el pilar no tocaba el techo).
		var height: float = CEILING_HEIGHT - ground_y
		if height <= 1.0:
			continue

		# 2026-11-28 round 2: irregular rock (P1Pillar: lumps + strata + facets + flared foot and
		# capital) instead of CSG cylinders - they read as load-bearing but were "perfect cylinders".
		var pillar_radius: float = _rng.randf_range(PILLAR_RADIUS_MIN, PILLAR_RADIUS_MAX)
		var pillar: Node3D = P1Pillar.build_node(pillar_radius, height, world_seed * 31 + i, _make_pillar_material())
		pillar.name = "LandmarkPillar%d" % i
		pillar.position = Vector3(base_x, ground_y, base_z)
		add_child(pillar)

# ── POI builders ──────────────────────────────────────────────────────────────

func _find_entrance_pos(pois: Array) -> Vector3:
	for poi in pois:
		var p: POISystem.POI = poi as POISystem.POI
		if p.is_entrance:
			return p.position
	return Vector3.ZERO

## Antesala de entrada — el jugador emerge del subsuelo hacia la pradera.
##
## Reemplaza la losa decorativa de 30x30 y 4 cm que había acá, que no tenía
## colisión (se atravesaba) y era plana sobre terreno inclinado, así que un borde
## flotaba y el otro se enterraba.
##
## Canon (_world_canon.md:81): "cada piso es portal dimensional... el piso ES otra
## capa de realidad que la torre CONECTA". No hay distancia física hasta la ciudad,
## así que el pasillo NO va a la ciudad: el portal está al fondo de la sala y ES la
## conexión. Se emerge desde abajo igual, y el canon queda intacto.
##
## Dimensiones contra el maniquí de 1.80 m: sala de 4.5 m de alto (2.5 jugadores),
## vano de 3.5 m y 6 m de ancho (pasan seis de frente), 1.5 m de tierra sobre el
## techo.
## Cross-section of an excavated gallery, as (z, y) pairs from one wall foot, up and
## over the vault, down to the other.
##
## A short vertical wall and then an arch, because that is what the reference
## photographs show and what rock physically allows: an arch carries its own load, a
## rectangular span of 14 m does not. The room it replaces was a box with 90-degree
## corners, which is the shape a miner cannot leave standing — and the shape the owner
## kept naming, playtest after playtest, as "polígonos perfectos".
##
## See docs/art/_references/mine_adit/ — mine_adit_hewn_horseshoe_rails_people is the
## one that settles the profile.
## Broken rock crowding the edge of the doorway, so the opening stops being a cut
## rectangle.
##
## The owner asked for this directly — "esa puerta ojalá también sea irregular, que se
## vea como una construcción no perfecta" — and it is the hardest of the perfect shapes
## to lose, because a doorway is a HOLE: there is no surface to texture and no mesh to
## displace. What can change is what crowds its edge. Nobody cuts a clean rectangle
## through rock with hand tools; the hole ends where the rock decided to stop breaking,
## and the rubble that came out of it sits in the corners.
##
## No collision, deliberately: the whole doorway saga of 2026-08-08 was three chained
## bugs about geometry blocking a doorway, and the last thing this opening needs is
## loose rock with hitboxes. Every piece bites at most 0.55 m off a 6 m span, so the
## 1 m the player capsule wants is never in question.
func _build_mouth_rag(pos: Vector3, floor_y: float, x_face: float,
		door_w: float, door_h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60613
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Down each jamb: pieces eating inward by a varying amount, so the vertical edge
	# wanders instead of ruling a line.
	for k in range(2):
		var sgn: float = -1.0 if k == 0 else 1.0
		var y: float = 0.15
		var n: int = 0
		while y < door_h - 0.1 and n < 20:
			# Sized against the SPAN, not against a comfortable-looking number. At
			# 0.2-0.46 on a 6 m opening the pieces nibbled an edge that still read as
			# ruled; a jamb has to lose its line, so the biggest bites take most of a
			# metre. The player capsule wants 1 m and the opening keeps 4.4 at worst.
			var s: float = rng.randf_range(0.34, 0.78)
			# Bite bounded BY THE CHUNK. Letting it reach 0.8 m while the piece measured
			# 0.34 left rock hanging in the opening with nothing behind it — the
			# floating stones the owner spotted at the mouth. A piece that protrudes
			# from an edge stays attached to that edge.
			var bite: float = rng.randf_range(0.0, s * 0.7)
			_rock_chunk_into(st,
				Vector3(x_face + rng.randf_range(-0.35, 0.35), floor_y + y,
					pos.z + sgn * (door_w * 0.5 - bite)),
				Vector3(s * 1.4, s, s), 400 + k * 40 + n)
			y += rng.randf_range(0.22, 0.5)
			n += 1

	# Along the head of the opening, hanging down. A lintel of rock is never level:
	# it follows the bed the roof happened to part along.
	var z: float = -door_w * 0.5
	var m: int = 0
	while z < door_w * 0.5 and m < 22:
		var s2: float = rng.randf_range(0.34, 0.80)
		# Same rule overhead: a block hanging further than its own size is a block with
		# nothing holding it.
		var drop: float = rng.randf_range(0.0, s2 * 0.75)
		_rock_chunk_into(st,
			Vector3(x_face + rng.randf_range(-0.35, 0.35), floor_y + door_h - drop,
				pos.z + z),
			Vector3(s2 * 1.4, s2, s2 * 1.3), 500 + m)
		z += rng.randf_range(0.3, 0.62)
		m += 1

	# And spoil heaped in the two bottom corners, where nobody sweeps.
	for k2 in range(2):
		var sgn2: float = -1.0 if k2 == 0 else 1.0
		for i in range(7):
			var s3: float = rng.randf_range(0.16, 0.36)
			_rock_chunk_into(st,
				# Inside the facade's 1 m thickness, so the piece is bedded in the wall
				# rather than parked in front of it.
				Vector3(x_face + rng.randf_range(-0.38, 0.38), floor_y + s3 * 0.15,
					pos.z + sgn2 * (door_w * 0.5 - rng.randf_range(0.0, 0.9))),
				Vector3(s3, s3 * 0.6, s3), 600 + k2 * 20 + i)

	var mi := MeshInstance3D.new()
	mi.name = "EntranceMouthRag"
	mi.mesh = st.commit()
	mi.material_override = _make_cave_material(COLOR_BORDER)
	add_child(mi)


## One angular chunk of spoil: a cube whose eight corners are each shoved somewhere
## else, so every face stays FLAT and every edge stays sharp.
##
## This is the shape smooth noise cannot make. Displacing a grid gave soft dunes and
## the owner read them as exactly that — rounded, sandy, wrong. Broken rock is facets
## and edges, because it fractures rather than erodes, and a mine floor is the rock
## that came out of the walls. Angularity is not a style choice here, it is what tells
## you the stuff was BROKEN.
func _rock_chunk_into(st: SurfaceTool, centre: Vector3, size: Vector3, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337 + seed_i
	var yaw: float = rng.randf_range(0.0, TAU)
	var basis := Basis(Vector3(0, 1, 0), yaw)
	basis = basis.rotated(Vector3(1, 0, 0), rng.randf_range(-0.35, 0.35))
	basis = basis.rotated(Vector3(0, 0, 1), rng.randf_range(-0.35, 0.35))

	var corner := PackedVector3Array()
	for i in range(8):
		var c := Vector3(
			-0.5 if (i & 1) == 0 else 0.5,
			-0.5 if (i & 2) == 0 else 0.5,
			-0.5 if (i & 4) == 0 else 0.5)
		# Each corner wanders on its own: a uniform wobble would just make a smaller,
		# rounder cube.
		c += Vector3(rng.randf_range(-0.26, 0.26), rng.randf_range(-0.26, 0.26),
			rng.randf_range(-0.26, 0.26))
		corner.append(centre + basis * (c * size))

	# Six quads, wound outward. No shared normals: flat shading IS the facet.
	const FACES: Array = [[0,2,3,1],[4,5,7,6],[0,1,5,4],[2,6,7,3],[0,4,6,2],[1,3,7,5]]
	for f in FACES:
		var a: Vector3 = corner[f[0]]
		var b: Vector3 = corner[f[1]]
		var c2: Vector3 = corner[f[2]]
		var d: Vector3 = corner[f[3]]
		var n: Vector3 = (b - a).cross(c2 - a).normalized()
		if n.dot(a - centre) < 0.0:
			n = -n
		for v in [a, b, c2, a, c2, d]:
			st.set_normal(n)
			st.set_uv(Vector2(v.x * 0.5, v.z * 0.5))
			st.add_vertex(v)


## Height of the rubble floor at (x, z). The mesh and the spoil scattered on it BOTH
## ask this, because the first version computed the surface in one place and dropped
## chunks at the old flat height in another — so raising the floor swallowed every
## chunk whole. One surface, one function.
func _floor_relief_y(x: float, z: float, pos: Vector3, floor_y: float,
		half_l: float, half_w: float, swell_n: FastNoiseLite, fine_n: FastNoiseLite,
		amp: float, lift: float) -> float:
	var across: float = (z - (pos.z - half_w)) / (2.0 * half_w)
	var tx: float = (x - (pos.x - half_l)) / (2.0 * half_l)
	var fall: float = -0.14 * (1.0 - across)
	var ditch: float = -0.22 * smoothstep(0.13, 0.0, across)
	# Heaped, not oscillating. A symmetric swell dips below the slab, and clamping
	# those dips is what produced the owner's "colocar un segmento y bajarlo": flat
	# polygonal bottoms with a hard rim, which read as pushed-down panels rather than
	# as holes. Mapped to [0, amp] the ground only ever RISES off the slab, which is
	# also the truer thing — spoil is material heaped ON a floor, and real hollows are
	# rare and cut by water, not by the same noise that makes the mounds.
	var swell: float = (swell_n.get_noise_2d(x, z) * 0.5 + 0.5) * amp
	var lump: float = fine_n.get_noise_2d(x, z) * amp * 0.45
	var rim: float = smoothstep(0.0, 0.14, minf(across, 1.0 - across))
	# Fades over the last ~7 m rather than the last 3, leaving a flat apron inside the
	# mouth. Not a concession to the test: an adit HAS a trodden flat near its portal,
	# because that is the stretch everything gets dragged over. It also happens to be
	# where a player-sized body was still catching on rising ground.
	# Fades over the last ~5.5 m. At 0.22 the ground was still 0.27 m proud 1.7 m
	# inside the mouth and a player-sized body caught on it, which the doorway test
	# reported with the exact offsets. An adit HAS a trodden flat by its portal, so
	# this is the shape as much as it is the fix.
	rim *= smoothstep(0.0, 0.35, 1.0 - tx)
	# LIFT rides the taper too. Left outside it, the floor stayed 0.45 m proud right at
	# the threshold and then fell away — a 79.5-degree face, which Godot reads as WALL,
	# i.e. the invisible barrier this entrance already lost a night to. Caught by
	# test_entrance_walkable.gd, which exists for precisely this.
	# The 2 cm base rides the taper as well. Left constant it was a 2 cm LIP at the
	# threshold, and the doorway test caught a player-sized body catching on exactly
	# that. At rim 0 the relief is now flush with the slab: nothing to trip on, and
	# nothing for the physics to call a wall.
	return maxf(floor_y + (0.02 + lift + fall + ditch + swell + lump) * rim, floor_y)


## Rubble-and-mud relief laid over the flat floor box. Visual only: the box keeps the
## collision, because a walking surface with bumps in it is how a player trips on
## nothing they can see.
##
## The dish toward one side is not decoration either — an adit drains, water being the
## first problem a real mine has, so the floor falls to a ditch along one wall.
func _build_floor_relief(pos: Vector3, floor_y: float, half_l: float, half_w: float) -> void:
	const NX := 30
	const NZ := 26
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.42        # ~2.4 m lumps: heaped spoil, not a pebbled surface
	noise.fractal_octaves = 3
	noise.seed = 5150
	# Broad swell, several metres per wave. This is the layer the floor was missing:
	# `noise` alone gives surface break-up, and break-up on a plane is still a plane.
	var swell_n: FastNoiseLite = FastNoiseLite.new()
	swell_n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	swell_n.frequency = 0.16       # ~6 m per wave: you walk UP one and DOWN the next
	swell_n.fractal_octaves = 2
	swell_n.seed = 5151
	# Amplitude was 0.075 m on the first pass and simply did not read: at eye height a
	# grazing light over 7 cm of relief shades almost identically to a plane, and the
	# owner still called the floor smooth. 0.18 m is the smallest that casts visible
	# shadow from a lantern at this height, and it stays well under the 0.35 m step a
	# player can no longer walk up — the relief is decoration, the box is the floor.
	# 0.42 m, up from 0.18. The old figure was chosen to be visible in a still; the
	# owner walked it and it still read flat, because a still shows shading and a walk
	# shows the CAMERA rising and falling. Bounded on purpose: over the 0.55 m between
	# grid samples this is a 37-degree slope at worst, under Godot's 45-degree wall
	# threshold, and no single step exceeds the 0.35 m a player can climb.
	var amp: float = 0.42

	# Covers the whole SLAB footprint, not just the room. The slab is dropped 0.9 m at
	# this level so it stops burying the relief, and anything the relief fails to cover
	# becomes a hole straight through to the prairie — which is what the first attempt
	# did, in green.
	const LIFT := 0.45
	var hw: float = half_w + 1.0
	# West of the room it overhangs to cover the slab. East it STOPS 1.6 m short of the
	# mouth: this mesh carries collision, and collision anywhere near the threshold is
	# the invisible barrier this entrance has already lost a night to. The doorway is
	# pure slab, dead level, and the relief fades into it well before the player gets
	# there. Verified by test_entrance_walkable.gd, which failed twice on the way here.
	var hl_w: float = half_l + 1.0
	var hl_e: float = half_l

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[PackedVector3Array] = []
	for j in range(NZ + 1):
		var tz: float = float(j) / float(NZ)
		var z: float = pos.z - hw - (2.0 * hw) * 0.0 + (2.0 * hw) * tz
		var row := PackedVector3Array()
		for i in range(NX + 1):
			var x: float = pos.x - hl_w + (hl_w + hl_e) * float(i) / float(NX)
			row.append(Vector3(x, _floor_relief_y(x, z, pos, floor_y, half_l, half_w,
				swell_n, noise, amp, LIFT), z))
		rows.append(row)

	for j in range(NZ):
		for i in range(NX):
			var a: Vector3 = rows[j][i]
			var b: Vector3 = rows[j][i + 1]
			var c: Vector3 = rows[j + 1][i + 1]
			var d: Vector3 = rows[j + 1][i]
			st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
			st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
	st.generate_normals()

	var mi := MeshInstance3D.new()
	mi.name = "EntranceFloorRelief"
	mi.mesh = st.commit()
	mi.material_override = _make_ballast_material()
	add_child(mi)
	# This one DOES take collision, unlike the wall shell. A floor you can see rolling
	# under you while you walk a flat plane is worse than a flat floor — the feet have
	# to agree with the eyes. It is safe here and not on the walls because the slope is
	# bounded by construction above, and because the mouth end is tapered to level.
	mi.create_trimesh_collision()

	# Spoil on top of the swell. The graded surface alone reads as ground; the chunks
	# are what say the ground is BROKEN ROCK. Weighted toward the walls, because that
	# is where muck ends up once a floor gets walked: the middle wears to a path.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8402
	var cst := SurfaceTool.new()
	cst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(120):
		var x: float = pos.x + rng.randf_range(-half_l, half_l)
		# Push toward a wall: squaring a signed unit keeps the sign and thins the middle.
		var u: float = rng.randf_range(-1.0, 1.0)
		var z: float = pos.z + signf(u) * (u * u) * half_w * 0.96
		var s: float = rng.randf_range(0.10, 0.34)
		# Bedded, not set down and not buried. Resting exactly on the plane reads as an
		# object placed on a floor; sunk to -0.16 of its size it flattened into brown
		# patches, which is where the first correction landed. Just under a tenth proud
		# keeps the facets catching light while the base disappears into the muck.
		var gy: float = _floor_relief_y(x, z, pos, floor_y, half_l, half_w,
			swell_n, noise, 0.42, 0.45)
		_rock_chunk_into(cst, Vector3(x, gy + s * 0.06, z),
			Vector3(s, s * rng.randf_range(0.45, 0.8), s * rng.randf_range(0.7, 1.3)), k)
	var chunks := MeshInstance3D.new()
	chunks.name = "EntranceFloorSpoil"
	chunks.mesh = cst.commit()
	chunks.material_override = _make_cave_material(COLOR_BORDER)
	add_child(chunks)


## A mine prop: a tree cut to length, not a piece of lumber.
##
## The boxes this replaces read as milled timber — "material muy caro para lo que
## son" (owner, 2026-08-19), and he is right about the economics. A mine takes the
## trunk that HOLDS; nobody planes it, and the bark often stays on. village_palisade
## says the same thing about real stockades: thick, ROUND, axe-cut tops whose height
## staggers log to log.
##
## Two properties do the work here, and both are structural rather than decorative:
##
##   * UVs run V ALONG THE AXIS, so the grain follows the piece. Under the triplanar
##     mapping used everywhere else the grain comes from world space, which gave the
##     collar beam the same grain as the posts holding it up. That is not merely
##     repetitive, it is impossible: timber is far stronger along the grain than
##     across it, and a beam grained crosswise splits under its own load. Grain
##     direction is a claim about how the piece carries weight.
##   * Every log is DIFFERENT. Radius, taper, lean and grain offset all come off the
##     seed, because a stand of identical props is the "puestos ahí nomás" the owner
##     named — pieces imported into a place rather than cut for it.
func _add_log(node_name: String, base_pos: Vector3, axis: Vector3, length: float,
		radius: float, seed_i: int) -> MeshInstance3D:
	const SIDES := 9          # enough to lose the box silhouette, few enough to stay M3
	const RINGS := 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 77000 + seed_i

	var taper: float = rng.randf_range(0.80, 0.93)     # trees narrow toward the top
	var lean: float = rng.randf_range(-0.035, 0.035)   # nothing stands perfectly plumb
	var v_off: float = rng.randf()                     # grain does not start at the same knot

	var up: Vector3 = axis.normalized()
	var side: Vector3 = up.cross(Vector3(0, 1, 0))
	if side.length_squared() < 0.001:
		side = up.cross(Vector3(1, 0, 0))
	side = side.normalized()
	var fwd: Vector3 = up.cross(side).normalized()

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[PackedVector3Array] = []
	for r in range(RINGS + 1):
		var t: float = float(r) / float(RINGS)
		var rad: float = radius * lerpf(1.0, taper, t) * rng.randf_range(0.94, 1.06)
		var centre: Vector3 = base_pos + up * (length * t) + side * (lean * length * t)
		var row := PackedVector3Array()
		for i in range(SIDES):
			var a: float = TAU * float(i) / float(SIDES)
			var knot: float = 1.0 + sin(a * 3.0 + t * 5.0) * 0.05   # shallow flutes, like bark
			row.append(centre + (side * cos(a) + fwd * sin(a)) * rad * knot)
		pts.append(row)

	for r in range(RINGS):
		for i in range(SIDES):
			var i2: int = (i + 1) % SIDES
			var a: Vector3 = pts[r][i]
			var b: Vector3 = pts[r][i2]
			var c: Vector3 = pts[r + 1][i2]
			var d: Vector3 = pts[r + 1][i]
			# U wraps the girth, V climbs the length: the grain runs with the trunk.
			var u1: float = float(i) / float(SIDES)
			var u2: float = float(i + 1) / float(SIDES)
			var v1: float = v_off + (length * float(r) / float(RINGS)) * 0.55
			var v2: float = v_off + (length * float(r + 1) / float(RINGS)) * 0.55
			st.set_uv(Vector2(u1, v1)); st.add_vertex(a)
			st.set_uv(Vector2(u2, v1)); st.add_vertex(b)
			st.set_uv(Vector2(u2, v2)); st.add_vertex(c)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(a)
			st.set_uv(Vector2(u2, v2)); st.add_vertex(c)
			st.set_uv(Vector2(u1, v2)); st.add_vertex(d)

	# Axe-cut ends, capped flat. Not cones: village_palisade is explicit that a real
	# cut is a shallow rough facet and that a row of tidy cones was the tell of an
	# invented shape.
	for r in [0, RINGS]:
		var centre2: Vector3 = base_pos + up * (length * float(r) / float(RINGS)) \
			+ side * (lean * length * float(r) / float(RINGS))
		for i in range(SIDES):
			var i2: int = (i + 1) % SIDES
			# Cap UVs by PLANAR projection onto the log's own cross-section, not the
			# (0.5, 0/1) line the first version used. That line fanned one column of
			# the bark map around the disc and came out as a radial starburst — the
			# owner saw it in game and read it exactly right: "es como estar viendo los
			# troncos desde dentro hacia afuera". A planar patch samples the map like
			# any other surface, so a cut end reads as rough sawn wood.
			var cu := func(v: Vector3) -> Vector2:
				var d: Vector3 = v - centre2
				return Vector2(0.5 + d.dot(side) * 0.7, 0.5 + d.dot(fwd) * 0.7)
			st.set_uv(cu.call(centre2)); st.add_vertex(centre2)
			if r == RINGS:
				st.set_uv(cu.call(pts[r][i])); st.add_vertex(pts[r][i])
				st.set_uv(cu.call(pts[r][i2])); st.add_vertex(pts[r][i2])
			else:
				st.set_uv(cu.call(pts[r][i2])); st.add_vertex(pts[r][i2])
				st.set_uv(cu.call(pts[r][i])); st.add_vertex(pts[r][i])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = _make_log_material(seed_i)
	add_child(mi)
	return mi


## Bark, not sawn boards, and NOT triplanar: the log carries its own UVs so the grain
## goes where the mesh says. A small per-log tint keeps two neighbours from reading as
## the same tree twice.
func _make_log_material(seed_i: int) -> StandardMaterial3D:
	var key: int = seed_i % 4
	if _log_mats.has(key):
		return _log_mats[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 91000 + key
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.from_hsv(0.075 + rng.randf_range(-0.012, 0.012),
		0.30 * 0.35, rng.randf_range(0.86, 1.0))
	mat.metallic = 0.0
	mat.albedo_texture = _finish_tex("bark_brown_01", "diff")
	mat.normal_enabled = true
	mat.normal_texture = _finish_tex("bark_brown_01", "nor")
	mat.roughness_texture = _finish_tex("bark_brown_01", "rough")
	_log_mats[key] = mat
	return mat


var _log_mats: Dictionary = {}


## Height of the vault directly above `z`, in metres over the floor. The single place
## the arch is solved, so anything that has to LAND on the rock — a prop, a lamp
## bracket, a hanging root — asks instead of assuming. Assuming is what buried one set
## of posts and left their collar in mid-air.
func _vault_y(z: float, half_w: float, h: float) -> float:
	var c: float = clampf(absf(z) / maxf(half_w, 0.001), 0.0, 1.0)
	# Inverse of the ring: z = -half_w * cos(a), so sin(a) = sqrt(1 - (z/half_w)^2).
	return GALLERY_H_SPRING + (h - GALLERY_H_SPRING) * sqrt(maxf(0.0, 1.0 - c * c))


func _gallery_ring(half_w: float, h: float, h_spring: float, arch_steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	const WALL_STEPS := 3
	for i in range(WALL_STEPS):
		pts.append(Vector2(-half_w, h_spring * float(i) / float(WALL_STEPS)))
	# Half ellipse: a=0 sits on the left springing, a=PI/2 is the crown, a=PI the right.
	for i in range(arch_steps + 1):
		var a: float = PI * float(i) / float(arch_steps)
		pts.append(Vector2(-half_w * cos(a), h_spring + (h - h_spring) * sin(a)))
	for i in range(WALL_STEPS, 0, -1):
		pts.append(Vector2(half_w, h_spring * float(i - 1) / float(WALL_STEPS)))
	return pts


## Inward normal at ring point `i`, in the ZY plane. Derived from the tangent and then
## flipped toward the interior, rather than left to generate_normals(): the shell is
## seen only from inside, and a normal set that points outward lights the room as if
## every surface faced away from it.
func _ring_normal(ring: PackedVector2Array, i: int, h_spring: float) -> Vector2:
	var prev: Vector2 = ring[maxi(i - 1, 0)]
	var next: Vector2 = ring[mini(i + 1, ring.size() - 1)]
	var tangent: Vector2 = next - prev
	if tangent.length_squared() < 0.000001:
		return Vector2(0.0, 1.0)
	var n := Vector2(tangent.y, -tangent.x).normalized()
	if n.dot(Vector2(0.0, h_spring * 0.5) - ring[i]) < 0.0:
		n = -n
	return n


## The excavated shell: walls and vault as one swept mesh, replacing the roof box, the
## two side walls and the west wall. `displace` is the amplitude in metres of the
## surface break-up; 0 gives a clean gallery (finish 2), above 0 gives hand-picked rock
## (finish 3). The floor stays a separate box — it carries ballast, not wall rock.
func _build_gallery_shell(pos: Vector3, floor_y: float, half_l: float, half_w: float,
		h: float, displace: float) -> void:
	const ARCH_STEPS := 18
	const LEN_STEPS := 26

	var ring: PackedVector2Array = _gallery_ring(half_w, h, GALLERY_H_SPRING, ARCH_STEPS)
	var rings: int = ring.size()

	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.28          # ~3.5 m per lobe: the decimetre-to-metre swells the
	noise.fractal_octaves = 3       # references show, not a pebbled surface
	noise.seed = 20260819

	# Every vertex up front, so the triangle pass can just index them and both the
	# position and its displaced normal stay consistent across shared edges.
	var pts: Array[PackedVector3Array] = []
	var nrm: Array[PackedVector3Array] = []
	for j in range(LEN_STEPS + 1):
		var x: float = pos.x - half_l + (2.0 * half_l) * float(j) / float(LEN_STEPS)
		var row := PackedVector3Array()
		var nrow := PackedVector3Array()
		for i in range(rings):
			var n2: Vector2 = _ring_normal(ring, i, GALLERY_H_SPRING)
			var n3 := Vector3(0.0, n2.y, n2.x)
			var p := Vector3(x, floor_y + ring[i].y, pos.z + ring[i].x)
			if displace > 0.0:
				# Taper to zero at both ends of the sweep so the shell still meets the
				# facade and the west cap on a clean seam. A displaced rim would open
				# gaps exactly where the player walks through.
				var t: float = float(j) / float(LEN_STEPS)
				var taper: float = smoothstep(0.0, 0.12, t) * smoothstep(0.0, 0.12, 1.0 - t)
				# ...and to zero at the wall feet, so the shell keeps meeting the floor.
				var foot: float = smoothstep(0.0, 0.5, ring[i].y)
				p += n3 * noise.get_noise_3d(p.x, p.y, p.z) * displace * taper * foot
			row.append(p)
			nrow.append(n3)
		pts.append(row)
		nrm.append(nrow)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(LEN_STEPS):
		for i in range(rings - 1):
			var a: Vector3 = pts[j][i]
			var b: Vector3 = pts[j][i + 1]
			var c: Vector3 = pts[j + 1][i + 1]
			var d: Vector3 = pts[j + 1][i]
			var na: Vector3 = nrm[j][i]
			var nb: Vector3 = nrm[j][i + 1]
			var nc: Vector3 = nrm[j + 1][i + 1]
			var nd: Vector3 = nrm[j + 1][i]
			st.set_normal(na); st.add_vertex(a)
			st.set_normal(nb); st.add_vertex(b)
			st.set_normal(nc); st.add_vertex(c)
			st.set_normal(na); st.add_vertex(a)
			st.set_normal(nc); st.add_vertex(c)
			st.set_normal(nd); st.add_vertex(d)

	# West cap — the dead end of the adit, a fan from the last ring to its centre.
	var cap_c := Vector3(pos.x - half_l, floor_y + GALLERY_H_SPRING * 0.9, pos.z)
	var cap_n := Vector3(1.0, 0.0, 0.0)   # faces back down the gallery, into the room
	for i in range(rings - 1):
		st.set_normal(cap_n); st.add_vertex(cap_c)
		st.set_normal(cap_n); st.add_vertex(pts[0][i + 1])
		st.set_normal(cap_n); st.add_vertex(pts[0][i])

	var mesh: ArrayMesh = st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "EntranceGalleryShell"
	mi.mesh = mesh
	var mat: StandardMaterial3D = _make_cave_material(COLOR_BORDER).duplicate()
	# Seen only from inside, and a winding mistake here would make the whole room
	# vanish rather than look wrong. At ~1.7k triangles the doubled overdraw is free,
	# and the explicit normals above mean lighting does not depend on the winding.
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)
	# No collision on purpose. The backing boxes already carry it, and a trimesh of
	# DISPLACED rock is precisely the shape a player snags on — the doorway saga of
	# 2026-08-08 was three chained bugs of exactly that kind. Rock you can see and
	# cannot catch on beats rock that is honest and traps you.


func _build_entrance(poi: POISystem.POI) -> void:
	var pos: Vector3 = poi.position
	# Misma cota que usó el tallado del terreno. Recalcularla acá a partir de pos.y
	# sería una segunda fuente de verdad, y bastaría un metro de diferencia para que
	# el piso de piedra quedara flotando sobre el fondo de la trinchera.
	var floor_y: float = _entrance_floor_y
	var half_l: float = ENTRANCE_HALL_LEN * 0.5
	var half_w: float = ENTRANCE_HALL_HALF_W
	var h: float = ENTRANCE_HALL_H
	var t: float = 1.0                    # espesor de muro/losa
	var door_w: float = 6.0
	var door_h: float = 3.5

	# ── Caja de la sala ────────────────────────────────────────────────────────
	# COLOR_BORDER, no COLOR_ROCK: el gris neutro 0.502 es exactamente lo que se leía
	# como hormigón (reportado 2026-08-01). La piedra de caverna ya existe en la
	# paleta, es más cálida y más oscura, y hace juego con el borde del mapa.
	# The slab stays put. Dropping it to make room for the relief exposed the PRAIRIE
	# TERRAIN underneath — the carve leaves ground at that level, so the room filled
	# with green. The relief rises above the slab instead; see _build_floor_relief.
	var slab_drop: float = 0.0
	var floor_box: CSGBox3D = _add_cave_csg_box("EntranceFloor",
		Vector3(pos.x, floor_y - t * 0.5 - slab_drop, pos.z),
		Vector3(ENTRANCE_HALL_LEN + t * 2.0, t, half_w * 2.0 + t * 2.0), COLOR_BORDER, true)
	# Gravel underfoot, not the wall rock. Below finish level 1 this returns the wall
	# material, so the baseline is byte-identical to what shipped.
	floor_box.material_override = _make_ballast_material()

	if ENTRANCE_FINISH >= 3:
		# A mine floor is rubble and mud, never a plane. The box keeps the collision —
		# a displaced walking surface is how a player trips on nothing — and this rides
		# 2 cm above it purely as relief, dished toward one side because a real adit
		# drains: water is a mine's first problem, and the floor slopes to the ditch.
		_build_floor_relief(pos, floor_y, half_l, half_w)

	# The boxes stay at every finish level, and above level 1 they stop being the
	# visible surface and become BACKING. They are 1 m thick and solid, and that
	# thickness is load-bearing in a way the first shell attempt missed: it plugs the
	# space between the room and the carved trench. A zero-thickness shell on its own
	# let the prairie show through around the portal — measured, not guessed, by
	# shooting 01_inside_to_portal at level 1 and level 3 side by side.
	#
	# They also keep the collision. The vault dips to the springing line at the walls
	# while the box ceiling stays flat at h, so a player cannot bump the rock they can
	# see up there — an acceptable trade at a ceiling nobody touches, and far cheaper
	# than a trimesh of the displaced shell.
	_add_cave_csg_box("EntranceRoof",
		Vector3(pos.x, floor_y + h + t * 0.5, pos.z),
		Vector3(ENTRANCE_HALL_LEN + t * 2.0, t, half_w * 2.0 + t * 2.0), COLOR_BORDER, true)

	for side in [-1.0, 1.0]:
		_add_cave_csg_box("EntranceWall%s" % ("N" if side < 0 else "S"),
			Vector3(pos.x, floor_y + h * 0.5, pos.z + side * (half_w + t * 0.5)),
			Vector3(ENTRANCE_HALL_LEN + t * 2.0, h, t), COLOR_BORDER, true)

	_add_cave_csg_box("EntranceWallW",
		Vector3(pos.x - half_l - t * 0.5, floor_y + h * 0.5, pos.z),
		Vector3(t, h, half_w * 2.0), COLOR_BORDER, true)

	if ENTRANCE_FINISH >= 2:
		# The excavated surface, built just inside the boxes. The boxes are what
		# produced the 90-degree corners the owner kept naming, and no amount of
		# texture reaches a silhouette, so the SECTION changes. Level 3 adds the
		# displacement that makes it read hand-picked rather than bored — construction
		# stage A of _entrance_antechamber.md.
		var displace: float = 0.32 if ENTRANCE_FINISH >= 3 else 0.0
		_build_gallery_shell(pos, floor_y, half_l, half_w, h, displace)

	# ── Marcos de mina adentro ────────────────────────────────────────────────
	# Sin esto la sala vuelve a ser una caja lisa: la roca sola no tiene escala, y
	# 16 m de pared plana se leen igual de largos que 5. Los marcos repetidos son
	# lo que da el ritmo y dice de una que esto es una galería apuntalada.
	var set_post: float = 0.55
	# Where the posts stand, and how tall, both follow the SECTION.
	#
	# Two wrong versions preceded this one, and both are worth naming. Posts sized for
	# a flat ceiling stand BURIED once the ceiling curves, with their collar hanging in
	# the open — the floating-pillar defect from the playtest, reintroduced by me the
	# moment the vault landed. Then posts cut to the springing line put a 14 m collar
	# beam at 1.55 m, dead level with the eye: three of those read as a plank wall
	# across the room.
	#
	# The mistake behind both was borrowing the shape of a narrow gallery. A three-piece
	# set spanning wall to wall is right for a 3 m drift; this is a 14 m CHAMBER, and
	# what holds a chamber up is free-standing props inland of the walls, each cut to
	# the rock directly above it. So the prop stands where the vault is still high, its
	# height is SOLVED from the vault equation rather than typed, and the collar clears
	# a head by metres instead of blocking the room.
	var prop_z: float = half_w * 0.72
	var set_h: float = h - 0.45
	if ENTRANCE_FINISH >= 2:
		set_h = _vault_y(prop_z, half_w, h) - 0.12   # 12 cm of bite into the rock
	for i in range(3):
		var sx: float = pos.x + (float(i) - 1.0) * 5.0
		var post_z: float = (prop_z if ENTRANCE_FINISH >= 2 else half_w - set_post * 0.5 - 0.05)
		if ENTRANCE_FINISH >= 2:
			# Round logs. Each post is cut to the rock ABOVE IT, so a set standing where
			# the vault is lower is a shorter set — the frame answers to the excavation
			# instead of being dropped into it.
			for k in range(2):
				var sgn: float = -1.0 if k == 0 else 1.0
				var pz: float = pos.z + sgn * post_z
				var post_h: float = _vault_y(post_z, half_w, h) - 0.12
				_add_log("EntranceProp%d%d" % [i, k],
					Vector3(sx, floor_y, pz), Vector3(0, 1, 0), post_h, 0.26, i * 2 + k)
			# The collar is a log laid ACROSS, so its grain runs along the span it
			# carries — the posts' grain runs vertically. Two pieces of the same tree
			# used two different ways, which is the whole point.
			var collar_y: float = floor_y + _vault_y(post_z, half_w, h) - 0.12
			_add_log("EntranceCollar%d" % i,
				Vector3(sx, collar_y, pos.z - post_z - 0.26), Vector3(0, 0, 1),
				post_z * 2.0 + 0.52, 0.22, 60 + i)
		else:
			for side in [-1.0, 1.0]:
				_add_timber_box("EntranceSetPost%d%s" % [i, "N" if side < 0 else "S"],
					Vector3(sx, floor_y + set_h * 0.5, pos.z + side * post_z),
					Vector3(set_post, set_h, set_post), COLOR_TIMBER, true)
			_add_timber_box("EntranceSetCap%d" % i,
				Vector3(sx, floor_y + set_h + 0.22, pos.z),
				Vector3(set_post, 0.45, half_w * 2.0), COLOR_TIMBER, false)

	# ── Fachada este: dos jambas dejando el vano, más el dintel ────────────────
	# La estructura que tapa (jambas + dintel) es tablonería, no piedra: esto es un
	# socavón de mina, y lo que sostiene la tierra a los costados del vano son tablas
	# horizontales trabadas contra los postes, no un muro labrado.
	var x_face: float = pos.x + half_l + t * 0.5
	var jamb_w: float = half_w - door_w * 0.5
	if ENTRANCE_FINISH >= 3:
		# Lagging as individual BOARDS, not one box with a plank photograph on it.
		# That box was the last perfectly-made thing in the room, and the owner named
		# the whole class: "todo lo que me hace es como muro, piedra, muralla, vigas,
		# todo eso lo hace perfecto, y eso no es así en la vida real". A texture of
		# planks on a flat slab is a picture of carpentry; boards of unequal width,
		# each proud or shy of its neighbour by a centimetre and none quite plumb, is
		# carpentry. The irregularity has to live in the GEOMETRY or it reads as
		# wallpaper.
		var rng := RandomNumberGenerator.new()
		rng.seed = 4711
		for side in [-1.0, 1.0]:
			var z0: float = pos.z + side * (door_w * 0.5)
			var laid: float = 0.0
			var n: int = 0
			while laid < jamb_w - 0.02 and n < 24:
				var bw: float = minf(rng.randf_range(0.18, 0.38), jamb_w - laid)
				_add_timber_box("EntranceLag%s%d" % ["N" if side < 0 else "S", n],
					Vector3(x_face + rng.randf_range(-0.05, 0.05),
						floor_y + h * 0.5 + rng.randf_range(-0.04, 0.04),
						z0 + side * (laid + bw * 0.5)),
					Vector3(t * rng.randf_range(0.75, 1.0), h + rng.randf_range(-0.12, 0.0),
						bw * 0.94), COLOR_TIMBER_DARK, true)
				laid += bw
				n += 1
		# The panel over the door, boarded the same way but laid flat.
		var over_h: float = h - door_h
		var stacked: float = 0.0
		var m: int = 0
		while stacked < over_h - 0.02 and m < 16:
			var bh: float = minf(rng.randf_range(0.16, 0.34), over_h - stacked)
			_add_timber_box("EntranceLagOver%d" % m,
				Vector3(x_face + rng.randf_range(-0.05, 0.05),
					floor_y + door_h + stacked + bh * 0.5, pos.z + rng.randf_range(-0.05, 0.05)),
				Vector3(t * rng.randf_range(0.75, 1.0), bh * 0.94,
					door_w + rng.randf_range(-0.2, 0.1)), COLOR_TIMBER_DARK, true)
			stacked += bh
			m += 1
	else:
		for side in [-1.0, 1.0]:
			_add_timber_box("EntranceJamb%s" % ("N" if side < 0 else "S"),
				Vector3(x_face, floor_y + h * 0.5,
					pos.z + side * (door_w * 0.5 + jamb_w * 0.5)),
				Vector3(t, h, jamb_w), COLOR_TIMBER_DARK, true)
		_add_timber_box("EntranceLintelFill",
			Vector3(x_face, floor_y + door_h + (h - door_h) * 0.5, pos.z),
			Vector3(t, h - door_h, door_w), COLOR_TIMBER_DARK, true)

	# ── Entibado: el marco de mina que se lee en silueta ──────────────────────
	# El marco NO va pegado a la fachada. La costura de la loma cae en mouth.x + 1.0
	# y al oeste de ahí hay tierra maciza hasta la superficie: un poste plantado en
	# la cara de piedra queda literalmente ENTERRADO, y desde el camino la entrada
	# vuelve a leerse como una ranura negra bajo una tapa de madera (medido con el
	# harness, 2026-08-07). Va parado en la trinchera abierta, al este de la costura,
	# como el castillete de una bocamina: el marco adelante, el socavón detrás.
	var x_frame: float = x_face + 1.6
	var post_side: float = 0.75
	# Más alto que el vano a propósito. Si el marco termina a la altura de la puerta
	# queda debajo del alero de tierra y no se recorta contra nada; sobresaliendo,
	# se ve el travesaño contra el cielo desde el otro lado de la pradera.
	var post_h: float = door_h + 1.8
	var post_z: float = door_w * 0.5 + post_side * 0.5 + 0.1
	if ENTRANCE_FINISH >= 3:
		# The headframe in logs. It was the most conspicuously milled thing left
		# outside — square posts, a square beam, square braces, all plumb — and it is
		# the FIRST structure a player ever sees, at the mouth, against the sky. A
		# bocamina is trunks stood up and lashed: nothing is square, nothing is plumb,
		# and the two posts are not the same tree.
		for k in range(2):
			var sgn: float = -1.0 if k == 0 else 1.0
			_add_log("EntrancePost%d" % k,
				Vector3(x_frame, floor_y, pos.z + sgn * post_z),
				Vector3(0, 1, 0), post_h, 0.36, 200 + k)
			# Brace: the angle is what says this is CARRYING something. Without it the
			# frame is a U and reads as a prop from a set.
			var ang: float = deg_to_rad(38.0)
			_add_log("EntranceBrace%d" % k,
				Vector3(x_frame, floor_y + post_h - 2.1, pos.z + sgn * (post_z - 0.15)),
				Vector3(0.0, cos(ang), -sgn * sin(ang)), 2.3, 0.17, 210 + k)
		# Head beam laid across, grain along its span, overhanging both posts the way
		# a log cut long does — nobody trims the ends flush on a mine portal.
		_add_log("EntranceHeadBeam",
			Vector3(x_frame, floor_y + post_h + 0.32, pos.z - post_z - 1.45),
			Vector3(0, 0, 1), post_z * 2.0 + 2.9, 0.30, 220)
	else:
		for side in [-1.0, 1.0]:
			_add_timber_box("EntrancePost%s" % ("N" if side < 0 else "S"),
				Vector3(x_frame, floor_y + post_h * 0.5, pos.z + side * post_z),
				Vector3(post_side, post_h, post_side), COLOR_TIMBER, true)

			# Tornapunta: sin ella el marco es una U y se lee como utilería. El ángulo
			# es lo que dice "esto está aguantando peso".
			var brace: CSGBox3D = _add_timber_box("EntranceBrace%s" % ("N" if side < 0 else "S"),
				Vector3(x_frame, floor_y + post_h - 1.25, pos.z + side * (post_z - 0.62)),
				Vector3(0.42, 1.9, 0.36), COLOR_TIMBER, false)
			brace.rotation.x = -side * deg_to_rad(38.0)

		# Viga cabecera, apoyada sobre los postes y volando un poco a cada lado.
		_add_timber_box("EntranceHeadBeam",
			Vector3(x_frame, floor_y + post_h + 0.4, pos.z),
			Vector3(0.95, 0.8, door_w + 2.9), COLOR_TIMBER, true)

	# _build_mouth_rag() is DISABLED, not deleted. Seen in the running game it read as
	# flat angular shards stuck around the opening — the owner's "piedras flotando... se
	# ve medio rarito" — because the chunks are flattened boxes hung in open air at the
	# facade plane, and edge-on a flattened box is a shard. Three rounds of tuning
	# their size and bite did not change what they fundamentally are.
	#
	# The lesson is about the approach, not the numbers: an opening is made irregular by
	# SHAPING THE OPENING, not by parking decoration around a rectangle. That needs the
	# facade hole itself to be cut from a mesh, which is real work rather than a patch,
	# so it waits instead of shipping as debris.
	if false:
		_build_mouth_rag(pos, floor_y, x_face, door_w, door_h)

	# Umbral: marca dónde termina la trinchera y empieza el piso construido.
	_add_timber_box("EntranceSill",
		Vector3(x_face + 0.5, floor_y + 0.12, pos.z),
		Vector3(1.1, 0.24, door_w + 1.4), COLOR_TIMBER_DARK, false)

	# ── Faroles del vano ──────────────────────────────────────────────────────
	# Sin luz acá afuera la entrada entera se lee como una mancha negra bajo la
	# loma: la madera está construida pero no se ve, y desde el camino sigue sin
	# leerse por dónde entrar. Dos faroles colgados de los postes hacen las dos
	# cosas a la vez — recortan el entibado y dicen "acá hay alguien" desde lejos.
	for side in [-1.0, 1.0]:
		var lantern_pos: Vector3 = Vector3(
			x_frame + 0.6, floor_y + post_h - 1.0, pos.z + side * (post_z + 0.15))

		var lamp_body: CSGBox3D = _add_timber_box("EntranceLantern%s" % ("N" if side < 0 else "S"),
			lantern_pos, Vector3(0.34, 0.42, 0.34), COLOR_TIMBER_DARK, false)
		var glow: StandardMaterial3D = StandardMaterial3D.new()
		glow.albedo_color = Color(0.85, 0.62, 0.30)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.72, 0.36)
		glow.emission_energy_multiplier = 1.6
		lamp_body.material_override = glow

		var lantern: OmniLight3D = OmniLight3D.new()
		lantern.name = "EntranceLanternLight%s" % ("N" if side < 0 else "S")
		lantern.light_color = Color(1.0, 0.80, 0.55)
		# 16 m of range in a 16 m room lit every corner evenly, which is the opposite
		# of what a lamp does and what the reference photographs show: pools with black
		# between them. Pulled back so the light falls off inside the room and the
		# darkness has somewhere to live. Energy up to keep the pool itself bright —
		# a dimmer even light would just be a duller even light.
		lantern.light_energy = 6.5
		lantern.omni_range = 9.0
		lantern.position = lantern_pos
		add_child(lantern)

	# ── Portal al fondo: la conexión con la Ciudad de la Torre ────────────────
	var portal: CSGBox3D = CSGBox3D.new()
	portal.name = "EntrancePortal"
	portal.size = Vector3(0.3, 3.4, 4.6)
	portal.position = Vector3(pos.x - half_l + 0.2, floor_y + 1.7, pos.z)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	# Energía baja a propósito: a 2.2 el portal se quemaba a blanco puro y perdía la
	# forma — leías un fogonazo, no una puerta. La sensación de "está encendido" la
	# da la luz que tira sobre la piedra, no el brillo del panel.
	pmat.albedo_color = Color(0.16, 0.34, 0.58)
	pmat.emission_enabled = true
	pmat.emission = Color(0.30, 0.56, 0.85)
	pmat.emission_energy_multiplier = 0.85
	portal.material_override = pmat
	add_child(portal)

	var plight: OmniLight3D = OmniLight3D.new()
	plight.name = "EntrancePortalLight"
	plight.light_color = Color(0.55, 0.78, 1.0)
	plight.light_energy = 3.2
	plight.omni_range = 20.0
	plight.position = Vector3(pos.x - half_l + 1.6, floor_y + 2.2, pos.z)
	add_child(plight)

	# Sin esto la sala es una caja negra: el jugador aparece adentro y no ve nada.
	for side in [-1.0, 1.0]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.name = "EntranceLamp%s" % ("N" if side < 0 else "S")
		lamp.light_color = Color(1.0, 0.86, 0.62)
		lamp.light_energy = 1.5
		lamp.omni_range = 13.0
		lamp.position = Vector3(pos.x + half_l * 0.35, floor_y + h - 1.0, pos.z + side * (half_w - 1.5))
		add_child(lamp)

	# ── Pavimento de la trinchera ─────────────────────────────────────────────
	# El terreno excavado YA es la rampa por la que se camina (la pendiente media
	# ronda los 15 grados, muy por debajo del floor_max_angle de 45). Estas losas
	# son revestimiento, sin colisión: cada una lee la altura real del terreno en su
	# centro, así que siguen la curva smoothstep en vez de cortarla como haría una
	# rampa recta.
	_build_entrance_mound()

	var mouth: Vector3 = _entrance_mouth()
	_build_entrance_paving(mouth, door_w)


## Pavimento de la trinchera, como TIRA DE MALLA continua.
##
## Antes eran 14 cajas apoyadas, cada una leyendo la altura del terreno en su centro.
## Eso se escalonaba, y las dos vueltas de parche —losas más gruesas, después losas
## solapadas— sólo escondían el escalón mientras el terreno fuera suave. Al subir
## TERRAIN_RESOLUTION a 128 el terreno gana definición, baja más rápido entre centros,
## y el escalón volvió: desde adentro de la sala el camino se leía como una ESCALERA
## (reportado con captura por Joan, 2026-08-07).
##
## Una caja no puede seguir una curva. La tira sí: samplea el terreno en cada vértice,
## así que se apoya sobre la pendiente real en vez de aproximarla por tramos planos.
## Sin colisión — el terreno de abajo ya la da, y un segundo cuerpo sobre el mismo
## suelo es justamente lo que traba al jugador.
func _build_entrance_paving(mouth: Vector3, door_w: float) -> void:
	const PAVE_STEP: float = 1.2          # muestreo a lo largo; más fino que el terreno
	## 0.06 -> 0.28. No es margen anti z-fighting, es margen contra un DESACUERDO de
	## superficies: get_terrain_height interpola bilineal dentro de la celda, pero la
	## malla del terreno está triangulada, y el triángulo corta la celda por la diagonal.
	## Entre vértices las dos superficies difieren, y con celdas de 6.09 m en pendiente
	## esa diferencia pasa los 20 cm: el pavimento se hundía y reaparecía a pedazos
	## (visto en la captura oblicua del harness).
	const PAVE_LIFT: float = 0.28
	var half_w: float = (door_w + 1.0) * 0.5
	var nx: int = maxi(1, int(ceilf(ENTRANCE_TRENCH_RUN / PAVE_STEP)))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(nx):
		var xa: float = mouth.x + ENTRANCE_TRENCH_RUN * (float(i) / float(nx))
		var xb: float = mouth.x + ENTRANCE_TRENCH_RUN * (float(i + 1) / float(nx))
		var za: float = mouth.z - half_w
		var zb: float = mouth.z + half_w
		var v00 := Vector3(xa, get_terrain_height(xa, za) + PAVE_LIFT, za)
		var v10 := Vector3(xb, get_terrain_height(xb, za) + PAVE_LIFT, za)
		var v01 := Vector3(xa, get_terrain_height(xa, zb) + PAVE_LIFT, zb)
		var v11 := Vector3(xb, get_terrain_height(xb, zb) + PAVE_LIFT, zb)
		for v in [v00, v10, v11, v00, v11, v01]:
			st.set_uv(Vector2(v.x, v.z) * 0.35)
			st.add_vertex(v)

		# Skirts down both edges, to the terrain. PAVE_LIFT holds the strip 0.28 m
		# clear of the ground so it does not fight the terrain's triangulation, and
		# that gap is invisible from eye height — but the owner climbed the mound and
		# saw the whole thing as a slab hovering over grass, because from above you
		# look straight into the gap. A ribbon with sides is solid from every angle; a
		# floating plane is only solid from the angles you happened to shoot.
		for zz in [za, zb]:
			var top_a := Vector3(xa, get_terrain_height(xa, zz) + PAVE_LIFT, zz)
			var top_b := Vector3(xb, get_terrain_height(xb, zz) + PAVE_LIFT, zz)
			# A little BELOW the terrain, not exactly on it: the same triangulation
			# disagreement that forced the lift would otherwise open pinholes here.
			var bot_a := Vector3(xa, get_terrain_height(xa, zz) - 0.15, zz)
			var bot_b := Vector3(xb, get_terrain_height(xb, zz) - 0.15, zz)
			for v in [top_a, bot_a, bot_b, top_a, bot_b, top_b]:
				st.set_uv(Vector2(v.x + v.z, v.y) * 0.35)
				st.add_vertex(v)
	st.generate_normals()

	var mi := MeshInstance3D.new()
	mi.name = "EntrancePaving"
	mi.mesh = st.commit()
	# Duplicated so cull_disabled stays on the paving alone. The two skirts face
	# opposite ways, so one of them is wound inward whatever order I emit; culling off
	# costs nothing on a couple of hundred triangles and removes a whole class of
	# "solid from one side only" bug.
	var pave_mat: StandardMaterial3D = _make_cave_material(COLOR_BORDER).duplicate()
	pave_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = pave_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_ruins(poi: POISystem.POI) -> void:
	var pos: Vector3 = poi.position
	var sz: Vector2 = poi.size

	# Ground slab — thin, stays flat color (it's a floor, not a wall)
	_add_csg_box("RuinsGround", pos + Vector3(0, 0.02, 0),
		Vector3(sz.x, 0.04, sz.y), COLOR_RUIN, false)

	var wall_count: int = _rng.randi_range(5, 8)
	for i in range(wall_count):
		var ox: float = _rng.randf_range(-sz.x * 0.35, sz.x * 0.35)
		var oz: float = _rng.randf_range(-sz.y * 0.35, sz.y * 0.35)
		var wh: float = _rng.randf_range(1.5, 4.0)
		var ww: float = _rng.randf_range(4.0, 10.0)
		var wd: float = _rng.randf_range(0.5, 1.0)
		if _rng.randf() > 0.5:
			var tmp: float = ww; ww = wd; wd = tmp
		# FIX #5: ruins walls → cave stone material
		_add_cave_csg_box("RuinWall%d" % i, pos + Vector3(ox, wh * 0.5, oz),
			Vector3(ww, wh, wd), COLOR_RUIN, true)

	var well: CSGCylinder3D = CSGCylinder3D.new()
	well.name = "RuinsWell"
	well.radius = 1.2
	well.height = 1.2
	well.use_collision = true
	# FIX #5: well → cave stone material
	well.material_override = _make_cave_material(COLOR_ROCK)
	well.position = pos + Vector3(0, 0.6, 0)
	add_child(well)

	for i in range(4):
		var rx: float = _rng.randf_range(-sz.x * 0.3, sz.x * 0.3)
		var rz: float = _rng.randf_range(-sz.y * 0.3, sz.y * 0.3)
		var rs: float = _rng.randf_range(0.8, 1.8)
		# FIX #5: ruins rock rubble → cave stone material
		_add_cave_csg_box("RuinsRock%d" % i,
			pos + Vector3(rx, rs * 0.5, rz),
			Vector3(rs * 1.2, rs, rs), COLOR_ROCK_DARK, true)

func _build_boss_arena(poi: POISystem.POI) -> void:
	var pos: Vector3 = poi.position
	var sz: Vector2 = poi.size
	var hw: float = sz.x * 0.5
	var hd: float = sz.y * 0.5
	var wall_h: float = 6.0
	var wall_t: float = 1.2
	var first_child: int = get_child_count()   # everything added below is re-parented to the arena pivot

	# Ground slab — flat color OK (it's a floor surface)
	_add_csg_box("BossGround", pos + Vector3(0, 0.02, 0),
		Vector3(sz.x, 0.04, sz.y), COLOR_BOSS_WALL, false)

	# FIX #5: boss arena walls → cave stone material (not blockout flat gray)
	_add_cave_csg_box("BossWallN", pos + Vector3(0, wall_h * 0.5, -hd),
		Vector3(sz.x, wall_h, wall_t), COLOR_BOSS_WALL, true)
	_add_cave_csg_box("BossWallS", pos + Vector3(0, wall_h * 0.5, hd),
		Vector3(sz.x, wall_h, wall_t), COLOR_BOSS_WALL, true)
	_add_cave_csg_box("BossWallE", pos + Vector3(hw, wall_h * 0.5, 0),
		Vector3(wall_t, wall_h, sz.y), COLOR_BOSS_WALL, true)

	var gate_w: float = 12.0
	var side_len: float = (sz.y - gate_w) * 0.5
	_add_cave_csg_box("BossWallW_N",
		pos + Vector3(-hw, wall_h * 0.5, -(gate_w * 0.5 + side_len * 0.5)),
		Vector3(wall_t, wall_h, side_len), COLOR_BOSS_WALL, true)
	_add_cave_csg_box("BossWallW_S",
		pos + Vector3(-hw, wall_h * 0.5, gate_w * 0.5 + side_len * 0.5),
		Vector3(wall_t, wall_h, side_len), COLOR_BOSS_WALL, true)
	_add_cave_csg_box("BossWallW_Top",
		pos + Vector3(-hw, wall_h - 0.75, 0),
		Vector3(wall_t, 1.5, gate_w), COLOR_BOSS_WALL, true)

	for i in range(5):
		var rx: float = _rng.randf_range(-hw * 0.6, hw * 0.6)
		var rz: float = _rng.randf_range(-hd * 0.6, hd * 0.6)
		# FIX #5: rubble in boss arena → cave stone material
		_add_cave_csg_box("BossRubble%d" % i,
			pos + Vector3(rx, 0.5, rz),
			Vector3(_rng.randf_range(2.0, 4.0), 1.0, _rng.randf_range(1.5, 3.0)),
			COLOR_BOSS_WALL, true)

	# ── Boss spawn trigger ──────────────────────────────────────────
	# Area3D en la entrada del gate oeste. Spawnea al Rey Slime una sola vez
	# cuando el jugador cruza. El boss aparece en el centro de la arena.
	var trigger := Area3D.new()
	trigger.name = "BossSpawnTrigger"
	trigger.monitoring = true
	# El player está en collision_layer = 2 (las 7 escenas de clase la setean explícitamente).
	# Esto escaneaba la layer 1, así que el trigger NUNCA veía al jugador y el King Slime
	# NUNCA spawneaba: el boss del canon —"pelea OBLIGATORIA, el boss ES el paso"— era
	# inalcanzable salvo por _debug_spawn_king_slime(). El comentario viejo decía que el
	# player estaba en layer 1 "por default"; los .tscn dicen lo contrario.
	trigger.collision_mask = 2
	var trigger_shape := CollisionShape3D.new()
	var trigger_box := BoxShape3D.new()
	trigger_box.size = Vector3(wall_t * 3.0, wall_h, gate_w)
	trigger_shape.shape = trigger_box
	trigger.add_child(trigger_shape)
	trigger.position = pos + Vector3(-hw + wall_t * 0.5, wall_h * 0.5, 0)
	add_child(trigger)

	# King landmark placeholder (the throne / small building art is NOT built yet — p1_generacion.md
	# §5). The stairs to P2 appear behind it when the king dies (see _on_boss_died).
	_add_cave_csg_box("KingThronePlaceholder", pos + Vector3(hw - 10.0, 1.0, 0.0),
		Vector3(3.0, 2.0, 3.0), COLOR_RUIN, true)

	# The arena is modelled with its gate on the west side. The king sits near the wall, wherever
	# the seed put it, so turn the whole arena about its centre until the gate faces the map centre
	# (the way the player arrives): local -x -> world direction (-pos).normalized().
	var to_centre: Vector3 = -pos
	var pivot := Node3D.new()
	pivot.name = "BossArena"
	var kids: Array[Node] = []
	for i in range(first_child, get_child_count()):
		kids.append(get_child(i))
	add_child(pivot)
	pivot.position = pos
	pivot.rotation.y = atan2(to_centre.z, -to_centre.x)
	for k in kids:
		remove_child(k)
		(k as Node3D).position -= pos
		pivot.add_child(k)

	var spawn_center: Vector3 = pos + Vector3(0, 1.5, 0)
	var spawned := [false]  # Array wrapper para mutar desde lambda
	trigger.body_entered.connect(func(body: Node) -> void:
		if spawned[0]:
			return
		if not body.is_in_group("player"):
			return
		spawned[0] = true
		var king_scene: PackedScene = load("res://scenes/enemy/king_slime.tscn")
		if king_scene == null:
			push_error("floor1_prairie: no se pudo cargar king_slime.tscn")
			return
		var king: Node3D = king_scene.instantiate()
		# body_entered corre en flush de física: diferir add_child + posición juntos
		# evita "flushing queries" y el is_inside_tree del global_position pre-árbol.
		_spawn_king_deferred.call_deferred(king, spawn_center)
		trigger.set_deferred("monitoring", false)
	)

func _spawn_king_deferred(king: Node3D, pos: Vector3) -> void:
	if not is_instance_valid(king):
		return
	add_child(king)
	king.global_position = pos
	# Killing the boss opens the way down — that descent is where the run ends.
	# Bound to the boss instance rather than polling: die() emits this exactly once.
	if king is BaseEnemy:
		(king as BaseEnemy).died.connect(_on_boss_died)


## Reveals the descent in the arena the boss died in.
func _on_boss_died(boss: BaseEnemy) -> void:
	var descent := FloorDescent.new()
	descent.name = "FloorDescent"
	descent.from_floor = boss.enemy_tier
	# Offset from the corpse so the descent never spawns under the loot it just dropped.
	# Reuses the boss's own Y: it is standing on the arena's CSG slab, which is flat and
	# sits above the terrain heightmap — get_terrain_height() would sink the pit into it.
	var spot: Vector3 = boss.global_position + Vector3(0.0, 0.0, 6.0)
	add_child(descent)
	descent.global_position = spot


## Bandit camp dressing — delegates to VillageBuilder (2026-07-18), a terrain/
## biome-aware village generator that replaced the old ad-hoc fence-ring +
## flat-box layout. Structure (palisade ring, double-gate airlock, watchtower,
## central hut, inner ring, patches, scatter) lives in
## `game/scripts/village_builder.gd`; the "bandit_prairie" style Dictionary
## there carries all asset paths for this pack. See
## `game/docs/village_builder.md` and `game/docs/art/_references/bandit_camp/_synthesis.md`.
##
## Instances a real-prop PackedScene as pure set dressing — visual only, no
## collision (fence/banner/lantern are thin geometry; a solid StaticBody here
## risks snagging bandit AI pathing around the camp, which this dressing pass
## must not touch). `lean_rad` is an optional extra tilt around the prop's own
## yaw-relative forward axis — used by VillageBuilder's palisade jitter for the
## "desparejo" (uneven) look; 0.0 keeps the old straight-up behavior.
func _add_camp_prop(scene: PackedScene, node_name: String, world_pos: Vector3, rot_y: float, scale: float = 1.0, lean_rad: float = 0.0) -> void:
	if scene == null:
		return
	var inst: Node3D = scene.instantiate() as Node3D
	if inst == null:
		return
	inst.name = node_name
	var yaw_basis: Basis = Basis(Vector3.UP, rot_y)
	var prop_basis: Basis = yaw_basis.scaled(Vector3(scale, scale, scale))
	if lean_rad != 0.0:
		prop_basis = prop_basis.rotated(yaw_basis * Vector3.FORWARD, lean_rad)
	inst.transform = Transform3D(prop_basis, world_pos)
	inst.add_to_group("grounded")
	_scatter_apply_geo_flags(inst, 80.0)
	add_child(inst)

func _build_camp(poi: POISystem.POI) -> void:
	VillageBuilder.build(self, poi, get_terrain_height, _rng, _add_camp_prop, VillageBuilder.STYLE_BANDIT_PRAIRIE)

## Landmark tree uses a REAL scaled gltf, not the old green-box-on-a-stick.
## PURGA M3 (2026-08-07): era env_tree_common_01.gltf (CC0). Pasa a tree_prairie_wide,
## que el tree_pack construyó justamente como "shade tree in clearings, deliberately
## rare/standout" — el mismo rol de árbol-hito que cumplía el gigante.
## The landmark tree, BUILT at 22 m rather than scaled up to it (2026-08-08).
## It used to be env_tree_prairie_wide_01 — an 8.57 m tree — blown up x4.5 to
## 38.6 m. Under elastic self-similarity a trunk's buckling height goes with
## diameter^(2/3), so diameter has to grow as height^1.5: a uniform x4.5 leaves
## the giant with the trunk proportions of a tree a quarter its size, which is
## why it read as a blown-up toy instead of a colossus. The `ancient` stage in
## build_tree_pack.py builds it at height with the girth that height requires.
const SCENE_GIANT_TREE: PackedScene = preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_ancient_01.glb")

func _build_giant_tree(poi: POISystem.POI) -> void:
	var pos: Vector3 = poi.position

	# Landmark tree at its NATIVE 22 m — no scale factor. The old 4.5x blow-up is
	# gone: see SCENE_GIANT_TREE above for why scaling a tree is not the same as
	# growing one. A small per-instance jitter stays, because two colossi should
	# not be identical, but it is jitter now and not a size multiplier.
	var giant_scale: float = _rng.randf_range(0.94, 1.06)
	var tree: Node3D = SCENE_GIANT_TREE.instantiate() as Node3D
	if tree != null:
		var rot_y: float = _rng.randf() * TAU
		tree.transform = Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(giant_scale, giant_scale, giant_scale)), pos)
		tree.add_to_group("grounded")
		# D1: shadow-off + 120m visibility cull for the landmark tree
		_scatter_apply_geo_flags(tree, 120.0)
		add_child(tree)
		# Thick trunk collider — blocks the player at the base (canopy is overhead).
		# Wave1.5: radius 1.6→2.8 — enemies were clipping through the trunk/roots.
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 2.8
		cap.height = 12.0
		col.shape = cap
		col.position = Vector3(0.0, 6.0, 0.0)
		body.add_child(col)
		add_child(body)
		body.global_position = pos

	# Gnarled roots fanning from the base (kept — grounds the giant tree visually).
	for i in range(5):
		var angle: float = float(i) * TAU / 5.0 + _rng.randf_range(-0.2, 0.2)
		var root_len: float = _rng.randf_range(4.0, 7.0)
		_add_csg_box("GiantRoot%d" % i,
			pos + Vector3(cos(angle) * (3.0 + root_len * 0.5), 0.4, sin(angle) * (3.0 + root_len * 0.5)),
			Vector3(root_len, 0.8, 1.5), COLOR_GIANT_TRUNK, true)

func _build_altar(poi: POISystem.POI) -> void:
	var pos: Vector3 = poi.position

	var base: CSGCylinder3D = CSGCylinder3D.new()
	base.name = "AltarBase"
	base.radius = 3.0
	base.height = 0.4
	base.use_collision = true
	# Round-A #1: altar base uses cave material (worked stone platform)
	base.material_override = _make_cave_material(COLOR_ALTAR)
	base.position = pos + Vector3(0, 0.2, 0)
	add_child(base)

	# Round-A #1: altar stone and pillars use cave material
	_add_cave_csg_box("AltarStone", pos + Vector3(0, 0.9, 0),
		Vector3(1.5, 1.4, 1.5), COLOR_ALTAR, true)

	for i in range(4):
		var angle: float = float(i) * TAU / 4.0
		_add_cave_csg_box("AltarPillar%d" % i,
			pos + Vector3(cos(angle) * 2.2, 0.6, sin(angle) * 2.2),
			Vector3(0.5, 1.2, 0.5), COLOR_ROCK, true)

func _build_well(poi: POISystem.POI) -> void:
	var pos: Vector3 = poi.position

	var well: CSGCylinder3D = CSGCylinder3D.new()
	well.name = "WellStruct"
	well.radius = 1.0
	well.height = 1.0
	well.use_collision = true
	# Round-A #1: well structure uses cave material (rough stone ring)
	well.material_override = _make_cave_material(COLOR_ROCK)
	well.position = pos + Vector3(0, 0.5, 0)
	add_child(well)

	var water: CSGCylinder3D = CSGCylinder3D.new()
	water.name = "WellWater"
	water.radius = 0.8
	water.height = 0.05
	water.use_collision = false
	var water_mat: ShaderMaterial = ShaderMaterial.new()
	water_mat.shader = load("res://scenes/levels/water_toon.gdshader")
	water_mat.set_shader_parameter("water_color", COLOR_WATER)
	water.material_override = water_mat
	water.position = pos + Vector3(0, 0.3, 0)
	add_child(water)

## Radius at which the basin floor reaches `water_y` along `angle` from the oasis centre.
func _oasis_shore_radius(centre: Vector3, water_y: float, angle: float) -> float:
	var dir := Vector2(cos(angle), sin(angle))
	var r: float = 1.0
	while r < 42.0:
		if get_terrain_height(centre.x + dir.x * r, centre.z + dir.y * r) >= water_y - 0.02:
			return maxf(r - 0.2, 2.0)
		r += 0.5
	return 42.0


func _build_oasis_water(centre: Vector3, water_y: float, base_mat: ShaderMaterial) -> void:
	const N: int = 56
	var radii: Array[float] = []
	for i in range(N):
		radii.append(_oasis_shore_radius(centre, water_y, TAU * float(i) / float(N)))
	# One smoothing pass so a single noisy sample does not spike the outline.
	var sm: Array[float] = []
	for i in range(N):
		sm.append((radii[(i + N - 1) % N] + radii[i] * 2.0 + radii[(i + 1) % N]) * 0.25 + 0.55)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c3 := Vector3(centre.x, water_y, centre.z)
	for i in range(N):
		var j: int = (i + 1) % N
		var a0: float = TAU * float(i) / float(N)
		var a1: float = TAU * float(j) / float(N)
		var p0 := Vector3(centre.x + cos(a0) * sm[i], water_y, centre.z + sin(a0) * sm[i])
		var p1 := Vector3(centre.x + cos(a1) * sm[j], water_y, centre.z + sin(a1) * sm[j])
		for pt in [c3, p1, p0]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(pt.x, pt.z) * 0.08)
			st.add_vertex(pt)
	var mat: ShaderMaterial = base_mat.duplicate() as ShaderMaterial
	mat.set_shader_parameter("depth_fade_dist", 1.3)
	# Pebble beach ring around the shoreline (same material as the river beds): wet pebbles at the
	# waterline, sandy gravel out to ~3.4 m, dithered into the ground.
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	const BROWS: int = 4
	for i in range(N):
		var j: int = (i + 1) % N
		var a0: float = TAU * float(i) / float(N)
		var a1: float = TAU * float(j) / float(N)
		for r in range(BROWS - 1):
			var f0: float = float(r) / float(BROWS - 1)
			var f1: float = float(r + 1) / float(BROWS - 1)
			var d0: float = lerpf(-0.9, 3.6, f0)
			var d1: float = lerpf(-0.9, 3.6, f1)
			var q: Array = []
			for cc in [[a0, sm[i] + d0, f0], [a1, sm[j] + d0, f0], [a1, sm[j] + d1, f1], [a0, sm[i] + d1, f1]]:
				var px: float = centre.x + cos(cc[0]) * cc[1]
				var pz: float = centre.z + sin(cc[0]) * cc[1]
				q.append([Vector3(px, maxf(get_terrain_height(px, pz), water_y - 0.15) + 0.06, pz), cc[2]])
			for idx in [0, 2, 1, 0, 3, 2]:
				bst.set_color(Color(q[idx][1], 1.0, 0.0))
				bst.add_vertex(q[idx][0])
	var beach := MeshInstance3D.new()
	beach.name = "PondBeach"
	beach.mesh = bst.commit()
	beach.material_override = _make_riverbed_material()
	beach.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beach)
	var mi := MeshInstance3D.new()
	mi.name = "PondWater"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_pond(poi: POISystem.POI) -> void:
	var pos: Vector3 = poi.position
	var sz: Vector2 = poi.size

	var water: CSGCylinder3D = CSGCylinder3D.new()
	water.name = "PondWater"
	water.radius = sz.x * 0.4
	water.height = 0.1
	water.sides = 16
	water.use_collision = false
	var water_mat: ShaderMaterial = ShaderMaterial.new()
	water_mat.shader = load("res://scenes/levels/water_toon.gdshader")
	water_mat.set_shader_parameter("water_color", COLOR_WATER)
	water.material_override = water_mat
	# The oasis is a basin whose un-carved floor is the same on every seed (swell fades out in it):
	# P1_BASE_Y - P1_OASIS_DIP. The sheet rides 1 m above that floor (the bank reaches it ~10 m
	# out). It must NOT follow pos.y: the rivers carve the centre below the basin, and a sheet
	# at carved level would sit under the ground — an oasis with no water.
	var water_y: float = pos.y - 0.05
	if poi.is_oasis and lab_poi_focus == "":
		water_y = _oasis_water_y()
	water.position = Vector3(pos.x, water_y, pos.z)
	var organic_oasis: bool = poi.is_oasis and lab_poi_focus == ""
	if organic_oasis:
		# 2026-11-28 (Joan: the oasis looked like a layer pasted on top): no more flat disc with a
		# ring of rocks. The sheet follows the REAL shoreline (where the basin floor reaches the
		# water level, solved per angle), is slightly tucked under the bank and fades out by
		# depth, so the water meets the ground instead of sitting on it.
		water.free()
		_build_oasis_water(pos, water_y, water_mat)
	else:
		add_child(water)

	for i in range(0 if organic_oasis else 8):
		var angle: float = float(i) * TAU / 8.0
		var br: float = sz.x * 0.4 + 0.5
		# Round-A #1: pond border rocks use cave material (natural stone, not flat gray)
		_add_cave_csg_box("PondRock%d" % i,
			Vector3(pos.x + cos(angle) * br, water_y + 0.3, pos.z + sin(angle) * br),
			Vector3(_rng.randf_range(0.6, 1.2), 0.5, _rng.randf_range(0.6, 1.2)),
			COLOR_ROCK, true)

	# river_pack wiring (2026-07-27) — sparse reed_clump_small at the pond edge, same
	# waterline-rooting idea as _scatter_stream_reeds() but scaled down + rarer: a
	# pond POI is a small water feature, reeds should read as an occasional accent,
	# not a full ring around it. RNG save/restore — invisible to enemy placement.
	const REED_SMALL_PATH: String = "res://assets/art/piso1_pradera/props/water/env_river_reed_clump_small_01.glb"
	var reed_small_scene: PackedScene = load(REED_SMALL_PATH) if ResourceLoader.exists(REED_SMALL_PATH) else null
	if reed_small_scene != null:
		var rng_state_pond_reeds: int = _rng.state
		for i in range(8):
			# Sparse: only ~35% of the 8 angle slots get a reed.
			if _rng.randf() > 0.35:
				continue
			var angle: float = float(i) * TAU / 8.0 + _rng.randf_range(-0.2, 0.2)
			var br: float = (_oasis_shore_radius(pos, water_y, angle) if organic_oasis else sz.x * 0.4) + _rng.randf_range(-0.2, 0.3)
			var rx: float = pos.x + cos(angle) * br
			var rz: float = pos.z + sin(angle) * br
			var s: float = _rng.randf_range(0.5, 0.9)
			var rot_y: float = _rng.randf_range(0.0, TAU)
			var reed_inst: Node3D = reed_small_scene.instantiate() as Node3D
			if reed_inst != null:
				reed_inst.transform = Transform3D(
					Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)),
					Vector3(rx, get_terrain_height(rx, rz), rz)
				)
				_detail_apply_geo_flags(reed_inst, 45.0)
				add_child(reed_inst)
		_rng.state = rng_state_pond_reeds

## Fix 2 — Riparian bank scatter.
## Along every stream polyline, in the band [STREAM_HALF_WIDTH .. STREAM_HALF_WIDTH+4m]
## from the centreline, scatter a wet-edge environment:
##   - prop_rock_small_01  (small rocks, with convex collider via _place_instance "rock")
##   - env_pebble_round_01 (pebbles, no collider, tiny scale)
##   - env_grass_small_01 scaled tall as reed proxy (no dedicated reed asset)
##   - env_bush_small variants (wetland tufts)
## Placement is deterministic through _rng — fully wrapped in state save/restore so
## the enemy-placement RNG sequence is unaffected.
## No colliders on pebbles or reeds; small rocks get one via _place_instance.
## Shadows off, visibility_range on all detail via _detail_apply_geo_flags.
func _scatter_stream_banks() -> void:
	if _stream_polylines.is_empty():
		return

	# Load assets — graceful degradation if a file isn't imported yet.
	# EGG PURGE round 2 (Joan 2026-08-31, playtest: "es un huevo, eliminarla"):
	# env_river_rock_river_{dry,wet}_01 are the PRE-KIT egg-era river rocks —
	# the exact shape the worn kit v5 replaced ("huevo→facetas"). Every bank
	# stone now comes from the worn kit, same family as the channel and the
	# bank-profile rocks. (Round 1 of this purge was M3 2026-08-07, when the
	# prop_rock_* eggs left POOL_ROCKS.)
	const ROCK_KIT_PATH: String = "res://assets/art/piso1_pradera/props/water/river_rock_worn_kit.glb"
	const REED_PATH: String = "res://assets/art/piso1_pradera/props/water/env_river_reed_clump_01.glb"
	const BUSH_PATHS: Array[String] = [
		"res://assets/art/piso1_pradera/vegetation/bush/env_bush_flowering_01.glb",
		"res://assets/art/piso1_pradera/vegetation/bush/env_bush_low_01.glb",
	]

	var kit_meshes: Array[Mesh] = []
	if ResourceLoader.exists(ROCK_KIT_PATH):
		var kit_scene: PackedScene = load(ROCK_KIT_PATH)
		var kit_root: Node = kit_scene.instantiate()
		_collect_meshes(kit_root, kit_meshes)
		kit_root.free()
	_kit_enable_vertex_tones(kit_meshes)
	var reed_scene: PackedScene = load(REED_PATH) if ResourceLoader.exists(REED_PATH) else null
	var bush_scenes: Array[PackedScene] = []
	for bp in BUSH_PATHS:
		if ResourceLoader.exists(bp):
			bush_scenes.append(load(bp))

	var container := Node3D.new()
	container.name = "RiparianBanks"
	add_child(container)

	# Riparian band parameters
	const BAND_INNER: float = STREAM_HALF_WIDTH        # start just outside channel rim
	const BAND_OUTER: float = STREAM_HALF_WIDTH + 4.0  # 4m wide wet-edge band
	const SAMPLES_PER_SEG: int = 8  # candidate points per polyline segment

	var flat_radius: float = FLAT_RADIUS_BASE * _scale
	var spawn_safe_r: float = flat_radius + STREAM_HALF_WIDTH

	# RNG save/restore — this pass must be invisible to enemy placement
	var rng_state_banks: int = _rng.state

	for si in range(_stream_polylines.size()):
		var poly: Array = _stream_polylines[si]
		if poly.size() < 2:
			continue

		for pi in range(poly.size() - 1):
			var a2: Vector2 = poly[pi] as Vector2
			var b2: Vector2 = poly[pi + 1] as Vector2

			# Perpendicular directions to the segment (both sides of the bank)
			var seg_dx: float = b2.x - a2.x
			var seg_dz: float = b2.y - a2.y
			var seg_len: float = sqrt(seg_dx * seg_dx + seg_dz * seg_dz)
			if seg_len < 0.001:
				continue
			var inv_len: float = 1.0 / seg_len
			var perp_x: float = -seg_dz * inv_len   # left perpendicular
			var perp_z: float =  seg_dx * inv_len

			for _sp in range(SAMPLES_PER_SEG):
				# Random t along segment
				var t_seg: float = _rng.randf()
				var cx_s: float = lerpf(a2.x, b2.x, t_seg)
				var cz_s: float = lerpf(a2.y, b2.y, t_seg)

				# Skip if inside spawn bowl
				var dc: float = sqrt(cx_s * cx_s + cz_s * cz_s)
				if dc < spawn_safe_r:
					# Burn the draws below to stay RNG-neutral
					_rng.randf()   # side
					_rng.randf_range(BAND_INNER, BAND_OUTER)  # dist
					_rng.randf()   # item roll
					_rng.randf_range(0.0, TAU)  # rot_y
					_rng.randf()   # scale/type draw
					continue

				# Random side (left or right bank) + radial offset within band.
				# The band rides the LOCAL rim: with variable channel width the
				# old fixed 4-8 m band dropped bank rocks INSIDE a widened
				# channel (Joan's mid-water egg, 2026-08-31). Same draw count —
				# the drawn value is remapped onto the local band.
				var side: float = 1.0 if _rng.randf() > 0.5 else -1.0
				var band_draw: float = _rng.randf_range(BAND_INNER, BAND_OUTER)
				var dist_from_center: float = _stream_hw_at(cx_s, cz_s) + 0.4 + (band_draw - BAND_INNER)
				var px: float = cx_s + perp_x * dist_from_center * side
				var pz: float = cz_s + perp_z * dist_from_center * side

				# Guard: must still be within the playable area
				if not _is_inside_border(Vector3(px, 0.0, pz)) or _in_oasis_basin(px, pz):
					_rng.randf()   # item roll
					_rng.randf_range(0.0, TAU)  # rot_y
					_rng.randf()   # scale draw
					continue

				var terrain_y: float = get_terrain_height(px, pz)

				# Determine what to place: 40% pebble, 30% small rock, 20% reed, 10% bush
				var item_roll: float = _rng.randf()
				var rot_y: float = _rng.randf_range(0.0, TAU)
				var scale_draw: float = _rng.randf()  # consumed regardless of branch

				if item_roll < 0.40 and not kit_meshes.is_empty():
					# Pebble — worn kit stone at pebble scale, no collider.
					# Variant picked from already-drawn values: no extra _rng.
					var inst := MeshInstance3D.new()
					inst.mesh = kit_meshes[int(scale_draw * 61.0) % kit_meshes.size()]
					var s: float = lerpf(0.15, 0.45, scale_draw)
					inst.transform = Transform3D(
						Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)),
						Vector3(px, terrain_y - s * 0.10, pz)
					)
					_detail_apply_geo_flags(inst, 50.0)
					container.add_child(inst)

				elif item_roll < 0.70 and not kit_meshes.is_empty():
					# Small rock — use _place_instance "rock" path for convex collider.
					# _place_instance consumes 3 _rng draws (randi() + _age_scale roll×2 + randf()).
					# We already consumed 3 draws above (item_roll, rot_y, scale_draw) before
					# arriving here, so we call _place_instance directly but must note it will
					# consume additional draws. Because this entire pass is wrapped in RNG save/
					# restore, the total draw count variation is absorbed — enemy placement is
					# protected by the restore at the end of this function.
					var s: float = lerpf(0.3, 0.8, scale_draw)
					var rock_inst := MeshInstance3D.new()
					rock_inst.mesh = kit_meshes[int(rot_y * 97.0) % kit_meshes.size()]
					rock_inst.transform = Transform3D(
						Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)),
						Vector3(px, terrain_y - s * 0.12, pz)
					)
					rock_inst.add_to_group("grounded")
					container.add_child(rock_inst)
					# Cheap box collider (no extra _rng needed)
					var body := StaticBody3D.new()
					body.collision_layer = 1
					body.collision_mask = 0
					var col := CollisionShape3D.new()
					var box := BoxShape3D.new()
					box.size = Vector3(s, s, s)
					col.shape = box
					col.position = Vector3(0.0, s * 0.5, 0.0)
					body.add_child(col)
					container.add_child(body)
					body.global_position = Vector3(px, terrain_y, pz)

				elif item_roll < 0.90 and reed_scene != null:
					# Reed proxy — env_grass_small scaled tall, no collider.
					# C8: Y stretch capped at 1.8 (was 2.5) — avoids surreal stilts
					# that read as aquatic reeds needing standing water; 1.8 = tall
					# marsh grass, believable in a damp cavern bank.
					var inst: Node3D = reed_scene.instantiate() as Node3D
					if inst != null:
						var sx: float = lerpf(0.6, 1.0, scale_draw)
						var sy: float = lerpf(1.2, 1.8, scale_draw)  # C8: was (1.5, 2.5)
						inst.transform = Transform3D(
							Basis(Vector3.UP, rot_y).scaled(Vector3(sx, sy, sx)),
							Vector3(px, terrain_y, pz)
						)
						_detail_apply_geo_flags(inst, 50.0)
						container.add_child(inst)

				elif not bush_scenes.is_empty():
					# Wetland tuft (small bush variant) — no collider, shadow off
					var bscene: PackedScene = bush_scenes[int(scale_draw * bush_scenes.size()) % bush_scenes.size()]
					var inst: Node3D = bscene.instantiate() as Node3D
					if inst != null:
						var s: float = lerpf(0.3, 0.7, scale_draw)
						inst.transform = Transform3D(
							Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)),
							Vector3(px, terrain_y, pz)
						)
						_detail_apply_geo_flags(inst, 55.0)
						container.add_child(inst)

	# Restore RNG — enemy placement sequence is unaffected
	_rng.state = rng_state_banks
	print("[RiparianBanks] %d bank objects placed" % container.get_child_count())


## Round-B: Build water ribbon + optional dry-watercourse pebble line for each stream.
## Streams 0 and 1 get a toon-water ribbon sitting partway up the carved trench.
## Stream 2 is left DRY — only a pebble line follows the channel.
## No _rng in the ribbon geometry; pebble scatter uses _rng.state save/restore.
## use_collision=false, shadows off for all stream water.
## Gravel bed draped over the carved trench — the river v5 recipe brought to
## the runtime streams (2026-08-31, Joan: "necesito verlo completo, con grava,
## rocas, agua"). A 5-column strip follows the trough cross-section just above
## the terrain, textured with the limestone-river gravel bake the segment
## build already ships. Wet streams get a darkened tint (sediment under
## water); the dry channel reads as bare dry wash.
func _build_stream_beds() -> void:
	if _stream_polylines.is_empty():
		return
	const GRAVEL_ALBEDO := "res://assets/art/piso1_pradera/props/water/river_gravel_fine_albedo.png"
	const GRAVEL_NORMAL := "res://assets/art/piso1_pradera/props/water/river_gravel_fine_normal.png"
	if not ResourceLoader.exists(GRAVEL_ALBEDO):
		push_warning("StreamBeds: gravel textures missing (%s) — beds skipped" % GRAVEL_ALBEDO)
		return

	var container := Node3D.new()
	container.name = "StreamBeds"
	add_child(container)

	# 7 columns / 1.2 m rows / 0.09 lift: the strip is linear BETWEEN samples
	# while the terrain bends at cell diagonals crossing it at odd angles —
	# at 5 cols / 2 m / 0.05 the ground poked through as polygonal holes
	# (Joan's 2026-08-31 dry-wash screenshot).
	const BED_COLS: int = 7           # cross-section samples: rim..floor..rim
	const BED_LIFT: float = 0.09      # above the RENDERED surface — under the water
	const GRAVEL_TILE: float = 2.0    # metres per texture repeat (segment convention)

	for si in range(_stream_polylines.size()):
		var poly: Array = _stream_polylines[si]
		if poly.size() < 2:
			continue
		var is_dry: bool = (si == DRY_STREAM_INDEX)

		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

		# The polyline is 5 control points spanning ~100m — the bed must follow
		# the terrain BETWEEN them or it floats over every undulation. Densify
		# the centreline to ~2m steps first.
		var line: Array = []
		for pi in range(poly.size() - 1):
			var a2: Vector2 = poly[pi] as Vector2
			var b2: Vector2 = poly[pi + 1] as Vector2
			var seg_len: float = a2.distance_to(b2)
			var steps: int = maxi(1, int(ceil(seg_len / 1.2)))
			for s in range(steps):
				line.append(a2.lerp(b2, float(s) / float(steps)))
		line.append(poly[poly.size() - 1])

		# Cross-section rows per densified point, joined into quads.
		var prev_row: Array = []
		var prev_lat: Array = []
		for pi in range(line.size()):
			var c2: Vector2 = line[pi] as Vector2
			# Perpendicular from the neighbouring segment direction.
			var n2: Vector2 = (line[mini(pi + 1, line.size() - 1)] as Vector2) \
					- (line[maxi(pi - 1, 0)] as Vector2)
			var nl: float = maxf(n2.length(), 0.0001)
			var perp := Vector2(-n2.y / nl, n2.x / nl)
			# Bed follows the LOCAL channel width so the gravel narrows and
			# widens with the carve instead of drawing a constant strip.
			var bed_hw: float = _stream_hw_at(c2.x, c2.y) * 0.92
			var row: Array = []
			var row_lat: Array = []
			for ci in range(BED_COLS):
				var t: float = (float(ci) / float(BED_COLS - 1)) * 2.0 - 1.0
				row_lat.append(absf(t))
				var wx: float = c2.x + perp.x * t * bed_hw
				var wz: float = c2.y + perp.y * t * bed_hw
				row.append(Vector3(wx, get_render_surface_height(wx, wz) + BED_LIFT, wz))
			if pi > 0 and not _in_oasis_basin(c2.x, c2.y):   # the pond replaces the river's last stretch
				for ci in range(BED_COLS - 1):
					var a: Vector3 = prev_row[ci]
					var b: Vector3 = prev_row[ci + 1]
					var c: Vector3 = row[ci]
					var d: Vector3 = row[ci + 1]
					var la: Color = Color(prev_lat[ci], 0.0, 0.0)
					var lb: Color = Color(prev_lat[ci + 1], 0.0, 0.0)
					var lc: Color = Color(row_lat[ci], 0.0, 0.0)
					var ld: Color = Color(row_lat[ci + 1], 0.0, 0.0)
					st.set_color(la); st.set_uv(Vector2(a.x, a.z) / GRAVEL_TILE); st.add_vertex(a)
					st.set_color(lb); st.set_uv(Vector2(b.x, b.z) / GRAVEL_TILE); st.add_vertex(b)
					st.set_color(ld); st.set_uv(Vector2(d.x, d.z) / GRAVEL_TILE); st.add_vertex(d)
					st.set_color(la); st.set_uv(Vector2(a.x, a.z) / GRAVEL_TILE); st.add_vertex(a)
					st.set_color(ld); st.set_uv(Vector2(d.x, d.z) / GRAVEL_TILE); st.add_vertex(d)
					st.set_color(lc); st.set_uv(Vector2(c.x, c.z) / GRAVEL_TILE); st.add_vertex(c)
			prev_row = row
			prev_lat = row_lat

		st.generate_normals()
		var bed_mat: ShaderMaterial = _make_riverbed_material()
		if is_dry:
			bed_mat = bed_mat.duplicate() as ShaderMaterial
		var bed_mi := MeshInstance3D.new()
		bed_mi.name = "StreamBed%d" % si
		bed_mi.mesh = st.commit()
		bed_mi.material_override = bed_mat
		bed_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		container.add_child(bed_mi)
	print("[StreamBeds] %d gravel beds built" % container.get_child_count())


## Bank profiles (2026-08-31) — Joan's tanda 3 verdict on river v2: "the river
## always varies in three: gentle gradient / boulder wall / horizontal slabs —
## never a channel with two walls". The terrain grid (6.25 m step) cannot
## express a bank cross-section, so banks are DEDICATED GEOMETRY draped over
## the coarse carve, same pattern as _build_stream_beds():
##   0 gradiente:      fine-gravel wedge strip bed→rim (entry bar, no step)
##   1 peñasco-pared:  worn-kit stones 0.6-1.2 m, buried 30-50%, face to water
##   2 horizontal:     flattened kit slabs near the waterline, flat tops
## Per ~4 m tramo each side picks a profile and the two sides never repeat the
## same type (rule 1, _references/prairie_rivers/_synthesis.md tanda 3).
## Deterministic per-tramo RNG seeded from world_seed — no _rng, seed-stable.
func _build_stream_bank_profiles() -> void:
	if _stream_polylines.is_empty():
		return

	const ROCK_KIT_PATH: String = "res://assets/art/piso1_pradera/props/water/river_rock_worn_kit.glb"
	var kit_meshes: Array[Mesh] = []
	if ResourceLoader.exists(ROCK_KIT_PATH):
		var kit_scene: PackedScene = load(ROCK_KIT_PATH)
		var kit_root: Node = kit_scene.instantiate()
		_collect_meshes(kit_root, kit_meshes)
		kit_root.free()
	if kit_meshes.is_empty():
		push_warning("StreamBankProfiles: worn kit missing — boulder/slab tramos skipped")
	_kit_enable_vertex_tones(kit_meshes)

	const GRAVEL_ALBEDO := "res://assets/art/piso1_pradera/props/water/river_gravel_fine_albedo.png"
	const GRAVEL_NORMAL := "res://assets/art/piso1_pradera/props/water/river_gravel_fine_normal.png"
	var has_gravel: bool = ResourceLoader.exists(GRAVEL_ALBEDO)

	var container := Node3D.new()
	container.name = "StreamBankProfiles"
	add_child(container)

	const TRAMO_LEN: float = 4.0
	const GRAVEL_TILE: float = 2.0
	var flat_radius: float = FLAT_RADIUS_BASE * _scale
	var spawn_safe_r: float = flat_radius + STREAM_HALF_WIDTH

	for si in range(_stream_polylines.size()):
		var poly: Array = _stream_polylines[si]
		if poly.size() < 2:
			continue

		# Densify centreline to TRAMO_LEN steps (same idiom as the beds).
		var line: Array = []
		for pi in range(poly.size() - 1):
			var pa: Vector2 = poly[pi] as Vector2
			var pb: Vector2 = poly[pi + 1] as Vector2
			var steps: int = maxi(1, int(ceil(pa.distance_to(pb) / TRAMO_LEN)))
			for s in range(steps):
				line.append(pa.lerp(pb, float(s) / float(steps)))
		line.append(poly[poly.size() - 1])

		# Gravel wedges accumulate into ONE mesh per stream.
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var strip_quads: int = 0

		for ti in range(line.size() - 1):
			var a2: Vector2 = line[ti] as Vector2
			var b2: Vector2 = line[ti + 1] as Vector2
			var mid: Vector2 = (a2 + b2) * 0.5
			if mid.length() < spawn_safe_r + 2.0:
				continue
			if not _is_inside_border(Vector3(mid.x, 0.0, mid.y)):
				continue
			# Inside the oasis basin the river has already become the pond: bank gravel/boulders
			# there paved the pond over (seen from above, 2026-11-28).
			if _in_oasis_basin(mid.x, mid.y):
				continue
			var d2: Vector2 = b2 - a2
			var dl: float = maxf(d2.length(), 0.0001)
			var perp := Vector2(-d2.y / dl, d2.x / dl)

			# Per-tramo deterministic RNG: profile pick + all jitter.
			var trng := RandomNumberGenerator.new()
			trng.seed = hash("bank_%d_%d_%d" % [world_seed, si, ti])
			var left_type: int = trng.randi() % 3
			var right_type: int = (left_type + 1 + (trng.randi() % 2)) % 3
			# Bank bands ride the LOCAL channel width, or a narrow reach
			# gets its wall stones stranded out on the grass.
			var wf: float = _stream_hw_at(mid.x, mid.y) / STREAM_HALF_WIDTH

			for side_i in range(2):
				var side: float = -1.0 if side_i == 0 else 1.0
				var btype: int = left_type if side_i == 0 else right_type
				match btype:
					0:
						if has_gravel:
							strip_quads += _bank_gravel_wedge(st, a2, b2, perp, side, GRAVEL_TILE, trng, wf)
						# Beach reaches carry occasional stone mounds
						# (montículos) instead of a bare bar.
						if not kit_meshes.is_empty() and trng.randf() < 0.30:
							_bank_stone_mound(container, kit_meshes, trng, a2, b2, perp, side, wf)
					1:
						if not kit_meshes.is_empty():
							_bank_boulder_wall(container, kit_meshes, trng, a2, b2, perp, side, wf)
					2:
						if not kit_meshes.is_empty():
							_bank_slab_row(container, kit_meshes, trng, a2, b2, perp, side, wf)

		if strip_quads > 0:
			st.generate_normals()
			var mat: ShaderMaterial = _make_riverbed_material()
			var mi := MeshInstance3D.new()
			mi.name = "BankGravel%d" % si
			mi.mesh = st.commit()
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			container.add_child(mi)

	print("[StreamBankProfiles] %d bank nodes built" % container.get_child_count())


## Gradiente tramo: fine-gravel strip draped bed→rim so the bank enters the
## water without a step. 3 rows (2 m spacing) — a single 4 m span is linear
## while the terrain bends, and the ground pokes through (beds lesson).
## Returns the number of quads added so the caller knows to commit the mesh.
func _bank_gravel_wedge(st: SurfaceTool, a2: Vector2, b2: Vector2, perp: Vector2, side: float, tile: float, trng: RandomNumberGenerator, wf: float) -> int:
	const COLS: int = 5
	const LAT_IN: float = 1.6     # below the waterline — the bar emerges from it
	const LAT_OUT: float = 4.0    # up the wall band, NOT over the rim grass
	const LIFT: float = 0.07
	var rows: Array = []
	for r in range(3):
		var c2: Vector2 = a2.lerp(b2, float(r) * 0.5)
		# Irregular outline: the outer edge wanders per row — a straight-edged
		# strip read as rectangular TABS from the aerial (2026-08-31 capture,
		# metric g: no straight bank edge > 2 m).
		var lat_out_r: float = LAT_OUT * wf + trng.randf_range(-0.7, 0.5)
		var lat_in_r: float = LAT_IN * wf + trng.randf_range(-0.2, 0.3)
		var row: Array = []
		for ci in range(COLS):
			var lat: float = lerpf(lat_in_r, lat_out_r, float(ci) / float(COLS - 1)) * side
			var wx: float = c2.x + perp.x * lat
			var wz: float = c2.y + perp.y * lat
			row.append(Vector3(wx, get_render_surface_height(wx, wz) + LIFT, wz))
		rows.append(row)
	for r in range(2):
		for ci in range(COLS - 1):
			var a: Vector3 = rows[r][ci]
			var b: Vector3 = rows[r][ci + 1]
			var c: Vector3 = rows[r + 1][ci]
			var d: Vector3 = rows[r + 1][ci + 1]
			var l0: Color = Color(float(ci) / float(COLS - 1), 1.0, 0.0)
			var l1: Color = Color(float(ci + 1) / float(COLS - 1), 1.0, 0.0)
			st.set_color(l0); st.set_uv(Vector2(a.x, a.z) / tile); st.add_vertex(a)
			st.set_color(l1); st.set_uv(Vector2(b.x, b.z) / tile); st.add_vertex(b)
			st.set_color(l1); st.set_uv(Vector2(d.x, d.z) / tile); st.add_vertex(d)
			st.set_color(l0); st.set_uv(Vector2(a.x, a.z) / tile); st.add_vertex(a)
			st.set_color(l1); st.set_uv(Vector2(d.x, d.z) / tile); st.add_vertex(d)
			st.set_color(l0); st.set_uv(Vector2(c.x, c.z) / tile); st.add_vertex(c)
	return (COLS - 1) * 2


## Peñasco-pared tramo: 2-3 worn-kit stones on the wall band (lat 2.6-3.6 m),
## buried 30-50% of their height, often shouldered by a smaller overlapping
## stone — stacked wall read, never a visible base (tanda 2: "mismo mesh
## reusado, enterrado 30-50%, nunca lee como polígono separado").
func _bank_boulder_wall(container: Node3D, kit: Array[Mesh], trng: RandomNumberGenerator, a2: Vector2, b2: Vector2, perp: Vector2, side: float, wf: float) -> void:
	var n: int = 2 + (trng.randi() % 2)
	for i in range(n):
		var t: float = (float(i) + trng.randf_range(0.15, 0.85)) / float(n)
		var lat: float = trng.randf_range(2.6, 3.6) * wf * side
		var px: float = lerpf(a2.x, b2.x, t) + perp.x * lat
		var pz: float = lerpf(a2.y, b2.y, t) + perp.y * lat
		if not _is_inside_border(Vector3(px, 0.0, pz)):
			continue
		# 1.8-3.2 → stones 0.9-1.6 m tall; at 1.2-2.2 the buried stones peeked
		# out as specks and no wall read existed (2026-08-31 capture).
		var ks: float = trng.randf_range(1.8, 3.2)
		var y: float = _bank_seat_y(px, pz, 0.28 * ks) - ks * trng.randf_range(0.15, 0.22)
		var midx: int = trng.randi() % kit.size()
		var mi := MeshInstance3D.new()
		mi.mesh = kit[midx]
		mi.transform = Transform3D(
			Basis(Vector3.UP, trng.randf_range(0.0, TAU)).scaled(Vector3(ks, ks, ks)),
			Vector3(px, y, pz))
		_detail_apply_geo_flags(mi, 80.0)
		# Wall stones are big enough to stand on — give them collision
		# (Joan 2026-08-31: "rocas grandes que permiten subirse encima").
		_add_rock_collision(mi, midx)
		container.add_child(mi)
		# Shoulder stone: overlap sells "stacked", separation reads as scatter.
		if trng.randf() < 0.55:
			var ks2: float = ks * trng.randf_range(0.55, 0.75)
			var off: float = 0.22 * ks
			var mi2 := MeshInstance3D.new()
			mi2.mesh = kit[trng.randi() % kit.size()]
			mi2.transform = Transform3D(
				Basis(Vector3.UP, trng.randf_range(0.0, TAU)).scaled(Vector3(ks2, ks2, ks2)),
				Vector3(px + perp.x * side * off, y + 0.30 * ks, pz + perp.y * side * off))
			_detail_apply_geo_flags(mi2, 80.0)
			container.add_child(mi2)


## Horizontal tramo: flattened slabs near the waterline (lat 1.7-2.6 m), flat
## tops just above the water — tanda 3: "lajas a nivel del agua, agua entre
## ellas". Y-squash 0.5 turns the worn stones into low slabs.
func _bank_slab_row(container: Node3D, kit: Array[Mesh], trng: RandomNumberGenerator, a2: Vector2, b2: Vector2, perp: Vector2, side: float, wf: float) -> void:
	var n: int = 2 + (trng.randi() % 2)
	for i in range(n):
		var t: float = (float(i) + trng.randf_range(0.15, 0.85)) / float(n)
		var lat: float = trng.randf_range(1.7, 2.6) * wf * side
		var px: float = lerpf(a2.x, b2.x, t) + perp.x * lat
		var pz: float = lerpf(a2.y, b2.y, t) + perp.y * lat
		if not _is_inside_border(Vector3(px, 0.0, pz)):
			continue
		# Wide + moderately squashed: at 1.1-1.6 × y0.5 the slabs read as
		# white shards, not lajas (2026-08-31 capture).
		var ks: float = trng.randf_range(1.5, 2.2)
		var y: float = _bank_seat_y(px, pz, 0.30 * ks) - trng.randf_range(0.06, 0.14)
		var mi := MeshInstance3D.new()
		mi.mesh = kit[trng.randi() % kit.size()]
		mi.transform = Transform3D(
			Basis(Vector3.UP, trng.randf_range(0.0, TAU)).scaled(Vector3(ks, ks * 0.55, ks)),
			Vector3(px, y, pz))
		_detail_apply_geo_flags(mi, 80.0)
		container.add_child(mi)


## The worn kit imports CORRECTLY (probe 2026-08-31: vertex_color_use_as_albedo
## already on, vcols present at 0.73-0.84) — the stones read WHITE in-game
## because pale limestone albedo × pale vcol × the toon key light washes out.
## Darken the shared surface materials in-engine; the meshes are cached
## resources, so this also tones every other kit user (channel rocks).
## Idempotent via material meta — safe to call from every kit site.
func _kit_enable_vertex_tones(kit_meshes: Array[Mesh]) -> void:
	for m in kit_meshes:
		for surf in range(m.get_surface_count()):
			var mat: Material = m.surface_get_material(surf)
			var smat := mat as StandardMaterial3D
			if smat == null or smat.get_meta("dp_river_toned", false):
				continue
			var fixed: StandardMaterial3D = smat.duplicate()
			fixed.set_meta("dp_river_toned", true)
			fixed.vertex_color_use_as_albedo = true
			# ~40% darker, slightly cool — river stone, not chalk.
			fixed.albedo_color = Color(0.60, 0.61, 0.62)
			m.surface_set_material(surf, fixed)


## Montículo: 3-5 small stones piled tight on a gravel bar near the waterline
## (Joan 2026-08-31: "montículos de piedra"). Heavy overlap — a pile, not a
## scatter (golem lesson: cohesion is what reads, not presence).
func _bank_stone_mound(container: Node3D, kit: Array[Mesh], trng: RandomNumberGenerator, a2: Vector2, b2: Vector2, perp: Vector2, side: float, wf: float) -> void:
	var t: float = trng.randf_range(0.2, 0.8)
	var lat: float = trng.randf_range(1.8, 2.8) * wf * side
	var cx: float = lerpf(a2.x, b2.x, t) + perp.x * lat
	var cz: float = lerpf(a2.y, b2.y, t) + perp.y * lat
	if not _is_inside_border(Vector3(cx, 0.0, cz)):
		return
	var n: int = 3 + (trng.randi() % 3)
	var base_y: float = _bank_seat_y(cx, cz, 0.5)
	for i in range(n):
		var ang: float = trng.randf_range(0.0, TAU)
		var rr: float = trng.randf_range(0.0, 0.55)
		var ks: float = trng.randf_range(0.6, 1.1) * (1.0 if i > 0 else 1.3)
		var mi := MeshInstance3D.new()
		mi.mesh = kit[trng.randi() % kit.size()]
		mi.transform = Transform3D(
			Basis(Vector3.UP, trng.randf_range(0.0, TAU)).scaled(Vector3(ks, ks, ks)),
			Vector3(cx + cos(ang) * rr, base_y - 0.10 + (0.14 if i > 0 else 0.0) * trng.randf(), cz + sin(ang) * rr))
		_detail_apply_geo_flags(mi, 65.0)
		container.add_child(mi)


## Convex collision for a kit rock big enough to climb. Shape cached per kit
## mesh; the StaticBody3D child inherits the instance's UNIFORM scale (never
## call this for squashed slabs).
func _add_rock_collision(mi: MeshInstance3D, mesh_idx: int) -> void:
	if not _kit_convex_cache.has(mesh_idx):
		_kit_convex_cache[mesh_idx] = mi.mesh.create_convex_shape(true, true)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = _kit_convex_cache[mesh_idx]
	body.add_child(cs)
	mi.add_child(body)


## Lowest rendered-surface point under a footprint — the exact-triangle read
## that fixed the floating channel rocks (2026-08-31).
func _bank_seat_y(px: float, pz: float, foot: float) -> float:
	var y: float = get_render_surface_height(px, pz)
	y = minf(y, get_render_surface_height(px + foot, pz))
	y = minf(y, get_render_surface_height(px - foot, pz))
	y = minf(y, get_render_surface_height(px, pz + foot))
	y = minf(y, get_render_surface_height(px, pz - foot))
	return y


## Riparian trees — POOL_TREES instances hugging the wet stream banks, just
## outside the carved channel (5.5-7.5 m from the centreline vs half-width 4).
## Rivers gather the prairie's trees at the water: without this pass the banks
## were bare grass (Joan, 2026-08-31). Same _rng save/restore convention as the
## other stream passes so enemy placement stays seed-stable.
func _scatter_stream_trees() -> void:
	if _stream_polylines.is_empty() or POOL_TREES.is_empty():
		return
	var container := Node3D.new()
	container.name = "StreamBankTrees"
	add_child(container)

	var flat_radius: float = FLAT_RADIUS_BASE * _scale
	var spawn_safe_r: float = flat_radius + STREAM_HALF_WIDTH + 4.0
	var rng_state_trees: int = _rng.state
	const TREE_SPACING: float = 10.0
	const TREE_CHANCE: float = 0.45

	for si in range(_stream_polylines.size()):
		if si == DRY_STREAM_INDEX:
			continue   # the dry wash lost its water — its trees died with it
		var poly: Array = _stream_polylines[si]
		for pi in range(poly.size() - 1):
			var a2: Vector2 = poly[pi] as Vector2
			var b2: Vector2 = poly[pi + 1] as Vector2
			var seg_len: float = a2.distance_to(b2)
			if seg_len < 0.001:
				continue
			var d2: Vector2 = (b2 - a2) / seg_len
			var perp := Vector2(-d2.y, d2.x)
			var candidates: int = maxi(1, int(round(seg_len / TREE_SPACING)))
			for _c in range(candidates):
				for side in [-1.0, 1.0]:
					if _rng.randf() > TREE_CHANCE:
						continue
					var t_seg: float = _rng.randf()
					var lat: float = side * (_stream_hw_at(lerpf(a2.x, b2.x, 0.5), lerpf(a2.y, b2.y, 0.5)) + _rng.randf_range(4.8, 6.8))
					var px: float = lerpf(a2.x, b2.x, t_seg) + perp.x * lat
					var pz: float = lerpf(a2.y, b2.y, t_seg) + perp.y * lat
					if Vector2(px, pz).length() < spawn_safe_r:
						continue
					if not _is_inside_border(Vector3(px, 0.0, pz)) or _in_water_zone(px, pz, 4.5):
						continue
					var scene: PackedScene = POOL_TREES[_rng.randi() % POOL_TREES.size()]
					var inst: Node3D = scene.instantiate() as Node3D
					if inst == null:
						continue
					var s: float = _rng.randf_range(0.85, 1.15)
					inst.transform = Transform3D(
						Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s)),
						Vector3(px, get_render_surface_height(px, pz) - 0.05, pz)
					)
					_detail_apply_geo_flags(inst, 140.0)
					container.add_child(inst)
					_register_far_tree(scene, inst, inst.position, s)

	_rng.state = rng_state_trees
	print("[StreamBankTrees] %d riparian trees placed" % container.get_child_count())


## Every river is born in a waterfall on the wall (p1_generacion.md §3.4). Placeholder sheet of
## water against the wall face at each spring, 22 m tall; the cascade art is a later job.
const WATERFALL_HEIGHT: float = 22.0
func _build_waterfalls() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scenes/levels/water_toon.gdshader")
	mat.set_shader_parameter("water_color", COLOR_WATER)
	for si in range(_stream_polylines.size()):
		var p0: Vector2 = (_stream_polylines[si] as Array)[0]
		var a: float = atan2(p0.y, p0.x)
		var edge: Vector2 = Vector2(cos(a), sin(a)) * (_wall_radius_at(a) - 1.0)
		var sheet := CSGBox3D.new()
		sheet.name = "Waterfall%d" % si
		sheet.size = Vector3(0.6, WATERFALL_HEIGHT, 6.0)   # thin along the radius, 6 m across the wall
		sheet.material_override = mat
		sheet.rotation.y = -a
		sheet.position = Vector3(edge.x, get_terrain_height(edge.x, edge.y) + WATERFALL_HEIGHT * 0.5 - 1.0, edge.y)
		add_child(sheet)


func _build_stream_ribbons() -> void:
	if _stream_polylines.is_empty():
		return
	var container := Node3D.new()
	container.name = "StreamRibbons"
	add_child(container)

	for si in range(_stream_polylines.size()):
		var poly: Array = _stream_polylines[si]
		if poly.size() < 2:
			continue

		var is_dry: bool = (si == DRY_STREAM_INDEX)

		if not is_dry:
			# ── Water ribbon — flat quad mesh along the polyline ──────────────────
			# The ribbon sits at terrain_height + STREAM_DEPTH * 0.40 (partway up the
			# carved trench, below the rim) so it reads as water filling the channel.
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)

			# Densify to ~4 m: with depth varying along the run, a 25 m
			# linear water span dives under the floor wherever the channel
			# shallows between control points.
			var wline: Array = []
			for pi in range(poly.size() - 1):
				var pa: Vector2 = poly[pi] as Vector2
				var pb: Vector2 = poly[pi + 1] as Vector2
				var steps: int = maxi(1, int(ceil(pa.distance_to(pb) / 4.0)))
				for s in range(steps):
					wline.append(pa.lerp(pb, float(s) / float(steps)))
			wline.append(poly[poly.size() - 1])

			for pi in range(wline.size() - 1):
				var a2: Vector2 = wline[pi] as Vector2
				var b2: Vector2 = wline[pi + 1] as Vector2
				var ax: float = a2.x; var az: float = a2.y
				var bx: float = b2.x; var bz: float = b2.y

				# Water surface Y = terrain height at centreline + STREAM_DEPTH * 0.40.
				# get_terrain_height already includes the carved trough, so this places
				# the ribbon partway up the trench (above the carved floor, below the rim)
				# → water visibly sits in the dip, not buried under the ground.
				# Water rides the GRADED profile, not the ground under it. This
				# is the fix for Joan's "parches sueltos de agua" (2026-08-31):
				# terrain + offset made the surface ripple with the bed and dive
				# under the gravel between bumps. The graded line only ever
				# falls, so the ribbon is a continuous descending sheet.
				var ay: float = _stream_water_y_at(ax, az)
				var by_: float = _stream_water_y_at(bx, bz)
				if ay == -INF or by_ == -INF or _in_oasis_basin(ax, az):
					continue

				# Segment direction + perpendicular (xz plane)
				var dx: float = bx - ax
				var dz: float = bz - az
				var inv_len: float = 1.0 / maxf(sqrt(dx * dx + dz * dz), 0.0001)
				var px: float = -dz * inv_len   # left perpendicular
				var pz: float =  dx * inv_len

				# Ribbon width = the SOLVED waterline, not a fixed fraction:
				# the sheet ends where the bank rises to meet it, so scoured
				# pools spread wide and riffles pinch in on their own.
				var perp2 := Vector2(px, pz)
				var rhw_a: float = _stream_waterline_hw(ax, az, perp2, ay, _stream_hw_at(ax, az))
				var rhw_b: float = _stream_waterline_hw(bx, bz, perp2, by_, _stream_hw_at(bx, bz))

				# Four corners of the quad strip segment
				var v00 := Vector3(ax + px * rhw_a, ay,  az + pz * rhw_a)
				var v01 := Vector3(ax - px * rhw_a, ay,  az - pz * rhw_a)
				var v10 := Vector3(bx + px * rhw_b, by_, bz + pz * rhw_b)
				var v11 := Vector3(bx - px * rhw_b, by_, bz - pz * rhw_b)

				# UV along segment for flow animation in the shader
				var u0: float = float(pi)       / float(wline.size() - 1)
				var u1: float = float(pi + 1)   / float(wline.size() - 1)

				st.set_uv(Vector2(u0, 0.0)); st.add_vertex(v00)
				st.set_uv(Vector2(u0, 1.0)); st.add_vertex(v01)
				st.set_uv(Vector2(u1, 1.0)); st.add_vertex(v11)
				st.set_uv(Vector2(u0, 0.0)); st.add_vertex(v00)
				st.set_uv(Vector2(u1, 1.0)); st.add_vertex(v11)
				st.set_uv(Vector2(u1, 0.0)); st.add_vertex(v10)

			st.generate_normals()
			var ribbon_mesh: ArrayMesh = st.commit()

			# Fix 3: compute average stream direction (start → end) for flow_dir uniform.
			# Use the polyline start/end points for a stable, smooth direction.
			# Normalise; if degenerate (zero-length stream), fall back to (1, 0).
			var p_start: Vector2 = poly[0] as Vector2
			var p_end:   Vector2 = poly[poly.size() - 1] as Vector2
			var fdir: Vector2 = (p_end - p_start)
			var fdir_len: float = fdir.length()
			if fdir_len > 0.0001:
				fdir = fdir / fdir_len
			else:
				fdir = Vector2(1.0, 0.0)

			# Reuse water_toon.gdshader — same approach as _build_pond / _build_well.
			var water_mat: ShaderMaterial = ShaderMaterial.new()
			water_mat.shader = load("res://scenes/levels/water_toon.gdshader")
			# water_color is a vec3 uniform — alpha is silently dropped; use base_transparency
			# to control opacity. 0.42 → the new gravel bed reads THROUGH the water.
			# 2026-08-31 (Joan: "necesito verlo completo, con grava, rocas, agua"):
			# natural prairie-river teal replaces the Wave1.5 molten-gold amber —
			# with a real gravel bed + worn stones the gold read as a dirt road.
			var stream_water_color: Color = Color(0.16, 0.34, 0.38)
			water_mat.set_shader_parameter("water_color", stream_water_color)
			# 0.72, not 0.5: at half opacity the dark teal blended with the pale
			# gravel under it and the sheet read as grey wash — invisible from
			# the air (2026-08-31 round 7). The graded channel holds a real
			# 0.45-1.1 m column now, so the water can afford to look like water.
			water_mat.set_shader_parameter("base_transparency", 0.72)
			water_mat.set_shader_parameter("emission_strength", 0.02)
			# Depth fade = Beer-Lambert in miniature: clear at the shallow edge
			# where the bed shows through, saturating teal over the scoured
			# pools. 0.9 m matches the actual column; the old 0.35 was sized for
			# a channel that was only ~0.3 m deep before the bed was graded.
			water_mat.set_shader_parameter("depth_fade_dist", 0.9)
			# Flow direction: xz world vector → shader vec2. Shader uniform hint_range is on
			# individual components; pass as Vector2 which Godot sends as vec2.
			water_mat.set_shader_parameter("flow_dir", fdir)

			var ribbon_mi := MeshInstance3D.new()
			ribbon_mi.name = "StreamWater%d" % si
			ribbon_mi.mesh = ribbon_mesh
			ribbon_mi.material_override = water_mat
			ribbon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			container.add_child(ribbon_mi)
		else:
			# ── Dry watercourse — pebble line along the channel centreline ─────────
			# RNG save/restore so this scatter pass is INVISIBLE to enemy placement.
			# EGG PURGE round 2 (Joan 2026-08-31): env_river_rock_river_dry_01
			# was the egg-era dry rock — dry-wash pebbles now come from the
			# worn kit v5 like every other river stone.
			const DRY_KIT_PATH: String = "res://assets/art/piso1_pradera/props/water/river_rock_worn_kit.glb"
			var dry_kit: Array[Mesh] = []
			if ResourceLoader.exists(DRY_KIT_PATH):
				var dk_scene: PackedScene = load(DRY_KIT_PATH)
				var dk_root: Node = dk_scene.instantiate()
				_collect_meshes(dk_root, dry_kit)
				dk_root.free()
			if dry_kit.is_empty():
				continue
			_kit_enable_vertex_tones(dry_kit)

			var rng_state_pebble: int = _rng.state

			# Place ~6 pebble clusters along the polyline using deterministic positions
			# (lerp along the curve, no _rng for positioning).
			var pebble_count: int = 6
			for pi in range(pebble_count):
				var t_p: float = (float(pi) + 0.5) / float(pebble_count)
				# Interpolate along polyline by segment count
				var total_segs: int = poly.size() - 1
				var seg_t: float = t_p * float(total_segs)
				var seg_i: int = clampi(int(seg_t), 0, total_segs - 1)
				var seg_frac: float = seg_t - float(seg_i)
				var pa2: Vector2 = poly[seg_i] as Vector2
				var pb2: Vector2 = poly[seg_i + 1] as Vector2
				var cx2: float = lerpf(pa2.x, pb2.x, seg_frac)
				var cz2: float = lerpf(pa2.y, pb2.y, seg_frac)
				# Sit on the carved floor itself — the channel is already cut to
				# the graded bed, so subtracting a nominal depth from the ground
				# (the pre-grading idiom) buried the pebbles.
				var cy2: float = get_render_surface_height(cx2, cz2) - 0.05

				# Spawn bowl safety check (no pebbles inside the spawn bowl)
				var dc: float = sqrt(cx2 * cx2 + cz2 * cz2)
				if dc < FLAT_RADIUS_BASE * _scale:
					continue

				# Small cluster: 2-4 pebbles per placement using _rng (wrapped)
				var clump: int = _rng.randi_range(2, 4)
				for _cp in range(clump):
					var off_x: float = _rng.randf_range(-STREAM_HALF_WIDTH * 0.6, STREAM_HALF_WIDTH * 0.6)
					var off_z: float = _rng.randf_range(-0.5, 0.5)
					var pebble := MeshInstance3D.new()
					pebble.mesh = dry_kit[_rng.randi() % dry_kit.size()]
					var ps: float = _rng.randf_range(0.3, 0.7)
					var prot: float = _rng.randf() * TAU
					pebble.transform = Transform3D(
						Basis(Vector3.UP, prot).scaled(Vector3(ps, ps, ps)),
						Vector3(cx2 + off_x, cy2, cz2 + off_z)
					)
					_detail_apply_geo_flags(pebble, 60.0)
					container.add_child(pebble)

			# Restore RNG — enemy placement unchanged
			_rng.state = rng_state_pebble

	print("[StreamRibbons] %d streams built (all wet, all end in the oasis)" % _stream_polylines.size())


## river_pack wiring (2026-07-27) — In-channel rocks.
## _scatter_stream_banks() (Fix 2, above) only populates the BANK — the band OUTSIDE
## the channel rim (STREAM_HALF_WIDTH..+4m). The _synthesis.md gap (game/docs/art/
## _references/prairie_rivers/_synthesis.md) is that the channel itself has no rocks
## for the two wet streams; only the dry watercourse gets a pebble line
## (_build_stream_ribbons' dry branch). This pass adds rocks INSIDE the channel,
## following the centreline with irregular per-segment spacing (not a grid), slightly
## sunk into the terrain so they read as settled in the streambed rather than
## floating on the water ribbon (ribbon sits at terrain_height + STREAM_DEPTH*0.40;
## sinking the rock base below terrain_height lets its geometry poke back up through
## that surface).
## Wet streams (si 0, 1): env_river_rock_river_wet_01 (common) + _wet_cluster_01
## (rarer accent — CLUSTER_CHANCE). Dry stream (si 2): env_river_rock_river_dry_01.
## Target density ~2-4 rocks per ~15m of stream length (moderate accent, not fill) —
## ROCK_SPACING_TARGET=6m averages ~2.5 candidates per 15m.
## RNG save/restore — invisible to enemy placement, same convention as Fix 2.
## Collect every MeshInstance3D mesh under `root` (gltf kits: one object per
## variant). Order follows the scene tree so it is stable across loads.
func _collect_meshes(root: Node, out: Array[Mesh]) -> void:
	var mi: MeshInstance3D = root as MeshInstance3D
	if mi != null and mi.mesh != null:
		out.append(mi.mesh)
	for child in root.get_children():
		_collect_meshes(child, out)


func _scatter_stream_channel_rocks() -> void:
	if _stream_polylines.is_empty():
		return

	# v5 worn-stone kit (2026-08-31): one GLB, 6 stone meshes sharing a material.
	# The seeded scatter mixes variant, rotation, scale and runtime clusters, so
	# no two worlds share a bed. EGG PURGE round 2 (Joan 2026-08-31): the legacy
	# env_river_rock_river_{wet,wet_cluster,dry} fallbacks were the egg-era
	# rocks — kit or nothing.
	const ROCK_KIT_PATH: String = "res://assets/art/piso1_pradera/props/water/river_rock_worn_kit.glb"

	var kit_meshes: Array[Mesh] = []
	if ResourceLoader.exists(ROCK_KIT_PATH):
		var kit_scene: PackedScene = load(ROCK_KIT_PATH)
		var kit_root: Node = kit_scene.instantiate()
		_collect_meshes(kit_root, kit_meshes)
		kit_root.free()
	if kit_meshes.is_empty():
		push_warning("StreamChannelRocks: worn kit missing/unimported (%s) — no channel rocks" % ROCK_KIT_PATH)
		return
	_kit_enable_vertex_tones(kit_meshes)
	print("[StreamChannelRocks] worn kit loaded: %d variants" % kit_meshes.size())

	var container := Node3D.new()
	container.name = "StreamChannelRocks"
	add_child(container)

	const ROCK_SPACING_TARGET: float = 6.0   # ~2.5 candidates per 15m of stream
	const CLUSTER_CHANCE: float = 0.22       # "menos frecuente" — roughly 1 in 4-5

	var flat_radius: float = FLAT_RADIUS_BASE * _scale
	var spawn_safe_r: float = flat_radius + STREAM_HALF_WIDTH

	var rng_state_channel: int = _rng.state

	for si in range(_stream_polylines.size()):
		var poly: Array = _stream_polylines[si]
		if poly.size() < 2:
			continue
		var is_dry: bool = (si == DRY_STREAM_INDEX)

		for pi in range(poly.size() - 1):
			var a2: Vector2 = poly[pi] as Vector2
			var b2: Vector2 = poly[pi + 1] as Vector2
			var seg_dx: float = b2.x - a2.x
			var seg_dz: float = b2.y - a2.y
			var seg_len: float = sqrt(seg_dx * seg_dx + seg_dz * seg_dz)
			if seg_len < 0.001:
				continue
			var inv_len: float = 1.0 / seg_len
			var perp_x: float = -seg_dz * inv_len   # left perpendicular
			var perp_z: float =  seg_dx * inv_len

			var candidate_count: int = maxi(1, int(round(seg_len / ROCK_SPACING_TARGET)))
			for _c in range(candidate_count):
				# Irregular spacing: random t along the segment, not evenly gridded.
				var t_seg: float = _rng.randf()
				var cx_s: float = lerpf(a2.x, b2.x, t_seg)
				var cz_s: float = lerpf(a2.y, b2.y, t_seg)

				var dc: float = sqrt(cx_s * cx_s + cz_s * cz_s)
				if dc < spawn_safe_r:
					continue

				# Lateral jitter INSIDE the channel — LOCAL width, so rocks track
				# the narrows/wide reaches instead of the nominal corridor.
				var hw_here: float = _stream_hw_at(cx_s, cz_s)
				var lat: float = _rng.randf_range(-hw_here * 0.75, hw_here * 0.75)
				var px: float = cx_s + perp_x * lat
				var pz: float = cz_s + perp_z * lat

				if not _is_inside_border(Vector3(px, 0.0, pz)) or _in_oasis_basin(px, pz):
					continue

				# Settle into the streambed — small sink so the rock reads as sitting IN
				# the channel floor (poking through the water ribbon), not resting on top.
				var sink: float = _rng.randf_range(0.04, 0.14)
				var rot_y: float = _rng.randf_range(0.0, TAU)

				# Cluster = 2-3 kit stones composed at runtime (the legacy pack
				# shipped a pre-baked cluster mesh; the kit composes instead so
				# every cluster is a different mix).
				var n_rocks: int = 1
				if not is_dry and _rng.randf() < CLUSTER_CHANCE:
					n_rocks = 2 + (_rng.randi() % 2)
				for k in range(n_rocks):
					var ox: float = 0.0
					var oz: float = 0.0
					if k > 0:
						var ang: float = _rng.randf_range(0.0, TAU)
						var rr: float = _rng.randf_range(0.35, 0.85)
						ox = cos(ang) * rr
						oz = sin(ang) * rr
					var kxp: float = px + ox
					var kzp: float = pz + oz
					if not _is_inside_border(Vector3(kxp, 0.0, kzp)):
						continue
					var kmidx: int = _rng.randi() % kit_meshes.size()
					var mi := MeshInstance3D.new()
					mi.mesh = kit_meshes[kmidx]
					var ks: float = _rng.randf_range(0.7, 1.3)
					# Occasional BOULDER in the flow: big enough to climb
					# (collision below), submerged in pools, half out in
					# shallows since the water level tracks local depth.
					if k == 0 and _rng.randf() < 0.14:
						ks *= _rng.randf_range(2.2, 3.0)
					var krot: float = rot_y if k == 0 else _rng.randf_range(0.0, TAU)
					# Seat on the LOWEST point of the RENDERED surface under the
					# footprint: exact triangle sampling (not the bilinear grid
					# read, which disagrees with the visible mesh by ~0.3 m on the
					# channel walls and floated the rocks — Joan, 2026-08-31).
					var foot: float = 0.28 * ks
					var ky: float = get_render_surface_height(kxp, kzp)
					ky = minf(ky, get_render_surface_height(kxp + foot, kzp))
					ky = minf(ky, get_render_surface_height(kxp - foot, kzp))
					ky = minf(ky, get_render_surface_height(kxp, kzp + foot))
					ky = minf(ky, get_render_surface_height(kxp, kzp - foot))
					ky -= sink
					mi.transform = Transform3D(
						Basis(Vector3.UP, krot).scaled(Vector3(ks, ks, ks)),
						Vector3(kxp, ky, kzp)
					)
					_detail_apply_geo_flags(mi, 55.0)
					if ks >= 1.6:
						_add_rock_collision(mi, kmidx)
					container.add_child(mi)

	_rng.state = rng_state_channel
	print("[StreamChannelRocks] %d channel rocks placed" % container.get_child_count())


## river_pack wiring (2026-07-27) — Waterline reeds.
## _synthesis.md (heron_riverbank_reeds.jpg) confirms reeds root IN the water at the
## bank's edge, not set back on dry ground. This pass places env_river_reed_clump_01
## in occasional clumps straddling the channel rim — from inside the visible water
## ribbon out to the rim itself — so they read as "in shallow water or touching it",
## never out on the dry bank (that band belongs to Fix 2's bank scatter).
## Wet streams only (si 0, 1) — the dry channel has no waterline to root reeds in.
## Target density ~1-2 clump groups per ~15m — REED_SPACING_TARGET=10m averages ~1.5
## candidates per 15m, each candidate additionally gated by a 55% spawn roll so
## clumps read as occasional accents, not a continuous fringe.
## RNG save/restore — invisible to enemy placement, same convention as Fix 2.
func _scatter_stream_reeds() -> void:
	if _stream_polylines.is_empty():
		return

	const REED_PATH: String = "res://assets/art/piso1_pradera/props/water/env_river_reed_clump_01.glb"
	var reed_scene: PackedScene = load(REED_PATH) if ResourceLoader.exists(REED_PATH) else null
	if reed_scene == null:
		return

	var container := Node3D.new()
	container.name = "StreamReeds"
	add_child(container)

	const REED_SPACING_TARGET: float = 6.0    # round 2: denser (was 10)
	const CLUMP_SPAWN_CHANCE: float = 0.85   # round 2: wet banks are reed-lined (was 0.55)

	var flat_radius: float = FLAT_RADIUS_BASE * _scale
	var spawn_safe_r: float = flat_radius + STREAM_HALF_WIDTH

	var rng_state_reeds: int = _rng.state

	for si in range(_stream_polylines.size()):
		if si == DRY_STREAM_INDEX:   # dry channel — no waterline to root reeds in
			continue
		var poly: Array = _stream_polylines[si]
		if poly.size() < 2:
			continue

		for pi in range(poly.size() - 1):
			var a2: Vector2 = poly[pi] as Vector2
			var b2: Vector2 = poly[pi + 1] as Vector2
			var seg_dx: float = b2.x - a2.x
			var seg_dz: float = b2.y - a2.y
			var seg_len: float = sqrt(seg_dx * seg_dx + seg_dz * seg_dz)
			if seg_len < 0.001:
				continue
			var inv_len: float = 1.0 / seg_len
			var perp_x: float = -seg_dz * inv_len   # left perpendicular
			var perp_z: float =  seg_dx * inv_len
			var dir_x: float = seg_dx * inv_len
			var dir_z: float = seg_dz * inv_len

			var candidate_count: int = maxi(1, int(round(seg_len / REED_SPACING_TARGET)))
			for _c in range(candidate_count):
				var t_seg: float = _rng.randf()
				var cx_s: float = lerpf(a2.x, b2.x, t_seg)
				var cz_s: float = lerpf(a2.y, b2.y, t_seg)

				var dc: float = sqrt(cx_s * cx_s + cz_s * cz_s)
				if dc < spawn_safe_r:
					continue

				# Occasional clump, not every candidate — keeps reeds a natural accent.
				if _rng.randf() > CLUMP_SPAWN_CHANCE:
					continue

				var side: float = 1.0 if _rng.randf() > 0.5 else -1.0
				var clump_count: int = _rng.randi_range(2, 4)
				for _cp in range(clump_count):
					# Waterline band: from inside the visible water ribbon (ribbon_hw is
					# STREAM_HALF_WIDTH*0.65 in _build_stream_ribbons) out to the channel
					# rim — "in shallow water or touching it", never out on the dry bank.
					var dist_from_center: float = _rng.randf_range(STREAM_HALF_WIDTH * 0.5, STREAM_HALF_WIDTH * 1.45)
					var jitter_along: float = _rng.randf_range(-0.6, 0.6)
					var px: float = cx_s + perp_x * dist_from_center * side + dir_x * jitter_along
					var pz: float = cz_s + perp_z * dist_from_center * side + dir_z * jitter_along

					if not _is_inside_border(Vector3(px, 0.0, pz)) or _in_oasis_basin(px, pz):
						continue

					var terrain_y: float = get_terrain_height(px, pz)
					var s: float = _rng.randf_range(0.7, 1.25)
					var rot_y: float = _rng.randf_range(0.0, TAU)
					var inst: Node3D = reed_scene.instantiate() as Node3D
					if inst == null:
						continue
					inst.transform = Transform3D(
						Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)),
						Vector3(px, terrain_y, pz)
					)
					_detail_apply_geo_flags(inst, 50.0)
					container.add_child(inst)

	_rng.state = rng_state_reeds
	print("[StreamReeds] %d reed clumps placed" % container.get_child_count())


# ── Vegetation (gltf scatter — assets reales CC0) ────────────────────────────
# Pools de assets reales para scatter procedural. Reemplaza el viejo BoxMesh
# placeholder: el mapa entero se puebla con los gltf integrados, no cajas planas.

## FIX #4 (MEDIUM) — Birch is shade-intolerant (pioneer species); reduced from 5 slots
## to 2. Dead tree removed from pool (now via _scatter_dead_trees() for FIX #2).
## 4 freed slots → maple (understory-tolerant). Pool size stays 12:
##   Before: 5 birch / 3 maple / 3 common / 1 dead = 12
##   After:  2 birch / 7 maple / 3 common / 0 dead = 12
## See _coherence_target_sheet.md §BREAK #4.
## 2026-07-27 (bespoke tree_pack wiring, pradera canon): +12 slots for the 5 new
## tree_pack variants (game/assets/art/piso1_pradera/vegetation/tree_pack/), kept
## roughly comparable to the 12 legacy slots below (Joan: legacy stays, new ones
## convive con pesos comparables — total replacement is a future decision). The
## combined tree_pack.glb is intentionally NOT wired — only the 5 individual
## variants. See FLORA_NICHES below for the humidity/shade niche of each.
const POOL_TREES: Array[PackedScene] = [
	# TAXONOMY 2026-08-08 (Joan: "son especies o fases de una especie?"). Four
	# SPECIES, each with its own bark, leaf atlas and foliage value range, times
	# the STAGES it is worth showing, times height instances sampled across a
	# range. The old flat list mixed the two axes: prairie/tall/wide/young shared
	# every material, so they were one species in four shapes, and `young` was a
	# stage filed as a species.
	# Slot count = relative frequency; heights are BUILT metres, solved by the
	# builder rather than predicted, and capped under the old 16 m hill height so the
	# hills keep deciding what the player can see.
	# prairie_young_01 x2 — regeneration under the canopy
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_young_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_young_01.glb"),
	# prairie_young_02 x2 — regeneration, taller sapling
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_young_02.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_young_02.glb"),
	# prairie_mature_01 x3 — the dominant filler
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_01.glb"),
	# prairie_mature_02 x4 — the dominant filler, mid height
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_02.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_02.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_02.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_02.glb"),
	# prairie_mature_03 x2 — tall mature, starts to shade others
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_03.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_03.glb"),
	# prairie_old_01 x2 — old: owns the canopy, sits in sun
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_old_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_old_01.glb"),
	# prairie_old_02 x1 — the biggest common tree, deliberately rare
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_old_02.glb"),
	# dry_young_01 x1 — dry-zone sapling, needs some shelter
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_dry_young_01.glb"),
	# dry_mature_01 x2 — dry zone, paired with bush_dry
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_dry_mature_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_dry_mature_01.glb"),
	# dry_mature_02 x2 — dry zone, larger
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_dry_mature_02.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_dry_mature_02.glb"),
	# shade_young_01 x1 — deepest shade tolerance in the pack
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_shade_young_01.glb"),
	# shade_mature_01 x2 — understory, under a canopy
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_shade_mature_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_shade_mature_01.glb"),
	# shade_mature_02 x2 — understory, larger
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_shade_mature_02.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_shade_mature_02.glb"),
	# autumn_mature_01 x1 — the red the purge took away
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_autumn_mature_01.glb"),
	# autumn_mature_02 x1 — autumn broadleaf, larger
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_autumn_mature_02.glb"),
	# autumn_old_01 x1 — old autumn: a landmark you walk toward
	preload("res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_autumn_old_01.glb"),
]

## Dead tree scene — managed separately so laetiporus can attach at spawn time.
## FIX #2: placed via _scatter_dead_trees(), not in POOL_TREES.
## PURGA M3 (2026-08-07): era env_tree_dead_01.gltf (CC0). En null hasta que el motor
## dé un árbol muerto M3 — _scatter_dead_trees() se saltea solo mientras tanto.
## No se reemplaza por un cubo: son decenas de instancias de scatter y un bosque de
## cubos contradice el objetivo de Joan ("que se vea bien, que sea bonita"). La deuda
## vive en _asset_inventory_p1.md, que es donde se puede actuar sobre ella.
const SCENE_DEAD_TREE: PackedScene = null

## C7: flowering bushes removed — full-sun wildflower bushes are incoherent in a
## dim cavern (same rationale as flower_clump removal in POOL_GROUND).
## env_bush_flowers_01 + env_bush_small_flowers_01 dropped; pool reduced to 2
## base shrub types that read as shade-tolerant understory brush.
## 2026-07-27 (bespoke bush_pack wiring, pradera canon): +5 slots for the 5 new
## bush_pack variants (game/assets/art/piso1_pradera/vegetation/bush/, filenames
## env_bush_{round,large,flowering,low,dry}_01.glb — note env_bush_large_01.glb is
## a DIFFERENT file from the legacy env_bush_large_01.gltf below, coexisting by
## extension). 1 slot per species (old and new alike) keeps every species'
## per-species weight comparable — visible but none monopolizes. The combined
## bush_pack.glb is intentionally NOT wired. See FLORA_NICHES for niches.
const POOL_BUSHES: Array[PackedScene] = [
	# PURGA M3 (2026-08-07): fuera env_bush_01.gltf y env_bush_large_01.gltf (CC0).
	# Son los arbustos que Joan marcó tres veces en playtests. Quedan los 5 del
	# bush_pack, todos M3.
	preload("res://assets/art/piso1_pradera/vegetation/bush/env_bush_round_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/bush/env_bush_large_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/bush/env_bush_flowering_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/bush/env_bush_low_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/bush/env_bush_dry_01.glb"),
]
## 2026-07-25: +6 rock_pack variants (game/tools/blender/rock_pack/build_rock_pack.py,
## ref game/docs/art/_references/rocks/_synthesis.md). Coherence sheet §L72-74 rates
## every rock/pebble entry "Y" — mineral scatter has no light/water/shade niche, so no
## FLORA_NICHES registration needed (same treatment as the pre-existing 3 rocks below).
## §17.2.4 per-instance variation (non-uniform scale + noise fracture) is already baked
## into each variant's own generator, on top of _place_instance's existing scale/rot jitter.
const POOL_ROCKS: Array[PackedScene] = [
	# PURGA M3 (2026-08-07): fuera prop_rock_{large,small,wide}_01.glb y
	# env_pebble_round_01.gltf. Los tres prop_rock_* son CC0 pese a la extensión
	# .glb — son "el huevo" que Joan marcó en el playtest. Quedan los 6 del
	# rock_pack (M3: Perlin doble capa ridge+detail, taper/flatten/carve).
	preload("res://assets/art/piso1_pradera/props/rocks/prop_rock_scatter_pebbles_01.glb"),
	preload("res://assets/art/piso1_pradera/props/rocks/prop_rock_boulder_mossy_01.glb"),
	preload("res://assets/art/piso1_pradera/props/rocks/prop_rock_slab_flat_01.glb"),
	preload("res://assets/art/piso1_pradera/props/rocks/prop_rock_cluster_broken_01.glb"),
	preload("res://assets/art/piso1_pradera/props/rocks/prop_rock_boulder_large_01.glb"),
	preload("res://assets/art/piso1_pradera/props/rocks/prop_rock_outcrop_hollow_01.glb"),
]
## FIX #1 (CRITICAL) — flower_clump_01/02/03 removed from general scatter.
## Full-sun wildflowers are incoherent in a dim cavern. Their weight replaced with
## extra mushroom_common slots so density stays equivalent.
## See _coherence_target_sheet.md §BREAK #1.
##
## FIX #2 (HIGH) — mushroom_laetiporus_01 removed from ground scatter.
## Laetiporus is a bracket fungus that grows FROM dead wood, not bare soil.
## It is now spawned at the base of dead-tree instances in _generate_vegetation().
## See _coherence_target_sheet.md §BREAK #2.
## SHADE FIX — mushrooms removed from this open-field pool. Fungi need shade, not
## full open ground, so they are now placed at tree bases by _scatter_understory_
## mushrooms() instead of scattered uniformly. POOL_GROUND is low ground cover only.
##
## 2026-07-25: grass_pack (game/tools/blender/grass_pack/build_grass_pack.py, ref
## foliage_painterly/_synthesis.md — painterly dark-base/lime-tip vertex-color clumps)
## wired in as 6 accent-clump variants. Same "fantasy biome compromise" already accepted
## for the GRASS_MESH_PATHS carpet (coherence sheet §L59: "keep carpet but acknowledge
## it is a compromise") — no FLORA_NICHES entry needed, same neutral-weight treatment as
## POOL_ROCKS. wildflower_mix carries 2 tiny yellow accent buds INSIDE the grass mass
## (not a standalone bloom field) — same compromise tier, not the BREAK #1 offense.
##
## 2026-07-27 CANON UPDATE (Joan decision, engram topic bioma/pradera-canon):
## floor 1 is now a REAL, large prairie inside the tower (DanMachi 18F style), not a
## dim cavern. Full-sun flora is valid canon. This REVERSES the 2026-07-25 call kept
## below for history — the other 5 flower_pack variants (violet_cluster, yellow_clover,
## white_star, bicolor_mix, tall_stalk) are wired in below with their own FLORA_NICHES
## entries (full-sun open ground / tree semi-shade / water's edge per species — see
## FLORA_NICHES comments). The 3 env_flower_clump_* legacy texture-card variants
## (BREAK #1, still cavern-era photoreal cards) stay excluded — this is a different,
## purpose-built low-poly pack, not a reintroduction of that break.
##
## 2026-07-25 (superseded by the above): flower_pack
## (game/tools/blender/flower_pack/build_flower_pack.py) built 6 variants total; only
## flower_pale_glow is wired in here. The other 5 (violet_cluster, yellow_clover,
## white_star, bicolor_mix, tall_stalk) are saturated full-sun wildflower colors — the
## EXACT species profile BREAK #1 removed (env_flower_clump_*). They stay unwired in
## game/tools/blender/flower_pack/ (assets exist, just not promoted to assets/) rather
## than reintroducing that break. pale_glow was purpose-built as the "cave-coherent
## variant" (see its build_flower_pack.py docstring) — pale blue-white + subtle emission
## reads as damp-cave/bioluminescent-adjacent flora, not a sunlit bloom, so it gets a
## FLORA_NICHES entry biased to high humidity + high shade (same "damp shaded ground"
## niche already used for env_mushroom_laetiporus_01/common below) instead of the
## "no niche" treatment given to grass/rocks.
const POOL_GROUND: Array[PackedScene] = [
	# PURGA M3 (2026-08-07): fuera env_clover_01.gltf (CC0). Quedan los 6 del
	# grass_pack y las 6 del flower_pack (M2+, vertex color FLOAT correcto).
	preload("res://assets/art/piso1_pradera/vegetation/grass/env_grass_lawn_dense_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/grass/env_grass_wispy_seedhead_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/grass/env_grass_broad_clump_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/grass/env_grass_sparse_dry_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/grass/env_grass_windswept_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/grass/env_grass_wildflower_mix_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/flowers/env_flower_pale_glow_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/flowers/env_flower_yellow_clover_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/flowers/env_flower_bicolor_mix_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/flowers/env_flower_violet_cluster_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/flowers/env_flower_white_star_01.glb"),
	preload("res://assets/art/piso1_pradera/vegetation/flowers/env_flower_tall_stalk_01.glb"),
]

## The laetiporus scene — spawned at base of dead trees only (see _generate_vegetation).
## PURGA M3 (2026-08-07): era env_mushroom_laetiporus_01.gltf (CC0). Null hasta que
## el motor dé un hongo de repisa M3.
const SCENE_LAETIPORUS: PackedScene = null

## Common mushroom — spawned in the SHADE at the base of trees (see
## _scatter_understory_mushrooms), never in open field.
## PURGA M3 (2026-08-07): era env_mushroom_common_01.gltf (CC0). Null hasta que el
## motor dé un hongo de sotobosque M3.
const SCENE_MUSHROOM_COMMON: PackedScene = null

# ── Task 2 (2026-07-20): humidity + shade niche system ───────────────────────
# Lightweight proxy system (spec §3) — NOT the full per-cell procedural_ecology.md
# grid (that design is generic multi-floor and never got implemented; too big for
# what floor 1 needs). Reuses data that already exists: _stream_polylines + pond
# POIs for humidity, _tree_positions for shade. Only wired into the CONNECTIVE-
# TISSUE scatter (_scatter_pool, the flat-percentage part) — the hand-authored
# POI-anchored clusters (pond/boss/giant_tree/entrance/camp/ruins/altar/well) stay
# exactly as curated, per the spec's "keep them as an authored override layer".

## Humidity/shade range [min, max] on a 0..1 scale, per POOL entry (keyed by
## resource_path — stable across POOL_TREES' duplicate preload() slots, unlike
## PackedScene object identity). Populated directly from the ecological reasoning
## already recorded in _coherence_target_sheet.md's shade-tolerance column and the
## FIX #1-#5 comments already baked into this file (see POOL_TREES/POOL_BUSHES/
## POOL_GROUND above). humidity 1 = at the water's edge; shade 1 = directly under a
## tree canopy. Entries with no key here (POOL_ROCKS — minerals have no ecological
## niche) fall back to a neutral weight in _pick_flora_for_point, i.e. uniform
## random selection exactly like before this system existed.
const FLORA_NICHES: Dictionary = {
	# PURGA M3 (2026-08-07): se fueron las 10 entradas de birch / maple / common /
	# env_bush_*.gltf junto con sus assets. Los nichos que describían —pionero de
	# pleno sol, sotobosque tolerante a la sombra, latifolia intermedia— NO están
	# cubiertos hoy: el tree_pack tiene 5 especies y ninguna ocupa el extremo de
	# sombra. Cuando el motor dé esas especies, hay que devolverles su rango acá o
	# el scatter las reparte a ciegas. Anotado en _asset_inventory_p1.md.
	# PURGA M3 (2026-08-07): fuera el trébol CC0 y su nicho.
	# flower_pale_glow (2026-07-25) — pale blue-white + subtle emission reads as
	# damp-cave/bioluminescent-adjacent flora, not a sunlit bloom — biased to the
	# same high-humidity, high-shade "damp shaded ground" niche as the mushroom
	# entries below, i.e. near water AND under canopy. Kept as-is post the
	# 2026-07-27 pradera canon update — it is still the "damp corner" variant even
	# in an open-air prairie (pond edges, deep tree shade pockets).
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_pale_glow_01.glb":
		{"humidity": [0.4, 1.0], "shade": [0.5, 1.0]},
	# yellow_clover + bicolor_mix (2026-07-27, pradera canon) — saturated full-sun
	# wildflowers, the species profile the old cavern canon rejected (BREAK #1).
	# Now correct: open, dry, sun-exposed prairie ground, away from tree canopy.
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_yellow_clover_01.glb":
		{"humidity": [0.0, 0.55], "shade": [0.0, 0.25]},
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_bicolor_mix_01.glb":
		{"humidity": [0.0, 0.55], "shade": [0.0, 0.25]},
	# violet_cluster + white_star (2026-07-27, pradera canon) — woodland-margin
	# bloomers, biased to the semi-shade band under tree canopy (same range family
	# as env_bush_01/large_01) rather than full open sun or deep shade.
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_violet_cluster_01.glb":
		{"humidity": [0.1, 0.85], "shade": [0.35, 0.85]},
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_white_star_01.glb":
		{"humidity": [0.1, 0.85], "shade": [0.35, 0.85]},
	# tall_stalk (2026-07-27, pradera canon) — reads as a marginal/wetland spike
	# (tall, upright silhouette), biased to high humidity near stream/pond edges,
	# tolerant of open sun since banks are rarely deep-canopy.
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_tall_stalk_01.glb":
		{"humidity": [0.55, 1.0], "shade": [0.0, 0.5]},
	# bush_round + bush_large (new) — clearing-edge shrubs, semi-shade, same
	# family as the legacy env_bush_01/large_01 generic-understory niche above.
	# ── tree_pack taxonomy (2026-08-08) ─────────────────────────────────────
	# Humidity is a SPECIES trait; the shade band is a SPECIES trait shifted by
	# STAGE. Saplings tolerate more shade than their own adults — seedlings grow
	# up under their parents — so the scatter puts regeneration beneath the big
	# trees on its own, without a dedicated pass.
	# prairie_young_01: regeneration under the canopy
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_young_01.glb":
		{"humidity": [0.0, 0.9], "shade": [0.25, 0.85]},
	# prairie_young_02: regeneration, taller sapling
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_young_02.glb":
		{"humidity": [0.0, 0.9], "shade": [0.25, 0.85]},
	# prairie_mature_01: the dominant filler
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_01.glb":
		{"humidity": [0.0, 0.9], "shade": [0.0, 0.6]},
	# prairie_mature_02: the dominant filler, mid height
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_02.glb":
		{"humidity": [0.0, 0.9], "shade": [0.0, 0.6]},
	# prairie_mature_03: tall mature, starts to shade others
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_mature_03.glb":
		{"humidity": [0.0, 0.9], "shade": [0.0, 0.55]},
	# prairie_old_01: old: owns the canopy, sits in sun
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_old_01.glb":
		{"humidity": [0.0, 0.85], "shade": [0.0, 0.45]},
	# prairie_old_02: the biggest common tree, deliberately rare
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_prairie_old_02.glb":
		{"humidity": [0.0, 0.85], "shade": [0.0, 0.4]},
	# dry_young_01: dry-zone sapling, needs some shelter
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_dry_young_01.glb":
		{"humidity": [0.0, 0.35], "shade": [0.15, 0.55]},
	# dry_mature_01: dry zone, paired with bush_dry
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_dry_mature_01.glb":
		{"humidity": [0.0, 0.3], "shade": [0.0, 0.35]},
	# dry_mature_02: dry zone, larger
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_dry_mature_02.glb":
		{"humidity": [0.0, 0.3], "shade": [0.0, 0.35]},
	# shade_young_01: deepest shade tolerance in the pack
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_shade_young_01.glb":
		{"humidity": [0.1, 0.9], "shade": [0.45, 1.0]},
	# shade_mature_01: understory, under a canopy
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_shade_mature_01.glb":
		{"humidity": [0.1, 0.9], "shade": [0.3, 1.0]},
	# shade_mature_02: understory, larger
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_shade_mature_02.glb":
		{"humidity": [0.1, 0.9], "shade": [0.3, 1.0]},
	# autumn_mature_01: the red the purge took away
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_autumn_mature_01.glb":
		{"humidity": [0.1, 0.8], "shade": [0.0, 0.45]},
	# autumn_mature_02: autumn broadleaf, larger
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_autumn_mature_02.glb":
		{"humidity": [0.1, 0.8], "shade": [0.0, 0.45]},
	# autumn_old_01: old autumn: a landmark you walk toward
	"res://assets/art/piso1_pradera/vegetation/tree_pack/env_tree_autumn_old_01.glb":
		{"humidity": [0.1, 0.8], "shade": [0.0, 0.4]},
	"res://assets/art/piso1_pradera/vegetation/bush/env_bush_round_01.glb":
		{"humidity": [0.1, 0.8], "shade": [0.3, 0.8]},
	"res://assets/art/piso1_pradera/vegetation/bush/env_bush_large_01.glb":
		{"humidity": [0.1, 0.8], "shade": [0.35, 0.9]},
	# bush_flowering — full-sun shrub paired with the open-ground wildflowers
	# (same band as yellow_clover/bicolor_mix).
	"res://assets/art/piso1_pradera/vegetation/bush/env_bush_flowering_01.glb":
		{"humidity": [0.0, 0.55], "shade": [0.0, 0.25]},
	# bush_low — ground-hugging open-prairie shrub, broad humidity tolerance,
	# needs full sun (low shade).
	"res://assets/art/piso1_pradera/vegetation/bush/env_bush_low_01.glb":
		{"humidity": [0.0, 0.7], "shade": [0.0, 0.2]},
	# bush_dry — dry-zone shrub, low humidity band shared with tree_dry above.
	"res://assets/art/piso1_pradera/vegetation/bush/env_bush_dry_01.glb":
		{"humidity": [0.0, 0.3], "shade": [0.0, 0.4]},
}

## Read height in metres for ground flora, keyed by resource_path.
##
## Measured 2026-08-08 with tools/blender/_glb_stats.py — every POOL_GROUND mesh is
## authored at true single-plant botanical scale, and they all land in one narrow
## band (native heights in the comments below, 0.107 m to 0.491 m). At the pool's
## own 0.7-1.6 scatter range that puts the ENTIRE ground layer at ankle height
## against a 1.80 m player, which is why the prairie reads as one flat stratum and
## why Joan photographed a flower and called it "el porte de un ratón" — clover
## renders 7.5-17 cm and a mouse is about 10 cm. He was right to the centimetre.
##
## The three bands below are the three strata prairie_ecology/_synthesis.md asks
## for ("pasto bajo pisado, mata media, espiga alta"), and the tall band matches
## the biome doc's own canon: "Hierba alta (0.5-1m) en parches — puede ocultar
## agujeros y slimes".
##
## These are TARGETS, not multipliers: _place_instance divides by the mesh's real
## measured AABB, so re-exporting an asset at a different size cannot silently
## change how big it reads in game. That decoupling is the point.
const FLORA_TARGET_HEIGHT: Dictionary = {
	# ── Band 1: trodden ground cover, below the knee ──────────────────────────
	"res://assets/art/piso1_pradera/vegetation/grass/env_grass_lawn_dense_01.glb": 0.20,        # native 0.156
	"res://assets/art/piso1_pradera/vegetation/grass/env_grass_wildflower_mix_01.glb": 0.26,    # native 0.211
	# ── Band 2: mid clumps and blooms, knee height ────────────────────────────
	"res://assets/art/piso1_pradera/vegetation/grass/env_grass_broad_clump_01.glb": 0.45,       # native 0.239
	"res://assets/art/piso1_pradera/vegetation/grass/env_grass_windswept_01.glb": 0.42,         # native 0.252
	"res://assets/art/piso1_pradera/vegetation/grass/env_grass_sparse_dry_01.glb": 0.48,        # native 0.352
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_yellow_clover_01.glb": 0.34,  # native 0.107
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_bicolor_mix_01.glb": 0.36,    # native 0.210
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_violet_cluster_01.glb": 0.40, # native 0.242
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_white_star_01.glb": 0.38,     # native 0.352
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_pale_glow_01.glb": 0.32,      # native 0.228
	# ── Band 3: tall grass and spikes, waist height — the stratum that hides ──
	"res://assets/art/piso1_pradera/vegetation/grass/env_grass_wispy_seedhead_01.glb": 0.85,    # native 0.474
	"res://assets/art/piso1_pradera/vegetation/flowers/env_flower_tall_stalk_01.glb": 0.95,     # native 0.491
}


## Tallest mesh in a freshly instantiated (not yet in-tree) scene, in local metres.
## Walks MeshInstance3D children and applies each one's own local scale; these
## assets are flat hierarchies so a single level of scale is enough.
func _node_height(node: Node3D) -> float:
	var tallest: float = 0.0
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		tallest = maxf(tallest, mi.mesh.get_aabb().size.y * mi.transform.basis.get_scale().y)
	return tallest


## Distance-based humidity proxy (0..1): 1 at a stream centerline or pond POI,
## falling off to 0 across a halo radius. Reuses the "humidity halo = 1.5-3x water
## body radius" rule already established in game/docs/art/_world_coherence.md §2
## instead of building a new per-cell grid.
func _humidity_at(x: float, z: float, pois: Array) -> float:
	var best: float = 0.0
	if not _stream_polylines.is_empty():
		var sr: Array = _dist_sq_to_streams(x, z)
		var d: float = sqrt(sr[0])
		var halo: float = STREAM_HALF_WIDTH * 3.0
		best = maxf(best, clampf(1.0 - d / halo, 0.0, 1.0))
	for poi in pois:
		var p: POISystem.POI = poi as POISystem.POI
		if p.type != "pond":
			continue
		var pond_r: float = p.size.x * 0.5
		var halo_p: float = maxf(pond_r * 2.5, 1.0)   # midpoint of the 1.5-3x range
		var d2: float = Vector2(x - p.position.x, z - p.position.z).length()
		best = maxf(best, clampf(1.0 - d2 / halo_p, 0.0, 1.0))
	return best

## Distance-based shade proxy (0..1): 1 directly under a recorded tree, falling off
## across a canopy-sized radius. Generalizes the ad-hoc proximity check
## _scatter_understory_mushrooms() already did (grow fungi near a tree base) into a
## reusable query any candidate point can use, not just mushroom clumps.
func _shade_at(x: float, z: float) -> float:
	if _tree_positions.is_empty():
		return 0.0
	const SHADE_RADIUS: float = 12.0
	var best_d2: float = SHADE_RADIUS * SHADE_RADIUS
	for tp in _tree_positions:
		var d2: float = Vector2(x - tp.x, z - tp.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
	return clampf(1.0 - sqrt(best_d2) / SHADE_RADIUS, 0.0, 1.0)

## 1.0 inside [bounds[0], bounds[1]], decaying linearly to 0 across a margin equal
## to the range's own span outside it — a point just past the edge still gets a
## meaningful chance, a point far outside effectively never does.
func _niche_fit(bounds: Array, value: float) -> float:
	var lo: float = bounds[0]
	var hi: float = bounds[1]
	if value >= lo and value <= hi:
		return 1.0
	var span: float = maxf(hi - lo, 0.1)
	var dist: float = (lo - value) if value < lo else (value - hi)
	return clampf(1.0 - dist / span, 0.0, 1.0)

# ── Micro-biomes (2026-11-28, Joan: species variety by micro-biome) ───────────────────────────
# Every species below already exists in the repo (tree_pack, bush_pack, flower_pack, grass_pack,
# river_pack). The table only re-weights them per micro-biome - nothing is invented. Weights are
# multipliers on the niche weight in _pick_flora_for_point(); missing key = 1.0.
# MISSING (reported, not faked): willow / alder (weeping riparian trees), palm (oasis), thorn
# acacia / juniper (dry scrub), cattail, ferns. shade_* broadleaf + the rust autumn trees stand in
# for the riparian canopy; flowering/round/large shrubs for the oasis understory.
const MICRO_OASIS_R: float = 60.0
const MICRO_RIPARIAN_R: float = 26.0
const MICRO_DRY_THRESHOLD: float = 0.42
const MICRO_BIOME_AFFINITY: Dictionary = {
	"dry": {
		"env_tree_dry_young_01.glb": 4.0, "env_tree_dry_mature_01.glb": 4.0, "env_tree_dry_mature_02.glb": 4.0,
		"env_tree_prairie_mature_01.glb": 0.35, "env_tree_prairie_mature_02.glb": 0.35, "env_tree_prairie_mature_03.glb": 0.3,
		"env_tree_prairie_young_01.glb": 0.3, "env_tree_prairie_young_02.glb": 0.3,
		"env_tree_prairie_old_01.glb": 0.15, "env_tree_prairie_old_02.glb": 0.1,
		"env_tree_shade_young_01.glb": 0.05, "env_tree_shade_mature_01.glb": 0.05, "env_tree_shade_mature_02.glb": 0.05,
		"env_tree_autumn_mature_01.glb": 0.5, "env_tree_autumn_mature_02.glb": 0.4, "env_tree_autumn_old_01.glb": 0.3,
		"env_bush_dry_01.glb": 4.0, "env_bush_low_01.glb": 2.5, "env_bush_flowering_01.glb": 1.5,
		"env_bush_round_01.glb": 0.15, "env_bush_large_01.glb": 0.1,
		"env_grass_sparse_dry_01.glb": 4.0, "env_grass_windswept_01.glb": 2.0, "env_flower_yellow_clover_01.glb": 2.0,
		"env_flower_bicolor_mix_01.glb": 2.0, "env_grass_lawn_dense_01.glb": 0.4, "env_grass_wispy_seedhead_01.glb": 0.5,
		"env_flower_pale_glow_01.glb": 0.03, "env_flower_tall_stalk_01.glb": 0.03, "env_flower_violet_cluster_01.glb": 0.2,
		"env_flower_white_star_01.glb": 0.2, "env_grass_broad_clump_01.glb": 0.6,
	},
	"riparian": {
		"env_tree_shade_mature_01.glb": 3.0, "env_tree_shade_mature_02.glb": 3.0, "env_tree_shade_young_01.glb": 2.0,
		"env_tree_prairie_mature_03.glb": 2.0, "env_tree_autumn_mature_02.glb": 1.2, "env_tree_prairie_young_01.glb": 1.0,
		"env_tree_dry_young_01.glb": 0.03, "env_tree_dry_mature_01.glb": 0.03, "env_tree_dry_mature_02.glb": 0.03,
		"env_tree_prairie_old_02.glb": 0.5,
		"env_bush_round_01.glb": 3.0, "env_bush_large_01.glb": 3.0, "env_bush_flowering_01.glb": 1.0,
		"env_bush_low_01.glb": 0.4, "env_bush_dry_01.glb": 0.03,
		"env_grass_wispy_seedhead_01.glb": 3.0, "env_flower_tall_stalk_01.glb": 4.0, "env_flower_pale_glow_01.glb": 2.0,
		"env_grass_broad_clump_01.glb": 1.5, "env_grass_sparse_dry_01.glb": 0.03, "env_flower_yellow_clover_01.glb": 0.2,
		"env_flower_bicolor_mix_01.glb": 0.2, "env_grass_windswept_01.glb": 0.5,
	},
	"oasis": {
		"env_tree_prairie_old_01.glb": 3.0, "env_tree_prairie_old_02.glb": 3.0, "env_tree_prairie_mature_03.glb": 2.0,
		"env_tree_autumn_old_01.glb": 2.5, "env_tree_autumn_mature_01.glb": 1.5, "env_tree_shade_mature_01.glb": 1.5,
		"env_tree_shade_mature_02.glb": 1.5, "env_tree_dry_young_01.glb": 0.0, "env_tree_dry_mature_01.glb": 0.0,
		"env_tree_dry_mature_02.glb": 0.0, "env_tree_prairie_young_01.glb": 0.5, "env_tree_prairie_young_02.glb": 0.5,
		"env_bush_flowering_01.glb": 3.0, "env_bush_round_01.glb": 2.0, "env_bush_large_01.glb": 2.0,
		"env_bush_dry_01.glb": 0.0, "env_bush_low_01.glb": 0.3,
		"env_flower_violet_cluster_01.glb": 3.0, "env_flower_white_star_01.glb": 3.0, "env_flower_pale_glow_01.glb": 3.0,
		"env_flower_tall_stalk_01.glb": 2.0, "env_grass_wildflower_mix_01.glb": 2.0, "env_grass_lawn_dense_01.glb": 1.5,
		"env_grass_sparse_dry_01.glb": 0.0, "env_flower_yellow_clover_01.glb": 0.1, "env_flower_bicolor_mix_01.glb": 0.1,
	},
}

## "oasis" | "riparian" | "dry" | "prairie" (the default open ground, weights untouched).
func _micro_biome_at(x: float, z: float) -> String:
	if _p1.get("oasis") != null:
		var o: Vector2 = _p1["oasis"]
		if Vector2(x - o.x, z - o.y).length() < MICRO_OASIS_R:
			return "oasis"
	if not _stream_polylines.is_empty() and sqrt(float(_dist_sq_to_streams(x, z)[0])) < MICRO_RIPARIAN_R:
		return "riparian"
	if _dryness_at(x, z) > MICRO_DRY_THRESHOLD:
		return "dry"
	return "prairie"


## Picks one scene from `pool` weighted by how well its FLORA_NICHES humidity/shade
## range matches (x, z). Un-registered entries (e.g. POOL_ROCKS) get a neutral
## weight, so calling this on a pool with no niche data is equivalent to the old
## uniform `_rng.randi() % pool.size()`. Soft-matches outside the registered range
## (see _niche_fit) instead of a hard cutoff, so a point with no perfect-fit species
## still gets something — avoids empty scatter holes.
func _pick_flora_for_point(pool: Array, x: float, z: float, pois: Array) -> PackedScene:
	# Judgment Day fix (2026-07-21): guard size()==0 SEPARATELY, before the
	# size<=1 fast path — `pool[0]` on an empty pool throws out-of-range. No
	# POOL_* is empty today, but this file's own history shows pools being
	# trimmed toward zero/one entries. Caller (_scatter_pool) checks for null
	# and skips placement for that point instead of crashing.
	if pool.size() == 0:
		push_error("_pick_flora_for_point called with an empty pool")
		return null
	if pool.size() <= 1:
		return pool[0]
	var humidity: float = _humidity_at(x, z, pois)
	var shade: float = _shade_at(x, z)
	var biome_aff: Dictionary = MICRO_BIOME_AFFINITY.get(_micro_biome_at(x, z), {})
	var weights: Array[float] = []
	var total: float = 0.0
	for scene in pool:
		var w: float = 0.5   # neutral fallback for un-registered entries
		var niche: Variant = FLORA_NICHES.get((scene as PackedScene).resource_path, null)
		if niche != null:
			w = _niche_fit(niche["humidity"], humidity) * _niche_fit(niche["shade"], shade)
			w = maxf(w, 0.05)   # never fully zero out a species — keeps variety
		# Micro-biome affinity decides on top of the niche (a 0.0 entry bans the species there).
		if not biome_aff.is_empty():
			w *= float(biome_aff.get((scene as PackedScene).resource_path.get_file(), 1.0))
		weights.append(w)
		total += w
	if total <= 0.0:
		return pool[_rng.randi() % pool.size()]
	var roll: float = _rng.randf() * total
	var acc: float = 0.0
	for i in range(pool.size()):
		acc += weights[i]
		if roll <= acc:
			return pool[i]
	return pool[pool.size() - 1]

## ── Ground detail scatter (S4) ───────────────────────────────────────────────
## Sparse pebble + small-rock + clover-clump pass. No colliders. Low count.
## Gives the eye micro-landmarks on the ground surface so it doesn't read as empty.
## Wrapped in _rng.state save/restore — MUST NOT shift the enemy-placement sequence.
func _scatter_ground_detail(pois: Array) -> void:
	var container := Node3D.new()
	container.name = "GroundDetail"
	add_child(container)

	# Save RNG state so this pass is invisible to subsequent passes (enemies, etc.)
	var rng_state: int = _rng.state

	# PURGA M3 (2026-08-07): eran env_pebble_round_01.gltf y prop_rock_small_01.glb
	# (los dos CC0 — el segundo pese a la extensión .glb). El rock_pack tiene los dos
	# roles cubiertos en M3: scatter_pebbles para el guijarro suelto, cluster_broken
	# para la piedra chica quebrada.
	const DETAIL_POOL: Array[String] = [
		"res://assets/art/piso1_pradera/props/rocks/prop_rock_scatter_pebbles_01.glb",
		"res://assets/art/piso1_pradera/props/rocks/prop_rock_cluster_broken_01.glb",
	]
	var detail_scenes: Array[PackedScene] = []
	for path in DETAIL_POOL:
		if ResourceLoader.exists(path):
			detail_scenes.append(load(path))

	# PURGA M3: era env_clover_01.gltf (CC0). El grass_pack trae un tapiz denso M3 que
	# ocupa el mismo nicho de mata baja al ras del suelo.
	var clover_scene: PackedScene = null
	const CLOVER_PATH: String = "res://assets/art/piso1_pradera/vegetation/grass/env_grass_lawn_dense_01.glb"
	if ResourceLoader.exists(CLOVER_PATH):
		clover_scene = load(CLOVER_PATH)

	# PURGA M3: era prop_rock_large_01.glb (CC0) — "el huevo" del playtest de Joan.
	# boulder_large es su equivalente M3, con Perlin doble capa en vez de una esfera
	# achatada.
	var rock_large_scene: PackedScene = null
	const LARGE_ROCK_PATH: String = "res://assets/art/piso1_pradera/props/rocks/prop_rock_boulder_large_01.glb"
	if ResourceLoader.exists(LARGE_ROCK_PATH):
		rock_large_scene = load(LARGE_ROCK_PATH)

	# Fix 4: Count scales with map area.
	# Was: 180 pebbles + 60 clover. Now: 380 pebbles + 100 clover + 40 large outcrop rocks.
	# All capped by _rng save/restore → enemy placement unaffected.
	# Perf note: no colliders on any detail, shadows off, visibility_range 45m → rendered
	# count stays low. At 600m map the player sees ~few dozen at any time in the cull radius.
	var pebble_count: int = int(380.0 * _scale * _scale)
	var clover_count: int = int(100.0 * _scale * _scale)
	var outcrop_rock_count: int = int(40.0 * _scale * _scale)  # Fix 4: outcrop-biased large rocks

	# ── Pebbles / small rocks ────────────────────────────────────────────────
	if not detail_scenes.is_empty():
		for _i in range(pebble_count):
			var pos: Vector3 = _random_open_pos(pois, 4.0)   # small clearance — tiny props
			if pos == Vector3.INF:
				continue
			# Fix 1: skip ground-cover inside stream channel (same guard as grass).
			if not _stream_polylines.is_empty():
				var sd_gc: Array = _dist_sq_to_streams(pos.x, pos.z)
				if sd_gc[0] < STREAM_HALF_WIDTH * STREAM_HALF_WIDTH:
					# Burn the draws that _would_ have been consumed so RNG stays neutral.
					_rng.randi()               # scene selection
					_rng.randf_range(0.25, 0.7)  # s
					_rng.randf()               # rot_y
					continue
			pos.y = get_terrain_height(pos.x, pos.z)
			var scene: PackedScene = detail_scenes[_rng.randi() % detail_scenes.size()]
			var inst: Node3D = scene.instantiate() as Node3D
			if inst == null:
				continue
			var s: float = _rng.randf_range(0.25, 0.7)   # small scale — ground-level clutter
			var rot_y: float = _rng.randf() * TAU
			inst.transform = Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)), pos)
			# gltf root is Node3D; set shadow/visibility on MeshInstance3D children
			_detail_apply_geo_flags(inst, 45.0)
			container.add_child(inst)

	# ── Clover clumps ────────────────────────────────────────────────────────
	if clover_scene != null:
		for _i in range(clover_count):
			var pos: Vector3 = _random_open_pos(pois, 5.0)
			if pos == Vector3.INF:
				continue
			# Fix 1: skip clover inside stream channel.
			if not _stream_polylines.is_empty():
				var sd_cl: Array = _dist_sq_to_streams(pos.x, pos.z)
				if sd_cl[0] < STREAM_HALF_WIDTH * STREAM_HALF_WIDTH:
					_rng.randf_range(0.5, 1.1)  # s
					_rng.randf()                # rot_y
					continue
			pos.y = get_terrain_height(pos.x, pos.z)
			var inst: Node3D = clover_scene.instantiate() as Node3D
			if inst == null:
				continue
			var s: float = _rng.randf_range(0.5, 1.1)
			var rot_y: float = _rng.randf() * TAU
			inst.transform = Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)), pos)
			_detail_apply_geo_flags(inst, 35.0)
			container.add_child(inst)

	# ── Fix 4: Outcrop-biased large rocks + debris ───────────────────────────
	# Anchors the painted terrain to 3D geology: large rocks appear where the
	# outcrop noise is highest (same threshold as terrain geometry bumps).
	# No colliders, shadows off — purely visual depth cues.
	var flat_radius_gd: float = FLAT_RADIUS_BASE * _scale
	if rock_large_scene != null and _outcrop_noise != null:
		const OUTCROP_DETAIL_THRESHOLD: float = 0.60  # wider than geometry threshold → visible halo
		var placed_oc: int = 0
		var attempts_oc: int = 0
		var max_attempts_oc: int = outcrop_rock_count * 8
		while placed_oc < outcrop_rock_count and attempts_oc < max_attempts_oc:
			attempts_oc += 1
			var pos: Vector3 = _random_open_pos(pois, 6.0)
			if pos == Vector3.INF:
				continue
			# Skip stream channel (Fix 1 guard)
			if not _stream_polylines.is_empty():
				var sd_or: Array = _dist_sq_to_streams(pos.x, pos.z)
				if sd_or[0] < STREAM_HALF_WIDTH * STREAM_HALF_WIDTH:
					continue
			# Only on outcrop ridges outside spawn bowl
			if sqrt(pos.x * pos.x + pos.z * pos.z) < flat_radius_gd:
				continue
			var on_oc: float = _outcrop_noise.get_noise_2d(pos.x, pos.z)
			on_oc = (on_oc + 1.0) * 0.5
			if on_oc < OUTCROP_DETAIL_THRESHOLD:
				continue
			pos.y = get_terrain_height(pos.x, pos.z)
			# Scale varies with outcrop strength: stronger ridge → slightly larger rock
			var ramp_oc: float = (on_oc - OUTCROP_DETAIL_THRESHOLD) / (1.0 - OUTCROP_DETAIL_THRESHOLD)
			var s_oc: float = _rng.randf_range(0.3, 0.6 + ramp_oc * 0.5)
			var rot_oc: float = _rng.randf() * TAU
			var inst: Node3D = rock_large_scene.instantiate() as Node3D
			if inst == null:
				continue
			inst.transform = Transform3D(
				Basis(Vector3.UP, rot_oc).scaled(Vector3(s_oc, s_oc, s_oc)),
				pos
			)
			inst.add_to_group("grounded")
			_detail_apply_geo_flags(inst, 55.0)
			container.add_child(inst)
			placed_oc += 1

	# Restore RNG — enemy placement sequence unchanged
	_rng.state = rng_state
	print("[GroundDetail] pebbles+rocks budget=%d clover=%d outcrop_rocks=%d placed=%d" % [pebble_count, clover_count, outcrop_rock_count, container.get_child_count()])


## Applies SHADOW_CASTING_SETTING_OFF + visibility_range_end to all MeshInstance3D
## descendants of a gltf root node. gltf roots are plain Node3D wrappers; the actual
## geometry lives one or more levels deeper as MeshInstance3D.
func _detail_apply_geo_flags(root: Node3D, vis_range_end: float) -> void:
	# Apply flags to the node itself if it is a MeshInstance3D.
	var mi: MeshInstance3D = root as MeshInstance3D
	if mi != null:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = vis_range_end
		# Fade margin prevents hard pop: 15% of the cull distance, minimum 5m.
		mi.visibility_range_end_margin = maxf(5.0, vis_range_end * 0.15)
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	# Always recurse into children regardless of whether root was a MeshInstance3D.
	# gltf roots are plain Node3D wrappers — geometry lives in child MeshInstance3Ds.
	for child in root.get_children():
		var child_node: Node3D = child as Node3D
		if child_node != null:
			_detail_apply_geo_flags(child_node, vis_range_end)


## ── Grass carpet (S3) ────────────────────────────────────────────────────────
## Dense ground-cover layer via chunked MultiMeshInstance3D.
## Perf contract (red-line §3): ≤13k visible blades, hard-cull grass_cull_distance,
## ≤40m chunk tiles, no per-blade Node3D, SHADOW_CASTING_SETTING_OFF.
##
## Mesh source: res://assets/art/piso1_pradera/vegetation/grass/env_grass_small_01.gltf
## (already imported as PackedScene). We instantiate it, find the MeshInstance3D child,
## and extract its Mesh resource so MultiMesh can use it.
## If extraction fails we fall back to a simple crossed-quad blade mesh.
##
## Density scales with map area (_scale²): at proc_bounds=(120,120) → _scale=0.2 →
## ~192 total blades vs ~12 000 at the full 600m map.
func _build_grass_carpet() -> void:
	# ── 1. Resolve meshes — mix several ground-cover gltf for variety ──────────
	var blade_meshes: Array[Mesh] = _extract_grass_meshes()
	if blade_meshes.is_empty():
		push_warning("[GrassCarpet] no gltf grass meshes loaded — using fallback blade mesh")
		blade_meshes = [_make_fallback_blade_mesh()]

	# ── 2. Shared material — wind-sway ShaderMaterial (desaturated olive, cavern) ──
	# Replaced StandardMaterial3D with a ShaderMaterial whose VERTEX stage sways
	# blades by TIME. Phase = world-position hash so blades move independently.
	# Base swings top vertices only (tip moves, base stays planted) by biasing
	# displacement by vertex Y in model space. Amplitude ~2-3cm — perceptible but
	# not distracting. Kimetsu canon: desaturated olive so skills still pop.
	var grass_shader := Shader.new()
	grass_shader.code = GRASS_SHADER_CODE

	# One material PER VARIANT, not one shared by all of them. Two parameters are
	# properties of the individual mesh and were previously taken from
	# blade_meshes[0] for every variant:
	#   * blade_height — measured 0.156 m on lawn_dense but 0.474 m on
	#     wispy_seedhead. Feeding the short mesh's height to the tall one clamped
	#     height_bias to 1.0 above a third of the stalk, so its whole upper two
	#     thirds swayed as a rigid block instead of bending.
	#   * vcol_mean — the mesh's own mean vertex-colour luma, used by the shader to
	#     re-centre the baked gradient on 1.0. Measured with tools/blender/
	#     _glb_stats.py: 0.260 on lawn_dense, 0.443 on wispy_seedhead.
	for bm in blade_meshes:
		var mat := ShaderMaterial.new()
		mat.shader = grass_shader
		mat.set_shader_parameter("blade_height", maxf(bm.get_aabb().size.y, 0.01))
		mat.set_shader_parameter("vcol_mean", _mean_vertex_luma(bm))
		for si in range(bm.get_surface_count()):
			bm.surface_set_material(si, mat)

	# ── 3. Budget calculation ──────────────────────────────────────────────────
	# Max instances at full 600m map (scale=1.0). Scales quadratically with area.
	# 120 000 total at scale=1.0 is fine: visibility_range_end=70m culls to ~13k
	# rendered blades at any given moment (MultiMesh draws only visible instances).
	# At proc_lab scale=0.2 (120m cell): 120000 * 0.04 ≈ 4800 blades — dense but fast.
	const MAX_INSTANCES_BASE: int = 120000
	var total_budget: int = int(float(MAX_INSTANCES_BASE) * _scale * _scale * grass_density)
	# Techo proporcional al área, no fijo. Con el tope en MAX_INSTANCES_BASE, agrandar
	# el mapa repartía las MISMAS briznas sobre más metros y la pradera salía rala —
	# el costo escondido de crecer (encontrado al pasar a 780 m, 2026-08-07).
	# El costo de dibujo no crece con el techo: visibility_range_end culla a ~13k
	# briznas visibles sea cual sea el total, así que lo que sube es memoria de
	# MultiMesh, no draw calls.
	var budget_ceiling: int = int(float(MAX_INSTANCES_BASE) * maxf(_scale * _scale, 1.0))
	total_budget = clampi(total_budget, 0, budget_ceiling)
	if total_budget == 0:
		return

	# ── 4. Chunk grid ─────────────────────────────────────────────────────────
	# Each chunk = CHUNK_SIZE × CHUNK_SIZE metres. Keeps triangle count per draw
	# call low and allows per-chunk visibility_range culling.
	const CHUNK_SIZE: float = 40.0
	var half_x: float = proc_bounds.x * 0.5
	var half_z: float = proc_bounds.y * 0.5
	var chunks_x: int = ceili(proc_bounds.x / CHUNK_SIZE)
	var chunks_z: int = ceili(proc_bounds.y / CHUNK_SIZE)

	# Playable area ≈ circle; estimate fraction of each chunk that is inside border
	# to distribute budget proportionally. We sample the chunk center.
	var chunk_data: Array[Array] = []  # each entry: [world_x_min, world_z_min]
	for cx in range(chunks_x):
		for cz in range(chunks_z):
			var wx: float = -half_x + cx * CHUNK_SIZE
			var wz: float = -half_z + cz * CHUNK_SIZE
			var cx_center: Vector3 = Vector3(wx + CHUNK_SIZE * 0.5, 0.0, wz + CHUNK_SIZE * 0.5)
			# Only create MMI for chunks whose CENTER is inside the border.
			# Chunks on the edge will partially overlap but that's acceptable.
			if _is_inside_border(cx_center):
				chunk_data.append([wx, wz])

	if chunk_data.is_empty():
		return

	# Distribute budget evenly across valid chunks
	var instances_per_chunk: int = maxi(1, total_budget / chunk_data.size())

	# ── 5. Build one MultiMeshInstance3D per chunk ────────────────────────────
	var container := Node3D.new()
	container.name = "GrassCarpet"
	add_child(container)

	# Save RNG state so grass does not disturb the deterministic sequence of
	# later passes (enemies, etc.) — we restore it after.
	var rng_state: int = _rng.state

	for chunk_entry in chunk_data:
		var wx_min: float = chunk_entry[0]
		var wz_min: float = chunk_entry[1]

		# One transform bucket per mesh variant — each instance is randomly assigned
		# a variant so every chunk mixes all grass types (one MMI per variant below).
		var buckets: Array = []
		for _m in blade_meshes:
			buckets.append([])

		for _i in range(instances_per_chunk):
			var x: float = _rng.randf_range(wx_min, wx_min + CHUNK_SIZE)
			var z: float = _rng.randf_range(wz_min, wz_min + CHUNK_SIZE)
			var sample: Vector3 = Vector3(x, 0.0, z)
			if not _is_inside_border(sample):
				continue
			# Fix 1: skip grass inside the stream channel (grows ON TOP of water otherwise).
			# Guard: only test when polylines exist (no cost when no streams).
			if not _stream_polylines.is_empty():
				var sd: Array = _dist_sq_to_streams(x, z)
				if sd[0] < STREAM_HALF_WIDTH * STREAM_HALF_WIDTH:
					# Consume the same _rng draws that would have happened if not skipped,
					# so the RNG sequence after this blade is unchanged.
					_rng.randf()   # rot_y
					_rng.randf_range(-0.17, 0.17)  # tilt
					_rng.randf_range(1.1, 1.7)     # s
					_rng.randi()   # variant
					continue
			# Igual que el canal del arroyo: nada de pasto dentro de la antesala ni de
			# su trinchera. La alfombra siembra por ruido sobre todo el mapa sin mirar
			# los POI, así que los matojos brotaban DENTRO de la sala y clavados en los
			# muros. Se consumen los mismos sorteos que si la hoja se hubiera colocado.
			if _inside_entrance_footprint(x, z):
				_rng.randf()                   # rot_y
				_rng.randf_range(-0.17, 0.17)  # tilt
				_rng.randf_range(1.1, 1.7)     # s
				_rng.randi()                   # variant
				continue
			var y: float = get_terrain_height(x, z)
			# Random Y rotation + slight scale variation (0.8–1.2)
			var rot_y: float = _rng.randf() * TAU
			# Slight forward tilt (−10°..+10°) for organic look
			var tilt: float = _rng.randf_range(-0.17, 0.17)  # ~±10°
			var basis: Basis = Basis.from_euler(Vector3(tilt, rot_y, 0.0))
			var s: float = _rng.randf_range(1.1, 1.7)
			basis = basis.scaled(Vector3(s, s, s))
			var variant: int = _rng.randi() % blade_meshes.size()
			buckets[variant].append(Transform3D(basis, Vector3(x, y, z)))

		# Emit one MultiMeshInstance3D per non-empty variant bucket. Total instance
		# count across buckets == instances_per_chunk, so the perf budget is unchanged;
		# only the draw-call count grows (× variant count), still within the red-line.
		for variant in range(blade_meshes.size()):
			var transforms: Array = buckets[variant]
			if transforms.is_empty():
				continue

			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = blade_meshes[variant]
			mm.instance_count = transforms.size()
			for i in range(transforms.size()):
				mm.set_instance_transform(i, transforms[i])

			var mmi := MultiMeshInstance3D.new()
			mmi.name = "GrassCarpet_chunk_%d_%d_v%d" % [int(wx_min + half_x), int(wz_min + half_z), variant]
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Cull grass beyond grass_cull_distance — fade SELF so the transition
			# is smooth and doesn't pop. This is the primary perf protection.
			mmi.visibility_range_end = grass_cull_distance
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			container.add_child(mmi)

	# Restore RNG so subsequent passes stay deterministic
	_rng.state = rng_state

	# Summary log (useful in proc_lab to verify instance counts)
	var total_placed: int = 0
	for child in container.get_children():
		var mmi2: MultiMeshInstance3D = child as MultiMeshInstance3D
		if mmi2 != null:
			total_placed += mmi2.multimesh.instance_count
	print("[GrassCarpet] %d chunks × ~%d = %d blades placed (budget=%d, scale=%.2f)" % [
		container.get_child_count(), instances_per_chunk, total_placed, total_budget, _scale])


## Ground-cover gltf mixed into the carpet for variety. All must be ALREADY
## imported (have a .import sibling); a path that fails to load is skipped, so
## adding a not-yet-imported entry degrades gracefully to the rest.
## env_grass_small = short tufts. Add biome-COHERENT variants here (dim cavern-
## prairie: pale grasses, moss, ferns — NOT aquatic/lily plants). Each new entry
## must pass the coherence intake (_coherence_target_sheet.md) before being added.
## NOTE: env_clover was tried here but read as aquatic lily-pads at carpet density
## in a dry cavern — removed as a coherence break.
## PURGA M3 (2026-08-07): la alfombra entera —~193 000 briznas, el elemento MÁS
## visible de la pradera— salía de env_grass_small_01.gltf, un asset CC0. Pasa a las
## briznas del grass_pack, que son M3 (vertex color FLOAT vía motor-blender/recetas/
## biome_vcol, ref foliage_painterly: base oscura y punta lima).
## Dos variantes en vez de una: el MultiMesh reparte las instancias entre las mallas
## de la lista, así que la alfombra deja de ser un solo tufo clonado.
## OJO al cambiar esto: blade_height se recalibra solo desde el AABB de la PRIMERA
## malla, y el shader usa cull_disabled porque son tufos cruzados.
## Carpet shader. Two jobs beyond the wind sway it always did:
##
## 1. USE THE BAKED VERTEX COLOUR. Until 2026-08-08 the fragment stage was a flat
##    `ALBEDO = albedo.rgb` with a hardcoded olive (0.34, 0.38, 0.22) left over from
##    the dim-cavern canon that the 2026-07-27 prairie decision replaced. Every one
##    of the ~193 000 blades rendered that single colour, and because the carpet
##    calls surface_set_material() the grass_pack meshes' own painterly gradient
##    (dark base -> lime tip, baked by the M3 motor) was overwritten and lost.
##
## 2. BREAK THE GROUND INTO PATCHES. prairie_ecology/_synthesis.md, from Joan's
##    reference photos: "el suelo tiene manchones, no un tono... convive verde
##    azulado húmedo con verde amarillento seco". A two-octave value noise sampled
##    in WORLD space (so neighbouring blades agree and blotches survive chunk
##    boundaries) blends between a lush and a dry tint. Frequencies chosen for
##    ~83 m broad blotches with ~22 m break-up inside them.
##
## The noise is a proxy, not the real humidity field — _humidity_at() exists on the
## CPU but is not reachable from a shader without per-instance custom data. Broad
## blotches are what the reference asks for; exact stream correlation is not.
const GRASS_SHADER_CODE: String = """
shader_type spatial;
// cull_disabled is INTENTIONAL: the grass_pack tufts are crossed-quad meshes that
// must be readable from both sides. cull_back would make tufts invisible from
// behind (half the viewing angles). The ~2x fragment cost is accepted and stays
// within the <=13k-blade rendered red-line enforced by visibility_range_end.
render_mode cull_disabled, shadows_disabled;

uniform vec3 tint_lush : source_color = vec3(0.30, 0.45, 0.11);
uniform vec3 tint_dry : source_color = vec3(0.52, 0.48, 0.16);
uniform float patch_freq_broad : hint_range(0.001, 0.2) = 0.012;
uniform float patch_freq_fine : hint_range(0.001, 0.2) = 0.045;
// Mean vertex-colour luma of THIS mesh, set from GDScript. Dividing by it turns the
// baked gradient into a multiplier centred on 1.0; without it the dark-based
// gradient (mean luma 0.26) would crush the whole carpet toward black.
uniform float vcol_mean : hint_range(0.01, 1.0) = 0.30;
uniform float vcol_strength : hint_range(0.0, 1.0) = 0.8;
uniform float sway_amplitude : hint_range(0.0, 0.1) = 0.028;
uniform float sway_speed : hint_range(0.0, 5.0) = 1.4;
// Real measured height of THIS variant's AABB (metres), set from GDScript so the
// height bias below reaches 1.0 exactly at the tip of this mesh and not sooner.
uniform float blade_height : hint_range(0.01, 2.0) = 0.6;

varying float v_patch;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	// World-space position of this vertex (model -> world)
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Phase based on world XZ so each blade sways independently
	float phase = world_pos.x * 1.7 + world_pos.z * 2.3;
	// Bias: tip of the blade sways fully; base (Y~0) stays planted.
	float height_bias = clamp(VERTEX.y / blade_height, 0.0, 1.0);
	float sway = sin(TIME * sway_speed + phase) * sway_amplitude * height_bias;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.4;
	v_patch = clamp(
		vnoise(world_pos.xz * patch_freq_broad) * 0.65
		+ vnoise(world_pos.xz * patch_freq_fine) * 0.35, 0.0, 1.0);
}

void fragment() {
	vec3 ground = mix(tint_lush, tint_dry, v_patch);
	vec3 gradient = COLOR.rgb / max(vcol_mean, 0.01);
	ALBEDO = ground * mix(vec3(1.0), gradient, vcol_strength);
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
}
"""


## Mean luma of a mesh's baked vertex colours, or a neutral 0.30 when it carries
## none. Feeds the carpet shader's `vcol_mean` so the gradient modulates brightness
## around 1.0 instead of darkening (or, on an unpainted white mesh, blowing out).
func _mean_vertex_luma(mesh: Mesh) -> float:
	var total: float = 0.0
	var count: int = 0
	for si in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(si)
		if arrays.size() <= Mesh.ARRAY_COLOR:
			continue
		var colors: Variant = arrays[Mesh.ARRAY_COLOR]
		if colors == null:
			continue
		for c in (colors as PackedColorArray):
			total += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			count += 1
	if count == 0:
		return 0.30
	return maxf(total / float(count), 0.01)


const GRASS_MESH_PATHS: Array[String] = [
	"res://assets/art/piso1_pradera/vegetation/grass/env_grass_lawn_dense_01.glb",
	"res://assets/art/piso1_pradera/vegetation/grass/env_grass_wispy_seedhead_01.glb",
]


## Loads every mesh in GRASS_MESH_PATHS (skipping any that fail). Returns a
## DUPLICATED Mesh per entry so the carpet's material override does not mutate
## the shared imported resource that scatter pools also use (e.g. clover).
func _extract_grass_meshes() -> Array[Mesh]:
	var meshes: Array[Mesh] = []
	for path in GRASS_MESH_PATHS:
		var m: Mesh = _extract_mesh_from_gltf(path)
		if m != null:
			meshes.append(m.duplicate(true))
	return meshes


## Extracts the first MeshInstance3D's Mesh from an imported gltf (recursive, so
## nested/skinned meshes are found too). Returns null if it can't be loaded.
func _extract_mesh_from_gltf(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = load(path)
	if packed == null:
		return null
	var root: Node = packed.instantiate()
	if root == null:
		return null
	var mesh_inst: MeshInstance3D = root as MeshInstance3D
	if mesh_inst == null:
		var found: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
		if not found.is_empty():
			mesh_inst = found[0] as MeshInstance3D
	var result: Mesh = null
	if mesh_inst != null and mesh_inst.mesh != null:
		result = mesh_inst.mesh
	root.queue_free()
	return result


## Fallback: two crossed quad planes forming a simple blade tuft.
## Used when the gltf mesh cannot be extracted at runtime.
## Each blade is ~0.4m wide × 0.6m tall; crossing gives volume from all angles.
func _make_fallback_blade_mesh() -> Mesh:
	var arr_mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Two quads rotated 90° around Y — each 0.4w × 0.6h
	for rot_deg in [0.0, 90.0]:
		var r: float = deg_to_rad(rot_deg)
		var rx: float = cos(r) * 0.2
		var rz: float = sin(r) * 0.2
		# quad: bottom-left, bottom-right, top-right, top-left (two tris)
		var v0 := Vector3(-rx, 0.0, -rz)
		var v1 := Vector3( rx, 0.0,  rz)
		var v2 := Vector3( rx, 0.6,  rz)
		var v3 := Vector3(-rx, 0.6, -rz)
		st.set_uv(Vector2(0, 1)); st.add_vertex(v0)
		st.set_uv(Vector2(1, 1)); st.add_vertex(v1)
		st.set_uv(Vector2(1, 0)); st.add_vertex(v2)
		st.set_uv(Vector2(0, 1)); st.add_vertex(v0)
		st.set_uv(Vector2(1, 0)); st.add_vertex(v2)
		st.set_uv(Vector2(0, 0)); st.add_vertex(v3)
	st.generate_normals()
	return st.commit()


func _generate_vegetation(pois: Array) -> void:
	var container := Node3D.new()
	container.name = "VegetationScatter"
	add_child(container)

	# ── 1. Biome clusters anclados a POIs (placement curado) ──────────────────
	# Cada POI temático se viste con su bioma: el estanque con árboles al borde,
	# la arena del boss con un acantilado rocoso, el árbol gigante con bosque denso.
	# Crea "lugares" con intención en vez de scatter uniforme.
	for poi in pois:
		var p: POISystem.POI = poi as POISystem.POI
		var c: Vector3 = p.position
		var r: float = p.size.x * 0.5
		# Rangos de escala AMPLIOS (con sesgo de edad en _age_scale): conviven
		# árboles recién crecidos, medianos y patriarcas añosos. Da profundidad.
		# El "halo" de transición deshilacha cada cluster hacia el campo (conexión).
		# Escala de árboles calibrada a proporción real: nativo birch 5.45m /
		# common 7.26m / maple 6.64m. Rango 0.8-1.7 → mayoría 3-5x el player (1.8m),
		# con jóvenes ~2.5x y patriarcas añosos ~6x (el sesgo de _age_scale reparte).
		match p.type:
			"pond":
				# Estanque: anillo de árboles + flores/juncos pegados al agua
				_scatter_cluster(POOL_TREES, 16, c, r + 2.0, r + 12.0, 0.85, 1.6, container, "trunk")
				_scatter_cluster(POOL_GROUND, 24, c, r - 1.0, r + 6.0, 0.7, 1.6, container)
				_scatter_cluster(POOL_BUSHES, 8, c, r + 1.0, r + 8.0, 0.6, 1.6, container)
				_scatter_cluster(POOL_TREES, 12, c, r + 12.0, r + 32.0, 0.7, 1.15, container, "trunk")  # halo
			"boss":
				# Acantilado: cúmulo de rocas grandes rodeando la arena
				_scatter_cluster(POOL_ROCKS, 28, c, r + 2.0, r + 18.0, 0.7, 2.9, container, "rock")
				_scatter_cluster(POOL_ROCKS, 16, c, r + 18.0, r + 40.0, 0.4, 1.4, container, "rock")  # halo
			"giant_tree":
				# Bosque denso alrededor del árbol gigante + halo que se deshilacha
				_scatter_cluster(POOL_TREES, 30, c, r * 0.4, r + 16.0, 0.85, 1.7, container, "trunk")
				_scatter_cluster(POOL_BUSHES, 12, c, r * 0.4, r + 14.0, 0.6, 1.7, container)
				_scatter_cluster(POOL_TREES, 22, c, r + 16.0, r + 48.0, 0.7, 1.2, container, "trunk")  # halo
			"entrance":
				# Grove de bienvenida: pocos árboles enmarcando, claro abierto al centro
				_scatter_cluster(POOL_TREES, 10, c, r + 4.0, r + 18.0, 0.85, 1.6, container, "trunk")
				_scatter_cluster(POOL_GROUND, 16, c, r, r + 12.0, 0.7, 1.7, container)
				_scatter_cluster(POOL_TREES, 12, c, r + 18.0, r + 38.0, 0.7, 1.15, container, "trunk")  # halo
			"ruins":
				# Escombros: rocas dispersas + arbustos invasores
				_scatter_cluster(POOL_ROCKS, 14, c, r * 0.5, r + 8.0, 0.6, 2.0, container, "rock")
				_scatter_cluster(POOL_BUSHES, 10, c, r * 0.5, r + 6.0, 0.6, 1.5, container)
			"camp":
				_scatter_cluster(POOL_BUSHES, 8, c, r + 1.0, r + 8.0, 0.6, 1.4, container)
			"altar", "well":
				_scatter_cluster(POOL_GROUND, 12, c, r, r + 6.0, 0.7, 1.6, container)

	# ── 2. Tejido conectivo entre clusters (cose los mini-biomas) ─────────────
	# Subido respecto al ralo anterior: llena los huecos muertos entre lugares
	# para que el mapa se lea continuo, no como islas sueltas. Escala amplia.
	# Counts are per-area, not absolute. TREE_COUNT/ROCK_COUNT/TALL_GRASS_COUNT were
	# calibrated for the 600 m map and stayed flat when proc_bounds grew to 780 m
	# (2026-08-07), so the same instances spread over 1.69x the ground and the whole
	# scatter came out ~41% thinner than it had been tuned to be. Exactly the cost
	# the grass carpet had already been fixed for in that same commit; these three
	# were missed. _area_count() ties them to the map the way the carpet is tied.
	# Trees come in FOREST PATCHES (_forest_at), with only a few lone ones in the open prairie —
	# the old uniform 70% spread is what made the floor read as evenly peppered, not as clearings
	# and woods (p1_generacion.md §3.5).
	_scatter_forest_patches(pois, container)
	_scatter_pool(POOL_TREES, _area_count(TREE_COUNT * 0.15), pois, 18.0, 0.8, 1.6, container, "trunk")
	_scatter_pool(POOL_ROCKS, _area_count(ROCK_COUNT * 0.45), pois, 12.0, 0.5, 2.0, container, "rock")
	_scatter_pool(POOL_BUSHES, _area_count(ROCK_COUNT * 0.4), pois, 9.0, 0.6, 1.6, container)
	# Ground flora goes down as single-species MASSES, not as independent points.
	# See _scatter_clumps() for why the old _scatter_pool call could not produce the
	# blotches the reference photos are made of.
	_scatter_clumps(POOL_GROUND, _area_count(GROUND_CLUMP_COUNT), pois, 7.0,
		GROUND_CLUMP_RADIUS, 5, 11, 0.7, 1.6, container)

	# ── 3. Dead trees — separate pass so laetiporus can attach at base ────────
	# FIX #2: ~5-8% of total tree count as dead snags. 40% chance each gets
	# a laetiporus bracket fungus at its trunk base (ecologically correct substrate).
	# Dead trees are excluded from POOL_TREES — this pass is their only source.
	var dead_count: int = max(3, int(TREE_COUNT * 0.06))
	_scatter_dead_trees(dead_count, pois, container)

	# ── 4. Understory mushrooms — fungi in the SHADE at tree bases (coherent). ──
	# Replaces the old uniform open-field mushroom scatter. Wrapped in RNG save/restore
	# so adding this pass does NOT shift later passes (enemy placement) for a seed.
	var rng_state_um: int = _rng.state
	_scatter_understory_mushrooms(container)
	_rng.state = rng_state_um

	# ── 5. Round-A #2: Rock emphasis near outcrop zones. ─────────────────────
	# Outcrop cells are geologically convincing with extra surface rocks. Wrapped in
	# RNG save/restore — MUST NOT shift the enemy placement sequence.
	var rng_state_oc: int = _rng.state
	_scatter_outcrop_rocks(pois, container)
	_rng.state = rng_state_oc

	# ── 6. Micro-biome belts (riparian / oasis / dry scrub) — own species sets, see
	# MICRO_BIOME_AFFINITY. RNG save/restore keeps enemy placement stable.
	var rng_state_mb: int = _rng.state
	_scatter_biome_belts(pois, container)
	_rng.state = rng_state_mb

## Extra planting that gives each micro-biome its own character. Species come from the same pools
## (so only existing assets), chosen through _pick_flora_for_point() which applies the biome table.
##   riparian: denser shrubs + riverside broadleaf trees along every live river
##   oasis:    a lush ring - big old trees, flowering shrubs, flower masses
##   dry:      sparse hardy trees + scrub + dry grass, smaller scale
func _scatter_biome_belts(pois: Array, parent: Node3D) -> void:
	# Riparian
	for si in range(_stream_polylines.size()):
		if si == DRY_STREAM_INDEX:
			continue
		var poly: Array = _stream_polylines[si]
		for pi in range(poly.size() - 1):
			var a2: Vector2 = poly[pi] as Vector2
			var b2: Vector2 = poly[pi + 1] as Vector2
			var seg: float = a2.distance_to(b2)
			if seg < 0.01:
				continue
			var perp := Vector2(-(b2 - a2).y, (b2 - a2).x) / seg
			for _k in range(int(seg / 5.0)):
				var t: float = _rng.randf()
				var lat: float = (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(STREAM_HALF_WIDTH + 1.2, 20.0)
				var c: Vector2 = a2.lerp(b2, t) + perp * lat
				var pos := Vector3(c.x, 0.0, c.y)
				if not _is_open_ground(pos, pois, 4.0):
					continue
				pos.y = get_terrain_height(pos.x, pos.z)
				# Wet flora on the banks (round 2): lush grass / flower masses hugging the water.
				if _rng.randf() < 0.55:
					var wf: PackedScene = _pick_flora_for_point(POOL_GROUND, pos.x, pos.z, pois)
					if wf != null:
						for _m in range(_rng.randi_range(4, 8)):
							var wp := pos + Vector3(_rng.randf_range(-1.6, 1.6), 0.0, _rng.randf_range(-1.6, 1.6))
							if _in_water_zone(wp.x, wp.z, 0.6):
								continue
							wp.y = get_terrain_height(wp.x, wp.z)
							_place_instance([wf], wp, 0.9, 1.9, parent)
				if _rng.randf() < 0.68:
					var sh: PackedScene = _pick_flora_for_point(POOL_BUSHES, pos.x, pos.z, pois)
					if sh != null:
						_place_instance([sh], pos, 0.7, 1.7, parent)
				else:
					var tr: PackedScene = _pick_flora_for_point(POOL_TREES, pos.x, pos.z, pois)
					if tr != null:
						_place_instance([tr], pos, 0.9, 1.5, parent, "trunk")
	# Oasis
	if _p1.get("oasis") != null:
		var o: Vector2 = _p1["oasis"]
		for _k in range(110):
			var ang: float = _rng.randf() * TAU
			var rr: float = _rng.randf_range(8.0, MICRO_OASIS_R - 4.0)
			var pos := Vector3(o.x + cos(ang) * rr, 0.0, o.y + sin(ang) * rr)
			if not _is_open_ground(pos, pois, 4.0):
				continue
			pos.y = get_terrain_height(pos.x, pos.z)
			var roll: float = _rng.randf()
			if rr < 17.0 and roll < 0.68:
				roll = 0.9   # keep the shoreline open: flowers/grass only, trees stand back
			if roll < 0.38:
				var tr2: PackedScene = _pick_flora_for_point(POOL_TREES, pos.x, pos.z, pois)
				if tr2 != null:
					_place_instance([tr2], pos, 1.0, 1.9, parent, "trunk")
			elif roll < 0.68:
				var sh2: PackedScene = _pick_flora_for_point(POOL_BUSHES, pos.x, pos.z, pois)
				if sh2 != null:
					_place_instance([sh2], pos, 0.8, 1.8, parent)
			else:
				var fl: PackedScene = _pick_flora_for_point(POOL_GROUND, pos.x, pos.z, pois)
				if fl != null:
					for _m in range(_rng.randi_range(4, 8)):
						var fp := pos + Vector3(_rng.randf_range(-2.5, 2.5), 0.0, _rng.randf_range(-2.5, 2.5))
						if _in_water_zone(fp.x, fp.z):
							continue
						fp.y = get_terrain_height(fp.x, fp.z)
						_place_instance([fl], fp, 0.8, 1.6, parent)
	# Dry prairie: sparse hardy trees + scrub
	var dry_placed: int = 0
	var dry_cap: int = _area_count(110.0)
	for _t in range(dry_cap * 8):
		if dry_placed >= dry_cap:
			break
		var pos: Vector3 = _random_open_pos(pois, 10.0)
		if pos == Vector3.INF or _micro_biome_at(pos.x, pos.z) != "dry":
			continue
		pos.y = get_terrain_height(pos.x, pos.z)
		var roll2: float = _rng.randf()
		if roll2 < 0.3:
			var tr3: PackedScene = _pick_flora_for_point(POOL_TREES, pos.x, pos.z, pois)
			if tr3 != null:
				_place_instance([tr3], pos, 0.7, 1.2, parent, "trunk")
		elif roll2 < 0.7:
			var sh3: PackedScene = _pick_flora_for_point(POOL_BUSHES, pos.x, pos.z, pois)
			if sh3 != null:
				_place_instance([sh3], pos, 0.6, 1.3, parent)
		else:
			var gr: PackedScene = _pick_flora_for_point(POOL_GROUND, pos.x, pos.z, pois)
			if gr != null:
				_place_instance([gr], pos, 0.8, 1.5, parent)
		dry_placed += 1


# ── Far tree LOD (2026-11-28, round 2) ──────────────────────────────────────────────────────
## Placed trees recorded by _register_far_tree(): [pos: Vector3, scene: PackedScene, scale: float].
## The far version is a billboard BAKED FROM THE REAL TREE MESH (P1TreeImpostor), one texture per
## species, so distance shows the same tree reduced - not a different blob.
var _far_trees: Array = []
var far_trees_done: bool = false
signal far_trees_ready


func _register_far_tree(scene: PackedScene, inst: Node3D, pos: Vector3, s: float) -> void:
	if _node_height(inst) * s < 1.5:
		return
	_far_trees.append([pos, scene, s])


## Async: bakes one impostor per species (3 frames each), then builds one billboard MultiMesh per
## species. Does nothing without a renderer (headless tests), where _far_trees still holds the data.
func _build_far_trees() -> void:
	if _far_trees.is_empty() or DisplayServer.get_name() == "headless":
		far_trees_done = true
		return
	var by_scene: Dictionary = {}
	for e in _far_trees:
		var sc: PackedScene = e[1]
		if not by_scene.has(sc.resource_path):
			by_scene[sc.resource_path] = []
		by_scene[sc.resource_path].append(e)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var vrng := RandomNumberGenerator.new()   # own RNG: must not shift the level's stream
	vrng.seed = world_seed + 4242
	var holder := Node3D.new()
	holder.name = "FarTrees"
	add_child(holder)
	var made: int = 0
	var keys: Array = by_scene.keys()
	var first_scenes: Array = []
	for key in keys:
		first_scenes.append((by_scene[key] as Array)[0][1])
	var bakes: Array = await P1TreeImpostor.bake_many(self, first_scenes)   # all species, same frames
	for ki in range(keys.size()):
		var key = keys[ki]
		var list: Array = by_scene[key]
		var baked: Dictionary = bakes[ki]
		if baked.is_empty() or not is_instance_valid(holder):
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = list.size()
		var size: float = baked["size"]
		var yoff: float = baked["yoff"]
		for i in range(list.size()):
			var e: Array = list[i]
			var pos: Vector3 = e[0]
			var s: float = e[2]
			var basis := Basis.IDENTITY.scaled(Vector3(size * s, size * s, size * s))
			mm.set_instance_transform(i, Transform3D(basis, pos + Vector3(0.0, yoff * s, 0.0)))
			var v: float = vrng.randf_range(0.9, 1.08)
			mm.set_instance_color(i, Color(v, v, v, 1.0))
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scenes/levels/p1_far_tree.gdshader") as Shader
		mat.set_shader_parameter("tex", baked["tex"])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Far_" + String(key).get_file().get_basename()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mmi)
		made += list.size()
	print("[FarTrees] %d impostors (%d species baked from the real meshes)" % [made, holder.get_child_count()])
	far_trees_done = true
	far_trees_ready.emit()


## Trees and undergrowth only where _forest_at() says forest; sampled uniformly by AREA so the
## outer woods are as dense as the inner ones. Count is for the 600 m reference map.
const FOREST_TREE_COUNT: float = 250.0
func _scatter_forest_patches(pois: Array, parent: Node3D) -> void:
	var want: int = _area_count(FOREST_TREE_COUNT)
	var placed: int = 0
	for _t in range(want * 60):
		if placed >= want:
			break
		var a: float = _rng.randf() * TAU
		var r: float = (_border_radius_base - 20.0 * _scale) * sqrt(_rng.randf())
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if not _forest_at(pos.x, pos.z) or not _is_open_ground(pos, pois, 12.0):
			continue
		pos.y = get_terrain_height(pos.x, pos.z)
		var tree: PackedScene = _pick_flora_for_point(POOL_TREES, pos.x, pos.z, pois)
		if tree != null:
			_place_instance([tree], pos, 0.8, 1.6, parent, "trunk")
		placed += 1
		if placed % 3 == 0:   # undergrowth under every third tree
			var bp: Vector3 = pos + Vector3(_rng.randf_range(-3.0, 3.0), 0.0, _rng.randf_range(-3.0, 3.0))
			if _is_open_ground(bp, pois, 12.0):
				bp.y = get_terrain_height(bp.x, bp.z)
				_place_instance(POOL_BUSHES, bp, 0.6, 1.6, parent)


## Esparce instancias en un anillo (inner_r..outer_r) alrededor de `center`.
## Es el placement temático: rodea un POI con su bioma característico.
## collider_kind: "" = none, "trunk" = CapsuleShape3D for trees, "rock" = BoxShape3D for rocks.
func _scatter_cluster(
	pool: Array, count: int, center: Vector3,
	inner_r: float, outer_r: float, scale_min: float, scale_max: float, parent: Node3D,
	collider_kind: String = ""
) -> void:
	if pool.is_empty():
		return
	for i in range(count):
		var angle: float = _rng.randf() * TAU
		var dist: float = _rng.randf_range(inner_r, outer_r)
		var pos: Vector3 = center + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		if not _is_inside_border(pos):
			continue
		# La antesala es una sala con un corredor pegado; el descarte por radio del
		# POI no la describe, así que el halo de árboles del cluster "entrance" —que
		# cae entre r+18 y r+38 del centro, justo sobre la trinchera— plantaba troncos
		# ADENTRO del corredor, tapando la puerta desde el camino (visto al pasar el
		# mapa a 780 m, 2026-08-07). Mismo tratamiento que ya reciben el pasto y
		# _random_open_pos. El `continue` no desincroniza nada: es exactamente lo que
		# hace la guarda de borde de arriba.
		if _inside_entrance_footprint(pos.x, pos.z) or _in_water_zone(pos.x, pos.z):
			continue
		pos.y = get_terrain_height(pos.x, pos.z)
		_place_instance(pool, pos, scale_min, scale_max, parent, collider_kind)

## Scatter uniforme por el mapa abierto, evitando POIs (tejido conectivo).
## Task 2 (2026-07-20): candidate scene now comes from _pick_flora_for_point()
## instead of a flat `_rng.randi() % pool.size()` — the connective tissue reacts to
## humidity (near water) and shade (near trees) instead of picking blind. Passing a
## single-scene "pool" of size 1 into _place_instance reuses its existing
## trunk-position-recording / collider logic unchanged.
## collider_kind: "" = none, "trunk" = CapsuleShape3D for trees, "rock" = BoxShape3D for rocks.
## Scales a count calibrated for the 600 m reference map to the current map area.
## _scale is a LINEAR ratio (proc_bounds.x / MAP_SIZE.x), so density per square
## metre only stays constant if it is squared — the same relation the grass carpet
## budget already uses.
func _area_count(base: float) -> int:
	return int(base * _scale * _scale)


## Places single-species MASSES instead of independent points.
##
## prairie_ecology/_synthesis.md, from Joan's reference photos: "la flor viene en
## masas, no en unidades. En la referencia densa no se distingue una flor: se ven
## manchas de color de metros de ancho. Hoy el juego pone flores sueltas separadas
## — se leen como objetos, no como pradera."
##
## _scatter_pool cannot express that, and not by tuning: it draws every point
## independently and re-rolls the species at each one, so raising its count just
## produces finer salt-and-pepper. A mass is one species repeated over a few metres,
## which means the species has to be chosen ONCE per clump — that is the whole
## difference, and it is structural.
##
## The niche query still runs, just at the seed point: a clump lands where its
## species fits, then fills with itself.
func _scatter_clumps(
	pool: Array, clump_count: int, pois: Array, min_poi_dist: float,
	radius: float, per_clump_min: int, per_clump_max: int,
	scale_min: float, scale_max: float, parent: Node3D
) -> void:
	if pool.is_empty():
		return
	for _c in range(clump_count):
		var seed_pos: Vector3 = _random_open_pos(pois, min_poi_dist)
		if seed_pos == Vector3.INF:
			continue
		var species: PackedScene = _pick_flora_for_point(pool, seed_pos.x, seed_pos.z, pois)
		if species == null:
			continue
		var members: int = _rng.randi_range(per_clump_min, per_clump_max)
		for _i in range(members):
			var ang: float = _rng.randf() * TAU
			# sqrt() keeps the sample area-uniform. Without it the draw concentrates
			# at the centre and the clump reads as a dot with a halo, not a patch.
			var dist: float = sqrt(_rng.randf()) * radius
			var p: Vector3 = seed_pos + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
			if not _is_inside_border(p) or _inside_entrance_footprint(p.x, p.z) or _in_water_zone(p.x, p.z):
				continue
			p.y = get_terrain_height(p.x, p.z)
			_place_instance([species], p, scale_min, scale_max, parent)


func _scatter_pool(
	pool: Array, count: int, pois: Array,
	min_poi_dist: float, scale_min: float, scale_max: float, parent: Node3D,
	collider_kind: String = ""
) -> void:
	if pool.is_empty():
		return
	for i in range(count):
		var pos: Vector3 = _random_open_pos(pois, min_poi_dist)
		if pos == Vector3.INF:
			continue
		pos.y = get_terrain_height(pos.x, pos.z)
		var chosen: PackedScene = _pick_flora_for_point(pool, pos.x, pos.z, pois)
		if chosen == null:
			continue
		_place_instance([chosen], pos, scale_min, scale_max, parent, collider_kind)

## FIX #2 — Scatter dead trees as open-field connective tissue, then attach
## laetiporus bracket fungus at the trunk base with 40% probability.
## This keeps the fungus on its correct substrate (dead wood) without ever
## placing it on bare ground. RNG calls are deterministic (same seed = same result).
func _scatter_dead_trees(count: int, pois: Array, parent: Node3D) -> void:
	# PURGA M3 (2026-08-07): sin escena de árbol muerto M3 no se coloca nada. Se sale
	# ANTES del loop a propósito: salir adentro consumiría draws de _random_open_pos y
	# correría el stream de RNG para todo lo que viene después, cambiando el mapa
	# entero por un asset ausente.
	# Copiadas a variables locales A PROPÓSITO. Llamar .instantiate() directamente
	# sobre una const que el analizador sabe null hace que GDScript intente resolver
	# el método builtin en tiempo de análisis y escupa 16 x `Parameter "method" is
	# null` — aunque la rama nunca se ejecute. Una var local corta el plegado.
	var dead_tree_scene: PackedScene = SCENE_DEAD_TREE
	var laetiporus_scene: PackedScene = SCENE_LAETIPORUS
	if dead_tree_scene == null:
		return
	for i in range(count):
		var pos: Vector3 = _random_open_pos(pois, 14.0)
		if pos == Vector3.INF:
			continue
		pos.y = get_terrain_height(pos.x, pos.z)

		# Instantiate dead tree
		var tree: Node3D = dead_tree_scene.instantiate() as Node3D
		if tree == null:
			continue
		var s: float = _age_scale(0.8, 1.5)
		var rot_y: float = _rng.randf() * TAU
		tree.transform = Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)), pos)
		tree.add_to_group("grounded")
		# D1: shadow-off + 120m visibility cull (dead trees = same tier as live trees)
		_scatter_apply_geo_flags(tree, 120.0)
		parent.add_child(tree)
		# Trunk collider — same shape as POOL_TREES instances (no extra _rng calls).
		var dt_body := StaticBody3D.new()
		dt_body.collision_layer = 1
		dt_body.collision_mask  = 0
		var dt_col := CollisionShape3D.new()
		var dt_cap := CapsuleShape3D.new()
		dt_cap.radius = _trunk_radius_for(tree) * s
		dt_cap.height = maxf(2.5 * s, dt_cap.radius * 2.0 + 0.01)
		dt_col.shape = dt_cap
		dt_col.position = Vector3(0.0, 1.25 * s, 0.0)
		dt_body.add_child(dt_col)
		parent.add_child(dt_body)
		dt_body.global_position = pos

		# 40% chance: attach laetiporus at trunk base (local origin = base of tree)
		# El randf() se tira IGUAL aunque no haya escena: es el mismo motivo que la
		# guarda de arriba, no gastar el draw desincroniza todo lo que sigue.
		if _rng.randf() < 0.4:
			var fungus: Node3D = laetiporus_scene.instantiate() as Node3D if laetiporus_scene != null else null
			if fungus != null:
				# Place at world base of tree, slight random offset to side of trunk
				var fx: float = _rng.randf_range(-0.3, 0.3)
				var fz: float = _rng.randf_range(-0.3, 0.3)
				var fungus_scale: float = _rng.randf_range(0.5, 0.9)
				var fungus_rot: float = _rng.randf() * TAU
				fungus.transform = Transform3D(
					Basis(Vector3.UP, fungus_rot).scaled(Vector3(fungus_scale, fungus_scale, fungus_scale)),
					pos + Vector3(fx, 0.0, fz)
				)
				fungus.add_to_group("grounded")
				parent.add_child(fungus)

## Grows common mushrooms in the SHADE at the base of recorded trees. Fungi belong
## on shaded ground near trees — never the open field — so this replaces the old
## uniform mushroom scatter. ~35% of trees get a small clump of 1-3 mushrooms.
func _scatter_understory_mushrooms(parent: Node3D) -> void:
	# Var local, no la const: ver la nota en _scatter_dead_trees sobre el plegado.
	var mushroom_scene: PackedScene = SCENE_MUSHROOM_COMMON
	for tree_pos in _tree_positions:
		if _rng.randf() > 0.35:
			continue
		var clump: int = _rng.randi_range(1, 3)
		for _m in range(clump):
			var off := Vector3(_rng.randf_range(-1.2, 1.2), 0.0, _rng.randf_range(-1.2, 1.2))
			var mpos: Vector3 = tree_pos + off
			mpos.y = get_terrain_height(mpos.x, mpos.z)
			# PURGA M3 (2026-08-07): sin hongo M3 no se coloca, pero el bucle sigue
			# tirando sus draws (escala + rotación abajo) para no mover el stream.
			var inst: Node3D = mushroom_scene.instantiate() as Node3D if mushroom_scene != null else null
			var s: float = _rng.randf_range(0.5, 1.0)
			var rot_y: float = _rng.randf() * TAU
			if inst == null:
				continue
			inst.transform = Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)), mpos)
			inst.add_to_group("grounded")
			parent.add_child(inst)


## Round-A #2: Place extra rocks near heightmap outcrop zones for geological realism.
## Only candidates where _outcrop_noise > OUTCROP_THRESHOLD are accepted.
## Wrapped in rng save/restore at the call site (_generate_vegetation) so this pass
## is invisible to the enemy-placement RNG sequence.
## Count: ~30 extra rocks at scale=1.0; scales quadratically for proc_lab.
func _scatter_outcrop_rocks(pois: Array, parent: Node3D) -> void:
	if _outcrop_noise == null or POOL_ROCKS.is_empty():
		return
	const OUTCROP_THRESHOLD_R: float = 0.65  # slightly lower than geometry threshold → wider halo
	var flat_radius: float = FLAT_RADIUS_BASE * _scale
	var count: int = int(30.0 * _scale * _scale)
	# Count PLACEMENTS, not attempts — outcrop noise + spawn-bowl rejections used to
	# burn the whole budget so far fewer than `count` rocks actually landed. Bounded
	# attempt cap avoids spinning when noise rarely clears the threshold. (RNG-safe:
	# this whole pass is wrapped in _rng.state save/restore at the call site.)
	var placed: int = 0
	var attempts: int = 0
	var max_attempts: int = count * 6
	while placed < count and attempts < max_attempts:
		attempts += 1
		var pos: Vector3 = _random_open_pos(pois, 10.0)
		if pos == Vector3.INF:
			continue
		# Accept only if this position is actually on/near an outcrop ridge.
		var on: float = _outcrop_noise.get_noise_2d(pos.x, pos.z)
		on = (on + 1.0) * 0.5
		if on < OUTCROP_THRESHOLD_R:
			continue
		# Respect spawn bowl — no outcrops inside flat_radius.
		var dist_c: float = sqrt(pos.x * pos.x + pos.z * pos.z)
		if dist_c < flat_radius:
			continue
		pos.y = get_terrain_height(pos.x, pos.z)
		_place_instance(POOL_ROCKS, pos, 0.5, 1.8, parent, "rock")
		placed += 1

## D1 — Apply shadow-off + visibility range end to all MeshInstance3D descendants
## of a scatter instance.  Used for heavy scatter (trees, rocks, dead trees, giant
## tree) so they don't cast shadows and are culled beyond vis_range_end.
## Colliders are NOT touched — only geometry flags.
func _scatter_apply_geo_flags(root: Node3D, vis_range_end: float) -> void:
	var mi: MeshInstance3D = root as MeshInstance3D
	if mi != null:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = vis_range_end
		mi.visibility_range_end_margin = maxf(8.0, vis_range_end * 0.10)
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for child in root.get_children():
		var child_node: Node3D = child as Node3D
		if child_node != null:
			_scatter_apply_geo_flags(child_node, vis_range_end)


## Instancia un PackedScene random del pool con rotación Y + escala por edad.
## collider_kind: "" = no collider (bushes/grass/ground cover)
##   "trunk" → CapsuleShape3D (radius 0.35*s, height 2.5*s) blocking the trunk only.
##   "rock"  → BoxShape3D (1.0*s cube) centered 0.5*s above base.
## CRITICAL: no _rng calls inside collider creation — scale s is already computed,
## so deterministic RNG sequence for later passes is fully preserved.
func _place_instance(
	pool: Array, pos: Vector3, scale_min: float, scale_max: float, parent: Node3D,
	collider_kind: String = ""
) -> void:
	# Last line of defence for trees: no trunk within the river's bank band (carved half-width + 4.5 m,
	# i.e. past the gravel wedge) or in the oasis basin, whichever spawner asked.
	if collider_kind == "trunk" and _in_water_zone(pos.x, pos.z, 4.5):
		return
	var scene: PackedScene = pool[_rng.randi() % pool.size()]
	var inst: Node3D = scene.instantiate() as Node3D
	if inst == null:
		return
	var s: float = _age_scale(scale_min, scale_max)
	# For species registered in FLORA_TARGET_HEIGHT the age roll above stops being a
	# raw multiplier on the native mesh and becomes plant-to-plant variation around
	# a target READ height (see that dict for why). Unregistered pools — trees,
	# rocks, bushes — are untouched: their ranges are already calibrated against
	# measured native sizes. No extra _rng draws either way, so the deterministic
	# sequence that later passes (enemies) depend on is unchanged.
	var target_h: float = FLORA_TARGET_HEIGHT.get(scene.resource_path, 0.0)
	if target_h > 0.0:
		var native_h: float = _node_height(inst)
		if native_h > 0.001:
			s *= target_h / native_h
	var rot_y: float = _rng.randf() * TAU
	inst.transform = Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)), pos)
	# Marca de intención: toda la vegetación (árboles, rocas, arbustos, flora de suelo)
	# DEBE apoyarse en el terreno. El detector de flotantes (GroundSnapUtility) sólo
	# considera nodos del grupo "grounded"; cristales y fauna aérea quedan excluidos.
	inst.add_to_group("grounded")
	# D1: shadow-off + visibility range for scatter (trees, rocks, bushes).
	# Trees/giant-tree → 120m; rocks → 80m; bushes/ground → 60m.
	var vis_r: float = 60.0
	if collider_kind == "trunk":
		vis_r = 140.0
	elif collider_kind == "rock":
		vis_r = 80.0
	_scatter_apply_geo_flags(inst, vis_r)
	parent.add_child(inst)
	# ── Cheap primitive collision for solid props ──────────────────────────────
	# StaticBody3D on Layer 1 (World), mask 0 (only player/enemies test against us).
	# All dimensions derived from already-computed `s` — zero extra _rng calls.
	if collider_kind != "":
		var body := StaticBody3D.new()
		body.collision_layer = 1   # World layer
		body.collision_mask  = 0   # passive — others query us, we don't query
		var col := CollisionShape3D.new()
		match collider_kind:
			"trunk":
				# Capsule covers the trunk only, not the canopy.
				# radius 0.35*s, total height 2.5*s, center at 1.25*s (half-height up).
				var cap := CapsuleShape3D.new()
				cap.radius = _trunk_radius_for(inst) * s
				# Godot needs height >= 2*radius or the capsule degenerates into a
				# sphere — which the widest buttressed trunks would otherwise hit.
				cap.height = maxf(2.5 * s, cap.radius * 2.0 + 0.01)
				col.shape = cap
				# CapsuleShape3D center is its geometric center; offset up so base = pos.
				col.position = Vector3(0.0, 1.25 * s, 0.0)
				# Record trunk base so understory mushrooms grow in tree shade (coherent
				# fungi placement) — consumed by _scatter_understory_mushrooms().
				_tree_positions.append(pos)
				_register_far_tree(scene, inst, pos, s)
			"rock":
				# Convex hull from the rock's OWN mesh — follows the real silhouette
				# (incl. tiered/stepped profiles) far better than an AABB box, while
				# staying a single cheap convex shape (no trimesh cost). The shape is
				# in mesh-local space, so apply the SAME rot_y + scale s as the visual
				# `inst` to keep collider and model aligned.
				var rock_mesh: Mesh = null
				var rfound: Array[Node] = inst.find_children("*", "MeshInstance3D", true, false)
				if not rfound.is_empty():
					rock_mesh = (rfound[0] as MeshInstance3D).mesh
				if rock_mesh != null:
					col.shape = rock_mesh.create_convex_shape()
					col.transform = Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(s, s, s)), Vector3.ZERO)
				else:
					# Fallback: box cube if the gltf has no extractable mesh.
					var box := BoxShape3D.new()
					box.size = Vector3(1.0 * s, 1.0 * s, 1.0 * s)
					col.shape = box
					col.position = Vector3(0.0, 0.5 * s, 0.0)
		body.add_child(col)
		# Add at world position (pos) with no extra transform — body is a sibling,
		# not a child of inst, so inst's scaled transform doesn't affect the collider.
		# add_child FIRST, then set global_position (global_position before the node is
		# in the tree is unreliable — would leave the collider at the container origin).
		parent.add_child(body)
		body.global_position = pos

# ── Radio del colisionador de tronco, medido del propio mesh ──────────────────
# El 0.35 fijo que había acá venía de los árboles CC0 de tronco fino. Medido contra
# el pack del motor (leyendo la geometría de corteza de cada .glb), el radio real
# entre el suelo y la rodilla va de 0.22 (joven) a 0.70 (ancho, con contrafuertes).
# Un único número para todos o te deja entrar al tronco o te frena en el aire, y el
# problema vuelve cada vez que el motor entrega un árbol nuevo. Se lee del mesh.
#
# Solo la banda tobillo-rodilla: más arriba la corteza incluye ramas bajas que salen
# hacia UN lado, y una cápsula es simétrica — usar ese radio pondría una pared
# invisible en los otros tres costados.
const TRUNK_PROBE_H := 0.7
const TRUNK_RADIUS_FALLBACK := 0.35

var _trunk_radius_cache: Dictionary = {}


## Radio de corteza a la altura del cuerpo, en unidades del mesh (sin escalar).
## Cacheado por escena: son ~5 tipos de árbol, se mide una vez cada uno.
func _trunk_radius_for(inst: Node3D) -> float:
	var key: String = inst.scene_file_path
	if key != "" and _trunk_radius_cache.has(key):
		return float(_trunk_radius_cache[key])

	var best := 0.0
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for si in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.mesh.surface_get_material(si)
			var mat_name := "" if mat == null else mat.resource_name.to_lower()
			# Las hojas no son algo con lo que uno choque: solo corteza.
			if not ("bark" in mat_name or "trunk" in mat_name):
				continue
			var arrays: Array = mi.mesh.surface_get_arrays(si)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				continue
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in verts:
				if v.y <= TRUNK_PROBE_H:
					best = maxf(best, Vector2(v.x, v.z).length())

	var measured := best > 0.0
	if not measured:
		best = TRUNK_RADIUS_FALLBACK
	if key != "":
		_trunk_radius_cache[key] = best
		# Una línea por TIPO de árbol, no por instancia. Sin esto, un fallback
		# silencioso al 0.35 se ve exactamente igual que antes del arreglo.
		if OS.is_debug_build():
			print("[trunk] %-42s r=%.3f %s" % [
				key.get_file(), best, "(medido)" if measured else "(FALLBACK — sin material de corteza)"])
	return best


# ── Loma de tierra sobre la antesala ──────────────────────────────────────────
# El mapa de alturas está excavado bajo toda la sala, y tiene que estarlo: con un
# vértice cada 6.25 m, cualquier transición del terreno cae DENTRO de una
# habitación de 16 m y la atraviesa en diagonal (el jugador chocaba con la ladera
# adentro del cuarto, 2026-08-01). Pero excavar así deja el cuarto al aire y se lee
# como un galpón apoyado en el pasto.
#
# La tierra sobre el techo pasa entonces a ser GEOMETRÍA. Una malla puede cortar en
# seco contra la fachada, que es exactamente lo único que la grilla no sabe hacer:
# reconstruye la superficie original sobre la sala y se detiene a filo en la boca,
# dejando el vano de piedra a la vista y el corredor abierto al cielo.
const MOUND_STEP: float = 1.5      # muestreo de la malla — 4x más fino que el terreno
const MOUND_SKIRT: float = 6.0     # solape con el terreno real, para que no se vea la junta
const MOUND_FLARE: float = 4.5     # ancho del talud a los costados del corredor
const ENTRANCE_THROAT_FRAC: float = 0.18  # tramo recto pegado a la fachada, en fracción del run
## Semiancho del hueco que se recorta en la loma para que la puerta sea puerta.
## 4.0 = los 3 m del vano + 1 m de margen a cada lado: sin margen, la celda del borde
## sigue tirando su esquina dentro del paso.
const MOUND_DOOR_HALF: float = 4.0


func _build_entrance_mound() -> void:
	if not _entrance_anchor_valid:
		return
	var mouth: Vector3 = _entrance_mouth()
	var notch_half: float = ENTRANCE_HALL_HALF_W + 1.0   # coincide con el ancho de la fachada
	var x0: float = _entrance_anchor.x - ENTRANCE_HALL_LEN * 0.5 - ENTRANCE_TRENCH_HALF_W - MOUND_SKIRT
	var x1: float = mouth.x + ENTRANCE_TRENCH_RUN + MOUND_SKIRT
	var z0: float = mouth.z - ENTRANCE_TRENCH_HALF_W - MOUND_SKIRT
	var z1: float = mouth.z + ENTRANCE_TRENCH_HALF_W + MOUND_SKIRT

	# Costura en la cara EXTERIOR de la fachada. La malla se construye en dos tramos
	# que se tocan ahí y ninguna celda la cruza: con una grilla continua, la celda a
	# caballo del filo interpolaba de 26.6 a 19.4 en 1.5 m y dejaba una rampa de
	# tierra SÓLIDA parada dentro del vano — no se podía salir caminando, y al saltar
	# el jugador quedaba embutido en ella (reportado 2026-08-01).
	var seam_x: float = mouth.x + 1.0

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mound_strip(st, x0, seam_x, z0, z1, seam_x, mouth, notch_half)
	_mound_strip(st, seam_x, x1, z0, z1, seam_x, mouth, notch_half)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()

	var mi := MeshInstance3D.new()
	mi.name = "EntranceMound"
	mi.mesh = mesh
	mi.material_override = _terrain_material
	add_child(mi)

	# Con colisión: sin esto se camina por debajo, sobre el piso excavado, y la loma
	# queda como una nube de tierra flotando.
	var body := StaticBody3D.new()
	body.name = "EntranceMoundBody"
	add_child(body)
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.data = mesh.get_faces()
	col.shape = shape
	body.add_child(col)


## Un tramo de la loma. Los extremos en x caen EXACTOS, así que dos tramos vecinos
## comparten el plano de la costura sin que ninguna celda lo cruce.
func _mound_strip(st: SurfaceTool, xa: float, xb: float, za: float, zb: float,
		seam_x: float, mouth: Vector3, notch_half: float) -> void:
	var nx: int = maxi(1, int(ceilf((xb - xa) / MOUND_STEP)))
	var nz: int = maxi(1, int(ceilf((zb - za) / MOUND_STEP)))
	var dx: float = (xb - xa) / float(nx)
	var dz: float = (zb - za) / float(nz)
	for ix in range(nx):
		for iz in range(nz):
			var ax: float = xa + float(ix) * dx
			var bx: float = xa + float(ix + 1) * dx
			var az: float = za + float(iz) * dz
			var bz: float = za + float(iz + 1) * dz
			# EL HUECO DE LA PUERTA. Idea de Joan, 2026-08-07: *"hay que hacer un
			# hoyo en esa malla o no?"* — y era exactamente eso.
			#
			# La loma se generaba como una superficie CONTINUA sobre toda la huella,
			# el vano incluido. Al oeste de la costura vale la altura natural (tierra
			# maciza sobre la sala) y al este cae al fondo de la trinchera, así que el
			# primer quad pasada la costura baja ~7.4 m en 1.5 m horizontales: una
			# pared de tierra casi vertical parada justo en la puerta, con colisión.
			# Ninguna sonda la encontró porque los rayos hacia arriba chocaban antes
			# contra la viga de madera del marco, y el barrido de cápsula la esquivaba
			# por poco. Se ve a simple vista desde el juego.
			#
			# Saltear el quad es lo correcto y no lo tapa nada: por ese hueco se ve el
			# vano, que es justo lo que tiene que verse.
			if absf((ax + bx) * 0.5 - seam_x) < MOUND_STEP * 1.5 \
					and absf((az + bz) * 0.5 - mouth.z) < MOUND_DOOR_HALF:
				# NOTE 2026-08-19: an attempt to close this cut with a vertical earth
				# face was reverted. It went into the mound's own SurfaceTool, which
				# gets one trimesh body, so the face arrived with collision and stood
				# in the doorway — test_entrance_walkable named EntranceMoundBody at
				# eight offsets across the opening. Anything closing this hole has to
				# be a SEPARATE, collision-free mesh. The hole is also probably not
				# the defect the owner is seeing from above; that was three guesses in
				# a row and none of them moved the render.
				continue
			var v00 := Vector3(ax, _mound_height(ax, az, seam_x, mouth, notch_half), az)
			var v10 := Vector3(bx, _mound_height(bx, az, seam_x, mouth, notch_half), az)
			var v01 := Vector3(ax, _mound_height(ax, bz, seam_x, mouth, notch_half), bz)
			var v11 := Vector3(bx, _mound_height(bx, bz, seam_x, mouth, notch_half), bz)
			for v in [v00, v10, v11, v00, v11, v01]:
				st.set_color(_height_to_color_at(v.y, v.x, v.z))
				st.set_uv(Vector2(v.x, v.z) * 0.22)   # misma escala UV que el terreno
				st.add_vertex(v)


## Superficie de la loma en (x,z).
##
## Al OESTE de la costura es la superficie original: tierra maciza sobre la sala.
## Al ESTE sigue el terreno excavado dentro del corredor y vuelve a subir a los
## costados, formando los taludes. La discontinuidad en la costura es deliberada —
## es el corte de la ladera donde se apoya la fachada de piedra.
func _mound_height(x: float, z: float, seam_x: float, mouth: Vector3, notch_half: float) -> float:
	var natural: float = _natural_height_at(x, z)
	if x <= seam_x:
		return natural
	var carved: float = _compute_height_at(x, z)
	# El corredor arranca del ancho EXACTO del vano y se abre hacia afuera. Si el
	# talud empezara más ancho que la fachada, el escalón de la costura asomaría al
	# costado de la piedra en vez de quedar tapado por ella.
	var t: float = clampf((x - seam_x) / ENTRANCE_TRENCH_RUN, 0.0, 1.0)
	# Garganta: el primer tramo mantiene el ancho EXACTO de la fachada, no el del
	# vano. Si arranca del vano, los taludes suben delante de las jambas y esconden
	# la piedra — se lee un agujero en la tierra en vez de una entrada construida.
	var open_t: float = clampf((t - ENTRANCE_THROAT_FRAC) / (1.0 - ENTRANCE_THROAT_FRAC), 0.0, 1.0)
	# Pasada la garganta el corte se abre en DOS ejes a la vez. Abrir solo el ancho
	# deja un cajón de paredes rectas: desde el camino se ven dos lomas convergiendo
	# y la puerta al fondo de una ranura oscura, y no se lee por dónde entrar
	# (reportado por Joan, 2026-08-01). Tumbando además el talud, el corte termina
	# en un cuenco abierto y la fachada se ve desde lejos — y de paso los costados
	# quedan por debajo del floor_max_angle, así que se puede salir caminando por
	# ellos en vez de chocar contra una pared de tierra.
	var inner: float = lerpf(notch_half, ENTRANCE_TRENCH_HALF_W + MOUND_SKIRT, open_t)
	var slope: float = lerpf(MOUND_FLARE, MOUND_FLARE * 3.2, open_t)
	var flare: float = smoothstep(inner, inner + slope, absf(z - mouth.z))
	return lerpf(carved, natural, flare)


## Escala con sesgo de "edad" en vez de uniforme: ~45% jóvenes (chicas),
## ~35% medianas, ~20% añosas (grandes). Da los tres grupos visibles y profundidad.
func _age_scale(smin: float, smax: float) -> float:
	var roll: float = _rng.randf()
	if roll < 0.45:
		return _rng.randf_range(smin, lerpf(smin, smax, 0.4))
	elif roll < 0.8:
		return _rng.randf_range(lerpf(smin, smax, 0.4), lerpf(smin, smax, 0.75))
	return _rng.randf_range(lerpf(smin, smax, 0.75), smax)

func _random_open_pos(pois: Array, min_distance_from_poi: float) -> Vector3:
	for _t in range(30):
		var angle: float = _rng.randf() * TAU
		var dist: float = _rng.randf_range(20.0 * _scale, _border_radius_base - 30.0 * _scale)
		var candidate: Vector3 = Vector3(cos(angle) * dist, 0, sin(angle) * dist)
		if _is_open_ground(candidate, pois, min_distance_from_poi):
			return candidate
	return Vector3.INF


## Inside the wall, off the entrance corridor, off every POI footprint (+ margin), and out of the
## golem's clearing. Descartar acá y no en _place_instance preserva la secuencia del RNG: "no
## encontré lugar" ya es un final previsto de _random_open_pos.
## The antechamber is a long rectangle with a corridor attached; the 30x30 catalogue box under
## the POI test below lets trees grow over the last stretch of the trench, so it gets its own test.
func _is_open_ground(candidate: Vector3, pois: Array, min_distance_from_poi: float) -> bool:
	if not _is_inside_border(candidate) or _inside_entrance_footprint(candidate.x, candidate.z):
		return false
	# No shrubs/trees in river beds or the oasis basin (Joan, 2026-11-28). Margin 2.5 m: the bank
	# gravel wedge and wet fringe extend past the carved half-width, a plant there still reads as
	# "in the river" (round 2: round-1 margin 1.0 left trees on the gravel).
	if _in_water_zone(candidate.x, candidate.z, 2.5):
		return false
	# The golem sleeps in a clearing: no scatter (trees included) within GOLEM_CLEAR of it.
	if _p1.get("golem") != null and Vector2(candidate.x, candidate.z).distance_to(_p1["golem"]) < GOLEM_CLEAR:
		return false
	for poi in pois:
		var p: POISystem.POI = poi as POISystem.POI
		var poi_hw: float = p.size.x * 0.5 + min_distance_from_poi
		var poi_hd: float = p.size.y * 0.5 + min_distance_from_poi
		if abs(candidate.x - p.position.x) < poi_hw and abs(candidate.z - p.position.z) < poi_hd:
			return false
	return true


# ── Enemy spawning ────────────────────────────────────────────────────────────

func _spawn_poi_enemies(pois: Array) -> void:
	for poi in pois:
		var p: POISystem.POI = poi as POISystem.POI

		# Whether this POI's roster ended up with a sub-B+ enemy decides if its chest may
		# be a mimic (canon docs/balance/_mimic.md §2.1). Read off the enemies actually
		# spawned rather than the table, so a lucky all-sub-A roll stays mimic-free.
		var has_sub_b := false

		if p.enemy_count > 0:
			# Elegir tabla de spawn según tipo de POI
			var table: Array = _get_poi_spawn_table(p.type)
			for i in range(p.enemy_count):
				var offset: Vector3 = Vector3(
					_rng.randf_range(-p.size.x * 0.3, p.size.x * 0.3),
					0.8,
					_rng.randf_range(-p.size.y * 0.3, p.size.y * 0.3)
				)
				var enemy: CharacterBody3D = _pick_from_table(table).instantiate() as CharacterBody3D
				add_child(enemy)
				enemy.global_position = p.position + offset
				if enemy is BaseEnemy and (enemy as BaseEnemy).sub_tier >= BaseEnemy.SubTier.B:
					has_sub_b = true

		# Every camp answers to somebody. Exactly one leader — an alpha is singular by
		# definition, and two of them would just be two bandits with better stats.
		if p.type == "camp":
			var leader: CharacterBody3D = SCENE_BANDIT_LEADER.instantiate()
			add_child(leader)
			leader.global_position = p.position + Vector3(0.0, 0.8, 0.0)
			has_sub_b = true  # sub-tier C — his chest is worth guarding

		_spawn_poi_chest(p, has_sub_b)


## POI types that hold a chest. The entrance always gets one and never a mimic: it is
## where the player learns "chest = loot", and canon (_mimic.md §2.1) refuses to break
## that lesson with a 0% gate on the intro arena.
const CHEST_POI_TYPES: Array[String] = ["entrance", "ruins", "camp", "giant_tree", "altar", "well"]

## Canon _mimic.md §2.1: Floor 1, arena with >=1 sub-B enemy -> 5%. Intro arena -> 0%.
const MIMIC_CHANCE_SUB_B: float = 0.05

## Canon _mimic.md §2.2: at most ONE mimic alive per scene. A roll that loses to the
## cooldown does NOT re-roll — a normal chest spawns in its place.
var _mimic_spawned := false


## The mimic gate, canon _mimic.md §2.1-2.2. Static and pure so the rule can be checked
## without generating a 600x600m level: `roll` is the caller's RNG draw in [0, 1).
static func should_chest_be_mimic(
	poi_type: String, has_sub_b: bool, mimic_already_spawned: bool, roll: float
) -> bool:
	# §2.1 — the intro arena is where the player learns "chest = loot". Never betray it.
	if poi_type == "entrance":
		return false
	# §2.1 — a mimic only hides among chests an arena's sub-B+ enemies are guarding.
	if not has_sub_b:
		return false
	# §2.2 — one mimic per scene, and losing to the cooldown does NOT re-roll:
	# a normal chest takes its place.
	if mimic_already_spawned:
		return false
	return roll < MIMIC_CHANCE_SUB_B


func _spawn_poi_chest(p: POISystem.POI, has_sub_b: bool) -> void:
	if not CHEST_POI_TYPES.has(p.type):
		return

	var spot: Vector3 = p.position + Vector3(
		_rng.randf_range(-p.size.x * 0.2, p.size.x * 0.2),
		0.0,
		_rng.randf_range(-p.size.y * 0.2, p.size.y * 0.2)
	)
	spot.y = get_terrain_height(spot.x, spot.z) + 0.4

	var is_mimic: bool = should_chest_be_mimic(p.type, has_sub_b, _mimic_spawned, _rng.randf())

	var scene_path := "res://scenes/enemy/mimic_chest.tscn" if is_mimic else "res://scenes/loot/loot_chest.tscn"
	var packed: PackedScene = load(scene_path)
	if packed == null:
		push_error("floor1_prairie: no se pudo cargar %s" % scene_path)
		return

	var chest: Node3D = packed.instantiate()
	if is_mimic:
		_mimic_spawned = true
	else:
		# A guarded POI is worth more than an unguarded one — the risk IS the price.
		(chest as LootChest).chest_tier = (
			LootChest.ChestTier.RARE if has_sub_b else LootChest.ChestTier.COMMON
		)

	add_child(chest)
	chest.global_position = spot

## Devuelve una posición en el anillo alrededor de un POI del tipo dado (si existe),
## o Vector3.INF si no hay ninguno. Para spawn ecológico: criaturas que PERTENECEN
## a un lugar (slimes junto al agua, lobos en el bosque) en vez de scatter uniforme.
func _pos_near_poi_type(pois: Array, poi_type: String, spread: float) -> Vector3:
	var matches: Array = []
	for poi in pois:
		var p: POISystem.POI = poi as POISystem.POI
		if p.type == poi_type:
			matches.append(p)
	if matches.is_empty():
		return Vector3.INF
	var chosen: POISystem.POI = matches[_rng.randi() % matches.size()] as POISystem.POI
	var r0: float = chosen.size.x * 0.5
	var angle: float = _rng.randf() * TAU
	var dist: float = _rng.randf_range(r0, r0 + spread)
	return chosen.position + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)

func _spawn_field_enemies(_pois: Array, _player_pos: Vector3 = Vector3.ZERO) -> void:
	# ═══ Sub-tier A: fauna básica — abundante, variada ═══

	# Slimes: 8 packs. Ecología Axlin — la mitad se agrupa junto al agua (pond),
	# donde se alimentan de la bioluminiscencia de los cristales. Resto disperso.
	for _pack in range(8):
		var center: Vector3 = Vector3.INF
		if _pack < 4:
			center = _pos_near_poi_type(_pois, "pond", 10.0)
		if center == Vector3.INF:
			center = _random_open_pos(_pois, 20.0)
		if center == Vector3.INF:
			continue
		var pack_size: int = _rng.randi_range(1, 5)  # 1 suelto, 2-3 medio, 4-5 full
		for _i in range(pack_size):
			var offset := Vector3(_rng.randf_range(-3.0, 3.0), 0.8, _rng.randf_range(-3.0, 3.0))
			var slime: CharacterBody3D = SCENE_SLIME.instantiate()
			add_child(slime)
			slime.global_position = center + offset

	# Serpientes: 8 sueltas escondidas por todo el mapa
	for _i in range(8):
		var spos: Vector3 = _random_open_pos(_pois, 15.0)
		if spos == Vector3.INF:
			continue
		var snake: CharacterBody3D = SCENE_SNAKE.instantiate()
		add_child(snake)
		snake.global_position = spos + Vector3(0, 0.3, 0)

	# Ratas: 3 grupos (4-8 en ruinas, 2-3 sueltas)
	for _pack in range(3):
		var center: Vector3 = _random_open_pos(_pois, 20.0)
		if center == Vector3.INF:
			continue
		var pack_size: int = _rng.randi_range(2, 6)
		for _i in range(pack_size):
			var offset := Vector3(_rng.randf_range(-2.0, 2.0), 0.5, _rng.randf_range(-2.0, 2.0))
			var rat: CharacterBody3D = SCENE_RAT.instantiate()
			add_child(rat)
			rat.global_position = center + offset

	# Cabras: 2 packs (3-5 en colinas)
	for _pack in range(2):
		var center: Vector3 = _random_open_pos(_pois, 25.0)
		if center == Vector3.INF:
			continue
		for _i in range(_rng.randi_range(3, 5)):
			var offset := Vector3(_rng.randf_range(-5.0, 5.0), 0.8, _rng.randf_range(-5.0, 5.0))
			var goat: CharacterBody3D = SCENE_GOAT.instantiate()
			add_child(goat)
			goat.global_position = center + offset

	# Tortugas: 4 sueltas cerca del agua
	for _i in range(4):
		var tpos: Vector3 = _random_open_pos(_pois, 20.0)
		if tpos == Vector3.INF:
			continue
		var turtle: CharacterBody3D = SCENE_TURTLE.instantiate()
		add_child(turtle)
		turtle.global_position = tpos + Vector3(0, 0.5, 0)

	# ═══ Sub-tier B: depredadores — packs medianos + sueltos ═══

	# Pájaros: 5 packs (1-3 cada uno)
	for _pack in range(5):
		var center: Vector3 = _random_open_pos(_pois, 25.0)
		if center == Vector3.INF:
			continue
		for _i in range(_rng.randi_range(1, 3)):
			var offset := Vector3(_rng.randf_range(-5.0, 5.0), 0.0, _rng.randf_range(-5.0, 5.0))
			var bird: CharacterBody3D = SCENE_BIRD.instantiate()
			add_child(bird)
			bird.global_position = center + offset + Vector3(0, 3.0, 0)

	# Zorros: 3 packs (1-3 cada uno)
	for _pack in range(3):
		var center: Vector3 = _random_open_pos(_pois, 25.0)
		if center == Vector3.INF:
			continue
		for _i in range(_rng.randi_range(1, 3)):
			var offset := Vector3(_rng.randf_range(-4.0, 4.0), 0.8, _rng.randf_range(-4.0, 4.0))
			var fox: CharacterBody3D = SCENE_FOX.instantiate()
			add_child(fox)
			fox.global_position = center + offset

	# Lobos: 3 manadas (1 alfa + 1-3 pack). Ecología — cazan desde la cobertura
	# del bosque denso (giant_tree), no en campo abierto. Su presencia marca la zona.
	for _pack in range(3):
		var center: Vector3 = _pos_near_poi_type(_pois, "giant_tree", 14.0)
		if center == Vector3.INF:
			center = _random_open_pos(_pois, 30.0)
		if center == Vector3.INF:
			continue
		var alpha: CharacterBody3D = SCENE_WOLF.instantiate()
		alpha.set("is_alpha", true)
		add_child(alpha)
		alpha.global_position = center + Vector3(0, 0.8, 0)
		for _i in range(_rng.randi_range(1, 3)):
			var offset := Vector3(_rng.randf_range(-4.0, 4.0), 0.8, _rng.randf_range(-4.0, 4.0))
			var wolf: CharacterBody3D = SCENE_WOLF.instantiate()
			add_child(wolf)
			wolf.global_position = center + offset

	# Escorpiones: 3 packs (1-4 cada uno)
	for _pack in range(3):
		var center: Vector3 = _random_open_pos(_pois, 20.0)
		if center == Vector3.INF:
			continue
		for _i in range(_rng.randi_range(1, 4)):
			var offset := Vector3(_rng.randf_range(-3.0, 3.0), 0.5, _rng.randf_range(-3.0, 3.0))
			var scorp: CharacterBody3D = SCENE_SCORPION.instantiate()
			add_child(scorp)
			scorp.global_position = center + offset

	# Halcones: 4 sueltos en vuelo alto
	for _i in range(4):
		var hpos: Vector3 = _random_open_pos(_pois, 30.0)
		if hpos == Vector3.INF:
			continue
		var hawk: CharacterBody3D = SCENE_HAWK.instantiate()
		add_child(hawk)
		hawk.global_position = hpos + Vector3(0, 5.0, 0)

	# Avispas: 3 nidos (4-8 por nido)
	for _nest in range(3):
		var nest_center: Vector3 = _random_open_pos(_pois, 25.0)
		if nest_center == Vector3.INF:
			continue
		for _i in range(_rng.randi_range(4, 8)):
			var offset := Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(1.5, 2.5), _rng.randf_range(-2.0, 2.0))
			var wasp: CharacterBody3D = SCENE_WASP.instantiate()
			add_child(wasp)
			wasp.global_position = nest_center + offset

	# ═══ Sub-tier C: peligrosos — pocos, en zonas específicas ═══

	# Bandidos: 3 escuadras (full 2m+1a, media 1m+1a, solo 1 suelto)
	# Escuadra completa
	var bandit_center: Vector3 = _random_open_pos(_pois, 35.0)
	if bandit_center != Vector3.INF:
		for _i in range(3):
			var offset := Vector3(_rng.randf_range(-2.0, 2.0), 0.8, _rng.randf_range(-2.0, 2.0))
			var bm: CharacterBody3D = SCENE_BANDIT_MELEE.instantiate()
			add_child(bm)
			bm.global_position = bandit_center + offset
		for _i in range(2):
			var archer: CharacterBody3D = SCENE_BANDIT_ARCHER.instantiate()
			add_child(archer)
			archer.global_position = bandit_center + Vector3(_rng.randf_range(-4.0, 4.0), 0.8, _rng.randf_range(4.0, 7.0))

	# Escuadra media
	var bandit_center2: Vector3 = _random_open_pos(_pois, 35.0)
	if bandit_center2 != Vector3.INF:
		var bm2: CharacterBody3D = SCENE_BANDIT_MELEE.instantiate()
		add_child(bm2)
		bm2.global_position = bandit_center2 + Vector3(0, 0.8, 0)
		var archer2: CharacterBody3D = SCENE_BANDIT_ARCHER.instantiate()
		add_child(archer2)
		archer2.global_position = bandit_center2 + Vector3(3.0, 0.8, 4.0)

	# Bandido suelto (patrulla)
	var bandit_solo_pos: Vector3 = _random_open_pos(_pois, 30.0)
	if bandit_solo_pos != Vector3.INF:
		var bm_solo: CharacterBody3D = SCENE_BANDIT_MELEE.instantiate()
		add_child(bm_solo)
		bm_solo.global_position = bandit_solo_pos + Vector3(0, 0.8, 0)

	# P1 landmarks (p1_generacion.md §2). Golem: asleep in its clearing. Bear: territorial sub-boss
	# in a forest >= 200 m from the entrance — there is NO bear scene yet, so the territorial
	# jabali stands in (aggressive + territorial, same behaviour contract); swap SCENE_JABALI
	# here when the bear exists.
	if _p1.get("golem") != null:
		var lg: CharacterBody3D = SCENE_GOLEM.instantiate()
		lg.name = "GolemLandmark"
		add_child(lg)
		lg.global_position = Vector3(_p1["golem"].x, 0.8, _p1["golem"].y)
	if _p1.get("bear") != null:
		var lb: CharacterBody3D = SCENE_JABALI.instantiate()
		lb.name = "BearPlaceholder"
		add_child(lb)
		lb.global_position = Vector3(_p1["bear"].x, 0.8, _p1["bear"].y)

	# Golems: 2 más, sueltos camuflados
	for _i in range(2):
		var gpos: Vector3 = _random_open_pos(_pois, 30.0)
		if gpos == Vector3.INF:
			continue
		var golem: CharacterBody3D = SCENE_GOLEM.instantiate()
		add_child(golem)
		golem.global_position = gpos + Vector3(0, 0.8, 0)

func _get_poi_spawn_table(poi_type: String) -> Array:
	match poi_type:
		"ruins":
			# Spiders live in the dark the ruins make — the one place on an open prairie
			# where an ambush predator has anywhere to wait.
			return [
				[0.25, SCENE_RAT],
				[0.45, SCENE_BANDIT_MELEE],
				[0.65, SCENE_BANDIT_ARCHER],
				[0.85, SCENE_SPIDER],
				[1.00, SCENE_SNAKE],
			]
		"camp":
			return [
				[0.40, SCENE_RAT],
				[0.70, SCENE_BANDIT_MELEE],
				[1.00, SCENE_BANDIT_ARCHER],
			]
		"giant_tree":
			return [
				[0.35, SCENE_FOX],
				[0.60, SCENE_BIRD],
				[0.80, SCENE_SNAKE],
				[1.00, SCENE_SLIME],
			]
		"boss":
			return [
				[0.50, SCENE_SLIME],
				[0.75, SCENE_BIRD],
				[1.00, SCENE_SCORPION],
			]
		"pond":
			# The water's edge is shared by frogs and slimes. The frog was out of spawning
			# from 2026-11-28 (Joan: it was a free downloaded model) until 2026-12-19, when
			# the bespoke Chilean frog replaced it; the weight is the one it had before.
			# Nothing dry-land spawns here.
			return [
				[0.55, SCENE_FROG],
				[1.00, SCENE_SLIME],
			]
		_:
			# Open field. The jabali is its territorial predator — rare, because a boar
			# you meet every hundred metres is a mob, not a territory-holder.
			return [
				[0.35, SCENE_SLIME],
				[0.55, SCENE_BIRD],
				[0.75, SCENE_RAT],
				[0.90, SCENE_SNAKE],
				[1.00, SCENE_JABALI],
			]

func _pick_from_table(table: Array) -> PackedScene:
	var roll: float = _rng.randf()
	for entry in table:
		if roll <= entry[0]:
			return entry[1]
	return table[-1][1]

# ── CSG factory ───────────────────────────────────────────────────────────────

func _add_csg_box(node_name: String, world_pos: Vector3, size: Vector3, color: Color, with_collision: bool) -> CSGBox3D:
	var box: CSGBox3D = CSGBox3D.new()
	box.name = node_name
	box.size = size
	box.use_collision = with_collision
	box.material_override = _make_material(color)
	box.position = world_pos
	add_child(box)
	return box

## FIX #5 — Variant of _add_csg_box that applies _make_cave_material() instead of the
## flat-color material. Used for structural stone surfaces (walls, pillars, rubble) in
## the border, boss arena, and ruins so they read as carved stone rather than blockout.
func _add_cave_csg_box(node_name: String, world_pos: Vector3, size: Vector3, color: Color, with_collision: bool) -> CSGBox3D:
	var box: CSGBox3D = CSGBox3D.new()
	box.name = node_name
	box.size = size
	box.use_collision = with_collision
	box.material_override = _make_cave_material(color)
	box.position = world_pos
	add_child(box)
	return box

## Timber variant, for the entrance framing. Same shape as the two above so the
## three read as one family at the call site.
func _add_timber_box(node_name: String, world_pos: Vector3, size: Vector3, color: Color, with_collision: bool) -> CSGBox3D:
	var box: CSGBox3D = CSGBox3D.new()
	box.name = node_name
	box.size = size
	box.use_collision = with_collision
	box.material_override = _make_timber_material(color)
	box.position = world_pos
	add_child(box)
	return box

## DP_ToonGrounded shader resource — loaded once, shared across all _make_material calls.
## Lazy-loaded on first use; null means the shader file is not yet imported (falls back
## to a plain StandardMaterial3D so the map still runs without the shader).
var _toon_grounded_shader: Shader = null
var _toon_grounded_shader_tried: bool = false

## _make_material() — THE unification chokepoint for all procedural/CSG surfaces.
## Applies DP_ToonGrounded ShaderMaterial: 3-band toon ramp, cool non-black shadow,
## matte, optional warm gold rim. Preserves each mesh's albedo via albedo_color param.
## Falls back to a plain StandardMaterial3D if the shader is not yet imported.
## gltf scatter packs keep their own materials (future material_override pass extends this).
func _make_material(color: Color) -> Material:
	# Lazy-load the shader once
	if not _toon_grounded_shader_tried:
		_toon_grounded_shader_tried = true
		const SHADER_PATH: String = "res://scenes/levels/dp_toon_grounded.gdshader"
		if ResourceLoader.exists(SHADER_PATH):
			_toon_grounded_shader = load(SHADER_PATH) as Shader

	if _toon_grounded_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = _toon_grounded_shader
		mat.set_shader_parameter("albedo_color", color)
		mat.set_shader_parameter("use_vertex_color", false)
		return mat

	# Shader not available — plain fallback so the map never fails to run
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat


## FIX #5 (MEDIUM) + Round-A #1 — Cave stone material for structural CSG surfaces
## (border walls, boss arena, ruins, landmark pillars, entrance pillars, altar, well, pond rocks).
## Adds roughness + triplanar noise detail + normal map for real surface relief.
## No external texture files needed — NoiseTexture2D + FastNoiseLite are built-in.
##
## Round-A #1 additions:
##   - Normal map: a second NoiseTexture2D with as_normal_map=true provides real bump shading.
##   - Memo cache (_cave_mat_cache keyed by Color): repeated calls with the same color reuse
##     one material + one NoiseTexture2D pair instead of allocating dozens at load time.
## Finish ramp for the floor-1 stone and timber, 0..3. Set from the command line
## (`--finish=N`) so one build can be shot at four levels and compared; see
## docs/art/_entrance_antechamber.md and the 2026-08-19 playtest.
##
##   0  procedural noise, box section       — what shipped, the baseline
##   1  real textures, box section          — isolates what texture alone buys
##   2  + excavated gallery section         — the box stops being a box
##   3  + displaced rock, rubble, drainage  — the full mine reading
##
## Why a ramp and not one "better" version: the doubtful parameter is HOW MUCH
## irregularity, and picking that number myself has a measured failure rate here —
## on the warrior every one of five skin tones came back overcooked.
static var ENTRANCE_FINISH: int = 3

const FINISH_TEX_DIR := "res://assets/art/piso1_pradera/terrain/tex/"

## Texture period in metres. A 512 px map over 2 m is 256 texels/m, which is the
## target set before building; the noise it replaces ran one 128 px period every
## 3 m, i.e. 43 texels/m — six times coarser, and the reason the walls read as
## untextured even though a normal map was technically present.
const FINISH_TEX_PERIOD_M: float = 2.0


## Albedo saturation ramp, 0..3, chosen with --rocksat=N. Index into ROCK_SAT_STEPS.
##
## Level 1 measured the wall at saturation 0.64 against a 0.45 target taken from the
## mine photographs — 42% over, the same overshoot that hit all five warrior skin
## tones. The knob has to sit HERE, on the albedo, and not on the tint: the tint is
## already almost white (0.11) because _pbr_tint() pushes value to 1.0, so the
## saturation is arriving from the photograph itself plus the warm lanterns. A tint
## can only multiply, and multiplying never desaturates.
## Default 2 (x0.55): picked by the owner off the four-step ramp, 2026-08-19. Lands
## the wall at saturation 0.53 — still warm the way the mine photographs are, without
## the brick cast that x1.00 gave.
static var ROCK_SAT: int = 2

const ROCK_SAT_STEPS: Array[float] = [1.00, 0.75, 0.55, 0.40]

## Springing line of the gallery vault: below it the wall is vertical, above it the
## arch starts. Shared by the shell and by the timber sets that have to LAND on it —
## two copies of this number is how a post ends up buried and its collar floating.
const GALLERY_H_SPRING: float = 1.55


func _finish_tex(slug: String, map: String) -> Texture2D:
	var tex: Texture2D = load(FINISH_TEX_DIR + "%s_%s_512.jpg" % [slug, map]) as Texture2D
	# Only the albedo carries colour. Desaturating a normal map would rotate its
	# vectors and desaturating roughness would flatten it, so both pass through.
	if map != "diff":
		return tex
	var f: float = ROCK_SAT_STEPS[clampi(ROCK_SAT, 0, ROCK_SAT_STEPS.size() - 1)]
	if is_equal_approx(f, 1.0):
		return tex
	var img: Image = tex.get_image()
	img.adjust_bcs(1.0, 1.0, f)
	return ImageTexture.create_from_image(img)


## Palette colour turned into a tint that MULTIPLIES a photo texture without
## crushing it.
##
## Albedo tint times texture is a product, so feeding the raw palette colour in
## darkens twice: COLOR_BORDER sits at value 0.345 and brown_mud_dry averages 0.45,
## and 0.345 * 0.45 = 0.155 — which is exactly the 0.148 measured on the level-1
## render, a room noticeably darker than the level-0 flat colour it replaced.
##
## So the value goes to 1.0 and the texture decides brightness. Saturation keeps a
## third of the palette's, enough that COLOR_PILLAR and COLOR_ROCK still read as
## different stone, not enough to fight the photograph. Hue is kept whole: it is
## already right — measured against the reference set, our rock sits at 30 degrees
## where real mine walls sit at 27 to 38 (docs/art/_references/mine_adit).
func _pbr_tint(color: Color) -> Color:
	return Color.from_hsv(color.h, color.s * 0.35, 1.0)


## Photographic albedo + normal + roughness, triplanar so CSG needs no UVs.
func _apply_pbr_set(mat: StandardMaterial3D, slug: String, period_m: float) -> void:
	mat.albedo_texture = _finish_tex(slug, "diff")
	mat.normal_enabled = true
	mat.normal_texture = _finish_tex(slug, "nor")
	mat.normal_scale = 1.0
	mat.roughness_texture = _finish_tex(slug, "rough")
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 4.0
	# Triplanar UVs are world position * uv1_scale, so the map repeats every
	# 1/uv1_scale metres.
	var s: float = 1.0 / maxf(period_m, 0.01)
	mat.uv1_scale = Vector3(s, s, s)


## Loose gravel underfoot — the ballast a mine floor is made of. Split from the wall
## material because the reference set is emphatic about where each belongs: every
## photograph puts undulating rock on the walls and gravel on the FLOOR, between the
## sleepers. One material for both is what made the room read as a single moulded
## shell. Falls back to the wall material below level 1, so the ramp's baseline is
## untouched.
func _make_ballast_material() -> StandardMaterial3D:
	if ENTRANCE_FINISH < 1:
		return _make_cave_material(COLOR_BORDER)
	if _ballast_mat != null:
		return _ballast_mat
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = _pbr_tint(COLOR_BORDER)
	mat.metallic = 0.0
	# Tighter than the walls: gravel is small, and a 2 m period would blow single
	# stones up to the size of a boot.
	_apply_pbr_set(mat, "rocky_trail", 1.2)
	_ballast_mat = mat
	return mat


var _ballast_mat: StandardMaterial3D = null

var _pillar_mat: StandardMaterial3D = null


## Weathered rock for the tower pillars: same grey rock family as the prairie boulders
## (COLOR_ROCK tint over the rocky_trail photo set), big-scale triplanar so a 60 m shaft does not
## repeat a tiny tile, strong normal relief, no sheen.
func _make_pillar_material() -> StandardMaterial3D:
	if _pillar_mat != null:
		return _pillar_mat
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.56, 0.58, 0.62)   # cancels the warm cast of the rocky_trail photo: grey rock
	mat.metallic = 0.0
	_apply_pbr_set(mat, "rocky_trail", 7.0)
	mat.normal_scale = 1.6
	mat.roughness = 1.0
	mat.roughness_texture = null
	_pillar_mat = mat
	return mat




func _make_cave_material(color: Color) -> StandardMaterial3D:
	# Cache check — return existing material if this color was already built.
	if _cave_mat_cache.has(color):
		return _cave_mat_cache[color] as StandardMaterial3D

	if ENTRANCE_FINISH >= 1:
		# brown_mud_dry, NOT rocky_trail. Measured against the reference set: a mine
		# wall is large undulation crossed by long cracks, and gravel appears only on
		# the FLOOR as ballast — putting gravel on the wall is the exact opposite of
		# what every photograph shows. brown_mud_dry also lands on the measured target
		# by itself (H 32, S 0.46, V 0.45 against a reference average of H 27-38,
		# S 0.45, V 0.50) and carries the most contrast of the candidates, 0.111
		# against rocky_trail's 0.066.
		var pbr: StandardMaterial3D = StandardMaterial3D.new()
		pbr.albedo_color = _pbr_tint(color)
		pbr.metallic = 0.0
		_apply_pbr_set(pbr, "brown_mud_dry", FINISH_TEX_PERIOD_M)
		_cave_mat_cache[color] = pbr
		return pbr

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mat.metallic = 0.0

	# ── Albedo detail: triplanar noise → wet-stone veining ────────────────────
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.18   # coarse rock-vein scale
	noise.fractal_octaves = 3

	var noise_tex: NoiseTexture2D = NoiseTexture2D.new()
	noise_tex.noise = noise
	noise_tex.width = 128
	noise_tex.height = 128
	noise_tex.seamless = true

	mat.detail_enabled = true
	mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2  # ignored when triplanar is on
	mat.detail_albedo = noise_tex

	# Triplanar mapping so the noise aligns with world-space (no UV stretching on CSG)
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 4.0
	mat.uv1_scale = Vector3(0.3, 0.3, 0.3)   # tile size ≈ 3m per noise period

	# ── Normal map: finer noise interpreted as bump for real surface relief ───
	# A different seed + higher frequency gives smaller bumps independent of the vein detail.
	# as_normal_map=true converts the greyscale noise to a tangent-space normal map.
	# bump_strength controls perceived depth (1.5 = noticeable, not overwhelming).
	var norm_noise: FastNoiseLite = FastNoiseLite.new()
	norm_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	norm_noise.frequency = 0.45   # finer than the albedo detail → smaller surface facets
	norm_noise.fractal_octaves = 2
	norm_noise.seed = 9999  # fixed seed — normal map is the same for all stone surfaces

	var norm_tex: NoiseTexture2D = NoiseTexture2D.new()
	norm_tex.noise = norm_noise
	norm_tex.width = 128
	norm_tex.height = 128
	norm_tex.seamless = true
	norm_tex.as_normal_map = true
	norm_tex.bump_strength = 1.5

	mat.normal_enabled = true
	mat.normal_texture = norm_tex
	mat.normal_scale = 1.0

	# Store in memo cache so subsequent calls with the same color reuse this instance.
	_cave_mat_cache[color] = mat
	return mat


## Rough-sawn pit-prop timber, for the floor-1 entrance framing.
##
## Same triplanar-noise approach as _make_cave_material, retuned in two ways:
## the noise is finer and stretched hard on Y, so on a standing post it smears
## into vertical grain and on a horizontal beam it bands across the face like
## saw marks — one material covers both without authoring UVs per piece. And it
## carries no normal map: the planks should read flat and dry against the pitted
## stone they hold back, otherwise the whole entrance goes back to reading as
## one uniform rocky mass.
func _make_timber_material(color: Color) -> StandardMaterial3D:
	if _timber_mat_cache.has(color):
		return _timber_mat_cache[color] as StandardMaterial3D

	if ENTRANCE_FINISH >= 1:
		var pbr: StandardMaterial3D = StandardMaterial3D.new()
		pbr.albedo_color = _pbr_tint(color)
		pbr.metallic = 0.0
		# brown_planks_03 over weathered_planks: 2.5x the contrast (0.100 against
		# 0.040) and half a stop brighter (V 0.42 against 0.31). The weathered set
		# measured almost flat, which is why the timber went unreadable in the first
		# level-1 render — a plank with no contrast is a coloured box.
		#
		# And a shorter period than the rock: a pit prop is ~0.55 m across, so a 2 m
		# tile would show a twelfth of the map on it and read as flat colour. At
		# 1.1 m each post carries half a plank map, which is where the sawn edge and
		# the splitting become visible at the size the piece is actually used.
		_apply_pbr_set(pbr, "brown_planks_03", 1.1)
		_timber_mat_cache[color] = pbr
		return pbr

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	mat.metallic = 0.0

	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.9
	noise.fractal_octaves = 2
	noise.seed = 4242

	var noise_tex: NoiseTexture2D = NoiseTexture2D.new()
	noise_tex.noise = noise
	noise_tex.width = 128
	noise_tex.height = 128
	noise_tex.seamless = true

	mat.detail_enabled = true
	mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2  # ignored when triplanar is on
	mat.detail_albedo = noise_tex

	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 8.0
	mat.uv1_scale = Vector3(1.6, 0.12, 1.6)   # squashed on Y → streaks, not blotches

	_timber_mat_cache[color] = mat
	return mat


# ── DEBUG: tecla K spawnea King Slime frente al player ──────────────
## ── Watchdog de caída ────────────────────────────────────────────────────────
## El reporte con la tecla P llegó cuando el jugador YA estaba cayendo (y=-3537,
## -8181, -9808): el instante que importa —el frame en que atraviesa el suelo— ya
## había pasado. Pedirle a una persona que apriete una tecla en ese frame no es una
## medición, es suerte. Esto graba los últimos 2 segundos de recorrido y los vuelca
## solo, la primera vez que detecta que el jugador se fue por debajo del mundo.
var _fall_trail: Array[Vector3] = []
var _fall_reported: bool = false
var _stuck_frames: int = 0
var _stuck_reported: bool = false
var _prev_pos: Vector3 = Vector3.ZERO
var _hb_frames: int = 0

func _physics_process(_delta: float) -> void:
	if not OS.is_debug_build() or not _entrance_anchor_valid:
		return
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var body: CharacterBody3D = players[0] as CharacterBody3D
	var pos: Vector3 = body.global_position

	# ── Detector de ATASCO ────────────────────────────────────────────────────
	# El watchdog de caída sólo dispara si el jugador se va del mundo, y la última
	# vez Joan quedó trabado SIN caerse, así que no salió nada. Esto detecta la queja
	# textual —"no puedo moverme ni saltar"— por su definición operativa: hay input de
	# movimiento y el cuerpo no avanza. No depende de que el humano apriete una tecla
	# en el frame correcto, ni de que yo acierte dónde mirar.
	# Latido: deja rastro aunque el detector no dispare. Después de cuatro
	# instrumentos rotos, el instrumento también se instrumenta — sin esto no se
	# distingue "no hubo atasco" de "el detector está roto y no avisa".
	_hb_frames += 1
	if _hb_frames % 180 == 0:               # ~3 s
		_stuck_log("[LATIDO] pos=(%.2f, %.2f, %.2f)  terreno=%.2f  dmov=%.3f"
			% [pos.x, pos.y, pos.z, get_terrain_height(pos.x, pos.z),
			   pos.distance_to(_prev_pos)])

	if not _stuck_reported:
		# "move_backward", no "move_back": con el nombre equivocado get_vector no
		# tira error, devuelve 0 y el detector no dispara nunca — un instrumento
		# roto que parece sano, que es justo el modo de falla de esta sesión.
		var wants: bool = Input.get_vector(
			"move_left", "move_right", "move_forward", "move_backward").length() > 0.1
		# DESPLAZAMIENTO REAL, no `velocity`. En Godot 4 `CharacterBody3D.velocity`
		# es la velocidad DESEADA que setea el código; empujando contra una pared,
		# move_and_slide la deja con el valor de deslizamiento y nunca baja del
		# umbral. La primera versión usaba eso y NO disparó con Joan trabado. Lo que
		# el jugador llama "no me muevo" es que la posición no cambia — se mide eso.
		var moved: float = Vector2(pos.x - _prev_pos.x, pos.z - _prev_pos.z).length()
		if wants and moved < 0.004:         # < 0.24 m/s
			_stuck_frames += 1
		else:
			_stuck_frames = 0
		if _stuck_frames > 45:              # ~0.75 s empujando contra algo
			_stuck_reported = true
			_stuck_log("[ATASCO] el jugador empuja hace %.2f s y no avanza (dmov=%.4f)"
				% [_stuck_frames / 60.0, moved])
			_debug_report_stuck()
	_prev_pos = pos

	if _fall_reported:
		return
	_fall_trail.append(pos)
	if _fall_trail.size() > 120:            # ~2 s a 60 Hz
		_fall_trail.pop_front()
	if pos.y > _entrance_floor_y - 15.0:
		return

	_fall_reported = true
	_stuck_log("[FALL] ===== el jugador atraveso el mundo =====")
	var mouth: Vector3 = _entrance_mouth()
	# Sólo los frames hasta que empieza a hundirse: lo de después es caída libre y
	# no dice nada. El punto que importa es el ÚLTIMO donde todavía estaba arriba.
	var last_ok: int = -1
	for i in range(_fall_trail.size()):
		if _fall_trail[i].y >= get_terrain_height(_fall_trail[i].x, _fall_trail[i].z) - 0.5:
			last_ok = i
	for i in range(maxi(0, last_ok - 8), mini(_fall_trail.size(), last_ok + 4)):
		var p: Vector3 = _fall_trail[i]
		_stuck_log("[FALL]   %s f%03d  pos=(%.2f, %.2f, %.2f)  terreno=%.2f  dy=%+.2f  | vs boca dx=%+.2f dz=%+.2f"
			% ["->" if i == last_ok else "  ", i, p.x, p.y, p.z,
			   get_terrain_height(p.x, p.z), p.y - get_terrain_height(p.x, p.z),
			   p.x - mouth.x, p.z - mouth.z])
	_stuck_log("[FALL] ('->' = ultimo frame con piso bajo los pies; ahi esta el agujero)")
	_stuck_log("[FALL] =========================================")


## Escribe una línea del diagnóstico a consola Y a archivo.
##
## El stdout de Godot queda BUFFEREADO hasta que el proceso cierra, así que un
## reporte impreso mientras el juego corre es ilegible justo cuando hace falta —
## había que pedirle a Joan que cerrara la ventana para poder leerlo. El archivo se
## abre y se cierra por línea: cuesta más, y a cambio el diagnóstico está en disco
## en el instante en que ocurre.
const STUCK_LOG_PATH: String = "user://stuck_report.log"

func _stuck_log(line: String) -> void:
	print(line)
	var f: FileAccess = FileAccess.open(STUCK_LOG_PATH, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(STUCK_LOG_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(line)
	f.close()


## Tecla P — informe de "estoy trabado", desde la sesión de quien juega.
##
## Nace de un fracaso de método: el harness `entrance_capture.tscn` midió el vano
## limpio en CUATRO pasadas distintas (costados, techo, barrido ancho, techo de loma)
## mientras Joan seguía sin poder salir. El harness reconstruye la escena y elige
## dónde mirar; ese "dónde" fue mal cuatro veces. Esto reporta el lugar EXACTO donde
## está el jugador atascado, con todo lo que su cápsula toca. El reporte va al log
## del proceso, así que basta con que aprete P y después se lee.
func _debug_report_stuck() -> void:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		_stuck_log("[STUCK] no hay jugador en el grupo 'player'")
		return
	var p: Node3D = players[0] as Node3D
	var pos: Vector3 = p.global_position
	_stuck_log("[STUCK] ==========================================")
	_stuck_log("[STUCK] jugador en (%.2f, %.2f, %.2f)" % [pos.x, pos.y, pos.z])
	_stuck_log("[STUCK] terreno ahi = %.2f  (jugador %+.2f sobre el terreno)"
		% [get_terrain_height(pos.x, pos.z), pos.y - get_terrain_height(pos.x, pos.z)])
	if _entrance_anchor_valid:
		var m: Vector3 = _entrance_mouth()
		_stuck_log("[STUCK] vs boca de la entrada: dx=%+.2f  dz=%+.2f  | piso sala=%.2f"
			% [pos.x - m.x, pos.z - m.z, _entrance_floor_y])

	# Qué toca su cápsula AHORA. Esto es lo que el harness no podía saber.
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), pos)
	q.collide_with_areas = false
	var hits: Array[Dictionary] = get_world_3d().direct_space_state.intersect_shape(q, 16)
	if hits.is_empty():
		_stuck_log("[STUCK] su capsula NO toca nada -> no esta chocando, esta ENCERRADO o cayendo")
	for h in hits:
		var n: Node = h["collider"]
		_stuck_log("[STUCK]   toca '%s' (%s)" % [n.name, n.get_class()])

	# EMPUJE hacia adelante: la cápsula avanza en pasos chicos hasta chocar.
	#
	# El latido mostró la X clavada en -315.52 mientras la Z variaba libre: el
	# jugador camina de lado pero no avanza, así que hay un plano vertical. Los rayos
	# de abajo salen del CENTRO del cuerpo y dan "libre" porque una barrera baja les
	# pasa por debajo. Mover la cápsula entera y ver contra qué se traba no tiene ese
	# punto ciego.
	var cap2 := CapsuleShape3D.new()
	cap2.radius = 0.35
	cap2.height = 1.8
	for step in range(1, 16):
		var probe: Vector3 = pos + Vector3(0.1 * float(step), 0.0, 0.0)
		var q2 := PhysicsShapeQueryParameters3D.new()
		q2.shape = cap2
		q2.transform = Transform3D(Basis(), probe)
		q2.collide_with_areas = false
		var hs: Array[Dictionary] = get_world_3d().direct_space_state.intersect_shape(q2, 8)
		var culpables: PackedStringArray = []
		for hh in hs:
			var nn: Node = hh["collider"]
			if nn.name != "Mage":
				culpables.append("%s (%s)" % [nn.name, nn.get_class()])
		if not culpables.is_empty():
			_stuck_log("[STUCK]   avanzando %.2f m al ESTE choca con: %s"
				% [0.1 * float(step), ", ".join(culpables)])
			break
		if step == 15:
			_stuck_log("[STUCK]   avanzando 1.5 m al ESTE no choca con NADA")

	# Y en qué direcciones puede salir, que es lo que decide si está encerrado.
	for d in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.UP]:
		var rq := PhysicsRayQueryParameters3D.create(pos, pos + d * 3.0)
		rq.collide_with_areas = false
		var rh: Dictionary = get_world_3d().direct_space_state.intersect_ray(rq)
		_stuck_log("[STUCK]   hacia %-18s %s" % [str(d),
			"libre 3 m" if rh.is_empty() else "'%s' a %.2f m" % [
				(rh["collider"] as Node).name, pos.distance_to(rh["position"])]])
	_stuck_log("[STUCK] ==========================================")


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_P:
				_debug_report_stuck()
			KEY_K:
				_debug_spawn_king_slime()
			KEY_1:
				_debug_force_attack("rebote")
			KEY_2:
				_debug_force_attack("embestida")
			KEY_3:
				_debug_force_attack("escupitajo")


func _debug_spawn_king_slime() -> void:
	var existing: Array = get_tree().get_nodes_in_group("enemies").filter(
		func(n: Node) -> bool: return n.name.begins_with("KingSlime") or (n.get_script() != null and str(n.get_script().resource_path).ends_with("king_slime.gd"))
	)
	if not existing.is_empty():
		print("DEBUG: King Slime ya existe — usa 1/2/3 para forzar ataques")
		return
	var players: Array = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		push_warning("DEBUG: no player found")
		return
	var player: Node3D = players[0]
	var king_scene: PackedScene = load("res://scenes/enemy/king_slime.tscn")
	if king_scene == null:
		push_error("DEBUG: king_slime.tscn no carga")
		return
	var king: Node3D = king_scene.instantiate()
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	add_child(king)
	# 14m ahead so the 3m-radius capsule cannot overlap the player on spawn.
	# y+0.5 keeps the boss grounded without capsule-edge touching the player above.
	king.global_position = player.global_position + fwd.normalized() * 14.0 + Vector3(0, 0.5, 0)
	print("DEBUG: King Slime spawned at ", king.global_position)


func _debug_force_attack(attack: String) -> void:
	var bosses: Array = get_tree().get_nodes_in_group("enemies").filter(
		func(n: Node) -> bool: return n.get_script() != null and str(n.get_script().resource_path).ends_with("king_slime.gd")
	)
	if bosses.is_empty():
		print("DEBUG: no hay King Slime — presiona K primero")
		return
	var boss: Node = bosses[0]
	if not boss.has_method("_debug_perform"):
		print("DEBUG: boss no expone _debug_perform — agregar al script")
		return
	boss._debug_perform(attack)
	print("DEBUG: forzado ataque=", attack)
