class_name GameUI
extends CanvasLayer
## Хардкорный тактический интерфейс: суровая океаническая телеметрия, давление в ATM, статус кровотечения,
## эволюция, свободный выбор из 74 реалистичных видов, карта с судами и островами.

signal start_survival_pressed
signal continue_pressed
signal pick_species_pressed(sp_id: String, teleport_home: bool, sandbox: bool)
signal evolve_chosen(sp_id: String)
signal respawn_same_pressed
signal restart_fry_pressed
signal teleport_world_pressed(world_pos: Vector2)
signal pause_toggled(paused: bool)
signal open_evo_requested
signal trigger_ability_requested
signal toggle_stealth_requested
signal cycle_weather_requested
signal mouse_steer_toggled(enabled: bool)
signal return_to_title_pressed

var player: Player
var eco: Ecosystem
var maritime: Node
var env: EnvironmentSim

var title_root: Control
var btn_continue: Button
var hud_root: Control
var evo_panel: Control
var catalog_panel: Control
var map_panel: Control
var death_panel: Control
var pause_panel: Control

var hud_preview: CreaturePreview
var lbl_name: Label
var lbl_sub: Label
var bar_hp: ProgressBar
var lbl_hp: Label
var bar_hunger: ProgressBar
var lbl_hunger: Label
var bar_stam: ProgressBar
var lbl_stam: Label
var air_box: Control
var bar_air: ProgressBar
var lbl_air: Label
var lbl_stealth: Label
var lbl_bleed: Label
var lbl_electro: Label
var lbl_swim: Label
var lbl_adapt: Label

var lbl_biome: Label
var lbl_env: Label
var warn_box: PanelContainer
var lbl_warn: Label

var minimap: WorldMapView
var full_map: WorldMapView
var lbl_map_hint: Label
var map_tp_bar: HBoxContainer

var bar_xp: ProgressBar
var lbl_xp: Label
var btn_evolve: Button
var btn_ability: Button
var btn_stealth: Button
var btn_weather: Button
var btn_mouse: Button
var btn_mute: Button

var toast_box: PanelContainer
var lbl_toast: Label
var _toast_timer: float = 0.0

var evo_cards_box: HBoxContainer
var catalog_grid: GridContainer
var catalog_info_lbl: Label
var chk_teleport_home: CheckBox
var _catalog_filter: String = "all"
var _catalog_from_title: bool = false

var death_cause_lbl: Label
var death_stats_lbl: Label

var pause_chk_mouse: CheckBox
var pause_chk_mute: CheckBox
var pause_adapt_lbl: Label

var _pulse_t: float = 0.0

func _ready() -> void:
	layer = 10
	_build_title()
	_build_hud()
	_build_evo_panel()
	_build_catalog_panel()
	_build_map_panel()
	_build_death_panel()
	_build_pause_panel()
	show_title(false, "")

func _process(dt: float) -> void:
	_pulse_t += dt
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - dt)
		toast_box.modulate.a = clampf(_toast_timer * 1.4, 0.0, 1.0)
		if _toast_timer <= 0.0:
			toast_box.visible = false
	if hud_root.visible and player != null:
		_refresh_hud()

# ============================================================ ХАРДКОРНЫЕ ТАКТИЧЕСКИЕ СТИЛИ

func _panel_style(bg: Color = Color(0.03, 0.04, 0.06, 0.88), border: Color = Color(0.62, 0.45, 0.22, 0.62), rad: int = 4) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(1)
	st.border_width_top = 2
	st.set_corner_radius_all(rad)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 9
	st.content_margin_bottom = 9
	return st

func _btn_style(bg: Color, border: Color, rad: int = 3) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(1)
	st.border_width_left = 3
	st.set_corner_radius_all(rad)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	return st

func _style_btn(b: Button, accent: Color = Color(0.12, 0.17, 0.23), font_sz: int = 14, border_col: Color = Color(0.76, 0.56, 0.24)) -> void:
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96))
	b.add_theme_stylebox_override("normal", _btn_style(accent, border_col))
	b.add_theme_stylebox_override("hover", _btn_style(accent.lightened(0.16), border_col.lightened(0.28)))
	b.add_theme_stylebox_override("pressed", _btn_style(accent.darkened(0.18), border_col))
	b.add_theme_stylebox_override("disabled", _btn_style(Color(0.07, 0.09, 0.11, 0.72), Color(0.24, 0.28, 0.32, 0.45)))
	b.focus_mode = Control.FOCUS_NONE

func _make_bar(fill_col: Color, h: float = 14.0) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(180, h)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.02, 0.03, 0.04, 0.92)
	bg.set_corner_radius_all(2)
	bg.border_color = Color(0.32, 0.38, 0.44, 0.50)
	bg.set_border_width_all(1)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(2)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb

