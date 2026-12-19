extends Node3D
## Root scene orchestrating the live 3D world, Hero, THE NULL, LevelGenerator,
## BiomeManager, CameraController, HUD, and Main Menu.

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var biome_manager: BiomeManager
var level_generator: LevelGenerator
var player: PlayerController
var the_null: TheNullAI
var camera: CameraController
var hud: HUDController
var menu: MenuController
var _last_player_z: float = 0.0

func _ready() -> void:
	_setup_environment()
	_setup_world()
	_setup_ui()
	_apply_quality_preset(SaveSystem.get_quality())
	_enter_menu()

func _setup_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.07, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.45, 0.65)
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.09, 0.18)
	env.fog_density = 0.0085
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.25
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	sun_light.light_energy = 1.35
	sun_light.shadow_enabled = true
	add_child(sun_light)

func _setup_world() -> void:
	biome_manager = BiomeManager.new()
	add_child(biome_manager)
	biome_manager.setup(world_env, sun_light)
	biome_manager.biome_changed.connect(_on_biome_changed)

	level_generator = LevelGenerator.new()
	level_generator.biome_manager = biome_manager
	add_child(level_generator)

	player = PlayerController.new()
	add_child(player)
	player.gravity_shifted.connect(_on_player_shifted)
	player.pulse_activated.connect(_on_pulse_activated)
	player.player_died.connect(_on_player_died)
	player.energy_changed.connect(func(c, _r): hud.update_energy(c))

	the_null = TheNullAI.new()
	the_null.target_player = player
	add_child(the_null)
	the_null.proximity_changed.connect(_on_null_proximity)
	the_null.telegraph_started.connect(_on_null_telegraph)
	the_null.caught_player.connect(_on_null_caught)

	camera = CameraController.new()
	camera.target_player = player
	camera.current = true
	add_child(camera)

	level_generator.reset_world()
	the_null.reset_null(44.0)
	camera.snap_to_player()

func _setup_ui() -> void:
	hud = HUDController.new()
	hud.visible = false
	add_child(hud)
	hud.left_pressed.connect(func(): player.shift_left())
	hud.right_pressed.connect(func(): player.shift_right())
	hud.pulse_pressed.connect(func(): player.trigger_energy_pulse())
	hud.pause_pressed.connect(_on_pause_toggle)
	hud.restart_pressed.connect(_start_game)
	hud.menu_pressed.connect(_enter_menu)

	menu = MenuController.new()
	add_child(menu)
	menu.play_pressed.connect(_start_game)

	ScoringSystem.score_updated.connect(func(s, m, c): hud.update_score(s, m, c))
	ScoringSystem.bonus_awarded.connect(func(label, pts): hud.show_warning("%s +%d" % [tr("WARN_NEAR_MISS") if label == "NEAR MISS!" else tr("WARN_ARTIFACT"), pts], 1.1))

func _apply_quality_preset(preset: String) -> void:
	if not world_env or not world_env.environment:
		return
	match preset:
		"LOW":
			world_env.environment.glow_enabled = false
			sun_light.shadow_enabled = false
			player.trail_particles.amount = 10
		"MEDIUM":
			world_env.environment.glow_enabled = true
			world_env.environment.glow_bloom = 0.14
			sun_light.shadow_enabled = false
			player.trail_particles.amount = 20
		_:
			world_env.environment.glow_enabled = true
			world_env.environment.glow_bloom = 0.25
			sun_light.shadow_enabled = true
			player.trail_particles.amount = 28

func _enter_menu() -> void:
	get_tree().paused = false
	GameManager.set_state(GameConstants.GameState.MENU)
	menu.visible = true
	hud.visible = false
	hud.hide_overlays()
	player.reset_player()
	biome_manager.apply_biome(0, true)
	level_generator.reset_world()
	the_null.reset_null(26.0)
	camera.snap_to_player()

func _start_game() -> void:
	get_tree().paused = false
	_apply_quality_preset(SaveSystem.get_quality())
	GameManager.set_state(GameConstants.GameState.PLAYING)
	menu.visible = false
	hud.visible = true
	hud.hide_overlays()
	ScoringSystem.reset()
	player.reset_player()
	biome_manager.apply_biome(0, true)
	hud.update_biome(biome_manager.get_current_biome()["name"])
	hud.update_breakers(player.null_breakers)
	level_generator.reset_world()
	the_null.reset_null(44.0)
	camera.snap_to_player()
	_last_player_z = player.position.z

func _unhandled_input(event: InputEvent) -> void:
	if GameManager.state != GameConstants.GameState.PLAYING:
		return
	if event.is_action_pressed("shift_left"):
		player.shift_left()
	elif event.is_action_pressed("shift_right"):
		player.shift_right()
	elif event.is_action_pressed("energy_pulse"):
		player.trigger_energy_pulse()
	elif event.is_action_pressed("pause"):
		_on_pause_toggle()

