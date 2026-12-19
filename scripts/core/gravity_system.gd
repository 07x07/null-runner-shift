class_name GravitySystem
extends RefCounted
## Physical 4-surface + angled-surface gravity controller.
## Moves the player physically onto neighboring surfaces along a smooth curved arc
## rather than merely rotating the camera.

signal surface_changed(old_surface: int, new_surface: int, direction: int)
signal shift_completed(current_surface: int)

var current_surface: int = GameConstants.Surface.FLOOR
var target_surface: int = GameConstants.Surface.FLOOR
var is_shifting: bool = false
var shift_progress: float = 0.0
var cooldown_timer: float = 0.0

var start_xy: Vector2 = Vector2.ZERO
var target_xy: Vector2 = Vector2.ZERO
var start_roll: float = 0.0
var target_roll: float = 0.0
var custom_surface_normal: Vector3 = Vector3.ZERO
var use_custom_normal: bool = false

var half_width: float = GameConstants.CORRIDOR_HALF_WIDTH
var half_height: float = GameConstants.CORRIDOR_HALF_HEIGHT
var surface_offset: float = GameConstants.PLAYER_SURFACE_OFFSET
var shift_duration: float = GameConstants.SHIFT_DURATION

func reset() -> void:
	current_surface = GameConstants.Surface.FLOOR
	target_surface = GameConstants.Surface.FLOOR
	is_shifting = false
	shift_progress = 0.0
	cooldown_timer = 0.0
	use_custom_normal = false
	start_xy = GameConstants.surface_anchor_xy(current_surface, half_width, half_height, surface_offset)
	target_xy = start_xy
	start_roll = 0.0
	target_roll = 0.0

func set_angled_normal(normal: Vector3) -> void:
	custom_surface_normal = normal.normalized()
	use_custom_normal = true

func clear_angled_normal() -> void:
	use_custom_normal = false

func get_gravity_direction() -> Vector3:
	if use_custom_normal:
		return -custom_surface_normal
	return GameConstants.surface_gravity_dir(current_surface)

func get_up_normal() -> Vector3:
	if use_custom_normal:
		return custom_surface_normal
	return GameConstants.surface_normal(current_surface)

func can_shift() -> bool:
	return not is_shifting and cooldown_timer <= 0.0

## direction: -1 shifts counter-clockwise (left button), +1 shifts clockwise (right button)
func request_shift(direction: int, current_xy: Vector2, current_roll: float) -> bool:
	if direction == 0 or not can_shift():
		return false
	var old_s: int = current_surface
	var step: int = 1 if direction > 0 else -1
	target_surface = wrapi(current_surface + step, 0, 4)
	is_shifting = true
	shift_progress = 0.0
	use_custom_normal = false
	start_xy = current_xy
	target_xy = GameConstants.surface_anchor_xy(target_surface, half_width, half_height, surface_offset)
	start_roll = current_roll
	target_roll = start_roll + (PI * 0.5 * float(step))
	surface_changed.emit(old_s, target_surface, step)
	return true

## Advances physical transition and returns {"xy": Vector2, "roll": float, "just_finished": bool}
func step(delta: float) -> Dictionary:
	if cooldown_timer > 0.0:
		cooldown_timer = maxf(0.0, cooldown_timer - delta)

	if not is_shifting:
		var steady_xy: Vector2 = GameConstants.surface_anchor_xy(current_surface, half_width, half_height, surface_offset)
		return {
			"xy": steady_xy,
			"roll": GameConstants.surface_roll_angle(current_surface),
			"just_finished": false,
		}

	shift_progress = minf(1.0, shift_progress + delta / shift_duration)
	# Smooth ease-out cubic with slight inward arc pull toward corridor center
	var t: float = shift_progress
	var eased: float = 1.0 - pow(1.0 - t, 3.0)
	var arc_factor: float = sin(t * PI) * 0.24
	var lerped_xy: Vector2 = start_xy.lerp(target_xy, eased)
	var arc_xy: Vector2 = lerped_xy * (1.0 - arc_factor)
	var roll: float = lerpf(start_roll, target_roll, eased)

	var just_finished: bool = false
	if shift_progress >= 1.0:
		is_shifting = false
		current_surface = target_surface
		cooldown_timer = GameConstants.SHIFT_COOLDOWN
		just_finished = true
		shift_completed.emit(current_surface)
		return {
			"xy": GameConstants.surface_anchor_xy(current_surface, half_width, half_height, surface_offset),
			"roll": GameConstants.surface_roll_angle(current_surface),
			"just_finished": true,
		}

	return {
		"xy": arc_xy,
		"roll": roll,
		"just_finished": just_finished,
	}

## Shortest signed shift steps between two surfaces (-1, 0, +1, or 2)
static func shortest_shift_distance(from_surface: int, to_surface: int) -> int:
	var a: int = wrapi(from_surface, 0, 4)
	var b: int = wrapi(to_surface, 0, 4)
	var diff: int = absi(b - a)
	return mini(diff, 4 - diff)
