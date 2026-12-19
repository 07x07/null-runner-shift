extends SceneTree
## Headless automated test runner for GRAVITY SHIFT: ESCAPE THE NULL.
## Run with: godot4 --headless --script res://tests/test_suite.gd

var failures: int = 0
var passed: int = 0

func _init() -> void:
	print("=== GRAVITY SHIFT AUTOMATED TEST SUITE ===")
	_test_gravity_shifts()
	_test_generator_passability_500_chunks()
	_test_biome_cycling()
	print("RESULTS: %d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 else 0)

func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures += 1
		printerr("FAIL: ", msg)

func _test_gravity_shifts() -> void:
	var gs := GravitySystem.new()
	gs.reset()
	_assert_true(gs.current_surface == GameConstants.Surface.FLOOR, "Initial surface is FLOOR")
	var shifted := gs.request_shift(1, Vector2(0.0, -4.55), 0.0)
	_assert_true(shifted, "Right shift accepted from FLOOR")
	for _i in range(25):
		gs.step(0.02)
	_assert_true(gs.current_surface == GameConstants.Surface.RIGHT_WALL, "Arrived at RIGHT_WALL after shift")
	_assert_true(GravitySystem.shortest_shift_distance(0, 3) == 1, "FLOOR to LEFT_WALL is 1 shift")
	_assert_true(GravitySystem.shortest_shift_distance(0, 2) == 2, "FLOOR to CEILING is 2 shifts")

func _test_generator_passability_500_chunks() -> void:
	var gen := LevelGenerator.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261219
	var prev_safe: int = GameConstants.Surface.FLOOR
	var all_ok: bool = true
	for i in range(500):
		var diff: float = clampf(float(i) / 100.0, 0.0, 1.0)
		var plan := gen.plan_chunk_layout(i, prev_safe, diff, rng)
		if not LevelGenerator.validate_chunk_passability(plan):
			all_ok = false
			printerr("Invalid chunk generated at index: ", i)
			break
		prev_safe = plan["safe_surface"]
	gen.free()
	_assert_true(all_ok, "All 500 generated chunks pass reachability invariant")

func _test_biome_cycling() -> void:
	var bm := BiomeManager.new()
	_assert_true(bm.get_biome_for_distance(0.0) == 0, "Biome 0 at 0m")
	_assert_true(bm.get_biome_for_distance(450.0) == 1, "Biome 1 at 450m")
	_assert_true(bm.get_biome_for_distance(1750.0) == 4, "Biome 4 (THE CORE) at 1750m")
	bm.free()
