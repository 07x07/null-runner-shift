extends Node
## Manages score, crystal combos, multipliers, near-miss risky bonuses, and stats.

signal score_updated(score: int, multiplier: int, combo: int)
signal bonus_awarded(label: String, points: int)

var score: int = 0
var distance_m: float = 0.0
var crystals: int = 0
var artifacts: int = 0
var combo: int = 0
var multiplier: int = 1
var combo_timer: float = 0.0
var near_misses: int = 0
var shifts_performed: int = 0

func reset() -> void:
	score = 0
	distance_m = 0.0
	crystals = 0
	artifacts = 0
	combo = 0
	multiplier = 1
	combo_timer = 0.0
	near_misses = 0
	shifts_performed = 0
	score_updated.emit(score, multiplier, combo)

func add_distance(delta_m: float) -> void:
	distance_m += delta_m
	score += int(round(delta_m * float(multiplier)))
	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - 0.016)
		if combo_timer <= 0.0:
			combo = 0
			multiplier = 1
	score_updated.emit(score, multiplier, combo)

func collect_crystal() -> void:
	crystals += 1
	combo += 1
	combo_timer = 3.2
	multiplier = mini(8, 1 + int(combo / 4))
	var pts: int = 25 * multiplier
	score += pts
	AudioManager.play_sfx("crystal")
	score_updated.emit(score, multiplier, combo)

func collect_artifact() -> void:
	artifacts += 1
	var pts: int = 250 * multiplier
	score += pts
	bonus_awarded.emit("RARE ARTIFACT", pts)
	AudioManager.play_sfx("artifact")
	score_updated.emit(score, multiplier, combo)

func award_near_miss() -> void:
	near_misses += 1
	var pts: int = 120 * multiplier
	score += pts
	bonus_awarded.emit("NEAR MISS!", pts)
	score_updated.emit(score, multiplier, combo)

func award_obstacle_clear(count: int) -> void:
	var pts: int = 80 * count * multiplier
	score += pts
	bonus_awarded.emit("NULL BREAKER", pts)
	score_updated.emit(score, multiplier, combo)

func record_shift() -> void:
	shifts_performed += 1