func _lbl(text: String, sz: int = 13, col: Color = Color(0.88, 0.91, 0.94)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _overlay_backdrop() -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.color = Color(0.01, 0.02, 0.03, 0.76)
	return r

# ============================================================ 1. ТИТУЛЬНЫЙ ЭКРАН

func _build_title() -> void:
	title_root = Control.new()
	title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_root)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_root.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(630, 0)
	card.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.03, 0.05, 0.90), Color(0.82, 0.56, 0.22, 0.78), 5))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var tag := _lbl("LIVING OCEAN ULTRA-REALISM v2.0  •  120 КМ × 11 000 М  •  %d ВИДОВ" % DB.S.size(), 11, Color(0.92, 0.56, 0.24))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tag)

	var title := _lbl("ГЛУБИНЫ: ЭВОЛЮЦИЯ", 38, Color(0.94, 0.96, 0.98))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var sub := _lbl("Цикл дня и ночи, штормы, подводная акустика, ночная миграция глубин, станции очистки, электрорецепция, падальщики, камуфляж [C], острова, дайверы, траулеры и танкеры", 13, Color(0.76, 0.82, 0.88))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)

	vb.add_child(HSeparator.new())

	var btn_start := Button.new()
	btn_start.text = "ХАРДКОРНОЕ ВЫЖИВАНИЕ (старт: малёк 7 см)"
	_style_btn(btn_start, Color(0.38, 0.11, 0.11), 17, Color(0.96, 0.34, 0.26))
	btn_start.pressed.connect(func():
		Sfx.play("ui")
		start_survival_pressed.emit())
	vb.add_child(btn_start)

	btn_continue = Button.new()
	btn_continue.text = "ПРОДОЛЖИТЬ СОХРАНЕНИЕ"
	_style_btn(btn_continue, Color(0.14, 0.22, 0.30), 15, Color(0.45, 0.78, 0.92))
	btn_continue.visible = false
	btn_continue.pressed.connect(func():
		Sfx.play("ui")
		continue_pressed.emit())
	vb.add_child(btn_continue)

	var btn_free := Button.new()
	btn_free.text = "СВОБОДНЫЙ ВЫБОР ВИДА (любой из %d — кит, акула, парусник, кракен...)" % DB.S.size()
	_style_btn(btn_free, Color(0.16, 0.18, 0.24), 15, Color(0.86, 0.64, 0.26))
	btn_free.pressed.connect(func():
		Sfx.play("ui")
		open_catalog(true))
	vb.add_child(btn_free)

	var tips := _lbl("Скрывайся [C] для засадного крита +60% • ищи губанов-чистильщиков на рифе для лечения\nОстерегайся запаха крови, крючков, сетей, винтов танкеров и штормовых молний!", 12, Color(0.86, 0.74, 0.56))
	tips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(tips)

	var ctrl := _lbl("WASD / ЛКМ — плыть • Пробел / ПКМ — рывок • Q — способность • C — стелс/камуфляж • T — погода/время\nE — эволюция • M — карта 120 км • Tab — бестиарий (%d видов) • Колесо — зум • Esc — пауза" % DB.S.size(), 11, Color(0.58, 0.66, 0.74))
	ctrl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ctrl)

func show_title(has_save: bool, save_desc: String) -> void:
	title_root.visible = true
	hud_root.visible = false
	evo_panel.visible = false
	catalog_panel.visible = false
	map_panel.visible = false
	death_panel.visible = false
	pause_panel.visible = false
	btn_continue.visible = has_save
	if has_save:
		btn_continue.text = "ПРОДОЛЖИТЬ (%s)" % save_desc

func show_hud() -> void:
	title_root.visible = false
	hud_root.visible = true
	evo_panel.visible = false
	catalog_panel.visible = false
	map_panel.visible = false
	death_panel.visible = false
	pause_panel.visible = false

# ============================================================ 2. ХАРДКОРНЫЙ HUD

