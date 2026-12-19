extends Node
## Shared spatial metrics, gravity surfaces, and balancing constants.

enum Surface {
	FLOOR = 0,
	RIGHT_WALL = 1,
	CEILING = 2,
	LEFT_WALL = 3,
}

enum GameState {
	MENU,
	PLAYING,
	PAUSED,
	GAME_OVER,
}

enum BiomeId {
	FRACTURE_CITY = 0,
	VOID_SPACE = 1,
	NEON_LABYRINTH = 2,
	COLLAPSE_ZONE = 3,
	THE_CORE = 4,
}

enum ObstacleType {
	CRUMBLING_PLATFORM,
	ROTATING_BEAM,
	LASER_BARRIER,
	ENERGY_WALL,
	MOVING_BLOCK,
	SPATIAL_GAP,
	DELAYED_TRAP,
	DISAPPEARING_BRIDGE,
	ENERGY_WAVE,
}

# Corridor cross-section metrics (meters)
const CORRIDOR_HALF_WIDTH: float = 5.5
const CORRIDOR_HALF_HEIGHT: float = 5.5
const PLAYER_SURFACE_OFFSET: float = 0.95
const CHUNK_LENGTH: float = 28.0
const ACTIVE_CHUNKS_AHEAD: int = 8
const ACTIVE_CHUNKS_BEHIND: int = 2

# Speed & progression
const BASE_FORWARD_SPEED: float = 24.0
const MAX_FORWARD_SPEED: float = 56.0
const SPEED_ACCEL_PER_SEC: float = 0.35
const BIOME_DISTANCE_INTERVAL: float = 420.0

# Gravity shifting
const SHIFT_DURATION: float = 0.22
const SHIFT_COOLDOWN: float = 0.08
const PULSE_COOLDOWN: float = 8.0
const PULSE_DURATION: float = 0.65

# Skin catalog
const SKINS: Array[Dictionary] = [
	{"id": "cyan_strider", "name": "CYBER STRIDER", "unlock_score": 0, "primary": Color(0.0, 0.95, 1.0), "shell": Color(0.11, 0.14, 0.24)},
	{"id": "solar_flare", "name": "SOLAR FLARE", "unlock_score": 1500, "primary": Color(1.0, 0.56, 0.08), "shell": Color(0.22, 0.11, 0.07)},
	{"id": "void_echo", "name": "VOID ECHO", "unlock_score": 3500, "primary": Color(0.75, 0.32, 1.0), "shell": Color(0.08, 0.05, 0.16)},
	{"id": "emerald_pulse", "name": "EMERALD PULSE", "unlock_score": 6500, "primary": Color(0.16, 1.0, 0.58), "shell": Color(0.06, 0.18, 0.13)},
	{"id": "prism_apex", "name": "PRISM APEX", "unlock_score": 12000, "primary": Color(1.0, 0.22, 0.68), "shell": Color(0.18, 0.09, 0.24)},
]

static func surface_normal(surface: int) -> Vector3:
	match wrapi(surface, 0, 4):
		Surface.FLOOR:
			return Vector3.UP
		Surface.RIGHT_WALL:
			return Vector3.LEFT
		Surface.CEILING:
			return Vector3.DOWN
		Surface.LEFT_WALL:
			return Vector3.RIGHT
	return Vector3.UP

static func surface_gravity_dir(surface: int) -> Vector3:
	return -surface_normal(surface)

static func surface_anchor_xy(surface: int, half_w: float = CORRIDOR_HALF_WIDTH, half_h: float = CORRIDOR_HALF_HEIGHT, offset: float = PLAYER_SURFACE_OFFSET) -> Vector2:
	match wrapi(surface, 0, 4):
		Surface.FLOOR:
			return Vector2(0.0, -half_h + offset)
		Surface.RIGHT_WALL:
			return Vector2(half_w - offset, 0.0)
		Surface.CEILING:
			return Vector2(0.0, half_h - offset)
		Surface.LEFT_WALL:
			return Vector2(-half_w + offset, 0.0)
	return Vector2(0.0, -half_h + offset)

static func surface_roll_angle(surface: int) -> float:
	match wrapi(surface, 0, 4):
		Surface.FLOOR:
			return 0.0
		Surface.RIGHT_WALL:
			return PI * 0.5
		Surface.CEILING:
			return PI
		Surface.LEFT_WALL:
			return -PI * 0.5
	return 0.0

static func surface_name(surface: int) -> String:
	match wrapi(surface, 0, 4):
		Surface.FLOOR: return "FLOOR"
		Surface.RIGHT_WALL: return "RIGHT_WALL"
		Surface.CEILING: return "CEILING"
		Surface.LEFT_WALL: return "LEFT_WALL"
	return "FLOOR"
