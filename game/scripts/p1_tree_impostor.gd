class_name P1TreeImpostor
extends RefCounted
## Far-LOD tree impostors baked FROM THE REAL TREE MESHES (Joan, round 2: the far tree must be the
## same tree reduced, not a different blob). One side view per species is rendered at runtime into a
## texture through a SubViewport (transparent background, same sun/ambient as the level) and drawn
## as a Y-locked billboard (p1_far_tree.gdshader) that dither-fades in over the band where the real
## mesh dither-fades out. Returns {} when there is no renderer (headless tests).

const SIZE: int = 256


## Merged AABB of every MeshInstance3D under `root`, in `root`'s local space.
static func local_aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var t: Transform3D = Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != root:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var ab: AABB = t * mi.get_aabb()
		out = ab if first else out.merge(ab)
		first = false
	return out


## Bakes `scene` (placed at its own origin, scale 1). Result: {"tex": ImageTexture, "size": float,
## "yoff": float} where `size` is the world metres the square quad must span and `yoff` the quad
## centre's height above the tree's origin.
static func bake(host: Node, scene: PackedScene) -> Dictionary:
	var out: Array = await bake_many(host, [scene])
	return out[0]


## Same as bake() for several scenes at once: every SubViewport is created up front and they all
## render in the SAME 3 frames, instead of 3-4 frames per species (16 species = ~4 s of a heavy
## scene at 15 fps). Returns one Dictionary per input scene, {} where the bake failed.
static func bake_many(host: Node, scenes: Array) -> Array:
	var results: Array = []
	results.resize(scenes.size())
	for i in range(scenes.size()):
		results[i] = {}
	if DisplayServer.get_name() == "headless":
		return results
	var pending: Array = []   # [index, SubViewport, extent, centre_y]
	for i in range(scenes.size()):
		var entry: Array = _setup_one(host, scenes[i] as PackedScene)
		if not entry.is_empty():
			pending.append([i] + entry)
	for _f in range(3):
		if not is_instance_valid(host) or not host.is_inside_tree():
			return results
		await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	for e in pending:
		var vp: SubViewport = e[1]
		if not is_instance_valid(vp):
			continue
		var img: Image = vp.get_texture().get_image()
		vp.queue_free()
		if img == null or img.is_empty():
			continue
		img.convert(Image.FORMAT_RGBA8)
		img.generate_mipmaps()
		results[e[0]] = {"tex": ImageTexture.create_from_image(img), "size": e[2], "yoff": e[3]}
	return results


## Builds the SubViewport + scene + light + camera. Returns [vp, extent, centre_y] or [].
static func _setup_one(host: Node, scene: PackedScene) -> Array:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(vp)
	var inst := scene.instantiate() as Node3D
	if inst == null:
		vp.queue_free()
		return []
	vp.add_child(inst)
	var ab: AABB = local_aabb(inst)
	if ab.size.y < 0.1:
		vp.queue_free()
		return []
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.66, 0.77)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 25.0, 0.0)
	sun.light_energy = 1.7
	sun.light_color = Color(0.99, 0.93, 0.81)
	vp.add_child(sun)
	var extent: float = maxf(ab.size.y, maxf(ab.size.x, ab.size.z)) * 1.06
	var centre: Vector3 = ab.get_center()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = extent
	cam.near = 0.1
	cam.far = extent * 4.0 + 20.0
	cam.position = Vector3(centre.x, centre.y, centre.z + extent * 2.0 + 10.0)
	vp.add_child(cam)
	cam.current = true
	return [vp, extent, centre.y]
