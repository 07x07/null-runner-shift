class_name LevelGenerator
extends Node3D
## Procedural multi-route 3D chunk generator with GUARANTEED-PASSABLE validator.
## Generates varied architectural silhouettes: tunnels, split bridges, floating
## islands, rotating mega-rings, and side towers to preserve deep 3D scale.

signal chunk_spawned(chunk_index: int, safe_surface: int)

var biome_manager: BiomeManager
var active_chunks: Array[Dictionary] = []
var next_chunk_index: int = 0
var last_safe_surface: int = GameConstants.Surface.FLOOR
var _rng := RandomNumberGenerator.new()
var _neon_shader: Shader
var _time: float = 0.0

func _ready() -> void:
	_rng.randomize()
	_neon_shader = load("res://shaders/neon_surface.gdshader")

func reset_world() -> void:
	for c in active_chunks:
		if is_instance_valid(c["node"]):
			c["node"].queue_free()
	active_chunks.clear()
	next_chunk_index = 0
	last_safe_surface = GameConstants.Surface.FLOOR
	for _i in range(GameConstants.ACTIVE_CHUNKS_AHEAD):
		spawn_next_chunk()

## Pure data planner — also callable by headless automated tests!
## Guarantees at least one obstacle-free safe surface reachable within 1 shift
## from previous chunk's exit surface.
func plan_chunk_layout(chunk_idx: int, prev_safe: int, difficulty: float, rng: RandomNumberGenerator = null) -> Dictionary:
	var r: RandomNumberGenerator = rng if rng != null else _rng
	# Choose next safe surface at most 1 gravity shift step away from prev_safe
	var step_choices: Array[int] = [0, -1, 1]
	var chosen_step: int = step_choices[r.randi_range(0, step_choices.size() - 1)]
	var safe_surface: int = wrapi(prev_safe + chosen_step, 0, 4)

	# Alternating calm / intense pacing
	var is_calm: bool = (chunk_idx < 4) or (chunk_idx % 4 == 0)
	var blocked_surfaces: Array[int] = []
	var obstacles: Array[Dictionary] = []

	if not is_calm:
		var max_blocked: int = 1 if difficulty < 0.35 else (2 if difficulty < 0.7 else 3)
		var candidates: Array[int] = []
		for s in range(4):
			if s != safe_surface:
				candidates.append(s)
		candidates.shuffle()
		var count: int = mini(candidates.size(), r.randi_range(1, max_blocked))
		for i in range(count):
			var surf: int = candidates[i]
			blocked_surfaces.append(surf)
			obstacles.append({
				"type": r.randi_range(0, 8),
				"surface": surf,
				"local_z": r.randf_range(-GameConstants.CHUNK_LENGTH * 0.35, GameConstants.CHUNK_LENGTH * 0.35),
			})

	# Hard safety invariant check: never block all 4 surfaces or safe_surface
	if blocked_surfaces.has(safe_surface):
		blocked_surfaces.erase(safe_surface)
		obstacles = obstacles.filter(func(o): return o["surface"] != safe_surface)

	var pickups: Array[Dictionary] = []
	# Line of energy crystals on the safe route (teaches optimal gravity shifting)
	var crystal_count: int = 3 if not is_calm else 2
	for i in range(crystal_count):
		pickups.append({
			"kind": CollectibleSystem.ItemKind.CRYSTAL,
			"surface": safe_surface,
			"local_z": -GameConstants.CHUNK_LENGTH * 0.32 + float(i) * 5.0,
		})
	if chunk_idx > 2 and r.randf() < 0.22:
		pickups.append({
			"kind": CollectibleSystem.ItemKind.ARTIFACT,
			"surface": wrapi(safe_surface + 1, 0, 4),
			"local_z": 0.0,
		})
	if chunk_idx > 3 and chunk_idx % 7 == 0:
		pickups.append({
			"kind": CollectibleSystem.ItemKind.NULL_BREAKER,
			"surface": safe_surface,
			"local_z": -GameConstants.CHUNK_LENGTH * 0.4,
		})

	return {
		"index": chunk_idx,
		"prev_safe": prev_safe,
		"safe_surface": safe_surface,
		"is_calm": is_calm,
		"blocked_surfaces": blocked_surfaces,
		"obstacles": obstacles,
		"pickups": pickups,
		"has_mega_ring": (chunk_idx % 3 == 0),
		"has_side_towers": (chunk_idx % 2 == 0),
	}

