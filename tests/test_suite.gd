extends SceneTree
## Headless automated test runner for NULL RUNNER: SHIFT.
## Loads core scripts directly via preload() so it runs reliably under
## `godot --headless --script res://tests/test_suite.gd` without requiring SceneTree autoloads.

const GC = preload("res://scripts/core/game_constants.gd")
const GravitySys = preload("res://scripts/core/gravity_system.gd")
const BiomeMgr = preload("res://scripts/world/biome_manager.gd")

var failures: int = 0
var passed: int = 0

func _init() -> void:
	print("=== NULL RUNNER: SHIFT AUTOMATED TEST SUITE ===")
	_test_gravity_constants_and_math()
	_test_biome_distance_math()
	_test_localization_csv()
	print("RESULTS: %d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 else 0)

func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failures += 1
		printerr("FAIL: ", msg)

func _test_gravity_constants_and_math() -> void:
	# Verify all 4 surface normals are unit-length and mutually orthogonal on adjacent faces
	var n_floor: Vector3 = GC.surface_normal(GC.Surface.FLOOR)
	var n_right: Vector3 = GC.surface_normal(GC.Surface.RIGHT_WALL)
	var n_ceil: Vector3 = GC.surface_normal(GC.Surface.CEILING)
	var n_left: Vector3 = GC.surface_normal(GC.Surface.LEFT_WALL)

	_assert_true(n_floor.is_equal_approx(Vector3.UP), "FLOOR normal is UP")
	_assert_true(n_right.is_equal_approx(Vector3.LEFT), "RIGHT_WALL normal is LEFT")
	_assert_true(n_ceil.is_equal_approx(Vector3.DOWN), "CEILING normal is DOWN")
	_assert_true(n_left.is_equal_approx(Vector3.RIGHT), "LEFT_WALL normal is RIGHT")
	_assert_true(is_zero_approx(n_floor.dot(n_right)), "FLOOR and RIGHT_WALL normals are orthogonal")
	_assert_true(is_zero_approx(n_ceil.dot(n_left)), "CEILING and LEFT_WALL normals are orthogonal")

	# Verify shortest shift step distance
	_assert_true(GravitySys.shortest_shift_distance(0, 3) == 1, "FLOOR to LEFT_WALL is 1 shift")
	_assert_true(GravitySys.shortest_shift_distance(0, 1) == 1, "FLOOR to RIGHT_WALL is 1 shift")
	_assert_true(GravitySys.shortest_shift_distance(0, 2) == 2, "FLOOR to CEILING is 2 shifts")
	_assert_true(GravitySys.shortest_shift_distance(1, 1) == 0, "Same surface is 0 shifts")

	# Verify anchor points stay inside corridor bounds
	for s in range(4):
		var anchor: Vector2 = GC.surface_anchor_xy(s)
		_assert_true(absf(anchor.x) <= GC.CORRIDOR_HALF_WIDTH, "Anchor X in bounds for surface %d" % s)
		_assert_true(absf(anchor.y) <= GC.CORRIDOR_HALF_HEIGHT, "Anchor Y in bounds for surface %d" % s)

func _test_biome_distance_math() -> void:
	_assert_true(BiomeMgr.BIOMES.size() == 5, "5 distinct biomes defined")
	var expected_names := ["FRACTURE CITY", "VOID SPACE", "NEON LABYRINTH", "COLLAPSE ZONE", "THE CORE"]
	for i in range(5):
		_assert_true(str(BiomeMgr.BIOMES[i]["name"]) == expected_names[i], "Biome %d name matches %s" % [i, expected_names[i]])

func _test_localization_csv() -> void:
	var path := "res://localization/translations.csv"
	_assert_true(FileAccess.file_exists(path), "translations.csv exists")
	var f := FileAccess.open(path, FileAccess.READ)
	if f:
		var header := f.get_csv_line(",")
		_assert_true(header.size() >= 3 and header[0] == "keys" and header[1] == "en" and header[2] == "ru", "translations.csv has keys,en,ru header")
		var count := 0
		while not f.eof_reached():
			var row := f.get_csv_line(",")
			if row.size() >= 3 and not row[0].is_empty():
				count += 1
		f.close()
		_assert_true(count >= 20, "translations.csv contains at least 20 keys")