func _process(delta: float) -> void:
	if GameManager.state != GameConstants.GameState.PLAYING or not player.is_alive:
		return

	var dz: float = maxf(0.0, _last_player_z - player.position.z)
	_last_player_z = player.position.z
	ScoringSystem.add_distance(dz)

	var target_biome: int = biome_manager.get_biome_for_distance(ScoringSystem.distance_m)
	biome_manager.apply_biome(target_biome)

	level_generator.update_world(delta, player.position.z, the_null.position.z)
	_check_collisions_and_pickups()

func _check_collisions_and_pickups() -> void:
	var p_pos: Vector3 = player.global_position
	var p_surf: int = player.gravity_system.current_surface

	for chunk in level_generator.active_chunks:
		if absf(chunk["z"] - p_pos.z) > GameConstants.CHUNK_LENGTH * 0.65:
			continue
		for obs in chunk["obstacles"]:
			if not is_instance_valid(obs) or not obs.get_meta("active", true):
				continue
			var dz: float = absf(obs.global_position.z - p_pos.z)
			var obs_s: int = int(obs.get_meta("surface", -1))
			if dz < 1.65 and obs_s == p_surf and not player.gravity_system.is_shifting:
				camera.add_shake(0.8)
				player.apply_hit(str(obs.get_meta("obstacle_type", "HAZARD")))
				return
			elif dz < 2.1 and obs_s == p_surf and player.gravity_system.is_shifting and not obs.get_meta("near_miss_awarded", false):
				obs.set_meta("near_miss_awarded", true)
				ScoringSystem.award_near_miss()
				the_null.on_player_speed_bonus(1.2)

		for p in chunk["pickups"]:
			if not is_instance_valid(p) or p.get_meta("collected", false):
				continue
			if p.global_position.distance_to(p_pos) < 2.2:
				p.set_meta("collected", true)
				p.visible = false
				var kind: int = int(p.get_meta("item_kind", 0))
				match kind:
					CollectibleSystem.ItemKind.CRYSTAL:
						ScoringSystem.collect_crystal()
						player.add_energy(18.0)
						hud.update_breakers(player.null_breakers)
					CollectibleSystem.ItemKind.ARTIFACT:
						ScoringSystem.collect_artifact()
						the_null.on_player_speed_bonus(3.5)
					CollectibleSystem.ItemKind.NULL_BREAKER:
						player.add_null_breaker(1)
						hud.update_breakers(player.null_breakers)
						hud.show_warning(tr("WARN_BREAKER_READY"), 1.2)

func _on_player_shifted(_surface: int) -> void:
	ScoringSystem.record_shift()
	camera.add_shake(0.14)

func _on_pulse_activated(origin: Vector3, is_null_breaker: bool) -> void:
	hud.update_breakers(player.null_breakers)
	camera.add_shake(0.55 if is_null_breaker else 0.25)
	var radius: float = 42.0 if is_null_breaker else 16.0
	var cleared: int = level_generator.destroy_obstacles_near(origin.z - 12.0, radius)
	if cleared > 0:
		ScoringSystem.award_obstacle_clear(cleared)
	if is_null_breaker:
		the_null.push_back(18.0, 2.2)
		hud.show_warning(tr("WARN_NULL_REPELLED"), 1.4)
	else:
		the_null.push_back(5.5, 0.7)

func _on_biome_changed(_id: int, data: Dictionary) -> void:
	if hud:
		hud.update_biome(data["name"])
		if GameManager.state == GameConstants.GameState.PLAYING:
			hud.show_warning("%s: %s" % [tr("WARN_ENTERING"), str(data["name"])], 1.6)

func _on_null_proximity(danger: float) -> void:
	if hud:
		hud.update_null_danger(danger)

func _on_null_telegraph(surface: int, _left: float) -> void:
	if hud and surface == player.gravity_system.current_surface:
		hud.show_warning("%s %s" % [tr("WARN_NULL_ATTACK"), GameConstants.surface_name(surface)], 0.4)

func _on_null_caught() -> void:
	player.die("CAUGHT_BY_THE_NULL")

func _on_player_died(_reason: String) -> void:
	GameManager.set_state(GameConstants.GameState.GAME_OVER)
	camera.add_shake(1.1)
	var is_new: bool = SaveSystem.record_run(ScoringSystem.score, ScoringSystem.distance_m, ScoringSystem.crystals, ScoringSystem.shifts_performed)
	hud.show_gameover(ScoringSystem.score, SaveSystem.get_high_score(), is_new, ScoringSystem.distance_m)

func _on_pause_toggle() -> void:
	GameManager.toggle_pause()
	hud.pause_panel.visible = (GameManager.state == GameConstants.GameState.PAUSED)