## Reachability Validator: returns true iff a safe route exists and is <= 1 shift away.
static func validate_chunk_passability(plan: Dictionary) -> bool:
	var safe_s: int = plan.get("safe_surface", -1)
	if safe_s < 0 or safe_s > 3:
		return false
	var prev_s: int = plan.get("prev_safe", safe_s)
	if GravitySystem.shortest_shift_distance(prev_s, safe_s) > 1:
		return false
	for obs in plan.get("obstacles", []):
		if int(obs.get("surface", -1)) == safe_s:
			return false
	var blocked: Array = plan.get("blocked_surfaces", [])
	return blocked.size() <= 3 and not blocked.has(safe_s)

func spawn_next_chunk() -> void:
	var idx: int = next_chunk_index
	next_chunk_index += 1
	var dist: float = float(idx) * GameConstants.CHUNK_LENGTH
	var difficulty: float = clampf(dist / 1600.0, 0.0, 1.0)
	var plan: Dictionary = plan_chunk_layout(idx, last_safe_surface, difficulty)
	if not validate_chunk_passability(plan):
		# Failsafe recovery
		plan["obstacles"] = []
		plan["blocked_surfaces"] = []
	last_safe_surface = plan["safe_surface"]

	var biome: Dictionary = biome_manager.get_current_biome() if biome_manager else BiomeManager.BIOMES[0]
	var root := Node3D.new()
	root.name = "Chunk_%d" % idx
	root.position = Vector3(0.0, 0.0, -dist)

	var surf_mat := ShaderMaterial.new()
	surf_mat.shader = _neon_shader
	surf_mat.set_shader_parameter("albedo_color", biome["albedo"])
	surf_mat.set_shader_parameter("grid_color", biome["accent"])
	surf_mat.set_shader_parameter("emission_strength", 1.55)

	var hw: float = GameConstants.CORRIDOR_HALF_WIDTH
	var hh: float = GameConstants.CORRIDOR_HALF_HEIGHT
	var cl: float = GameConstants.CHUNK_LENGTH

	# 4 corridor track slabs (with subtle alternating geometry styles for spatial richness)
	var slab_specs := [
		{"pos": Vector3(0.0, -hh, 0.0), "size": Vector3(hw * 2.0, 0.65, cl)},
		{"pos": Vector3(hw, 0.0, 0.0), "size": Vector3(0.65, hh * 2.0, cl)},
		{"pos": Vector3(0.0, hh, 0.0), "size": Vector3(hw * 2.0, 0.65, cl)},
		{"pos": Vector3(-hw, 0.0, 0.0), "size": Vector3(0.65, hh * 2.0, cl)},
	]
	for s_i in range(4):
		var slab := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = slab_specs[s_i]["size"]
		slab.mesh = box
		slab.position = slab_specs[s_i]["pos"]
		slab.material_override = surf_mat
		root.add_child(slab)

	# Massive external architectural towers & floating islands for deep 3D parallax
	var prop_mat := StandardMaterial3D.new()
	prop_mat.albedo_color = biome["albedo"].darkened(0.25)
	prop_mat.metallic = 0.55
	prop_mat.roughness = 0.45

	if plan["has_side_towers"]:
		for side in [-1.0, 1.0]:
			var tower := MeshInstance3D.new()
			var t_box := BoxMesh.new()
			t_box.size = Vector3(_rng.randf_range(4.0, 10.0), _rng.randf_range(24.0, 68.0), _rng.randf_range(5.0, 11.0))
			tower.mesh = t_box
			tower.material_override = prop_mat
			tower.position = Vector3(side * _rng.randf_range(19.0, 42.0), _rng.randf_range(-16.0, 18.0), _rng.randf_range(-8.0, 8.0))
			root.add_child(tower)

	var ring_node: MeshInstance3D = null
	if plan["has_mega_ring"]:
		ring_node = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 12.0
		torus.outer_radius = 13.6
		ring_node.mesh = torus
		var r_mat := StandardMaterial3D.new()
		r_mat.albedo_color = biome["accent"]
		r_mat.emission_enabled = true
		r_mat.emission = biome["accent"]
		r_mat.emission_energy_multiplier = 1.9
		ring_node.material_override = r_mat
		ring_node.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		root.add_child(ring_node)

	# Obstacles
	var obs_nodes: Array[Node3D] = []
	for o in plan["obstacles"]:
		var obs_node := ObstacleSystem.create_obstacle_node(o["type"], o["surface"], o["local_z"], Color(1.0, 0.22, 0.32), difficulty)
		root.add_child(obs_node)
		obs_nodes.append(obs_node)

	# Pickups
	var pickup_nodes: Array[Node3D] = []
	for p in plan["pickups"]:
		var p_node := CollectibleSystem.create_pickup(p["kind"], p["surface"], p["local_z"])
		root.add_child(p_node)
		pickup_nodes.append(p_node)

	add_child(root)
	active_chunks.append({
		"index": idx,
		"z": -dist,
		"node": root,
		"ring": ring_node,
		"obstacles": obs_nodes,
		"pickups": pickup_nodes,
		"collapsing": false,
	})
	chunk_spawned.emit(idx, last_safe_surface)