func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)

	# --- Верхний левый блок: биометрия существа
	var tl := PanelContainer.new()
	tl.position = Vector2(12, 12)
	tl.custom_minimum_size = Vector2(298, 0)
	tl.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.04, 0.06, 0.84), Color(0.68, 0.48, 0.22, 0.58), 4))
	hud_root.add_child(tl)

	var tl_vb := VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 4)
	tl.add_child(tl_vb)

	var head_hb := HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 10)
	tl_vb.add_child(head_hb)

	var prev_bg := PanelContainer.new()
	prev_bg.custom_minimum_size = Vector2(72, 46)
	prev_bg.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.08, 0.12, 0.95), Color(0.45, 0.55, 0.65, 0.45), 3))
	head_hb.add_child(prev_bg)
	hud_preview = CreaturePreview.new()
	hud_preview.custom_minimum_size = Vector2(56, 34)
	prev_bg.add_child(hud_preview)

	var name_vb := VBoxContainer.new()
	name_vb.add_theme_constant_override("separation", 1)
	head_hb.add_child(name_vb)
	lbl_name = _lbl("Малёк", 17, Color(0.95, 0.96, 0.98))
	lbl_sub = _lbl("Личинка • 7 см", 11, Color(0.86, 0.68, 0.36))
	name_vb.add_child(lbl_name)
	name_vb.add_child(lbl_sub)

	var hp_row := _bar_row("Здоровье", Color(0.78, 0.16, 0.18))
	bar_hp = hp_row[1]; lbl_hp = hp_row[2]; tl_vb.add_child(hp_row[0])

	var hu_row := _bar_row("Сытость", Color(0.84, 0.54, 0.14))
	bar_hunger = hu_row[1]; lbl_hunger = hu_row[2]; tl_vb.add_child(hu_row[0])

	var st_row := _bar_row("Выносл.", Color(0.20, 0.64, 0.78))
	bar_stam = st_row[1]; lbl_stam = st_row[2]; tl_vb.add_child(st_row[0])

	var ai_row := _bar_row("Кислород", Color(0.36, 0.78, 0.96))
	air_box = ai_row[0]; bar_air = ai_row[1]; lbl_air = ai_row[2]
	air_box.visible = false
	tl_vb.add_child(air_box)

	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 6)
	tl_vb.add_child(badges)
	lbl_swim = _lbl("Проплыто: 0 м", 11, Color(0.64, 0.76, 0.84))
	lbl_stealth = _lbl("[КАМУФЛЯЖ]", 11, Color(0.42, 0.94, 0.62))
	lbl_stealth.visible = false
	lbl_electro = _lbl("[ЭЛЕКТРО]", 11, Color(0.98, 0.82, 0.32))
	lbl_electro.visible = false
	lbl_bleed = _lbl("[КРОВЬ!]", 11, Color(1.0, 0.22, 0.22))
	lbl_bleed.visible = false
	badges.add_child(lbl_swim)
	badges.add_child(lbl_stealth)
	badges.add_child(lbl_electro)
	badges.add_child(lbl_bleed)

	lbl_adapt = _lbl("", 10, Color(0.48, 0.94, 0.84))
	lbl_adapt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_adapt.custom_minimum_size = Vector2(276, 0)
	lbl_adapt.visible = false
	tl_vb.add_child(lbl_adapt)

	# --- Верхний центр: тактическая телеметрия среды, времени суток и погоды
	var tc := VBoxContainer.new()
	tc.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tc.offset_left = -310
	tc.offset_right = 310
	tc.offset_top = 12
	tc.offset_bottom = 155
	tc.alignment = BoxContainer.ALIGNMENT_BEGIN
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tc)

	var env_panel := PanelContainer.new()
	env_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.04, 0.06, 0.82), Color(0.45, 0.56, 0.66, 0.45), 4))
	env_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc.add_child(env_panel)

	var env_vb := VBoxContainer.new()
	env_vb.add_theme_constant_override("separation", 2)
	env_panel.add_child(env_vb)
	lbl_biome = _lbl("ПРЕСНОЕ ОЗЕРО  •  ЭПИПЕЛАГИАЛЬ", 14, Color(0.92, 0.95, 0.98))
	lbl_biome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_env = _lbl("120 м  •  13 ATM  •  +16.0°C  •  10:30 Ясно", 11, Color(0.68, 0.78, 0.85))
	lbl_env.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	env_vb.add_child(lbl_biome)
	env_vb.add_child(lbl_env)

	warn_box = PanelContainer.new()
	warn_box.add_theme_stylebox_override("panel", _panel_style(Color(0.30, 0.03, 0.04, 0.92), Color(1.0, 0.24, 0.20, 0.92), 3))
	warn_box.visible = false
	warn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc.add_child(warn_box)
	lbl_warn = _lbl("", 13, Color(1.0, 0.84, 0.80))
	lbl_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn_box.add_child(lbl_warn)

	toast_box = PanelContainer.new()
	toast_box.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.08, 0.11, 0.92), Color(0.90, 0.66, 0.26, 0.82), 4))
	toast_box.visible = false
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc.add_child(toast_box)
	lbl_toast = _lbl("", 13, Color(0.96, 0.90, 0.72))
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_box.add_child(lbl_toast)

	# --- Верхний правый угол: миникарта 120 км с судами
	var tr := PanelContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -298
	tr.offset_right = -12
	tr.offset_top = 12
	tr.offset_bottom = 124
	tr.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.04, 0.06, 0.86), Color(0.68, 0.48, 0.22, 0.58), 4))
	hud_root.add_child(tr)

	var tr_vb := VBoxContainer.new()
	tr_vb.add_theme_constant_override("separation", 3)
	tr.add_child(tr_vb)
	minimap = WorldMapView.new()
	minimap.custom_minimum_size = Vector2(260, 76)
	minimap.minimap_clicked.connect(func():
		Sfx.play("ui")
		toggle_map())
	tr_vb.add_child(minimap)
	var mcap := _lbl("КАРТА 120 КМ [M]  •  Острова / Танкеры / Впадина", 10, Color(0.72, 0.76, 0.80))
	mcap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tr_vb.add_child(mcap)

	# --- Нижняя тактическая панель
	var bc := PanelContainer.new()
	bc.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bc.offset_left = -430
	bc.offset_right = 430
	bc.offset_top = -90
	bc.offset_bottom = -10
	bc.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.04, 0.06, 0.86), Color(0.62, 0.46, 0.22, 0.55), 4))
	hud_root.add_child(bc)

	var bc_vb := VBoxContainer.new()
	bc_vb.add_theme_constant_override("separation", 6)
	bc.add_child(bc_vb)

	var xp_hb := HBoxContainer.new()
	xp_hb.add_theme_constant_override("separation", 10)
	bc_vb.add_child(xp_hb)

	var xp_wrap := Control.new()
	xp_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_wrap.custom_minimum_size = Vector2(260, 20)
	xp_hb.add_child(xp_wrap)
	bar_xp = _make_bar(Color(0.84, 0.60, 0.18), 20.0)
	bar_xp.set_anchors_preset(Control.PRESET_FULL_RECT)
	xp_wrap.add_child(bar_xp)
	lbl_xp = _lbl("ОПЫТ: 0 / 45 (ЕШЬ И ПЛАВАЙ)", 11, Color(0.96, 0.96, 0.94))
	lbl_xp.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl_xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_xp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp_wrap.add_child(lbl_xp)

	btn_evolve = Button.new()
	btn_evolve.text = "ЭВОЛЮЦИЯ! [E]"
	_style_btn(btn_evolve, Color(0.45, 0.26, 0.08), 13, Color(1.0, 0.78, 0.24))
	btn_evolve.visible = false
	btn_evolve.pressed.connect(func():
		Sfx.play("ui")
		open_evo_requested.emit())
	xp_hb.add_child(btn_evolve)

	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 5)
	bc_vb.add_child(act_hb)

	btn_ability = Button.new()
	btn_ability.text = "[Q] Способность"
	btn_ability.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(btn_ability, Color(0.11, 0.18, 0.26), 12, Color(0.40, 0.76, 0.90))
	btn_ability.pressed.connect(func(): trigger_ability_requested.emit())
	act_hb.add_child(btn_ability)

	btn_stealth = Button.new()
	btn_stealth.text = "[C] Стелс"
	_style_btn(btn_stealth, Color(0.10, 0.20, 0.18), 11, Color(0.38, 0.84, 0.62))
	btn_stealth.pressed.connect(func(): toggle_stealth_requested.emit())
	act_hb.add_child(btn_stealth)

	var btn_cat := Button.new()
	btn_cat.text = "[Tab] %d видов" % DB.S.size()
	_style_btn(btn_cat, Color(0.14, 0.16, 0.22), 11, Color(0.80, 0.60, 0.24))
	btn_cat.pressed.connect(func():
		Sfx.play("ui")
		open_catalog(false))
	act_hb.add_child(btn_cat)

	var btn_map := Button.new()
	btn_map.text = "[M] Карта"
	_style_btn(btn_map, Color(0.12, 0.17, 0.22), 11, Color(0.55, 0.72, 0.80))
	btn_map.pressed.connect(func():
		Sfx.play("ui")
		toggle_map())
	act_hb.add_child(btn_map)

	btn_weather = Button.new()
	btn_weather.text = "[T] Погода"
	_style_btn(btn_weather, Color(0.11, 0.14, 0.20), 11, Color(0.52, 0.68, 0.88))
	btn_weather.pressed.connect(func(): cycle_weather_requested.emit())
	act_hb.add_child(btn_weather)

	btn_mouse = Button.new()
	btn_mouse.text = "[F] Мышь"
	_style_btn(btn_mouse, Color(0.10, 0.12, 0.16), 11, Color(0.42, 0.48, 0.54))
	btn_mouse.pressed.connect(func():
		Sfx.play("ui")
		if player != null:
			mouse_steer_toggled.emit(not player.mouse_steer))
	act_hb.add_child(btn_mouse)

	btn_mute = Button.new()
	btn_mute.text = "Звук: ВКЛ"
	_style_btn(btn_mute, Color(0.10, 0.12, 0.16), 11, Color(0.42, 0.48, 0.54))
	btn_mute.pressed.connect(func():
		Sfx.set_muted(not Sfx.is_muted())
		btn_mute.text = "Звук: ВЫКЛ" if Sfx.is_muted() else "Звук: ВКЛ"
		if pause_chk_mute != null:
			pause_chk_mute.button_pressed = Sfx.is_muted())
	act_hb.add_child(btn_mute)

