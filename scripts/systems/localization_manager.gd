extends Node
## Centralized localization manager backed by Godot's TranslationServer.
## Dynamically discovers every language column present in res://localization/translations.csv
## so new languages can be added without modifying gameplay logic.

signal locale_changed(new_locale: String)

const CSV_PATH: String = "res://localization/translations.csv"
const DEFAULT_LOCALE: String = "en"

var available_locales: Array[String] = []
var current_locale: String = DEFAULT_LOCALE

const LOCALE_LABELS: Dictionary = {
	"en": "English",
	"ru": "Русский",
}

func _ready() -> void:
	load_translations_from_csv(CSV_PATH)
	var saved: String = SaveSystem.get_locale()
	set_locale(saved if available_locales.has(saved) else DEFAULT_LOCALE, false)

func load_translations_from_csv(path: String) -> bool:
	if not FileAccess.file_exists(path):
		push_warning("LocalizationManager: missing translation file: " + path)
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return false

	var header: PackedStringArray = file.get_csv_line(",")
	if header.size() < 2:
		file.close()
		return false

	available_locales.clear()
	var translations: Dictionary = {}
	for i in range(1, header.size()):
		var loc: String = header[i].strip_edges()
		if loc.is_empty():
			continue
		available_locales.append(loc)
		var t := Translation.new()
		t.locale = loc
		translations[i] = t

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line(",")
		if row.size() < 2:
			continue
		var key: String = row[0].strip_edges()
		if key.is_empty():
			continue
		for col_idx in translations.keys():
			if col_idx < row.size():
				var val: String = row[col_idx]
				(translations[col_idx] as Translation).add_message(key, val)

	file.close()
	for t in translations.values():
		TranslationServer.add_translation(t)
	return available_locales.size() > 0

func set_locale(locale: String, persist: bool = true) -> void:
	var target: String = locale if available_locales.has(locale) else DEFAULT_LOCALE
	current_locale = target
	TranslationServer.set_locale(target)
	if persist:
		SaveSystem.set_locale(target)
	locale_changed.emit(target)

func cycle_locale() -> String:
	if available_locales.size() == 0:
		return current_locale
	var idx: int = available_locales.find(current_locale)
	var next_loc: String = available_locales[(idx + 1) % available_locales.size()]
	set_locale(next_loc, true)
	return next_loc

func get_locale_display_name(locale: String = "") -> String:
	var loc: String = current_locale if locale.is_empty() else locale
	return str(LOCALE_LABELS.get(loc, loc.to_upper()))
