class_name PlayerController
extends Node3D
## Original futuristic runner hero with glowing energy core, articulated limb struts,
## physical 4-surface gravity shifting, energy pulse, trail particles, and hit reaction.

signal gravity_shifted(surface: int)
signal pulse_activated(origin: Vector3, is_null_breaker: bool)
signal player_hit(hazard_type: String)
signal player_died(reason: String)
signal energy_changed(charge: float, ready: bool)

var gravity_system: GravitySystem = GravitySystem.new()
var forward_speed: float = GameConstants.BASE_FORWARD_SPEED
var is_alive: bool = true
var invuln_timer: float = 0.0
var pulse_cooldown: float = 0.0
var null_breakers: int = 1
var energy_charge: float = 100.0
var external_hero_model: Node3D = null
var hit_flash_timer: float = 0.0
var run_cycle: float = 0.0
var active_skin: Dictionary = GameConstants.SKINS[0]

# Visual components built procedurally (compact futuristic silhouette, NOT a sphere)
var visual_rig: Node3D
var torso_mesh: MeshInstance3D
var head_visor: MeshInstance3D
var energy_core: MeshInstance3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var left_wing: MeshInstance3D
var right_wing: MeshInstance3D
var trail_particles: GPUParticles3D
var shift_particles: GPUParticles3D
var pulse_ring: MeshInstance3D
var core_light: OmniLight3D

var _pulse_anim_timer: float = 0.0
var _pulse_mat: StandardMaterial3D
var _core_mat: ShaderMaterial
var _shell_mat: StandardMaterial3D
var _accent_mat: StandardMaterial3D

func _ready() -> void:
	_build_hero_mesh()
	gravity_system.surface_changed.connect(_on_surface_changed)
	reset_player()

func _build_hero_mesh() -> void:
	visual_rig = Node3D.new()
	visual_rig.name = "HeroVisualRig"
	add_child(visual_rig)

	_shell_mat = StandardMaterial3D.new()
	_shell_mat.albedo_color = active_skin["shell"]
	_shell_mat.metallic = 0.72
	_shell_mat.roughness = 0.25

	_accent_mat = StandardMaterial3D.new()
	_accent_mat.albedo_color = active_skin["primary"]
	_accent_mat.emission_enabled = true
	_accent_mat.emission = active_skin["primary"]
	_accent_mat.emission_energy_multiplier = 2.4

	_core_mat = ShaderMaterial.new()
	_core_mat.shader = load("res://shaders/energy_core.gdshader")
	_core_mat.set_shader_parameter("core_color", active_skin["primary"])

	# Angled armored torso wedge
	torso_mesh = MeshInstance3D.new()
	var t_box := PrismMesh.new()
	t_box.size = Vector3(0.72, 0.92, 0.52)
	torso_mesh.mesh = t_box
	torso_mesh.material_override = _shell_mat
	torso_mesh.position = Vector3(0.0, 0.15, 0.0)
	torso_mesh.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	visual_rig.add_child(torso_mesh)

	# Glowing chest energy core (diamond octahedron silhouette)
	energy_core = MeshInstance3D.new()
	var core_box := BoxMesh.new()
	core_box.size = Vector3(0.32, 0.32, 0.32)
	energy_core.mesh = core_box
	energy_core.material_override = _core_mat
	energy_core.position = Vector3(0.0, 0.18, 0.16)
	energy_core.rotation_degrees = Vector3(45.0, 45.0, 0.0)
	visual_rig.add_child(energy_core)

	# Sleek forward visor crest
	head_visor = MeshInstance3D.new()
	var v_box := BoxMesh.new()
	v_box.size = Vector3(0.42, 0.22, 0.48)
	head_visor.mesh = v_box
	head_visor.material_override = _accent_mat
	head_visor.position = Vector3(0.0, 0.68, -0.14)
	head_visor.rotation_degrees = Vector3(12.0, 0.0, 0.0)
	visual_rig.add_child(head_visor)

	# Articulated stabilizer wings for crisp readability during fast motion
	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.58, 0.11, 0.36)
	left_wing = MeshInstance3D.new()
	left_wing.mesh = wing_mesh
	left_wing.material_override = _accent_mat
	left_wing.position = Vector3(-0.52, 0.32, 0.18)
	left_wing.rotation_degrees = Vector3(12.0, 18.0, 24.0)
	visual_rig.add_child(left_wing)

	right_wing = MeshInstance3D.new()
	right_wing.mesh = wing_mesh
	right_wing.material_override = _accent_mat
	right_wing.position = Vector3(0.52, 0.32, 0.18)
	right_wing.rotation_degrees = Vector3(12.0, -18.0, -24.0)
	visual_rig.add_child(right_wing)

	# Articulated running struts/legs
	var leg_mesh := BoxMesh.new()
	leg_mesh.size = Vector3(0.18, 0.62, 0.22)
	left_leg = MeshInstance3D.new()
	left_leg.mesh = leg_mesh
	left_leg.material_override = _shell_mat
	left_leg.position = Vector3(-0.22, -0.45, 0.0)
	visual_rig.add_child(left_leg)

	right_leg = MeshInstance3D.new()
	right_leg.mesh = leg_mesh
	right_leg.material_override = _shell_mat
	right_leg.position = Vector3(0.22, -0.45, 0.0)
	visual_rig.add_child(right_leg)

	# Local energy light
	core_light = OmniLight3D.new()
	core_light.light_color = active_skin["primary"]
	core_light.light_energy = 2.0
	core_light.omni_range = 8.5
	core_light.position = Vector3(0.0, 0.2, 0.0)
	visual_rig.add_child(core_light)

	# Expanding pulse ring
	pulse_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.1
	pulse_ring.mesh = torus
	_pulse_mat = StandardMaterial3D.new()
	_pulse_mat.albedo_color = Color(0.2, 0.96, 1.0, 0.9)
	_pulse_mat.emission_enabled = true
	_pulse_mat.emission = Color(0.2, 0.96, 1.0)
	_pulse_mat.emission_energy_multiplier = 4.0
	_pulse_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pulse_ring.material_override = _pulse_mat
	pulse_ring.visible = false
	add_child(pulse_ring)

	# Speed light trail particles
	trail_particles = GPUParticles3D.new()
	trail_particles.amount = 28
	trail_particles.lifetime = 0.35
	trail_particles.position = Vector3(0.0, 0.15, 0.45)
	var p_mat := ParticleProcessMaterial.new()
	p_mat.direction = Vector3(0.0, 0.0, 1.0)
	p_mat.spread = 12.0
	p_mat.initial_velocity_min = 4.0
	p_mat.initial_velocity_max = 9.0
	p_mat.gravity = Vector3.ZERO
	p_mat.scale_min = 0.4
	p_mat.scale_max = 1.0
	trail_particles.process_material = p_mat
	var p_mesh := BoxMesh.new()
	p_mesh.size = Vector3(0.14, 0.14, 0.72)
	p_mesh.material = _accent_mat
	trail_particles.draw_pass_1 = p_mesh
	visual_rig.add_child(trail_particles)

	# Shift burst particles
	shift_particles = GPUParticles3D.new()
	shift_particles.one_shot = true
	shift_particles.explosiveness = 0.9
	shift_particles.amount = 20
	shift_particles.lifetime = 0.28
	var s_mat := ParticleProcessMaterial.new()
	s_mat.spread = 180.0
	s_mat.initial_velocity_min = 4.0
	s_mat.initial_velocity_max = 10.0
	s_mat.gravity = Vector3.ZERO
	shift_particles.process_material = s_mat
	var s_mesh := BoxMesh.new()
	s_mesh.size = Vector3(0.18, 0.18, 0.18)
	s_mesh.material = _accent_mat
	shift_particles.draw_pass_1 = s_mesh
	visual_rig.add_child(shift_particles)

