extends GutTest
## P1 landmark geometry (game/docs/p1_generacion.md §2): entrance opposite the king, 350 m apart,
## oasis in the central third off the entrance -> king line. Pure maths, no scene. The biome rules
## (bear in forest, golem clearing, bandits by a river, rivers end in the oasis) need the level
## and are swept by scenes/dev/p1_layout_sweep.tscn.

const SEEDS: int = 200
const MAP: Vector2 = Vector2(780.0, 780.0)


func test_entrance_is_in_the_sector_opposite_the_king() -> void:
	for sd in range(SEEDS):
		var m: Dictionary = POISystem.landmarks(sd, MAP)
		var ak: float = atan2(m["king"].y, m["king"].x)
		var ae: float = atan2(m["entry"].y, m["entry"].x)
		var off: float = absf(angle_difference(ae, ak + PI))
		assert_lte(off, POISystem.ENTRY_SECTOR + 0.001, "seed %d: entrance %.1f deg off the opposite" % [sd, rad_to_deg(off)])


func test_king_and_entrance_keep_boss_min_distance() -> void:
	for sd in range(SEEDS):
		var m: Dictionary = POISystem.landmarks(sd, MAP)
		assert_gte((m["king"] as Vector2).distance_to(m["entry"]), POISystem.BOSS_MIN_DISTANCE, "seed %d" % sd)


func test_oasis_is_central_and_off_the_axis() -> void:
	for sd in range(SEEDS):
		var m: Dictionary = POISystem.landmarks(sd, MAP)
		assert_lte((m["oasis"] as Vector2).length(), MAP.x * POISystem.WALL_FRAC * POISystem.OASIS_MAX_R_FRAC + 0.001, "seed %d central third" % sd)
		assert_gte(POISystem._dist_to_segment(m["oasis"], m["entry"], m["king"]), POISystem.OASIS_OFF_AXIS - 0.001, "seed %d off axis" % sd)


func test_generated_pois_use_the_landmarks() -> void:
	var system := POISystem.new()
	for sd in range(0, SEEDS, 10):
		var m: Dictionary = POISystem.landmarks(sd, MAP)
		var pois: Array = system.generate_pois(sd, MAP)
		var entrance: POISystem.POI = null
		var boss: POISystem.POI = null
		var oasis: POISystem.POI = null
		for p in pois:
			var poi: POISystem.POI = p
			entrance = poi if poi.is_entrance else entrance
			boss = poi if poi.is_boss else boss
			oasis = poi if poi.is_oasis else oasis
		assert_not_null(entrance, "seed %d entrance" % sd)
		assert_not_null(boss, "seed %d boss" % sd)
		assert_not_null(oasis, "seed %d oasis" % sd)
		assert_eq(Vector2(boss.position.x, boss.position.z), m["king"], "seed %d boss = king landmark" % sd)
		assert_eq(Vector2(entrance.position.x, entrance.position.z), m["entry"], "seed %d entrance = entry landmark" % sd)
		assert_eq(oasis.type, "pond", "seed %d oasis is the pond" % sd)


func test_balance_rule_rejects_a_one_sided_layout() -> void:
	# The control the oracle ran: golem, bear and bandits all on one side of the axis must FAIL.
	var m := {"entry": Vector2(-200, 0), "king": Vector2(250, 0),
		"golem": Vector2(0, 100), "bear": Vector2(50, 150), "bandits": Vector2(-50, 120)}
	assert_false(POISystem.balanced(m), "all three on the same side must not be balanced")
	m["bandits"] = Vector2(-50, -120)
	assert_true(POISystem.balanced(m), "one on each side with no arc over 120 deg must be balanced")