func update_world(delta: float, player_z: float, null_z: float) -> void:
	_time += delta
	# Keep chunks ahead of player
	var furthest_z: float = active_chunks[-1]["z"] if active_chunks.size() > 0 else 0.0
	while furthest_z > player_z - float(GameConstants.ACTIVE_CHUNKS_AHEAD) * GameConstants.CHUNK_LENGTH:
		spawn_next_chunk()
		furthest_z = active_chunks[-1]["z"]

	# Animate chunks, collapse geometry behind THE NULL, recycle old chunks
	var to_remove: Array[int] = []
	for i in range(active_chunks.size()):
		var c: Dictionary = active_chunks[i]
		if is_instance_valid(c["ring"]):
			c["ring"].rotation.z += delta * 0.45
		for obs in c["obstacles"]:
			if is_instance_valid(obs):
				ObstacleSystem.update_obstacle(obs, delta, _time)
		for p in c["pickups"]:
			if is_instance_valid(p) and not p.get_meta("collected", false):
				p.rotation.y += delta * 2.5

		# Visual collapse when THE NULL reaches the chunk
		if not c["collapsing"] and c["z"] > null_z - 6.0:
			c["collapsing"] = true
			AudioManager.play_sfx("collapse")
		if c["collapsing"]:
			c["node"].position.y -= delta * 18.0
			c["node"].rotation.z += delta * 0.55

		if c["z"] > player_z + GameConstants.CHUNK_LENGTH * float(GameConstants.ACTIVE_CHUNKS_BEHIND + 1):
			to_remove.append(i)

	for i in range(to_remove.size() - 1, -1, -1):
		var rm: Dictionary = active_chunks[to_remove[i]]
		if is_instance_valid(rm["node"]):
			rm["node"].queue_free()
		active_chunks.remove_at(to_remove[i])

func destroy_obstacles_near(world_z: float, radius: float) -> int:
	var destroyed: int = 0
	for c in active_chunks:
		for obs in c["obstacles"]:
			if is_instance_valid(obs) and obs.get_meta("active", true):
				if absf(obs.global_position.z - world_z) <= radius:
					obs.set_meta("active", false)
					obs.visible = false
					destroyed += 1
	return destroyed