## Stage 4 socket: attach a real rigged GLB/GLTF hero model without rewriting gameplay logic.
func set_hero_model(scene: PackedScene) -> void:
	if external_hero_model and is_instance_valid(external_hero_model):
		external_hero_model.queue_free()
	if visual_rig:
		for child in visual_rig.get_children():
			if child is MeshInstance3D:
				child.visible = false
	external_hero_model = scene.instantiate() as Node3D
	if external_hero_model and visual_rig:
		visual_rig.add_child(external_hero_model)

func add_energy(amount: float) -> void:
	var was_ready: bool = energy_charge >= 100.0
	energy_charge = minf(100.0, energy_charge + amount)
	if energy_charge >= 100.0 and not was_ready:
		add_null_breaker(1)
		energy_charge = 0.0
	energy_changed.emit(energy_charge, energy_charge >= 100.0 or null_breakers > 0)

func apply_skin(skin_id: String) -> void:
	for s in GameConstants.SKINS:
		if s["id"] == skin_id:
			active_skin = s
			break
	if _shell_mat:
		_shell_mat.albedo_color = active_skin["shell"]
	if _accent_mat:
		_accent_mat.albedo_color = active_skin["primary"]
		_accent_mat.emission = active_skin["primary"]
	if _core_mat:
		_core_mat.set_shader_parameter("core_color", active_skin["primary"])
	if core_light:
		core_light.light_color = active_skin["primary"]

func reset_player() -> void:
	gravity_system.reset()
	forward_speed = GameConstants.BASE_FORWARD_SPEED
	is_alive = true
	invuln_timer = 1.8
	pulse_cooldown = 0.0
	null_breakers = 1
	energy_charge = 35.0
	energy_changed.emit(energy_charge, true)
	hit_flash_timer = 0.0
	run_cycle = 0.0
	_pulse_anim_timer = 0.0
	var xy := GameConstants.surface_anchor_xy(GameConstants.Surface.FLOOR)
	position = Vector3(xy.x, xy.y, 0.0)
	rotation = Vector3.ZERO
	if visual_rig:
		visual_rig.visible = true
		visual_rig.rotation = Vector3.ZERO
		visual_rig.scale = Vector3.ONE
	if pulse_ring:
		pulse_ring.visible = false
	apply_skin(SaveSystem.get_selected_skin())

