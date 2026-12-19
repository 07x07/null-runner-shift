class_name ObstacleSystem
extends RefCounted
## Builds and updates all 9 obstacle types inside procedural chunks:
## crumbling platforms, rotating beams, laser barriers, energy walls,
## moving geometric blocks, spatial gaps, delayed-activation traps,
## disappearing bridges, and chasing energy waves.

static func create_obstacle_node(obs_type: int, surface: int, local_z: float, accent: Color, difficulty: float) -> Node3D:
	var holder := Node3D.new()
	holder.set_meta("obstacle_type", obs_type)
	holder.set_meta("surface", surface)
	holder.set_meta("active", true)
	holder.set_meta("near_miss_awarded", false)
	holder.set_meta("phase", randf() * TAU)
	holder.set_meta("speed", 1.2 + difficulty * 0.9)

	var xy := GameConstants.surface_anchor_xy(surface, GameConstants.CORRIDOR_HALF_WIDTH, GameConstants.CORRIDOR_HALF_HEIGHT, 0.75)
	var roll := GameConstants.surface_roll_angle(surface)
	holder.position = Vector3(xy.x, xy.y, local_z)
	holder.rotation = Vector3(0.0, 0.0, roll)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = accent
	mat.emission_enabled = true
	mat.emission = accent
	mat.emission_energy_multiplier = 2.4

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.14, 0.1, 0.18)
	dark_mat.metallic = 0.65
	dark_mat.roughness = 0.3

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "HazardMesh"

	match obs_type:
		GameConstants.ObstacleType.CRUMBLING_PLATFORM:
			var b := BoxMesh.new()
			b.size = Vector3(4.2, 0.6, 5.0)
			mesh_inst.mesh = b
			var c_mat := dark_mat.duplicate()
			c_mat.albedo_color = Color(0.32, 0.16, 0.12)
			mesh_inst.material_override = c_mat
			mesh_inst.position.y = -0.7
		GameConstants.ObstacleType.ROTATING_BEAM:
			var b := BoxMesh.new()
			b.size = Vector3(6.8, 0.55, 0.55)
			mesh_inst.mesh = b
			mesh_inst.material_override = mat
			mesh_inst.position.y = 1.6
		GameConstants.ObstacleType.LASER_BARRIER:
			var b := BoxMesh.new()
			b.size = Vector3(5.6, 2.2, 0.22)
			mesh_inst.mesh = b
			var l_mat := mat.duplicate()
			l_mat.albedo_color = Color(1.0, 0.16, 0.32)
			l_mat.emission = Color(1.0, 0.12, 0.28)
			l_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			l_mat.albedo_color.a = 0.82
			mesh_inst.material_override = l_mat
		GameConstants.ObstacleType.ENERGY_WALL:
			var b := BoxMesh.new()
			b.size = Vector3(4.8, 2.8, 0.9)
			mesh_inst.mesh = b
			mesh_inst.material_override = mat
		GameConstants.ObstacleType.MOVING_BLOCK:
			var b := BoxMesh.new()
			b.size = Vector3(2.4, 2.2, 2.6)
			mesh_inst.mesh = b
			mesh_inst.material_override = dark_mat
		GameConstants.ObstacleType.SPATIAL_GAP:
			# Represented visually by glowing warning borders flanking a gap
			var b := BoxMesh.new()
			b.size = Vector3(4.6, 0.18, 4.2)
			mesh_inst.mesh = b
			var g_mat := StandardMaterial3D.new()
			g_mat.albedo_color = Color(0.02, 0.0, 0.04)
			g_mat.emission_enabled = true
			g_mat.emission = Color(0.65, 0.12, 1.0)
			g_mat.emission_energy_multiplier = 1.5
			mesh_inst.material_override = g_mat
			mesh_inst.position.y = -0.65
		GameConstants.ObstacleType.DELAYED_TRAP:
			var b := CylinderMesh.new()
			b.top_radius = 1.6
			b.bottom_radius = 1.6
			b.height = 0.4
			mesh_inst.mesh = b
			var d_mat := mat.duplicate()
			d_mat.albedo_color = Color(1.0, 0.62, 0.08)
			d_mat.emission = Color(1.0, 0.62, 0.08)
			mesh_inst.material_override = d_mat
		GameConstants.ObstacleType.DISAPPEARING_BRIDGE:
			var b := BoxMesh.new()
			b.size = Vector3(3.8, 0.4, 6.2)
			mesh_inst.mesh = b
			var br_mat := mat.duplicate()
			br_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			br_mat.albedo_color.a = 0.55
			mesh_inst.material_override = br_mat
			mesh_inst.position.y = -0.6
		GameConstants.ObstacleType.ENERGY_WAVE:
			var b := TorusMesh.new()
			b.inner_radius = 1.8
			b.outer_radius = 2.2
			mesh_inst.mesh = b
			mesh_inst.material_override = mat
			mesh_inst.position.y = 0.8

	holder.add_child(mesh_inst)
	return holder

static func update_obstacle(obs: Node3D, delta: float, time_sec: float) -> void:
	if not obs.get_meta("active", true):
		return
	var obs_type: int = obs.get_meta("obstacle_type", 0)
	var phase: float = obs.get_meta("phase", 0.0)
	var spd: float = obs.get_meta("speed", 1.5)
	var mesh_node := obs.get_node_or_null("HazardMesh") as MeshInstance3D
	if not mesh_node:
		return

	match obs_type:
		GameConstants.ObstacleType.ROTATING_BEAM:
			mesh_node.rotation.z += delta * (1.8 + spd * 0.55)
		GameConstants.ObstacleType.MOVING_BLOCK:
			mesh_node.position.x = sin(time_sec * spd + phase) * 2.2
		GameConstants.ObstacleType.DELAYED_TRAP:
			var pulse: float = 0.5 + 0.5 * sin(time_sec * (spd * 2.2) + phase)
			mesh_node.scale = Vector3(1.0, 0.6 + pulse * 3.8, 1.0)
		GameConstants.ObstacleType.DISAPPEARING_BRIDGE:
			var visible_wave: bool = sin(time_sec * spd + phase) > -0.25
			mesh_node.visible = visible_wave
		GameConstants.ObstacleType.ENERGY_WAVE:
			mesh_node.position.z = sin(time_sec * spd * 1.4 + phase) * 4.0
			mesh_node.rotation.y += delta * 2.8
		GameConstants.ObstacleType.CRUMBLING_PLATFORM:
			mesh_node.rotation.x = sin(time_sec * 18.0 + phase) * 0.025
