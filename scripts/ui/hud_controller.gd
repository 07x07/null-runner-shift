class_name HUDController
extends CanvasLayer
## Landscape mobile HUD: touch buttons (Shift Left, Shift Right, Energy Pulse),
## score/combo display, biome indicator, and THE NULL proximity bar.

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
var pause_panel: PanelContainer
var gameover_panel: PanelContainer
var gameover_stats: Label
var warning_banner: Label
var _warn_timer: float = 0.0

func _ready() -> void:
	_build_hud()

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# Top bar stats
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 28
	top_bar.offset_top = 18
	top_bar.offset_right = -28
	top_bar.add_theme_constant_override("separation", 24)
	root.add_child(top_bar)

	score_label = Label.new()
	score_label.text = "%s: 0" % tr("HUD_SCORE")
	score_label.add_theme_font_size_override("font_size", 28)
	top_bar.add_child(score_label)

	combo_label = Label.new()
	combo_label.text = "x1"
	combo_label.add_theme_font_size_override("font_size", 24)
	top_bar.add_child(combo_label)

	biome_label = Label.new()
	biome_label.text = "FRACTURE CITY"
	biome_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	biome_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	biome_label.add_theme_font_size_override("font_size", 22)
	top_bar.add_child(biome_label)

	var pause_btn := Button.new()
	pause_btn.text = "||"
	pause_btn.custom_minimum_size = Vector2(56, 44)
	pause_btn.pressed.connect(func(): pause_pressed.emit())
	top_bar.add_child(pause_btn)

	# THE NULL proximity meter
	null_bar = ProgressBar.new()
	null_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	null_bar.offset_left = 300
	null_bar.offset_top = 66
	null_bar.offset_right = -300
	null_bar.offset_bottom = 84
	null_bar.max_value = 100.0
	null_bar.show_percentage = false
	root.add_child(null_bar)

	warning_banner = Label.new()
	warning_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	warning_banner.offset_top = 92
	warning_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_banner.text = ""
	warning_banner.add_theme_font_size_override("font_size", 24)
	root.add_child(warning_banner)

	# Landscape Mobile Touch Controls
	var btn_left := Button.new()
	btn_left.text = tr("HUD_SHIFT_LEFT")
	btn_left.custom_minimum_size = Vector2(180, 96)
	btn_left.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	btn_left.offset_left = 34
	btn_left.offset_top = -132
	btn_left.offset_right = 214
	btn_left.offset_bottom = -36
	btn_left.pressed.connect(func(): left_pressed.emit())
	root.add_child(btn_left)

	var btn_right := Button.new()
	btn_right.text = tr("HUD_SHIFT_RIGHT")
	btn_right.custom_minimum_size = Vector2(180, 96)
	btn_right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_right.offset_left = -214
	btn_right.offset_top = -132
	btn_right.offset_right = -34
	btn_right.offset_bottom = -36
	btn_right.pressed.connect(func(): right_pressed.emit())
	root.add_child(btn_right)

	var btn_pulse := Button.new()
	btn_pulse.text = tr("HUD_PULSE")
	btn_pulse.custom_minimum_size = Vector2(210, 72)
	btn_pulse.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn_pulse.offset_left = -229
	btn_pulse.offset_top = -220
	btn_pulse.offset_right = -19
	btn_pulse.offset_bottom = -148
	btn_pulse.pressed.connect(func(): pulse_pressed.emit())
	root.add_child(btn_pulse)

	breaker_label = Label.new()
	breaker_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	breaker_label.offset_left = 36
	breaker_label.offset_top = -170
	breaker_label.text = "%s: 1" % tr("HUD_BREAKERS")
	root.add_child(breaker_label)

	# Pause Overlay
	pause_panel = PanelContainer.new()
	pause_panel.visible = false
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -160; pause_panel.offset_top = -120
	pause_panel.offset_right = 160; pause_panel.offset_bottom = 120
	var p_vb := VBoxContainer.new()
	pause_panel.add_child(p_vb)
	var p_title := Label.new(); p_title.text = tr("PAUSE_TITLE"); p_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_vb.add_child(p_title)
	var p_resume := Button.new(); p_resume.text = tr("PAUSE_RESUME")
	p_resume.pressed.connect(func(): pause_pressed.emit())
	p_vb.add_child(p_resume)
	var p_menu := Button.new(); p_menu.text = tr("PAUSE_MENU")
	p_menu.pressed.connect(func(): menu_pressed.emit())
	p_vb.add_child(p_menu)
	root.add_child(pause_panel)

	# Game Over Overlay
	gameover_panel = PanelContainer.new()
	gameover_panel.visible = false
	gameover_panel.set_anchors_preset(Control.PRESET_CENTER)
	gameover_panel.offset_left = -210; gameover_panel.offset_top = -150
	gameover_panel.offset_right = 210; gameover_panel.offset_bottom = 150
	var g_vb := VBoxContainer.new()
	gameover_panel.add_child(g_vb)
	var g_title := Label.new(); g_title.text = tr("GAMEOVER_TITLE"); g_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g_title.add_theme_font_size_override("font_size", 24)
	g_vb.add_child(g_title)
	gameover_stats = Label.new()
	gameover_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g_vb.add_child(gameover_stats)
	var g_retry := Button.new(); g_retry.text = tr("GAMEOVER_RETRY")
	g_retry.pressed.connect(func(): restart_pressed.emit())
	g_vb.add_child(g_retry)
	var g_menu := Button.new(); g_menu.text = tr("PAUSE_MENU")
	g_menu.pressed.connect(func(): menu_pressed.emit())
	g_vb.add_child(g_menu)
	root.add_child(gameover_panel)

func _process(delta: float) -> void:
	if _warn_timer > 0.0:
		_warn_timer -= delta
		if _warn_timer <= 0.0:
			warning_banner.text = ""

func update_score(score: int, mult: int, combo: int) -> void:
	score_label.text = "%s: %d" % [tr("HUD_SCORE"), score]
	combo_label.text = "x%d (%d)" % [mult, combo]

func update_biome(name_str: String) -> void:
	biome_label.text = name_str

func update_null_danger(ratio: float) -> void:
	null_bar.value = ratio * 100.0

func update_breakers(count: int) -> void:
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
