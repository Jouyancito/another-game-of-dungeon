extends RefCounted
class_name POISystem

# ── POI Data ───────────────────────────────────────────────────────────────────

class POI:
	var type: String
	var size: Vector2        # ancho × largo en metros
	var position: Vector3    # centro del POI en el mundo (Y = 0)
	var enemy_count: int
	var is_entrance: bool
	var is_boss: bool
	var is_oasis: bool       # the pond that every river ends in (P1 landmark)

	func _init(p_type: String, p_size: Vector2, p_pos: Vector3) -> void:
		type = p_type
		size = p_size
		position = p_pos
		enemy_count = 0
		is_entrance = false
		is_boss = false
		is_oasis = false

# ── POI Type Catalog ───────────────────────────────────────────────────────────

const POI_CATALOG: Dictionary = {
	# Anchor POIs (siempre presentes)
	"entrance":   { "size": Vector2(30, 30),  "enemy_count": 0,  "category": "anchor" },
	"boss":       { "size": Vector2(80, 80),  "enemy_count": 8,  "category": "anchor" },

	# Major POIs (3-5 por piso)
	"ruins":      { "size": Vector2(60, 60),  "enemy_count": 8,  "category": "major" },
	"camp":       { "size": Vector2(40, 40),  "enemy_count": 3,  "category": "major" },
	"giant_tree": { "size": Vector2(50, 50),  "enemy_count": 5,  "category": "major" },

	# Minor POIs (2-4 por piso)
	"altar":      { "size": Vector2(15, 15),  "enemy_count": 2,  "category": "minor" },
	"well":       { "size": Vector2(12, 12),  "enemy_count": 0,  "category": "minor" },
	"pond":       { "size": Vector2(25, 25),  "enemy_count": 2,  "category": "minor" },
}

# ── Constants ──────────────────────────────────────────────────────────────────

const MIN_EDGE_MARGIN: float   = 30.0
const MIN_POI_GAP: float       = 80.0
const BOSS_MIN_DISTANCE: float = 350.0
const MAX_PLACE_TRIES: int     = 500

# ── Public API ─────────────────────────────────────────────────────────────────

## P1 landmark geometry (game/docs/p1_generacion.md §2): king near the wall, entrance in the
## sector OPPOSITE the king, oasis (the low point every river ends in) in the central third off
## the entrance -> king line. Pure maths from the seed; coordinates in metres, origin = map
## centre, +x east, +z south, Vector2(x, z). `radius_func` maps an angle (rad) to the wall
## radius there; without it the wall is a circle of WALL_FRAC * map width.
## Biome-dependent landmarks (golem, bear, bandits) need the forest and rivers, so the level
## places them with the same rules through off_axis_count() / balanced() below.
const KING_R_FRAC: float = 0.86
const ENTRY_SECTOR: float = PI / 4.0
const ENTRY_R_MIN: float = 0.35
const ENTRY_R_MAX: float = 0.85
## The entrance snaps to a terrain vertex later (a few metres); keep the 350 m with room.
const ENTRY_KING_MARGIN: float = 8.0
const OASIS_MAX_R_FRAC: float = 0.45
const OASIS_OFF_AXIS: float = 60.0
const OFF_AXIS_MIN: float = 100.0
const MAX_EMPTY_ARC: float = TAU / 3.0
const BALANCE_TRIES: int = 60
const WALL_FRAC: float = 250.0 / 600.0


static func _wall_r(a: float, map_size: Vector2, radius_func: Callable) -> float:
	if radius_func.is_valid():
		return float(radius_func.call(a))
	return map_size.x * WALL_FRAC


