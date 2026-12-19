class_name MenuController
extends CanvasLayer
## Main screen UI overlaid on the live 3D world showing the animated hero and THE NULL.
## All user-facing strings go through LocalizationManager / TranslationServer (`tr()`).

signal play_pressed()

var title_label: Label
var subtitle_label: Label
var play_btn: Button
var record_btn: Button
var skins_btn: Button
var settings_btn: Button
var info_panel: PanelContainer
var info_label: Label
var quality_btn: Button
var lang_btn: Button
var _active_panel: String = ""

func _ready() -> void:
	_build_menu()
	LocalizationManager.locale_changed.connect(func(_loc): _refresh_texts())
	_refresh_texts()

func _build_menu() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	vbox.offset_left = 56
	vbox.offset_top = 80
	vbox.offset_right = 440
	vbox.add_theme_constant_override("separation", 16)
	root.add_child(vbox)

	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 52)
	vbox.add_child(title_label)

	subtitle_label = Label.new()
	subtitle_label.add_theme_font_size_override("font_size", 24)
	vbox.add_child(subtitle_label)

	play_btn = Button.new()
	play_btn.custom_minimum_size = Vector2(240, 62)
	play_btn.pressed.connect(func(): play_pressed.emit())
	vbox.add_child(play_btn)

	record_btn = Button.new()
	record_btn.custom_minimum_size = Vector2(240, 48)
	record_btn.pressed.connect(_show_records)
	vbox.add_child(record_btn)

	skins_btn = Button.new()
	skins_btn.custom_minimum_size = Vector2(240, 48)
	skins_btn.pressed.connect(_show_skins)
	vbox.add_child(skins_btn)

	settings_btn = Button.new()
	settings_btn.custom_minimum_size = Vector2(240, 48)
	settings_btn.pressed.connect(_show_settings)
	vbox.add_child(settings_btn)

	info_panel = PanelContainer.new()
	info_panel.visible = false
	info_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	info_panel.offset_left = -480
	info_panel.offset_top = -180
	info_panel.offset_right = -56
	info_panel.offset_bottom = 180
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 10)
	info_panel.add_child(p_vb)
	info_label = Label.new()
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	p_vb.add_child(info_label)
	quality_btn = Button.new()
	quality_btn.visible = false
	quality_btn.pressed.connect(_cycle_quality)
	p_vb.add_child(quality_btn)
	lang_btn = Button.new()
	lang_btn.visible = false
	lang_btn.pressed.connect(func(): LocalizationManager.cycle_locale())
	p_vb.add_child(lang_btn)
	root.add_child(info_panel)

func _refresh_texts() -> void:
	title_label.text = tr("MENU_TITLE")
	subtitle_label.text = tr("MENU_SUBTITLE")
	play_btn.text = tr("MENU_PLAY")
	record_btn.text = tr("MENU_RECORD")
	skins_btn.text = tr("MENU_SKINS")
	settings_btn.text = tr("MENU_SETTINGS")
	if _active_panel == "records":
		_show_records()
	elif _active_panel == "skins":
		_show_skins()
	elif _active_panel == "settings":
		_show_settings()

func _show_records() -> void:
	_active_panel = "records"
	info_panel.visible = true
	quality_btn.visible = false
	lang_btn.visible = false
	var daily: Dictionary = SaveSystem.data.get("daily_progress", {})
	var achs: Array = SaveSystem.data.get("achievements", [])
	info_label.text = (
		"%s: %d\n%s: %dm\n%s: %d\n%s: %d\n\n"
		+ "%s:\n• %s: %d / 50\n• %s: %d / 1000m\n• Shift: %d / 40\n\n"
		+ "%s (%d): %s"
	) % [
		tr("RECORDS_BEST"),
		SaveSystem.get_high_score(),
		tr("RECORDS_TOTAL_DIST"),
		int(SaveSystem.data.get("total_distance", 0)),
		tr("RECORDS_CRYSTALS"),
		int(SaveSystem.data.get("total_crystals", 0)),
		tr("RECORDS_RUNS"),
		int(SaveSystem.data.get("total_runs", 0)),
		tr("RECORDS_DAILY"),
		tr("RECORDS_CRYSTALS"),
		int(daily.get("crystals", 0)),
		tr("GAMEOVER_DISTANCE"),
		int(daily.get("distance", 0)),
		int(daily.get("shifts", 0)),
		tr("RECORDS_ACHIEVEMENTS"),
		achs.size(),
		", ".join(achs) if achs.size() > 0 else tr("RECORDS_NONE"),
	]

func _show_skins() -> void:
	_active_panel = "skins"
	info_panel.visible = true
	quality_btn.visible = false
	lang_btn.visible = false
	var unlocked: Array = SaveSystem.data.get("unlocked_skins", ["cyan_strider"])
	var lines: Array[String] = [tr("SKINS_TITLE") + ":"]
	for skin in GameConstants.SKINS:
		var status := tr("SKINS_EQUIPPED") if skin["id"] == SaveSystem.get_selected_skin() else (tr("SKINS_UNLOCKED") if unlocked.has(skin["id"]) else "%s (%d)" % [tr("SKINS_LOCKED"), int(skin["unlock_score"])])
		lines.append("• %s — %s" % [skin["name"], status])
	info_label.text = "\n".join(lines)

func _show_settings() -> void:
	_active_panel = "settings"
	info_panel.visible = true
	quality_btn.visible = true
	lang_btn.visible = true
	var q: String = SaveSystem.get_quality()
	info_label.text = "%s\n%s\n%s: %s" % [tr("SETTINGS_TITLE"), tr("SETTINGS_TARGET_FPS"), tr("SETTINGS_QUALITY"), q]
	quality_btn.text = "%s: %s" % [tr("SETTINGS_QUALITY"), q]
	lang_btn.text = "%s: %s" % [tr("SETTINGS_LANGUAGE"), LocalizationManager.get_locale_display_name()]

func _cycle_quality() -> void:
	var order: Array[String] = ["LOW", "MEDIUM", "HIGH"]
	var idx: int = order.find(SaveSystem.get_quality())
	var next_q: String = order[(idx + 1) % order.size()]
	SaveSystem.set_quality(next_q)
	_show_settings()