func _bar_row(title: String, col: Color) -> Array:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	var l := _lbl(title, 11, Color(0.72, 0.76, 0.82))
	l.custom_minimum_size = Vector2(64, 0)
	hb.add_child(l)
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(170, 14)
	hb.add_child(wrap)
	var pb := _make_bar(col, 14.0)
	pb.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(pb)
	var vl := _lbl("", 10, Color(1, 1, 1, 0.95))
	vl.set_anchors_preset(Control.PRESET_FULL_RECT)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wrap.add_child(vl)
	return [hb, pb, vl]

func _refresh_hud() -> void:
	var sp := player.sp
	if sp.is_empty():
		return
	lbl_name.text = sp.name
	var tier_lbl: String = DB.TIER_NAMES[sp.tier] if sp.tier > 0 else "Свободный вид"
	lbl_sub.text = "%s • %s%s" % [tier_lbl, DB.format_length(player.current_real_m()), " • Песочница" if player.sandbox_mode else ""]

	bar_hp.max_value = player.max_hp
	bar_hp.value = player.hp
	lbl_hp.text = "%d / %d" % [int(ceil(player.hp)), int(round(player.max_hp))]

	bar_hunger.max_value = 100.0
	bar_hunger.value = player.hunger
	lbl_hunger.text = "%d%%" % int(round(player.hunger))

	bar_stam.max_value = 100.0
	bar_stam.value = player.stamina
	lbl_stam.text = "%d%%" % int(round(player.stamina))

	air_box.visible = player.max_air > 0.0
	if air_box.visible:
		bar_air.max_value = player.max_air
		bar_air.value = player.air
		lbl_air.text = "%d с" % int(ceil(player.air))

	lbl_stealth.visible = player.is_stealthed()
	lbl_electro.visible = player.has_electroreception()
	lbl_bleed.visible = player.bleed_timer > 0.0
	var swim_m := int(player.total_swim_px / Biomes.PX_PER_M)
	var bonus_pct := int(round(player.swim_mastery * 16.0))
	lbl_swim.text = "Проплыто: %d м (+%d%%)" % [swim_m, bonus_pct]

	if player.adaptations.size() > 0:
		var ad_names: Array[String] = []
		for k in player.adaptations:
			if Player.ADAPTATION_INFO.has(k):
				ad_names.append(String(Player.ADAPTATION_INFO[k][0]))
		lbl_adapt.text = "Адаптации (%d/5): %s" % [ad_names.size(), ", ".join(ad_names)]
		lbl_adapt.visible = true
	else:
		lbl_adapt.visible = false

	var x := player.global_position.x
	var y := player.global_position.y
	var depth_m: int = maxi(0, int(y * Biomes.DEPTH_TO_M))
	var atm: float = Biomes.pressure_atm(y)
	var temp := Biomes.temperature(x, y)
	var sal := Biomes.salinity(x)
	var sal_txt := "Пресная" if sal < 0.2 else ("Солоноватая" if sal < 0.8 else "Солёная")
	if Biomes.is_arctic_cold(x):
		sal_txt = "Ледяная"
	var env_txt := ""
	if env != null:
		env_txt = "  •  %s %s (%s)" % [env.time_label(), env.period_label(), env.weather_label(x)]
	lbl_biome.text = "%s  •  %s" % [Biomes.display_name(x, y).to_upper(), Biomes.zone_name(y)]
	lbl_env.text = "%d м (до %d м)  •  %.1f ATM  •  %+.1f°C  •  %s%s" % [depth_m, int(player.max_depth_allowed() * Biomes.DEPTH_TO_M), atm, temp, sal_txt, env_txt]

	warn_box.visible = player.env_warn != ""
	if warn_box.visible:
		lbl_warn.text = player.env_warn
		warn_box.modulate.a = 0.72 + 0.28 * sin(_pulse_t * 10.0)

	var children := DB.children_of(player.sp_id)
	if sp.tier > 0 and children.size() > 0:
		bar_xp.max_value = player.next_xp
		bar_xp.value = minf(player.xp, player.next_xp)
		if player.can_evolve():
			lbl_xp.text = "ЭВОЛЮЦИЯ ГОТОВА — НАЖМИ [E]"
			btn_evolve.visible = true
			btn_evolve.modulate = Color(1.0, 0.94 + 0.06 * sin(_pulse_t * 9.0), 0.82)
		else:
			lbl_xp.text = "ОПЫТ: %d / %d  (ешь добычу и плавай!)" % [int(player.xp), int(player.next_xp)]
			btn_evolve.visible = false
	else:
		bar_xp.max_value = 100.0
		bar_xp.value = 100.0
		lbl_xp.text = "ВЕРШИНА ПИЩЕВОЙ ЦЕПИ  •  [Tab] Сменить вид"
		btn_evolve.visible = false

	var ab: String = sp.ability
	if ab == "":
		btn_ability.text = "Нет активной способности"
		btn_ability.disabled = true
	else:
		var short_name: String = DB.ABILITIES.get(ab, ab).split(":")[0]
		if player.ability_active > 0.0:
			btn_ability.text = "[Q] %s: АКТИВНО (%.1f с)" % [short_name, player.ability_active]
			btn_ability.disabled = true
		elif player.ability_cd > 0.0:
			btn_ability.text = "[Q] %s (%.1f с)" % [short_name, player.ability_cd]
			btn_ability.disabled = true
		else:
			btn_ability.text = "[Q] %s — ГОТОВО" % short_name
			btn_ability.disabled = false

	btn_stealth.text = "[C] Стелс: ВКЛ" if player.stealth_toggle else "[C] Стелс"
	btn_mouse.text = "[F] Мышь: ВКЛ" if player.mouse_steer else "[F] Мышь"

	minimap.player_pos = player.global_position
	minimap.discovered_biomes = player.discovered_biomes
	if maritime != null and maritime.has_method("get_map_vessels"):
		var vs: Array = maritime.get_map_vessels()
		minimap.vessels = vs
		if full_map.visible:
			full_map.vessels = vs
	if full_map.visible:
		full_map.player_pos = player.global_position
		full_map.discovered_biomes = player.discovered_biomes
	if player.sonar_timer > 0.0 and eco != null:
		var pts := []
		for a in eco.agents:
			if a.hp > 0.0:
				pts.append(a.pos)
		minimap.sonar_points = pts
		full_map.sonar_points = pts
	else:
		minimap.sonar_points = []
		full_map.sonar_points = []