static func landmarks(p_seed: int, map_size: Vector2, radius_func: Callable = Callable()) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = p_seed + 7919   # own stream: never shifts the POI draws
	var ak: float = rng.randf_range(0.0, TAU)
	var king: Vector2 = Vector2(cos(ak), sin(ak)) * KING_R_FRAC * _wall_r(ak, map_size, radius_func)
	var entry: Vector2 = Vector2.ZERO
	var ae: float = ak + PI
	for _i in range(200):
		ae = ak + PI + rng.randf_range(-ENTRY_SECTOR, ENTRY_SECTOR)
		entry = Vector2(cos(ae), sin(ae)) * rng.randf_range(ENTRY_R_MIN, ENTRY_R_MAX) * _wall_r(ae, map_size, radius_func)
		if king.distance_to(entry) >= BOSS_MIN_DISTANCE + ENTRY_KING_MARGIN:
			break
	var oasis: Vector2 = Vector2.ZERO
	for _i in range(500):
		var a: float = rng.randf_range(0.0, TAU)
		var r: float = map_size.x * WALL_FRAC * OASIS_MAX_R_FRAC * sqrt(rng.randf())
		var cand: Vector2 = Vector2(cos(a), sin(a)) * r
		if _dist_to_segment(cand, entry, king) >= OASIS_OFF_AXIS:
			oasis = cand
			break
	return {"king": king, "entry": entry, "oasis": oasis, "ak": ak, "ae": ae}


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## At least 2 of oasis / bear / golem / bandits sit >= OFF_AXIS_MIN from the entrance -> king line.
static func off_axis_count(m: Dictionary) -> int:
	var n: int = 0
	for k in ["oasis", "bear", "golem", "bandits"]:
		if m.get(k) != null and _dist_to_segment(m[k], m["entry"], m["king"]) >= OFF_AXIS_MIN:
			n += 1
	return n


## Golem, bear and bandits are not all on one side of the entrance -> king axis, and around the
## centre no arc wider than MAX_EMPTY_ARC is empty among entrance, king and those three.
static func balanced(m: Dictionary) -> bool:
	var opt: Array = []
	for k in ["golem", "bear", "bandits"]:
		if m.get(k) == null:
			return false
		opt.append(m[k])
	var e: Vector2 = m["entry"]
	var k2: Vector2 = m["king"]
	var sides: Dictionary = {}
	for p in opt:
		sides[(k2.x - e.x) * (p.y - e.y) - (k2.y - e.y) * (p.x - e.x) > 0.0] = true
	if sides.size() < 2:
		return false
	var angs: Array = []
	for p in opt + [e, k2]:
		angs.append(atan2(p.y, p.x))
	angs.sort()
	var worst: float = angs[0] + TAU - angs[angs.size() - 1]
	for i in range(angs.size() - 1):
		worst = maxf(worst, angs[i + 1] - angs[i])
	return worst <= MAX_EMPTY_ARC


## The p1_generacion.md §2 acceptance rules for one layout (rivers are checked by the level).
static func check(m: Dictionary) -> Dictionary:
	var five: bool = true
	for k in ["king", "entry", "oasis", "bear", "golem", "bandits"]:
		five = five and m.get(k) != null
	return {
		"5 hitos": five,
		"rey-entrada >= 350 m": (m["king"] as Vector2).distance_to(m["entry"]) >= BOSS_MIN_DISTANCE,
		"2+ hitos fuera del eje": off_axis_count(m) >= 2,
		"reparto equilibrado": balanced(m),
	}


## Entrance position (Vector3, y = 0). One place, two readers: the level carves the antechamber
## from this before the POIs exist, and generate_pois() uses the same point.
static func entrance_position(p_seed: int, map_size: Vector2, radius_func: Callable = Callable()) -> Vector3:
	var e: Vector2 = landmarks(p_seed, map_size, radius_func)["entry"]
	return Vector3(e.x, 0.0, e.y)


static func _inside_border(pos: Vector3, border_func: Callable) -> bool:
	if not border_func.is_valid():
		return true
	return bool(border_func.call(pos))


