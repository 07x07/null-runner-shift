extends Node
## Centralized localization manager backed by Godot's TranslationServer.
## Loads res://localization/translations.csv (kept inside APK via include_filter="*.csv")
## and falls back to compiled EN/RU defaults only if CSV cannot be read, so raw keys never appear.

signal locale_changed(new_locale: String)

const CSV_PATH: String = "res://localization/translations.csv"
const DEFAULT_LOCALE: String = "en"

var available_locales: Array[String] = []
var current_locale: String = DEFAULT_LOCALE

const LOCALE_LABELS: Dictionary = {
	"en": "English",
	"ru": "Русский",
}

const FALLBACK_EN: Dictionary = {
	"MENU_TITLE": "NULL RUNNER",
	"MENU_SUBTITLE": "SHIFT",
	"MENU_PLAY": "PLAY",
	"MENU_RECORD": "RECORD",
	"MENU_SKINS": "SKINS",
	"MENU_SETTINGS": "SETTINGS",
	"SETTINGS_TITLE": "GRAPHICS & LANGUAGE",
	"SETTINGS_QUALITY": "QUALITY",
	"SETTINGS_LANGUAGE": "LANGUAGE",
	"SETTINGS_TARGET_FPS": "Target: 60 FPS (Android Mobile Renderer)",
	"HUD_SCORE": "SCORE",
	"HUD_SHIFT_LEFT": "< SHIFT",
	"HUD_SHIFT_RIGHT": "SHIFT >",
	"HUD_PULSE": "PULSE",
	"HUD_BREAKERS": "BREAKERS",
	"PAUSE_TITLE": "PAUSED",
	"PAUSE_RESUME": "RESUME",
	"PAUSE_MENU": "MAIN MENU",
	"GAMEOVER_TITLE": "CONSUMED BY THE NULL",
	"GAMEOVER_RETRY": "PLAY AGAIN",
	"GAMEOVER_BEST": "BEST",
	"GAMEOVER_DISTANCE": "DISTANCE",
	"GAMEOVER_NEW_RECORD": "NEW RECORD!",
	"HUD_ENERGY": "ENERGY",
	"WARN_PULSE_READY": "NULL BREAKER READY!",
	"WARN_NULL_SURGE": "THE NULL SURGING!",
	"WARN_DESTRUCTION_WAVE": "SPACE COLLAPSING!",
}

const FALLBACK_RU: Dictionary = {
	"MENU_TITLE": "NULL RUNNER",
	"MENU_SUBTITLE": "СДВИГ",
	"MENU_PLAY": "ИГРАТЬ",
	"MENU_RECORD": "РЕКОРДЫ",
	"MENU_SKINS": "ОБЛИКИ",
	"MENU_SETTINGS": "НАСТРОЙКИ",
	"SETTINGS_TITLE": "ГРАФИКА И ЯЗЫК",
	"SETTINGS_QUALITY": "КАЧЕСТВО",
	"SETTINGS_LANGUAGE": "ЯЗЫК",
	"SETTINGS_TARGET_FPS": "Цель: 60 FPS (Android Mobile Renderer)",
	"HUD_SCORE": "СЧЁТ",
	"HUD_SHIFT_LEFT": "< ВЛЕВО",
	"HUD_SHIFT_RIGHT": "ВПРАВО >",
	"HUD_PULSE": "ИМПУЛЬС",
	"HUD_BREAKERS": "ПРОБОИ",
	"PAUSE_TITLE": "ПАУЗА",
	"PAUSE_RESUME": "ПРОДОЛЖИТЬ",
	"PAUSE_MENU": "ГЛАВНОЕ МЕНЮ",
	"GAMEOVER_TITLE": "ПОГЛОЩЁН БЕЗДНОЙ",
	"GAMEOVER_RETRY": "ЕЩЁ РАЗ",
	"GAMEOVER_BEST": "РЕКОРД",
	"GAMEOVER_DISTANCE": "ДИСТАНЦИЯ",
	"GAMEOVER_NEW_RECORD": "НОВЫЙ РЕКОРД!",
	"HUD_ENERGY": "ЭНЕРГИЯ",
	"WARN_PULSE_READY": "NULL BREAKER ГОТОВ!",
	"WARN_NULL_SURGE": "THE NULL УСКОРЯЕТСЯ!",
	"WARN_DESTRUCTION_WAVE": "ПРОСТРАНСТВО РУШИТСЯ!",
}

func _ready() -> void:
	if not load_translations_from_csv(CSV_PATH):
		_register_fallback_translations()
	var saved: String = SaveSystem.get_locale()
	set_locale(saved if available_locales.has(saved) else DEFAULT_LOCALE, false)

func _register_fallback_translations() -> void:
	available_locales = ["en", "ru"]
	var t_en := Translation.new()
	t_en.locale = "en"
	for k in FALLBACK_EN.keys():
		t_en.add_message(k, FALLBACK_EN[k])
	var t_ru := Translation.new()
	t_ru.locale = "ru"
	for k in FALLBACK_RU.keys():
		t_ru.add_message(k, FALLBACK_RU[k])
	TranslationServer.add_translation(t_en)
	TranslationServer.add_translation(t_ru)

func load_translations_from_csv(path: String) -> bool:
	if not FileAccess.file_exists(path):
		push_warning("LocalizationManager: missing translation file, using fallback: " + path)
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

	var loaded_keys: int = 0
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
		loaded_keys += 1

	file.close()
	if loaded_keys == 0:
		return false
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