func set_player_preview(sp_id: String) -> void:
	if hud_preview != null:
		hud_preview.set_species(sp_id)

func show_toast(text: String, col: Color = Color(0.95, 0.85, 0.55)) -> void:
	lbl_toast.text = text
	lbl_toast.add_theme_color_override("font_color", col)
	toast_box.visible = true
	toast_box.modulate.a = 1.0
	_toast_timer = 4.2

# ============================================================ 3. ОКНО ЭВОЛЮЦИИ

func _build_evo_panel() -> void:
	evo_panel = Control.new()
	evo_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	evo_panel.visible = false
	add_child(evo_panel)
	evo_panel.add_child(_overlay_backdrop())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	evo_panel.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(880, 0)
	box.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.04, 0.06, 0.96), Color(0.86, 0.62, 0.22, 0.80), 5))
	center.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	box.add_child(vb)

	var t := _lbl("ЭВОЛЮЦИЯ — ВЫБЕРИ СЛЕДУЮЩУЮ СТУПЕНЬ", 24, Color(0.96, 0.82, 0.42))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(840, 395)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	evo_cards_box = HBoxContainer.new()
	evo_cards_box.add_theme_constant_override("separation", 14)
	evo_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	evo_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(evo_cards_box)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	vb.add_child(foot)

	var btn_any := Button.new()
	btn_any.text = "Выбрать любой из %d видов (свободный режим)" % DB.S.size()
	_style_btn(btn_any, Color(0.14, 0.18, 0.26), 14, Color(0.82, 0.62, 0.26))
	btn_any.pressed.connect(func():
		Sfx.play("ui")
		evo_panel.visible = false
		open_catalog(false))
	foot.add_child(btn_any)

	var btn_close := Button.new()
	btn_close.text = "Отложить [Esc]"
	_style_btn(btn_close, Color(0.14, 0.15, 0.18), 14, Color(0.45, 0.48, 0.52))
	btn_close.pressed.connect(func():
		Sfx.play("ui")
		close_modals())
	foot.add_child(btn_close)

func open_evolution() -> void:
	if player == null:
		return
	var kids := DB.children_of(player.sp_id)
	if kids.is_empty():
		open_catalog(false)
		return
	for ch in evo_cards_box.get_children():
		ch.queue_free()
	for id: String in kids:
		evo_cards_box.add_child(_make_evo_card(id))
	evo_panel.visible = true
	pause_toggled.emit(true)

