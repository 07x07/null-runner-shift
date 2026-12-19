class_name BiomeManager
extends Node
## Manages 5 visually distinct 3D biomes with unique palettes, fog, lighting,
## and architectural props: FRACTURE CITY, VOID SPACE, NEON LABYRINTH,
## COLLAPSE ZONE, and THE CORE.

signal biome_changed(biome_id: int, biome_data: Dictionary)

const BIOMES: Array[Dictionary] = [
	{
		"id": GameConstants.BiomeId.FRACTURE_CITY,
		"name": "FRACTURE CITY",
		"bg": Color(0.05, 0.07, 0.14),
		"fog": Color(0.06, 0.09, 0.18),
		"albedo": Color(0.09, 0.12, 0.2),
		"accent": Color(0.0, 0.9, 1.0),
		"sun": Color(0.75, 0.88, 1.0),
		"energy": 1.35,
	},
	{
		"id": GameConstants.BiomeId.VOID_SPACE,
		"name": "VOID SPACE",
		"bg": Color(0.02, 0.02, 0.06),
		"fog": Color(0.04, 0.03, 0.12),
		"albedo": Color(0.07, 0.06, 0.14),
		"accent": Color(0.45, 0.55, 1.0),
		"sun": Color(0.6, 0.72, 1.0),
		"energy": 1.15,
	},
	{
		"id": GameConstants.BiomeId.NEON_LABYRINTH,
		"name": "NEON LABYRINTH",
		"bg": Color(0.04, 0.02, 0.09),
		"fog": Color(0.09, 0.03, 0.18),
		"albedo": Color(0.11, 0.05, 0.18),
		"accent": Color(1.0, 0.18, 0.72),
		"sun": Color(1.0, 0.55, 0.9),
		"energy": 1.5,
	},
	{
		"id": GameConstants.BiomeId.COLLAPSE_ZONE,
		"name": "COLLAPSE ZONE",
		"bg": Color(0.1, 0.04, 0.04),
		"fog": Color(0.16, 0.05, 0.05),
		"albedo": Color(0.17, 0.08, 0.07),
		"accent": Color(1.0, 0.44, 0.1),
		"sun": Color(1.0, 0.65, 0.35),
		"energy": 1.45,
	},
	{
		"id": GameConstants.BiomeId.THE_CORE,
		"name": "THE CORE",
		"bg": Color(0.03, 0.01, 0.05),
		"fog": Color(0.1, 0.02, 0.16),
		"albedo": Color(0.08, 0.03, 0.12),
		"accent": Color(0.76, 0.18, 1.0),
		"sun": Color(0.84, 0.45, 1.0),
		"energy": 1.6,
	},
]

var current_biome_index: int = 0
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D

func setup(env_node: WorldEnvironment, light_node: DirectionalLight3D) -> void:
	world_env = env_node
	sun_light = light_node
	apply_biome(0, true)

func get_biome_for_distance(distance_m: float) -> int:
	return int(floor(distance_m / GameConstants.BIOME_DISTANCE_INTERVAL)) % BIOMES.size()

func get_current_biome() -> Dictionary:
	return BIOMES[current_biome_index]

func apply_biome(index: int, force: bool = false) -> void:
	var target_idx: int = wrapi(index, 0, BIOMES.size())
	if target_idx == current_biome_index and not force:
		return
	current_biome_index = target_idx
	var data: Dictionary = BIOMES[target_idx]
	if world_env and world_env.environment:
		var env: Environment = world_env.environment
		env.background_color = data["bg"]
		env.fog_light_color = data["fog"]
		env.ambient_light_color = data["accent"].lerp(Color.WHITE, 0.45)
	if sun_light:
		sun_light.light_color = data["sun"]
		sun_light.light_energy = data["energy"]
	biome_changed.emit(target_idx, data)
