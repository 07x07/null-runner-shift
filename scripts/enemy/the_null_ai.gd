class_name TheNullAI
extends Node3D
## Active antagonist: THE NULL.
## Massive unstable dark geometric structure with glowing violet fissures,
## orbiting fragments, flanking/overhead telegraphed attacks, rubber-band pursuit,
## and destruction of corridor geometry behind the player.

signal proximity_changed(normalized_danger: float)
signal telegraph_started(surface: int, seconds_left: float)
signal attack_released(surface: int)
signal caught_player()

var target_player: PlayerController
var current_gap: float = 42.0
var min_gap: float = 2.6
var max_gap: float = 52.0
var surge_timer: float = 0.0
var knockback_timer: float = 0.0
var attack_cooldown: float = 7.5
var telegraph_timer: float = 0.0
var attack_surface: int = -1
var _time: float = 0.0

var core_node: Node3D
var fragments: Array[MeshInstance3D] = []
var distortion_shell: MeshInstance3D
var destruction_wave: MeshInstance3D
var telegraph_beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _null_light: OmniLight3D
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_build_null_entity()

func _build_null_entity() -> void:
	core_node = Node3D.new()
	core_node.name = "NullCore"
	add_child(core_node)

	var void_mat := ShaderMaterial.new()
	void_mat.shader = load("res://shaders/null_void.gdshader")

	var main_body := MeshInstance3D.new()
	var main_box := BoxMesh.new()
	main_box.size = Vector3(8.4, 8.4, 5.2)
	main_body.mesh = main_box
	main_body.material_override = void_mat
	main_body.rotation_degrees = Vector3(22.0, 45.0, 14.0)
	core_node.add_child(main_body)

	# Outer space-distortion shell
	distortion_shell = MeshInstance3D.new()
	var shell_mesh := TorusMesh.new()
	shell_mesh.inner_radius = 5.4
	shell_mesh.outer_radius = 6.3
	distortion_shell.mesh = shell_mesh
	var shell_mat := StandardMaterial3D.new()
	shell_mat.albedo_color = Color(0.62, 0.14, 1.0, 0.42)
	shell_mat.emission_enabled = true
	shell_mat.emission = Color(0.62, 0.14, 1.0)
	shell_mat.emission_energy_multiplier = 2.6
	shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	distortion_shell.material_override = shell_mat
	core_node.add_child(distortion_shell)

	# Orbiting unstable geometric shards
	var shard_mesh := PrismMesh.new()
	shard_mesh.size = Vector3(1.8, 3.2, 1.4)
	for i in range(10):
		var shard := MeshInstance3D.new()
		shard.mesh = shard_mesh
		shard.material_override = void_mat
		core_node.add_child(shard)
		fragments.append(shard)

	# Violet spatial glow
	_null_light = OmniLight3D.new()
	_null_light.light_color = Color(0.7, 0.18, 1.0)
	_null_light.light_energy = 5.0
	_null_light.omni_range = 28.0
	core_node.add_child(_null_light)

	# Expanding destruction wave ring showing space actively being consumed
	destruction_wave = MeshInstance3D.new()
	var wave_torus := TorusMesh.new()
	wave_torus.inner_radius = 6.8
	wave_torus.outer_radius = 7.6
	destruction_wave.mesh = wave_torus
	var wave_mat := StandardMaterial3D.new()
	wave_mat.albedo_color = Color(0.82, 0.16, 1.0, 0.72)
	wave_mat.emission_enabled = true
	wave_mat.emission = Color(0.88, 0.2, 1.0)
	wave_mat.emission_energy_multiplier = 3.6
	wave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	destruction_wave.material_override = wave_mat
	destruction_wave.position = Vector3(0.0, 0.0, -3.5)
	core_node.add_child(destruction_wave)

	# Warning beam for flanking / overhead attacks
	telegraph_beam = MeshInstance3D.new()
	var beam_box := BoxMesh.new()
	beam_box.size = Vector3(3.4, 0.45, 70.0)
	telegraph_beam.mesh = beam_box
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.albedo_color = Color(0.82, 0.16, 1.0, 0.55)
	_beam_mat.emission_enabled = true
	_beam_mat.emission = Color(0.86, 0.18, 1.0)
	_beam_mat.emission_energy_multiplier = 3.2
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	telegraph_beam.material_override = _beam_mat
	telegraph_beam.visible = false
	add_child(telegraph_beam)

