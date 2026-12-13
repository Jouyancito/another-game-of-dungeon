class_name P1Pillar
extends RefCounted
## Irregular rock pillar for the floor-1 tower (Joan, 2026-11-28 round 2: load-bearing but "perfect
## cylinders"). Built from stacked rings whose radius is displaced by 3D noise (lumps), horizontal
## strata (each layer a little wider/narrower, with sharp steps), and per-vertex facet jitter, with a
## flared base and capital. Flat-shaded so the facets read. Own RNG/noise: never touches the level's.

const SIDES: int = 22
const RING_STEP_M: float = 2.6


## Mesh of a pillar standing on y=0 (base buried 2 m below) up to `height`, radius `radius` at the shaft.
static func build_mesh(radius: float, height: float, seed_i: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var noise := FastNoiseLite.new()
	noise.seed = seed_i
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.11
	var y0: float = -2.0
	var y1: float = height + 3.0
	var rings: int = maxi(int(ceil((y1 - y0) / RING_STEP_M)), 6)
	# Strata: a radius offset per layer, stepped (smoothstep over a short span) so it reads as beds.
	var layer_off: Array[float] = []
	for _i in range(rings + 2):
		layer_off.append(rng.randf_range(-0.09, 0.09))
	var grid: Array = []
	for ri in range(rings + 1):
		var t: float = float(ri) / float(rings)
		var y: float = lerpf(y0, y1, t)
		var li: int = int(floor(float(ri) * 0.5))
		var lf: float = smoothstep(0.0, 0.35, fposmod(float(ri) * 0.5, 1.0))
		var strata: float = lerpf(layer_off[li], layer_off[li + 1], lf)
		var hy: float = y - 0.0   # height above the foot
		# Flared foot and capital: wider where it meets the ground/roof (it has to look load-bearing).
		var flare: float = 1.0 + 0.28 * exp(-maxf(hy, 0.0) / 5.0) + 0.26 * exp(-maxf(height + 1.0 - hy, 0.0) / 5.0)
		var row: Array = []
		for si in range(SIDES):
			var a: float = TAU * float(si) / float(SIDES)
			var ca: float = cos(a)
			var sa: float = sin(a)
			var lump: float = noise.get_noise_3d(ca * radius * 0.5, y * 1.0, sa * radius * 0.5) * 0.3
			var broad: float = noise.get_noise_3d(ca * 3.0 + 40.0, y * 0.35, sa * 3.0) * 0.12
			var facet: float = rng.randf_range(-0.045, 0.045)
			var r: float = radius * flare * (1.0 + strata + lump + broad + facet)
			# Slight lean of the whole column per ring so the axis is not a perfect line.
			var lean := Vector2(noise.get_noise_2d(y * 0.05, 7.0), noise.get_noise_2d(y * 0.05, 19.0)) * radius * 0.12
			row.append(Vector3(ca * r + lean.x, y, sa * r + lean.y))
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)   # flat shading: facets
	for ri in range(rings):
		for si in range(SIDES):
			var s2: int = (si + 1) % SIDES
			var a: Vector3 = grid[ri][si]
			var b: Vector3 = grid[ri][s2]
			var c: Vector3 = grid[ri + 1][si]
			var d: Vector3 = grid[ri + 1][s2]
			for v in [a, c, d, a, d, b]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## MeshInstance3D + static trimesh collider (layer 1, world) for one pillar. Position it with its
## base at the ground point; the caller sets the material.
static func build_node(radius: float, height: float, seed_i: int, mat: Material) -> Node3D:
	var mesh: ArrayMesh = build_mesh(radius, height, seed_i)
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "PillarMesh"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "PillarBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.data = mesh.get_faces()
	cs.shape = shape
	body.add_child(cs)
	root.add_child(body)
	return root