## `radius_func` (angle rad -> wall radius) shapes the P1 landmark layout; `extra` are POIs the
## level already placed (golem-adjacent bandit camp) so the random POIs keep their gap from them.
func generate_pois(p_seed: int, map_size: Vector2, border_func: Callable = Callable(),
		radius_func: Callable = Callable(), extra: Array = []) -> Array[POI]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = p_seed

	var pois: Array[POI] = []
	var lm: Dictionary = landmarks(p_seed, map_size, radius_func)

	# -- Entrance: opposite the king --
	var entrance_def: Dictionary = POI_CATALOG["entrance"]
	var entrance: POI = POI.new("entrance", entrance_def["size"] as Vector2, Vector3(lm["entry"].x, 0.0, lm["entry"].y))
	entrance.is_entrance = true
	entrance.enemy_count = entrance_def["enemy_count"]
	pois.append(entrance)

	# -- Boss: the king's landmark, near the wall --
	var boss_def: Dictionary = POI_CATALOG["boss"]
	var boss_poi: POI = POI.new("boss", boss_def["size"] as Vector2, Vector3(lm["king"].x, 0.0, lm["king"].y))
	boss_poi.is_boss = true
	boss_poi.enemy_count = boss_def["enemy_count"]
	pois.append(boss_poi)

	for e in extra:
		pois.append(e as POI)

	# -- Major POIs (3-5) --
	var major_types: Array = _get_types_by_category("major")
	var major_count: int = rng.randi_range(3, 5)
	for i in range(major_count):
		var poi_type: String = major_types[rng.randi() % major_types.size()]
		_try_place_poi(poi_type, pois, rng, map_size, border_func)

	# -- Minor POIs (2-4) --
	var minor_types: Array = _get_types_by_category("minor")
	var minor_count: int = rng.randi_range(2, 4)
	# The guaranteed pond IS the oasis: the low point of the terrain where every river ends.
	# (It also keeps the old guarantee: every seed has one pond.)
	var oasis_def: Dictionary = POI_CATALOG["pond"]
	var oasis: POI = POI.new("pond", oasis_def["size"] as Vector2, Vector3(lm["oasis"].x, 0.0, lm["oasis"].y))
	oasis.enemy_count = oasis_def["enemy_count"]
	oasis.is_oasis = true
	pois.append(oasis)
	for i in range(minor_count - 1):
		var poi_type: String = minor_types[rng.randi() % minor_types.size()]
		_try_place_poi(poi_type, pois, rng, map_size, border_func)

	return pois

# ── Private helpers ────────────────────────────────────────────────────────────

func _get_types_by_category(category: String) -> Array:
	var result: Array = []
	for key: String in POI_CATALOG:
		if POI_CATALOG[key]["category"] == category:
			result.append(key)
	return result

func _try_place_poi(poi_type: String, pois: Array[POI], rng: RandomNumberGenerator, map_size: Vector2, border_func: Callable) -> void:
	var def: Dictionary = POI_CATALOG[poi_type] as Dictionary
	var poi_size: Vector2 = def["size"] as Vector2
	for _t in range(MAX_PLACE_TRIES):
		var rx: float = rng.randf_range(-map_size.x * 0.4 + poi_size.x * 0.5,
									map_size.x * 0.4 - poi_size.x * 0.5)
		var rz: float = rng.randf_range(-map_size.y * 0.4 + poi_size.y * 0.5,
									map_size.y * 0.4 - poi_size.y * 0.5)
		var candidate_pos: Vector3 = Vector3(rx, 0.0, rz)
		var candidate: POI = POI.new(poi_type, poi_size, candidate_pos)
		if _no_overlap(candidate, pois) and _is_inside_border(candidate_pos, border_func):
			candidate.enemy_count = def["enemy_count"]
			pois.append(candidate)
			return
	push_warning("POISystem: no se pudo colocar POI '%s'" % poi_type)

## Delega en la versión estática: dos copias de la misma comprobación de borde es
## exactamente la clase de duplicado que después se arregla en una sola.
func _is_inside_border(pos: Vector3, border_func: Callable) -> bool:
	return _inside_border(pos, border_func)

func _no_overlap(candidate: POI, existing: Array[POI]) -> bool:
	for other in existing:
		var min_x: float = (candidate.size.x + other.size.x) * 0.5 + MIN_POI_GAP
		var min_z: float = (candidate.size.y + other.size.y) * 0.5 + MIN_POI_GAP
		var dx: float = abs(candidate.position.x - other.position.x)
		var dz: float = abs(candidate.position.z - other.position.z)
		if dx < min_x and dz < min_z:
			return false
	return true