func shift_left() -> bool:
	if not is_alive:
		return false
	return gravity_system.request_shift(-1, Vector2(position.x, position.y), rotation.z)

func shift_right() -> bool:
	if not is_alive:
		return false
	return gravity_system.request_shift(1, Vector2(position.x, position.y), rotation.z)

func trigger_energy_pulse() -> bool:
	if not is_alive:
		return false
	var use_breaker: bool = null_breakers > 0
	if not use_breaker and pulse_cooldown > 0.0:
		return false
	if use_breaker:
		null_breakers -= 1
	else:
		pulse_cooldown = GameConstants.PULSE_COOLDOWN
	invuln_timer = maxf(invuln_timer, GameConstants.PULSE_DURATION)
	_pulse_anim_timer = 0.55
	pulse_ring.visible = true
	pulse_ring.scale = Vector3.ONE * 0.6
	_pulse_mat.albedo_color = Color(0.85, 0.28, 1.0, 0.95) if use_breaker else active_skin["primary"]
	_pulse_mat.emission = _pulse_mat.albedo_color
	AudioManager.play_sfx("pulse" if not use_breaker else "null_breaker")
	pulse_activated.emit(global_position, use_breaker)
	return true

func add_null_breaker(amount: int = 1) -> void:
	null_breakers = mini(3, null_breakers + amount)

func apply_hit(hazard_type: String) -> void:
	if not is_alive or invuln_timer > 0.0:
		return
	hit_flash_timer = 0.35
	player_hit.emit(hazard_type)
	die("HIT_" + hazard_type)

func die(reason: String) -> void:
	if not is_alive:
		return
	is_alive = false
	AudioManager.play_sfx("death")
	if trail_particles:
		trail_particles.emitting = false
	player_died.emit(reason)

func _on_surface_changed(_old_s: int, new_s: int, _dir: int) -> void:
	AudioManager.play_sfx("gravity_shift")
	if shift_particles:
		shift_particles.restart()
	gravity_shifted.emit(new_s)

func _process(delta: float) -> void:
	if not is_alive:
		return

	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
	if pulse_cooldown > 0.0:
		pulse_cooldown = maxf(0.0, pulse_cooldown - delta)
	if hit_flash_timer > 0.0:
		hit_flash_timer = maxf(0.0, hit_flash_timer - delta)

	# Accelerate forward along -Z
	forward_speed = minf(GameConstants.MAX_FORWARD_SPEED, forward_speed + GameConstants.SPEED_ACCEL_PER_SEC * delta)
	position.z -= forward_speed * delta

	# Step physical gravity shift arc
	var res := gravity_system.step(delta)
	var xy: Vector2 = res["xy"]
	position.x = xy.x
	position.y = xy.y
	rotation.z = res["roll"]

	# Procedural running, shifting & core animation
	var speed_ratio: float = clampf((forward_speed - GameConstants.BASE_FORWARD_SPEED) / (GameConstants.MAX_FORWARD_SPEED - GameConstants.BASE_FORWARD_SPEED), 0.0, 1.0)
	run_cycle += delta * (12.0 + speed_ratio * 10.0)
	if gravity_system.is_shifting:
		left_leg.rotation.x = -0.75
		right_leg.rotation.x = 0.55
		visual_rig.scale = Vector3(0.88, 1.14, 1.05)
	else:
		left_leg.rotation.x = sin(run_cycle) * 0.72
		right_leg.rotation.x = -sin(run_cycle) * 0.72
		visual_rig.scale = visual_rig.scale.lerp(Vector3.ONE, clampf(delta * 14.0, 0.0, 1.0))

	visual_rig.position.y = absf(sin(run_cycle)) * 0.14 if not gravity_system.is_shifting else 0.0
	energy_core.rotation.y += delta * 2.6
	energy_core.rotation.x += delta * 1.4
	left_wing.rotation.z = deg_to_rad(24.0 + sin(run_cycle * 0.5) * 8.0)
	right_wing.rotation.z = deg_to_rad(-24.0 - sin(run_cycle * 0.5) * 8.0)

	# Expanding energy pulse visual
	if _pulse_anim_timer > 0.0:
		_pulse_anim_timer -= delta
		var p: float = 1.0 - maxf(0.0, _pulse_anim_timer / 0.55)
		pulse_ring.scale = Vector3.ONE * (0.6 + p * 12.0)
		var c: Color = _pulse_mat.albedo_color
		c.a = (1.0 - p) * 0.9
		_pulse_mat.albedo_color = c
		if _pulse_anim_timer <= 0.0:
			pulse_ring.visible = false
