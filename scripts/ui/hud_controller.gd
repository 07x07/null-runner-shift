class_name HUDController
extends CanvasLayer
## Landscape mobile HUD: enlarged ergonomic touch controls (Shift Left, Shift Right,
## Energy Pulse), high-contrast fonts, live localization refresh, and THE NULL meter.

signal left_pressed()
signal right_pressed()
signal pulse_pressed()
signal pause_pressed()
signal restart_pressed()
signal menu_pressed()

var score_label: Label
var combo_label: Label
var biome_label: Label
var null_bar: ProgressBar
var breaker_label: Label
var energy_bar: ProgressBar
var btn_left: Button
var btn_right: Button
var btn_pulse: Button
var p_title: Label
var p_resume: Button
var p_menu: Button
var g_title: Label
var g_retry: Button
var g_menu: Button
var pause_panel: PanelContainer
var gameover_panel: PanelContainer
var gameover_stats: Label
var warning_banner: Label
var _warn_timer: float = 0.0
var _last_score: int = 0
var _last_mult: int = 1
var _last_combo: int = 0
var _last_breakers: int = 1

func _ready() -> void:
	_build_hud()
	LocalizationManager.locale_changed.connect(func(_loc): _refresh_texts())
	_refresh_texts()

func _make_touch_style(border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.08, 0.16, 0.72)
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(18)
	return s

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# Top bar stats
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 28
	top_bar.offset_top = 16
	top_bar.offset_right = -28
	top_bar.add_theme_constant_override("separation", 24)
	root.add_child(top_bar)

	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 34)
	top_bar.add_child(score_label)

	combo_label = Label.new()
	combo_label.text = "x1"
	combo_label.add_theme_font_size_override("font_size", 28)
	top_bar.add_child(combo_label)

	biome_label = Label.new()
	biome_label.text = "FRACTURE CITY"
	biome_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	biome_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	biome_label.add_theme_font_size_override("font_size", 26)
	top_bar.add_child(biome_label)

	var pause_btn := Button.new()
	pause_btn.text = "||"
	pause_btn.custom_minimum_size = Vector2(68, 54)
	pause_btn.add_theme_font_size_override("font_size", 24)
	pause_btn.pressed.connect(func(): pause_pressed.emit())
	top_bar.add_child(pause_btn)

	# THE NULL proximity meter
	null_bar = ProgressBar.new()
	null_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	null_bar.offset_left = 260
	null_bar.offset_top = 74
	null_bar.offset_right = -260
	null_bar.offset_bottom = 96
	null_bar.max_value = 100.0
	null_bar.show_percentage = false
	root.add_child(null_bar)

	warning_banner = Label.new()
	warning_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	warning_banner.offset_top = 108
	warning_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_banner.text = ""
	warning_banner.add_theme_font_size_override("font_size", 30)
	root.add_child(warning_banner)

	# Enlarged ergonomic thumb controls for Android Landscape
	btn_left = Button.new()
	btn_left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	btn_left.offset_left = 28
	btn_left.offset_top = -152
	btn_left.offset_right = 248
	btn_left.offset_bottom = -32
	btn_left.add_theme_font_size_override("font_size", 28)
	btn_left.add_theme_stylebox_override("normal", _make_touch_style(Color(0.0, 0.92, 1.0, 0.9)))
	btn_left.pressed.connect(func(): left_pressed.emit())
	root.add_child(btn_left)

	btn_right = Button.new()
	btn_right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_right.offset_left = -248
	btn_right.offset_top = -152
	btn_right.offset_right = -28
	btn_right.offset_bottom = -32
	btn_right.add_theme_font_size_override("font_size", 28)
	btn_right.add_theme_stylebox_override("normal", _make_touch_style(Color(0.0, 0.92, 1.0, 0.9)))
	btn_right.pressed.connect(func(): right_pressed.emit())
	root.add_child(btn_right)

	btn_pulse = Button.new()
	btn_pulse.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_pulse.offset_left = -248
	btn_pulse.offset_top = -256
	btn_pulse.offset_right = -28
	btn_pulse.offset_bottom = -168
	btn_pulse.add_theme_font_size_override("font_size", 24)
	btn_pulse.add_theme_stylebox_override("normal", _make_touch_style(Color(0.82, 0.24, 1.0, 0.95)))
	btn_pulse.pressed.connect(func(): pulse_pressed.emit())
	root.add_child(btn_pulse)

	breaker_label = Label.new()
	breaker_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	breaker_label.offset_left = 34
	breaker_label.offset_top = -196
	breaker_label.add_theme_font_size_override("font_size", 24)
	root.add_child(breaker_label)

	energy_bar = ProgressBar.new()
	energy_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	energy_bar.offset_left = -248
	energy_bar.offset_top = -278
	energy_bar.offset_right = -28
	energy_bar.offset_bottom = -262
	energy_bar.max_value = 100.0
	energy_bar.value = 35.0
	energy_bar.show_percentage = false
	root.add_child(energy_bar)

	# Pause Overlay
	pause_panel = PanelContainer.new()
	pause_panel.visible = false
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -180; pause_panel.offset_top = -130
	pause_panel.offset_right = 180; pause_panel.offset_bottom = 130
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 14)
	pause_panel.add_child(p_vb)
	p_title = Label.new(); p_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_title.add_theme_font_size_override("font_size", 30)
	p_vb.add_child(p_title)
	p_resume = Button.new(); p_resume.custom_minimum_size = Vector2(260, 56)
	p_resume.add_theme_font_size_override("font_size", 24)
	p_resume.pressed.connect(func(): pause_pressed.emit())
	p_vb.add_child(p_resume)
	p_menu = Button.new(); p_menu.custom_minimum_size = Vector2(260, 56)
	p_menu.add_theme_font_size_override("font_size", 24)
	p_menu.pressed.connect(func(): menu_pressed.emit())
	p_vb.add_child(p_menu)
	root.add_child(pause_panel)

	# Game Over Overlay
	gameover_panel = PanelContainer.new()
	gameover_panel.visible = false
	gameover_panel.set_anchors_preset(Control.PRESET_CENTER)
	gameover_panel.offset_left = -240; gameover_panel.offset_top = -170
	gameover_panel.offset_right = 240; gameover_panel.offset_bottom = 170
	var g_vb := VBoxContainer.new()
	g_vb.add_theme_constant_override("separation", 14)
	gameover_panel.add_child(g_vb)
	g_title = Label.new(); g_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g_title.add_theme_font_size_override("font_size", 28)
	g_vb.add_child(g_title)
	gameover_stats = Label.new()
	gameover_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gameover_stats.add_theme_font_size_override("font_size", 24)
	g_vb.add_child(gameover_stats)
	g_retry = Button.new(); g_retry.custom_minimum_size = Vector2(280, 58)
	g_retry.add_theme_font_size_override("font_size", 24)
	g_retry.pressed.connect(func(): restart_pressed.emit())
	g_vb.add_child(g_retry)
	g_menu = Button.new(); g_menu.custom_minimum_size = Vector2(280, 58)
	g_menu.add_theme_font_size_override("font_size", 24)
	g_menu.pressed.connect(func(): menu_pressed.emit())
	g_vb.add_child(g_menu)
	root.add_child(gameover_panel)

