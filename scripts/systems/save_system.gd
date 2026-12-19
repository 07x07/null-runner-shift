extends Node
## Local JSON persistence for high score, skins, achievements, daily quests,
## stats, and quality/audio settings.

const SAVE_PATH: String = "user://null_runner_shift_save.json"

var data: Dictionary = {
	"high_score": 0,
	"total_distance": 0,
	"total_crystals": 0,
	"total_runs": 0,
	"selected_skin": "cyan_strider",
	"unlocked_skins": ["cyan_strider"],
	"achievements": [],
	"daily_progress": {"crystals": 0, "distance": 0, "shifts": 0},
	"settings": {
		"quality": "HIGH",
		"locale": "en",
		"sfx_volume": 0.8,
		"music_volume": 0.65,
		"vibration": true,
	},
}

func _ready() -> void:
	load_data()

func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			data[k] = parsed[k]

func save_data() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func record_run(run_score: int, run_distance: float, run_crystals: int, run_shifts: int) -> bool:
	var is_new_record: bool = run_score > int(data.get("high_score", 0))
	if is_new_record:
		data["high_score"] = run_score
	data["total_distance"] = int(data.get("total_distance", 0)) + int(run_distance)
	data["total_crystals"] = int(data.get("total_crystals", 0)) + run_crystals
	data["total_runs"] = int(data.get("total_runs", 0)) + 1

	var daily: Dictionary = data.get("daily_progress", {"crystals": 0, "distance": 0, "shifts": 0})
	daily["crystals"] = int(daily.get("crystals", 0)) + run_crystals
	daily["distance"] = int(daily.get("distance", 0)) + int(run_distance)
	daily["shifts"] = int(daily.get("shifts", 0)) + run_shifts
	data["daily_progress"] = daily

	# Unlock skins based on high score
	var unlocked: Array = data.get("unlocked_skins", ["cyan_strider"])
	for skin in GameConstants.SKINS:
		if int(data["high_score"]) >= int(skin["unlock_score"]) and not unlocked.has(skin["id"]):
			unlocked.append(skin["id"])
	data["unlocked_skins"] = unlocked

	# Achievements
	var achs: Array = data.get("achievements", [])
	if run_distance >= 500.0 and not achs.has("SECTOR_RUNNER"):
		achs.append("SECTOR_RUNNER")
	if run_crystals >= 25 and not achs.has("CRYSTAL_HUNTER"):
		achs.append("CRYSTAL_HUNTER")
	if run_score >= 5000 and not achs.has("GRAVITY_MASTER"):
		achs.append("GRAVITY_MASTER")
	data["achievements"] = achs

	save_data()
	return is_new_record

func get_high_score() -> int:
	return int(data.get("high_score", 0))

func get_selected_skin() -> String:
	return str(data.get("selected_skin", "cyan_strider"))

func set_selected_skin(skin_id: String) -> void:
	if data.get("unlocked_skins", ["cyan_strider"]).has(skin_id):
		data["selected_skin"] = skin_id
		save_data()

func get_quality() -> String:
	return str(data.get("settings", {}).get("quality", "HIGH"))

func set_quality(q: String) -> void:
	var s: Dictionary = data.get("settings", {})
	s["quality"] = q
	data["settings"] = s
	save_data()

func get_locale() -> String:
	return str(data.get("settings", {}).get("locale", "en"))

func set_locale(loc: String) -> void:
	var s: Dictionary = data.get("settings", {})
	s["locale"] = loc
	data["settings"] = s
	save_data()