func _make_evo_card(id: String) -> Control:
	var sp: Dictionary = DB.get_sp(id)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(252, 375)
	card.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.07, 0.10, 0.96), Color(0.55, 0.65, 0.74, 0.55), 4))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)

	var prev_box := PanelContainer.new()
	prev_box.custom_minimum_size = Vector2(220, 102)
	prev_box.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.10, 0.16, 0.95), Color(0.35, 0.55, 0.68, 0.42), 3))
	vb.add_child(prev_box)
	var pv := CreaturePreview.new()
	pv.custom_minimum_size = Vector2(200, 88)
	pv.set_species(id)
	prev_box.add_child(pv)

	var nm := _lbl(sp.name, 19, Color(0.96, 0.97, 0.98))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(nm)

	var hab := _lbl(DB.habitat_text(sp), 11, Color(0.58, 0.80, 0.90))
	hab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(hab)

	var tr_txt := DB.traits_text(sp)
	if tr_txt != "":
		var tr_lbl := _lbl(tr_txt, 10, Color(0.45, 0.94, 0.82))
		tr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(tr_lbl)

	var stats := _lbl("HP: %d  •  Укус: %d  •  Скор.: %d\nДлина: %s" % [int(sp.hp), int(sp.bite), int(sp.speed), DB.format_length(float(sp.real_m))], 12, Color(0.95, 0.80, 0.44))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(stats)

	var desc := _lbl(sp.desc, 11, Color(0.80, 0.84, 0.88))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(desc)

	if sp.ability != "":
		var ab_lbl := _lbl("★ " + DB.ABILITIES.get(sp.ability, sp.ability), 11, Color(0.95, 0.72, 0.34))
		ab_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(ab_lbl)

	var btn := Button.new()
	btn.text = "СТАТЬ: %s" % sp.name.to_upper()
	_style_btn(btn, Color(0.36, 0.16, 0.10), 14, Color(0.95, 0.66, 0.24))
	btn.pressed.connect(func():
		Sfx.play("evolve", 1.0, -2.0)
		evo_panel.visible = false
		pause_toggled.emit(false)
		evolve_chosen.emit(id))
	vb.add_child(btn)
	return card

# ============================================================ 4. КАТАЛОГ ВСЕХ 110 ВИДОВ

func _build_catalog_panel() -> void:
	catalog_panel = Control.new()
	catalog_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	catalog_panel.visible = false
	add_child(catalog_panel)
	catalog_panel.add_child(_overlay_backdrop())

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 38)
	margin.add_theme_constant_override("margin_right", 38)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	catalog_panel.add_child(margin)

	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.04, 0.06, 0.96), Color(0.76, 0.54, 0.22, 0.72), 5))
	margin.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	var ttl := _lbl("СВОБОДНЫЙ ВЫБОР ВИДА И БЕСТИАРИЙ", 22, Color(0.95, 0.82, 0.44))
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(ttl)

	catalog_info_lbl = _lbl("Всего видов: %d" % DB.S.size(), 12, Color(0.74, 0.80, 0.86))
	top_hb.add_child(catalog_info_lbl)

	var btn_x := Button.new()
	btn_x.text = "Закрыть [Esc]"
	_style_btn(btn_x, Color(0.28, 0.12, 0.14), 13, Color(0.88, 0.34, 0.30))
	btn_x.pressed.connect(func():
		Sfx.play("ui")
		close_modals())
	top_hb.add_child(btn_x)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	vb.add_child(tabs)
	var filters := [
		["all", "Все (%d)" % DB.S.size()],
		["whales", "Киты и гиганты"],
		["sharks", "Акулы, скаты, хищники"],
		["fresh", "Пресные и болота"],
		["reef", "Рифы и океан"],
		["inverts", "Моллюски, раки, медузы"],
		["trench", "Впадина"],
		["arctic", "Арктика"]]
	for f in filters:
		var fb := Button.new()
		fb.text = f[1]
		_style_btn(fb, Color(0.10, 0.15, 0.22), 11, Color(0.55, 0.68, 0.78))
		var fk: String = f[0]
		fb.pressed.connect(func():
			Sfx.play("ui")
			_catalog_filter = fk
			_populate_catalog())
		tabs.add_child(fb)

	chk_teleport_home = CheckBox.new()
	chk_teleport_home.text = "Переместиться в родной биом выбранного существа"
	chk_teleport_home.button_pressed = true
	chk_teleport_home.add_theme_font_size_override("font_size", 13)
	vb.add_child(chk_teleport_home)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	catalog_grid = GridContainer.new()
	catalog_grid.columns = 5
	catalog_grid.add_theme_constant_override("h_separation", 10)
	catalog_grid.add_theme_constant_override("v_separation", 10)
	catalog_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(catalog_grid)

func open_catalog(from_title: bool) -> void:
	_catalog_from_title = from_title
	catalog_panel.visible = true
	if not from_title:
		pause_toggled.emit(true)
	_populate_catalog()

func _match_filter(sp: Dictionary) -> bool:
	var plan: String = String(sp.art.plan)
	match _catalog_filter:
		"whales":
			return plan == "whale" or plan == "hippo" or sp.id in ["manta", "whale_shark", "megalodon", "mosasaur", "kraken", "giant_squid", "magnapinna", "oarfish", "sunfish", "manatee", "walrus"]
		"sharks":
			return plan == "shark" or plan == "ray" or sp.id in ["pike", "barracuda", "swordfish", "sailfish", "caiman", "saltcroc", "moray", "piranha", "goliath_tigerfish", "polar_bear", "orca", "leopard_seal", "viperfish"]
		"inverts":
			return plan in ["squid", "octopus", "cuttle", "jelly", "man_o_war", "nautilus", "shrimp", "crab"]
		"fresh":
			return sp.fresh or sp.biomes.has(Biomes.FRESH) or sp.biomes.has(Biomes.SWAMP) or sp.biomes.has(Biomes.ESTUARY)
		"reef":
			return sp.biomes.has(Biomes.REEF) or sp.biomes.has(Biomes.KELP) or sp.biomes.has(Biomes.OPEN)
		"trench":
			return sp.biomes.has(Biomes.TRENCH) or float(sp.maxd) >= 3800.0
		"arctic":
			return sp.cold or sp.biomes.has(Biomes.ARCTIC)
		_:
			return true