func reset_null(start_gap: float = 28.0) -> void:
	current_gap = start_gap
	surge_timer = 0.0
	knockback_timer = 0.0
	attack_cooldown = 7.5
	telegraph_timer = 0.0
	attack_surface = -1
	telegraph_beam.visible = false
	if target_player:
		position = Vector3(0.0, 0.0, target_player.position.z + current_gap)

func push_back(distance: float, stun_seconds: float = 1.6) -> void:
	current_gap = minf(max_gap, current_gap + distance)
	knockback_timer = maxf(knockback_timer, stun_seconds)
	telegraph_timer = 0.0
	telegraph_beam.visible = false

func on_player_speed_bonus(bonus_amount: float) -> void:
	# Reacts to player's speed & momentum
	current_gap = minf(max_gap, current_gap + bonus_amount)

func get_danger_ratio() -> float:
	return clampf(1.0 - (current_gap - min_gap) / (max_gap - min_gap), 0.0, 1.0)

func _process(delta: float) -> void:
	_time += delta
	core_node.rotation.z += delta * 0.65
	core_node.rotation.y += delta * 0.35
	distortion_shell.rotation.x = sin(_time * 1.4) * 0.55
	distortion_shell.rotation.y += delta * 1.2
	if destruction_wave:
		var wp: float = fmod(_time * 1.4, 1.0)
		destruction_wave.scale = Vector3.ONE * (0.85 + wp * 1.15)
		destruction_wave.position.z = -2.0 - wp * 8.0

	for i in range(fragments.size()):
		var ang: float = _time * (0.9 + float(i % 3) * 0.35) + float(i) * (TAU / float(fragments.size()))
		var rad: float = 6.2 + sin(_time * 2.1 + float(i)) * 1.4
		fragments[i].position = Vector3(cos(ang) * rad, sin(ang) * rad, sin(_time * 1.7 + float(i) * 0.8) * 2.5)
		fragments[i].rotation = Vector3(_time + float(i), _time * 0.7, ang)

	if not target_player or not target_player.is_alive:
		return

	# Pursuit speed calculation with temporary surges and knockback recovery
	if knockback_timer > 0.0:
		knockback_timer -= delta
	else:
		var pressure: float = 0.45 + target_player.forward_speed * 0.028
		if surge_timer > 0.0:
			surge_timer -= delta
			pressure += 3.2
		current_gap = maxf(0.0, current_gap - pressure * delta)

	# Keep position anchored behind the player with subtle flanking sway
	var flank_x: float = sin(_time * 0.85) * 1.8
	var flank_y: float = cos(_time * 0.6) * 1.4
	position = Vector3(flank_x, flank_y, target_player.position.z + current_gap)

	var danger: float = get_danger_ratio()
	proximity_changed.emit(danger)

	# Periodic telegraphed surface attack
	if telegraph_timer > 0.0:
		telegraph_timer -= delta
		var pulse_alpha: float = 0.25 + 0.55 * absf(sin(_time * 16.0))
		_beam_mat.albedo_color.a = pulse_alpha
		_update_telegraph_beam()
		telegraph_started.emit(attack_surface, telegraph_timer)
		if telegraph_timer <= 0.0:
			_execute_surface_attack()
	else:
		attack_cooldown -= delta
		if attack_cooldown <= 0.0 and knockback_timer <= 0.0:
			_begin_telegraph()

	if current_gap <= min_gap:
		caught_player.emit()

func _begin_telegraph() -> void:
	attack_surface = target_player.gravity_system.current_surface
	telegraph_timer = 1.65
	attack_cooldown = _rng.randf_range(9.0, 14.0)
	telegraph_beam.visible = true
	AudioManager.play_sfx("warning")
	_update_telegraph_beam()

func _update_telegraph_beam() -> void:
	var xy := GameConstants.surface_anchor_xy(attack_surface, GameConstants.CORRIDOR_HALF_WIDTH, GameConstants.CORRIDOR_HALF_HEIGHT, 0.35)
	var roll := GameConstants.surface_roll_angle(attack_surface)
	telegraph_beam.global_position = Vector3(xy.x, xy.y, target_player.position.z - 22.0)
	telegraph_beam.rotation = Vector3(0.0, 0.0, roll)

func _execute_surface_attack() -> void:
	telegraph_beam.visible = false
	surge_timer = 1.1
	attack_released.emit(attack_surface)
	if target_player.gravity_system.current_surface == attack_surface and not target_player.gravity_system.is_shifting:
		target_player.apply_hit("NULL_BEAM")