func _refresh_texts() -> void:
	score_label.text = "%s: %d" % [tr("HUD_SCORE"), _last_score]
	combo_label.text = "x%d (%d)" % [_last_mult, _last_combo]
	breaker_label.text = "%s: %d" % [tr("HUD_BREAKERS"), _last_breakers]
	btn_left.text = tr("HUD_SHIFT_LEFT")
	btn_right.text = tr("HUD_SHIFT_RIGHT")
	btn_pulse.text = tr("HUD_PULSE")
	p_title.text = tr("PAUSE_TITLE")
	p_resume.text = tr("PAUSE_RESUME")
	p_menu.text = tr("PAUSE_MENU")
	g_title.text = tr("GAMEOVER_TITLE")
	g_retry.text = tr("GAMEOVER_RETRY")
	g_menu.text = tr("PAUSE_MENU")

func _process(delta: float) -> void:
	if _warn_timer > 0.0:
		_warn_timer -= delta
		if _warn_timer <= 0.0:
			warning_banner.text = ""

func update_score(score: int, mult: int, combo: int) -> void:
	_last_score = score
	_last_mult = mult
	_last_combo = combo
	score_label.text = "%s: %d" % [tr("HUD_SCORE"), score]
	combo_label.text = "x%d (%d)" % [mult, combo]

func update_biome(name_str: String) -> void:
	biome_label.text = name_str

func update_null_danger(ratio: float) -> void:
	null_bar.value = ratio * 100.0

func update_energy(pct: float) -> void:
	if energy_bar:
		energy_bar.value = clampf(pct, 0.0, 100.0)

func update_breakers(count: int) -> void:
	_last_breakers = count
	breaker_label.text = "%s: %d" % [tr("HUD_BREAKERS"), count]

func show_warning(text: String, duration: float = 1.4) -> void:
	warning_banner.text = text
	_warn_timer = duration

func show_gameover(score: int, high_score: int, is_new: bool, distance_m: float) -> void:
	var tag := " (%s)" % tr("GAMEOVER_NEW_RECORD") if is_new else ""
	gameover_stats.text = "%s: %d%s\n%s: %d\n%s: %dm" % [tr("HUD_SCORE"), score, tag, tr("GAMEOVER_BEST"), high_score, tr("GAMEOVER_DISTANCE"), int(distance_m)]
	gameover_panel.visible = true

func hide_overlays() -> void:
	pause_panel.visible = false
	gameover_panel.visible = false