func _populate_catalog() -> void:
	for ch in catalog_grid.get_children():
		ch.queue_free()
	var ids := DB.all_ids_sorted()
	var disc_sp := player.discovered_species.size() if player != null else 0
	var disc_b := player.discovered_biomes.size() if player != null else 0
	catalog_info_lbl.text = "Видов: %d  •  Встречено: %d  •  Биомов: %d / 8   " % [ids.size(), disc_sp, disc_b]

	for id: String in ids:
		var sp: Dictionary = DB.get_sp(id)
		if not _match_filter(sp):
			continue
		var seen: bool = player != null and player.discovered_species.has(id)
		var border := Color(0.84, 0.62, 0.24, 0.72) if seen else Color(0.32, 0.40, 0.48, 0.48)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(205, 210)
		card.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.07, 0.10, 0.95), border, 4))

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)

		var pv := CreaturePreview.new()
		pv.custom_minimum_size = Vector2(180, 72)
		pv.set_species(id)
		vb.add_child(pv)

		var nm := _lbl(sp.name, 14, Color(0.95, 0.96, 0.98))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(nm)

		var info := _lbl("%s • HP %d • Укус %d" % [DB.format_length(float(sp.real_m)), int(sp.hp), int(sp.bite)], 11, Color(0.88, 0.76, 0.46))
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(info)

		var hab_s: String = str(Biomes.NAMES[DB.primary_biome(id)])
		var tr_s: String = DB.traits_text(sp)
		var hab := _lbl(hab_s if tr_s == "" else "%s • %s" % [hab_s, tr_s], 10, Color(0.54, 0.80, 0.86))
		hab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hab.clip_text = true
		vb.add_child(hab)

		var btn := Button.new()
		btn.text = "ВЫБРАТЬ"
		_style_btn(btn, Color(0.14, 0.22, 0.28), 12, Color(0.76, 0.56, 0.22))
		btn.pressed.connect(func():
			Sfx.play("evolve", 1.1, -3.0)
			catalog_panel.visible = false
			pause_toggled.emit(false)
			pick_species_pressed.emit(id, chk_teleport_home.button_pressed or _catalog_from_title, true))
		vb.add_child(btn)
		catalog_grid.add_child(card)

# ============================================================ 5. ПОЛНАЯ КАРТА МИРА

func _build_map_panel() -> void:
	map_panel = Control.new()
	map_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_panel.visible = false
	add_child(map_panel)
	map_panel.add_child(_overlay_backdrop())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_panel.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(1100, 560)
	box.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.04, 0.06, 0.96), Color(0.78, 0.54, 0.22, 0.75), 5))
	center.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	var t := _lbl("ТАКТИЧЕСКАЯ КАРТА ОКЕАНОВ (120 КМ × 11 000 М)", 21, Color(0.95, 0.82, 0.44))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var bx := Button.new()
	bx.text = "Закрыть [M / Esc]"
	_style_btn(bx, Color(0.28, 0.12, 0.14), 13, Color(0.88, 0.34, 0.30))
	bx.pressed.connect(func():
		Sfx.play("ui")
		close_modals())
	top.add_child(bx)

	full_map = WorldMapView.new()
	full_map.full_mode = true
	full_map.custom_minimum_size = Vector2(1060, 405)
	full_map.clicked_world.connect(func(wp: Vector2):
		Sfx.play("dash")
		close_modals()
		teleport_world_pressed.emit(wp))
	vb.add_child(full_map)

	lbl_map_hint = _lbl("Красные метки — танкеры • Оранжевые — траулеры • Жёлтая во впадине — батискаф", 12, Color(0.76, 0.82, 0.88))
	lbl_map_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl_map_hint)

	map_tp_bar = HBoxContainer.new()
	map_tp_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	map_tp_bar.add_theme_constant_override("separation", 5)
	vb.add_child(map_tp_bar)
	var quick_spots := [
		["Озеро", Vector2(4800, 220)],
		["Болото", Vector2(21000, 170)],
		["Пляж и дайверы", Vector2(40500, 110)],
		["Остров Маяка", Vector2(56600, 240)],
		["Танкеры (Океан)", Vector2(68500, 220)],
		["Впадина (11 км)", Vector2(79300, 14800)],
		["Тихий океан", Vector2(88500, 320)],
		["Ледяной океан", Vector2(105400, 320)]]
	for qs in quick_spots:
		var qb := Button.new()
		qb.text = qs[0]
		_style_btn(qb, Color(0.11, 0.17, 0.24), 11, Color(0.72, 0.54, 0.24))
		var pos_v: Vector2 = qs[1]
		qb.pressed.connect(func():
			Sfx.play("dash")
			close_modals()
			teleport_world_pressed.emit(pos_v))
		map_tp_bar.add_child(qb)

func toggle_map() -> void:
	if map_panel.visible:
		close_modals()
	else:
		close_modals()
		var can_tp: bool = player != null and player.sandbox_mode
		full_map.allow_teleport = can_tp
		map_tp_bar.visible = can_tp
		lbl_map_hint.text = "Кликни на карту или выбери сектор ниже для телепорта! (Красные — танкеры, оранж. — траулеры, жёлтый — батискаф)" if can_tp else "Исследуй мир вплавь! (Красные — танкеры, оранж. — траулеры, жёлтый — батискаф; в свободном режиме доступен телепорт)"
		map_panel.visible = true
		pause_toggled.emit(true)

# ============================================================ 6. ЭКРАН СМЕРТИ

