class_name MenuController
extends CanvasLayer
## Main screen UI overlaid on the live 3D world showing the animated hero and THE NULL.

signal play_pressed()

var info_panel: PanelContainer
var info_label: Label
var quality_btn: Button

func _ready() -> void:
	_build_menu()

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

	var title := Label.new()
	title.text = "GRAVITY SHIFT"
	title.add_theme_font_size_override("font_size", 52)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "ESCAPE THE NULL"
	subtitle.add_theme_font_size_override("font_size", 24)
	vbox.add_child(subtitle)

	var play_btn := Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(240, 62)
	play_btn.pressed.connect(func(): play_pressed.emit())
	vbox.add_child(play_btn)

	var record_btn := Button.new()
	record_btn.text = "RECORD"
	record_btn.custom_minimum_size = Vector2(240, 48)
	record_btn.pressed.connect(_show_records)
	vbox.add_child(record_btn)

	var skins_btn := Button.new()
	skins_btn.text = "SKINS"
	skins_btn.custom_minimum_size = Vector2(240, 48)
	skins_btn.pressed.connect(_show_skins)
	vbox.add_child(skins_btn)

	var settings_btn := Button.new()
	settings_btn.text = "SETTINGS"
	settings_btn.custom_minimum_size = Vector2(240, 48)
	settings_btn.pressed.connect(_show_settings)
	vbox.add_child(settings_btn)

	info_panel = PanelContainer.new()
	info_panel.visible = false
	info_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	info_panel.offset_left = -460
	info_panel.offset_top = -170
	info_panel.offset_right = -56
	info_panel.offset_bottom = 170
	var p_vb := VBoxContainer.new()
	info_panel.add_child(p_vb)
	info_label = Label.new()
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	p_vb.add_child(info_label)
	quality_btn = Button.new()
	quality_btn.visible = false
	quality_btn.pressed.connect(_cycle_quality)
	p_vb.add_child(quality_btn)
	root.add_child(info_panel)

func _show_records() -> void:
	info_panel.visible = true
	quality_btn.visible = false
	var daily: Dictionary = SaveSystem.data.get("daily_progress", {})
	var achs: Array = SaveSystem.data.get("achievements", [])
	info_label.text = (
		"PERSONAL BEST: %d\nTOTAL DISTANCE: %dm\nCRYSTALS: %d\nRUNS: %d\n\n"
		+ "DAILY QUESTS:\n• Crystals: %d / 50\n• Distance: %d / 1000m\n• Shifts: %d / 40\n\n"
		+ "ACHIEVEMENTS (%d): %s"
	) % [
		SaveSystem.get_high_score(),
		int(SaveSystem.data.get("total_distance", 0)),
		int(SaveSystem.data.get("total_crystals", 0)),
		int(SaveSystem.data.get("total_runs", 0)),
		int(daily.get("crystals", 0)),
		int(daily.get("distance", 0)),
		int(daily.get("shifts", 0)),
		achs.size(),
		", ".join(achs) if achs.size() > 0 else "None yet",
	]

func _show_skins() -> void:
	info_panel.visible = true
	quality_btn.visible = false
	var unlocked: Array = SaveSystem.data.get("unlocked_skins", ["cyan_strider"])
	var lines: Array[String] = ["SKINS (auto-unlock by score):"]
	for skin in GameConstants.SKINS:
		var status := "EQUIPPED" if skin["id"] == SaveSystem.get_selected_skin() else ("UNLOCKED" if unlocked.has(skin["id"]) else "LOCKED (%d)" % int(skin["unlock_score"]))
		lines.append("• %s — %s" % [skin["name"], status])
	info_label.text = "\n".join(lines)

func _show_settings() -> void:
	info_panel.visible = true
	quality_btn.visible = true
	var q: String = SaveSystem.get_quality()
	info_label.text = "GRAPHICS & PERFORMANCE\nTarget: 60 FPS (Android Mobile Renderer)\nCurrent preset: %s" % q
	quality_btn.text = "CYCLE QUALITY (%s)" % q

func _cycle_quality() -> void:
	var order: Array[String] = ["LOW", "MEDIUM", "HIGH"]
	var idx: int = order.find(SaveSystem.get_quality())
	var next_q: String = order[(idx + 1) % order.size()]
	SaveSystem.set_quality(next_q)
	_show_settings()
