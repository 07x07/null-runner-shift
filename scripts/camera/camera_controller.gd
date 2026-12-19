class_name CameraController
extends Camera3D
## Dynamic 3D chase camera that preserves clear spatial depth, route visibility,
## horizon-balanced banking during surface shifts, speed FOV, and impact shake.

@export var follow_distance: float = 11.5
@export var follow_height_offset: float = 3.2
@export var look_ahead_distance: float = 22.0
@export var base_fov: float = 70.0
@export var max_fov: float = 86.0

var target_player: PlayerController
var _shake_amount: float = 0.0
var _current_up: Vector3 = Vector3.UP
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	fov = base_fov
	near = 0.2
	far = 360.0

func add_shake(amount: float) -> void:
	_shake_amount = minf(1.2, _shake_amount + amount)

func snap_to_player() -> void:
	if not target_player:
		return
	var up_n := target_player.gravity_system.get_up_normal()
	_current_up = up_n
	global_position = target_player.global_position + up_n * follow_height_offset + Vector3(0.0, 0.0, follow_distance)
	look_at(target_player.global_position + Vector3(0.0, 0.0, -look_ahead_distance), _current_up)

func _process(delta: float) -> void:
	if not target_player:
		return

	# Blend up vector gently so player feels physical surface transitions in 3D space
	var desired_up: Vector3 = target_player.gravity_system.get_up_normal()
	_current_up = _current_up.lerp(desired_up, clampf(delta * 6.5, 0.0, 1.0)).normalized()

	var p_pos: Vector3 = target_player.global_position
	var desired_pos: Vector3 = Vector3(
		p_pos.x * 0.42 + _current_up.x * follow_height_offset,
		p_pos.y * 0.42 + _current_up.y * follow_height_offset,
		p_pos.z + follow_distance
	)

	global_position = global_position.lerp(desired_pos, clampf(delta * 10.0, 0.0, 1.0))

	if _shake_amount > 0.001:
		global_position += Vector3(
			_rng.randf_range(-_shake_amount, _shake_amount),
			_rng.randf_range(-_shake_amount, _shake_amount),
			0.0
		) * 0.65
		_shake_amount = maxf(0.0, _shake_amount - delta * 3.2)

	var look_target: Vector3 = Vector3(
		p_pos.x * 0.25,
		p_pos.y * 0.25,
		p_pos.z - look_ahead_distance
	)
	look_at(look_target, _current_up)

	# Speed-driven FOV
	var speed_t: float = clampf(
		(target_player.forward_speed - GameConstants.BASE_FORWARD_SPEED) / (GameConstants.MAX_FORWARD_SPEED - GameConstants.BASE_FORWARD_SPEED),
		0.0, 1.0
	)
	fov = lerpf(fov, lerpf(base_fov, max_fov, speed_t), clampf(delta * 5.0, 0.0, 1.0))