func _build_death_panel() -> void:
	death_panel = Control.new()
	death_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_panel.visible = false
	add_child(death_panel)
	death_panel.add_child(_overlay_backdrop())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_panel.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(540, 0)
	box.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.02, 0.03, 0.96), Color(0.95, 0.22, 0.20, 0.85), 5))
	center.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	box.add_child(vb)

	var t := _lbl("ПОГИБ В ОКЕАНЕ", 30, Color(0.98, 0.34, 0.28))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)

	death_cause_lbl = _lbl("", 15, Color(1.0, 0.86, 0.80))
	death_cause_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_cause_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(death_cause_lbl)

	death_stats_lbl = _lbl("", 13, Color(0.78, 0.84, 0.90))
	death_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(death_stats_lbl)

	var b1 := Button.new()
	b1.text = "ВОЗРОДИТЬСЯ ТЕКУЩИМ ВИДОМ"
	_style_btn(b1, Color(0.14, 0.26, 0.24), 15, Color(0.42, 0.86, 0.72))
	b1.pressed.connect(func():
		Sfx.play("ui")
		death_panel.visible = false
		respawn_same_pressed.emit())
	vb.add_child(b1)

	var b2 := Button.new()
	b2.text = "НАЧАТЬ ЗАНОВО С МАЛЬКА (7 СМ)"
	_style_btn(b2, Color(0.32, 0.12, 0.12), 14, Color(0.94, 0.34, 0.28))
	b2.pressed.connect(func():
		Sfx.play("ui")
		death_panel.visible = false
		restart_fry_pressed.emit())
	vb.add_child(b2)

	var b3 := Button.new()
	b3.text = "ВЫБРАТЬ ЛЮБОЙ ВИД (%d ВИДОВ)" % DB.S.size()
	_style_btn(b3, Color(0.16, 0.18, 0.26), 14, Color(0.84, 0.62, 0.26))
	b3.pressed.connect(func():
		Sfx.play("ui")
		death_panel.visible = false
		open_catalog(false))
	vb.add_child(b3)

func show_death(cause: String) -> void:
	close_modals()
	death_cause_lbl.text = "ПРИЧИНА ГИБЕЛИ: %s" % cause
	if player != null:
		death_stats_lbl.text = "Вид: %s (%s)\nПроплыто: %d м  •  Добыто: %d  •  Адаптаций: %d / 5\nМакс. глубина: %d м  •  Биомов: %d / 8  •  Видов: %d / %d" % [
			player.sp.name, DB.format_length(player.current_real_m()), int(player.total_swim_px / Biomes.PX_PER_M),
			player.eaten_count, player.adaptations.size(), int(player.max_depth_m),
			player.discovered_biomes.size(), player.discovered_species.size(), DB.S.size()]
	death_panel.visible = true

# ============================================================ 7. ПАУЗА

func _build_pause_panel() -> void:
	pause_panel = Control.new()
	pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.visible = false
	add_child(pause_panel)
	pause_panel.add_child(_overlay_backdrop())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(460, 0)
	box.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.04, 0.06, 0.96), Color(0.76, 0.54, 0.22, 0.72), 5))
	center.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	var t := _lbl("ПАУЗА", 26, Color(0.94, 0.82, 0.44))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)

	pause_adapt_lbl = _lbl("", 11, Color(0.74, 0.92, 0.84))
	pause_adapt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(pause_adapt_lbl)

	pause_chk_mouse = CheckBox.new()
	pause_chk_mouse.text = "Постоянное следование за мышью [F]"
	pause_chk_mouse.toggled.connect(func(v: bool): mouse_steer_toggled.emit(v))
	vb.add_child(pause_chk_mouse)

	pause_chk_mute = CheckBox.new()
	pause_chk_mute.text = "Выключить звук"
	pause_chk_mute.toggled.connect(func(v: bool):
		Sfx.set_muted(v)
		btn_mute.text = "Звук: ВЫКЛ" if v else "Звук: ВКЛ")
	vb.add_child(pause_chk_mute)

	var b_res := Button.new()
	b_res.text = "ПРОДОЛЖИТЬ [Esc]"
	_style_btn(b_res, Color(0.14, 0.26, 0.24), 15, Color(0.45, 0.86, 0.72))
	b_res.pressed.connect(func():
		Sfx.play("ui")
		close_modals())
	vb.add_child(b_res)

	var b_cat := Button.new()
	b_cat.text = "СМЕНИТЬ ВИД (%d ВИДОВ)" % DB.S.size()
	_style_btn(b_cat, Color(0.16, 0.18, 0.26), 14, Color(0.84, 0.62, 0.26))
	b_cat.pressed.connect(func():
		Sfx.play("ui")
		pause_panel.visible = false
		open_catalog(false))
	vb.add_child(b_cat)

	var b_title := Button.new()
	b_title.text = "СОХРАНИТЬ И ВЫЙТИ В МЕНЮ"
	_style_btn(b_title, Color(0.32, 0.12, 0.14), 14, Color(0.90, 0.32, 0.28))
	b_title.pressed.connect(func():
		Sfx.play("ui")
		close_modals()
		return_to_title_pressed.emit())
	vb.add_child(b_title)

func has_modal_open() -> bool:
	return evo_panel.visible or catalog_panel.visible or map_panel.visible or pause_panel.visible or death_panel.visible

func close_modals() -> void:
	var was_open := has_modal_open()
	evo_panel.visible = false
	catalog_panel.visible = false
	map_panel.visible = false
	pause_panel.visible = false
	if was_open and not title_root.visible and not death_panel.visible:
		pause_toggled.emit(false)

func toggle_pause() -> void:
	if title_root.visible or death_panel.visible:
		return
	if evo_panel.visible or catalog_panel.visible or map_panel.visible:
		close_modals()
		return
	if pause_panel.visible:
		close_modals()
	else:
		if player != null:
			pause_chk_mouse.button_pressed = player.mouse_steer
			var lines := PackedStringArray()
			for k in Player.ADAPTATION_INFO.keys():
				var info: Array = Player.ADAPTATION_INFO[k]
				if player.adaptations.has(k):
					lines.append("✓ %s — %s" % [info[0], info[1]])
				else:
					lines.append("○ %s (закрыто)" % info[0])
			pause_adapt_lbl.text = "АДАПТАЦИИ (%d/5):\n%s" % [player.adaptations.size(), "\n".join(lines)]
		pause_chk_mute.button_pressed = Sfx.is_muted()
		pause_panel.visible = true
		pause_toggled.emit(true)
