extends Node2D
## Главный контроллер игры v2.0 (120 км x 11 км, 110 видов, цикл дня/ночи и погоды,
## подводная акустика, хардкорное выживание, острова, люди, дайверы, траулеры и танкеры).

const SAVE_PATH := "user://ocean_save_v2.json"
const WORLD_SEED := 4207

var env: EnvironmentSim
var world: World
var flora: Flora
var food: FoodSystem
var eco: Ecosystem
var maritime: Maritime
var player: Player
var vfx: VFX
var sonar_draw: SonarOverlay
var cam: Camera2D
var ui: GameUI

var bg_rect: ColorRect
var bg_mat: ShaderMaterial
var ov_rect: ColorRect
var ov_mat: ShaderMaterial

var in_title: bool = true
var paused: bool = false
var zoom_mult: float = 1.0
var cur_zoom: float = 1.0
var title_cam_x: float = 40800.0
var _autosave_timer: float = 0.0
var _mat_caustic_cd: float = 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = WORLD_SEED
	World.generate(WORLD_SEED)
	env = EnvironmentSim.new()

	# 1. Фон (небо, солнце, луна, звёзды, сияние, вода, лучи, 3 слоя параллакса)
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	bg_rect = ColorRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = preload("res://shaders/background.gdshader")
	var sh_tex := GradientTexture1D.new()
	sh_tex.gradient = Biomes.shallow_gradient()
	var dp_tex := GradientTexture1D.new()
	dp_tex.gradient = Biomes.deep_gradient()
	var gr_tex := GradientTexture1D.new()
	gr_tex.gradient = Biomes.ground_gradient()
	var fl_tex := World.floor_texture()
	var ic_tex := World.ice_texture()
	bg_mat.set_shader_parameter("shallow_tex", sh_tex)
	bg_mat.set_shader_parameter("deep_tex", dp_tex)
	bg_mat.set_shader_parameter("ground_tex", gr_tex)
	bg_mat.set_shader_parameter("floor_tex", fl_tex)
	bg_mat.set_shader_parameter("ice_tex", ic_tex)
	bg_mat.set_shader_parameter("x0", World.X0)
	bg_mat.set_shader_parameter("x1", World.X1)
	bg_rect.material = bg_mat
	bg_layer.add_child(bg_rect)

	# 2. Мир, острова, флора, люди/суда, еда, экосистема, игрок, эффекты
	world = World.new()
	add_child(world)
	world.build_visuals()

	flora = Flora.new()
	add_child(flora)
	flora.build(WORLD_SEED)

	food = FoodSystem.new()
	add_child(food)

	vfx = VFX.new()
	add_child(vfx)

	env.lightning_struck.connect(func(wx: float):
		if vfx != null:
			vfx.spawn_sky_lightning(wx))
	env.thunder_rumbled.connect(func(intensity: float):
		Sfx.play("thunder", _rng.randf_range(0.84, 1.06), lerpf(-9.0, -1.5, intensity)))

	maritime = Maritime.new()
	maritime.vfx = vfx
	maritime.food = food
	add_child(maritime)
	maritime.setup(WORLD_SEED)

	eco = Ecosystem.new()
	eco.vfx = vfx
	eco.food = food
	eco.flora = flora
	eco.maritime = maritime
	add_child(eco)

	player = Player.new()
	player.flora = flora
	player.eco = eco
	player.food = food
	player.vfx = vfx
	player.visible = false
	add_child(player)

	sonar_draw = SonarOverlay.new()
	sonar_draw.eco = eco
	sonar_draw.player = player
	add_child(sonar_draw)

	cam = Camera2D.new()
	cam.position = Vector2(title_cam_x, 120.0)
	cam.zoom = Vector2(0.85, 0.85)
	add_child(cam)
	cam.make_current()

	# 3. Хардкорный оверлей темноты, ночи, штормовых волн, биолюминесценции, камуфляжа и давления
	var ov_layer := CanvasLayer.new()
	ov_layer.layer = 5
	add_child(ov_layer)
	ov_rect = ColorRect.new()
	ov_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov_mat = ShaderMaterial.new()
	ov_mat.shader = preload("res://shaders/overlay.gdshader")
	ov_mat.set_shader_parameter("ice_tex", ic_tex)
	ov_mat.set_shader_parameter("x0", World.X0)
	ov_mat.set_shader_parameter("x1", World.X1)
	ov_rect.material = ov_mat
	ov_layer.add_child(ov_rect)

	# 4. Тактический интерфейс
	ui = GameUI.new()
	ui.player = player
	ui.eco = eco
	ui.maritime = maritime
	ui.env = env
	add_child(ui)

	_connect_signals()

	# Живой фон титульного экрана: Солнечный пляж, коралловый риф, дайверы и косяки рыб
	eco.populate_around(cam.position, Vector2(1100, 620), 22.0)
	vfx.reset_motes(cam.position, Vector2(1100, 620))
	var sv := _read_save()
	if not sv.is_empty() and DB.S.has(sv.get("sp_id", "")):
		var sp_name: String = DB.get_sp(sv.sp_id).name
		var b_name: String = Biomes.display_name(float(sv.get("x", 4800.0)), float(sv.get("y", 220.0)))
		ui.show_title(true, "%s • %s" % [sp_name, b_name])
	else:
		ui.show_title(false, "")

func _connect_signals() -> void:
	ui.start_survival_pressed.connect(_start_survival)
	ui.continue_pressed.connect(_continue_save)
	ui.pick_species_pressed.connect(_pick_species)
	ui.evolve_chosen.connect(_do_evolve)
	ui.respawn_same_pressed.connect(_respawn_same)
	ui.restart_fry_pressed.connect(_start_survival)
	ui.teleport_world_pressed.connect(_teleport_player)
	ui.pause_toggled.connect(func(p: bool): paused = p)
	ui.open_evo_requested.connect(_try_open_evolution)
	ui.trigger_ability_requested.connect(func(): player.trigger_ability())
	ui.toggle_stealth_requested.connect(func(): player.toggle_stealth())
	ui.cycle_weather_requested.connect(_cycle_weather)
	ui.mouse_steer_toggled.connect(func(en: bool): player.mouse_steer = en)
	ui.return_to_title_pressed.connect(_return_to_title)

	player.evolved.connect(func(id: String): ui.set_player_preview(id))
	player.died.connect(func(cause: String):
		paused = true
		ui.show_death(cause))
	player.message_toast.connect(func(txt: String, col: Color): ui.show_toast(txt, col))
	player.biome_discovered.connect(func(_b: int): _write_save())
	player.species_discovered.connect(func(sid: String):
		var sp: Dictionary = DB.get_sp(sid)
		ui.show_toast("Новый вид в бестиарии: %s (%s)" % [sp.name, DB.format_length(float(sp.real_m))], Color(0.86, 0.88, 0.94)))

# ============================================================ СОСТОЯНИЕ ИГРЫ

func _cycle_weather() -> void:
	var label := env.cycle_preset()
	Sfx.play("ui", 1.1, -6.0)
	ui.show_toast("Атмосфера: %s (%s)" % [label, env.time_label()], Color(0.75, 0.90, 1.0))

func _start_survival() -> void:
	in_title = false
	paused = false
	zoom_mult = 1.0
	player.visible = true
	player.sandbox_mode = false
	player.total_swim_px = 0.0
	player.swim_mastery = 0.0
	player.eaten_count = 0
	player.total_dmg_taken = 0.0
	player.max_depth_m = 0.0
	player.discovered_biomes.clear()
	player.discovered_species.clear()
	player.adaptations.clear()
	player.set_species("fry", false, true)
	cam.position = player.global_position
	cur_zoom = _ideal_zoom()
	cam.zoom = Vector2(cur_zoom, cur_zoom)
	eco.clear_all()
	eco.populate_around(player.global_position, _view_half(), player.current_size())
	vfx.reset_motes(player.global_position, _view_half())
	ui.show_hud()
	ui.show_toast("ХАРДКОР: ты малёк (7 см)! Прячься [C] в траве от засад щук, ешь и плавай!", Color(0.95, 0.82, 0.42))
	_write_save()

func _continue_save() -> void:
	var sv := _read_save()
	if sv.is_empty() or not DB.S.has(sv.get("sp_id", "")):
		_start_survival()
		return
	in_title = false
	paused = false
	zoom_mult = 1.0
	player.visible = true
	player.sandbox_mode = bool(sv.get("sandbox", false))
	player.total_swim_px = float(sv.get("swim_px", 0.0))
	player.swim_mastery = clampf(player.total_swim_px / 110000.0, 0.0, 1.0)
	player.eaten_count = int(sv.get("eaten", 0))
	player.total_dmg_taken = float(sv.get("dmg_taken", 0.0))
	player.max_depth_m = float(sv.get("max_depth_m", 0.0))
	player.discovered_biomes.clear()
	for b in sv.get("biomes", []):
		player.discovered_biomes[int(b)] = true
	player.discovered_species.clear()
	for s in sv.get("species", []):
		player.discovered_species[String(s)] = true
	player.adaptations.clear()
	for ad in sv.get("adaptations", []):
		player.adaptations[String(ad)] = true
	player.set_species(String(sv.sp_id), false, false)
	player.xp = float(sv.get("xp", 0.0))
	player.global_position = Vector2(float(sv.get("x", 4800.0)), float(sv.get("y", 220.0)))
	player.hp = clampf(float(sv.get("hp", player.max_hp)), player.max_hp * 0.25, player.max_hp)
	player.hunger = clampf(float(sv.get("hunger", 85.0)), 25.0, 100.0)
	cam.position = player.global_position
	cur_zoom = _ideal_zoom()
	cam.zoom = Vector2(cur_zoom, cur_zoom)
	eco.clear_all()
	eco.populate_around(player.global_position, _view_half(), player.current_size())
	vfx.reset_motes(player.global_position, _view_half())
	ui.show_hud()
	ui.show_toast("С возвращением: %s (%s)" % [player.sp.name, DB.format_length(player.current_real_m())], Color(0.95, 0.84, 0.48))

func _pick_species(sp_id: String, teleport_home: bool, sandbox: bool) -> void:
	in_title = false
	paused = false
	zoom_mult = 1.0
	player.visible = true
	if sandbox:
		player.sandbox_mode = true
	player.set_species(sp_id, not teleport_home, true)
	if teleport_home:
		cam.position = player.global_position
		cur_zoom = _ideal_zoom()
		cam.zoom = Vector2(cur_zoom, cur_zoom)
		eco.clear_all()
		eco.populate_around(player.global_position, _view_half(), player.current_size())
		vfx.reset_motes(player.global_position, _view_half())
	ui.show_hud()
	vfx.spawn_ring(player.global_position, player.current_size() * 0.3, player.current_size() * 3.0, Color(0.95, 0.72, 0.25, 0.9), 5.0, 0.9)
	ui.show_toast("Выбран вид: %s (%s)" % [player.sp.name, DB.format_length(player.current_real_m())], Color(0.95, 0.82, 0.42))
	_write_save()

func _do_evolve(new_id: String) -> void:
	paused = false
	var old_pos := player.global_position
	player.set_species(new_id, true, true)
	var sp := player.sp
	var hint := "Эволюция: %s (%s)!" % [sp.name, DB.format_length(float(sp.real_m))]
	if not sp.fresh and Biomes.salinity(old_pos.x) < 0.35:
		hint += " Плыви вправо к океану!"
	elif sp.cold and not Biomes.is_arctic_cold(old_pos.x):
		hint += " Теперь открыт Ледяной океан!"
	elif float(sp.maxd) >= 5000.0:
		hint += " Теперь открыта Марианская впадина!"
	vfx.spawn_ring(player.global_position, player.current_size() * 0.3, player.current_size() * 3.2, Color(0.95, 0.76, 0.28, 0.95), 6.0, 1.0)
	vfx.spawn_bubbles(player.global_position, 18, player.current_size() * 0.4, 1.2)
	ui.show_toast(hint, Color(0.96, 0.84, 0.42))
	_write_save()

func _respawn_same() -> void:
	paused = false
	var prev_xp := player.xp * 0.5
	player.set_species(player.sp_id, false, false)
	player.xp = prev_xp
	cam.position = player.global_position
	eco.clear_all()
	eco.populate_around(player.global_position, _view_half(), player.current_size())
	vfx.reset_motes(player.global_position, _view_half())
	ui.show_hud()
	ui.show_toast("Возрождение в родном биоме!", Color(0.90, 0.82, 0.55))

func _teleport_player(wp: Vector2) -> void:
	paused = false
	player.global_position = wp
	player._last_y = wp.y
	player.vel = Vector2.ZERO
	cam.position = wp
	cur_zoom = _ideal_zoom()
	cam.zoom = Vector2(cur_zoom, cur_zoom)
	eco.clear_all()
	eco.populate_around(wp, _view_half(), player.current_size())
	vfx.reset_motes(wp, _view_half())
	vfx.spawn_ring(wp, 18.0, maxf(160.0, player.current_size() * 2.5), Color(0.95, 0.72, 0.26, 0.9), 4.0, 0.7)
	ui.show_toast("Сектор: %s (%d м)" % [Biomes.display_name(wp.x, wp.y), int(wp.y * Biomes.DEPTH_TO_M)], Color(0.94, 0.82, 0.46))

func _try_open_evolution() -> void:
	if in_title or not player.alive:
		return
	if player.can_evolve():
		ui.open_evolution()
	else:
		var kids := DB.children_of(player.sp_id)
		if kids.is_empty():
			ui.show_toast("Вершина ветви! Нажми [Tab], чтобы выбрать любой из %d видов." % DB.S.size(), Color(0.84, 0.88, 0.94))
		else:
			var need := int(ceil(player.next_xp - player.xp))
			ui.show_toast("До эволюции нужно ещё %d XP (ешь добычу и плавай!)" % need, Color(0.95, 0.80, 0.42))

func _return_to_title() -> void:
	_write_save()
	in_title = true
	paused = false
	player.visible = false
	var sv := _read_save()
	var desc := "%s • %s" % [player.sp.name, Biomes.display_name(player.global_position.x, player.global_position.y)] if not sv.is_empty() else ""
	ui.show_title(not sv.is_empty(), desc)

# ============================================================ ВВОД

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if not in_title: ui.toggle_pause()
			KEY_Q:
				if not in_title and not paused: player.trigger_ability()
			KEY_C:
				if not in_title and not paused: player.toggle_stealth()
			KEY_T:
				if not in_title and not paused: _cycle_weather()
			KEY_E:
				if not in_title and not paused: _try_open_evolution()
			KEY_M:
				if not in_title and player.alive: ui.toggle_map()
			KEY_TAB, KEY_B:
				if not in_title and player.alive:
					if ui.catalog_panel.visible: ui.close_modals()
					else:
						ui.close_modals()
						ui.open_catalog(false)
			KEY_F:
				if not in_title and not paused:
					player.mouse_steer = not player.mouse_steer
					ui.show_toast("Управление мышью: %s" % ("ВКЛ" if player.mouse_steer else "ВЫКЛ"), Color(0.84, 0.90, 0.96))
	elif event is InputEventMouseButton and event.pressed and not in_title and not paused:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_mult = clampf(zoom_mult * 1.12, 0.45, 2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_mult = clampf(zoom_mult / 1.12, 0.45, 2.0)

# ============================================================ ГЛАВНЫЙ ЦИКЛ

func _ideal_zoom() -> float:
	if in_title:
		return 0.85
	var sz: float = maxf(6.5, player.current_size())
	var z: float = clampf(pow(44.0 / sz, 0.54), 0.21, 3.15) * zoom_mult
	return clampf(z, 0.16, 3.6)

func _view_half() -> Vector2:
	var vp := get_viewport_rect().size
	return vp * 0.5 / maxf(0.14, cur_zoom)

func _acoustic_proximities(pos: Vector2) -> Array:
	var ship_p := 0.0
	if maritime != null and maritime.has_method("get_map_vessels"):
		for v in maritime.get_map_vessels():
			var kind: String = String(v.kind)
			if kind in ["tanker", "trawler", "icebreaker"]:
				var dx: float = absf(float(v.x) - pos.x)
				var dy: float = absf(float(v.y) - pos.y)
				var d := sqrt(dx * dx + dy * dy)
				var rng_d := 2800.0 if kind == "tanker" else 1600.0
				ship_p = maxf(ship_p, clampf(1.0 - d / rng_d, 0.0, 1.0))
	var vent_p := 0.0
	if flora != null and pos.y > 11000.0:
		for vt in flora.vents:
			var d := Vector2(vt.pos).distance_to(pos)
			vent_p = maxf(vent_p, clampf(1.0 - d / 1100.0, 0.0, 1.0))
	var near_isl := false
	for isl in Biomes.ISLANDS:
		if absf(pos.x - float(isl[0])) < float(isl[1]) * 1.45:
			near_isl = true
			break
	return [ship_p, vent_p, near_isl]

func _process(dt: float) -> void:
	var cdt := minf(dt, 0.05)

	if in_title:
		env.tick(cdt * 0.35, cam.position.x)
		title_cam_x += 38.0 * cdt
		if title_cam_x > 46000.0:
			title_cam_x = 39800.0
		cam.position = Vector2(title_cam_x, 90.0)
		cur_zoom = lerpf(cur_zoom, 0.85, cdt * 2.0)
		cam.zoom = Vector2(cur_zoom, cur_zoom)
		var vh := _view_half()
		maritime.tick(cdt, cam.position, vh, null, eco)
		food.tick(cdt, cam.position, vh, "omni", 25.0)
		eco.tick(cdt, cam.position, vh, null, env)
		var all_glows: Array = flora.glow_lights + maritime.dynamic_lights
		vfx.tick(cdt, cam.position, vh, flora.vents, all_glows, env)
		_update_shaders(cam.position, 440.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, cdt)
		var prox := _acoustic_proximities(cam.position)
		Sfx.update_ambient(cam.position.y, Biomes.biome_at(cam.position.x), true, 0.15, float(prox[0]), float(prox[1]), env.storm_k, env.rain_k, bool(prox[2]), cdt)
		return

	if not paused:
		env.tick(cdt, player.global_position.x)
		player.tick(cdt, cur_zoom, env)
		var target_z := _ideal_zoom()
		cur_zoom = lerpf(cur_zoom, target_z, minf(1.0, cdt * 3.5))
		cam.zoom = Vector2(cur_zoom, cur_zoom)

		var lead := player.vel * 0.22
		var target_pos := player.global_position + lead
		cam.position = cam.position.lerp(target_pos, minf(1.0, cdt * 6.5))
		var sh := player.shake_amount
		if sh > 0.1:
			cam.offset = Vector2(_rng.randf_range(-sh, sh), _rng.randf_range(-sh, sh))
		else:
			cam.offset = Vector2.ZERO

		var vh := _view_half()
		maritime.tick(cdt, cam.position, vh, player, eco)
		food.tick(cdt, cam.position, vh, player.sp.diet, player.current_size())
		eco.tick(cdt, cam.position, vh, player, env)
		var all_glows: Array = flora.glow_lights + maritime.dynamic_lights
		vfx.tick(cdt, cam.position, vh, flora.vents, all_glows, env)
		var prox := _acoustic_proximities(player.global_position)
		Sfx.update_ambient(player.global_position.y, player.current_biome, player.in_water,
			clampf(player.vel.length() / maxf(1.0, float(player.sp.speed)), 0.0, 1.5),
			float(prox[0]), float(prox[1]), env.storm_k, env.rain_k, bool(prox[2]), cdt)

		_autosave_timer += cdt
		if _autosave_timer >= 20.0:
			_autosave_timer = 0.0
			_write_save()

	_update_shaders(player.global_position, player.light_radius(), player.damage_flash,
		player.bleed_level, player.cold_level, player.suffocate_level,
		player.camo_level, player.pressure_level, cdt)

func _update_shaders(focus_pos: Vector2, light_r: float, dmg_flash: float, bleed_l: float, cold_l: float, suff_l: float, camo_l: float, press_l: float, dt: float) -> void:
	var vp_size := get_viewport_rect().size
	var cam_p := cam.position + cam.offset

	bg_mat.set_shader_parameter("cam_pos", cam_p)
	bg_mat.set_shader_parameter("cam_zoom", cur_zoom)
	bg_mat.set_shader_parameter("screen_size", vp_size)
	bg_mat.set_shader_parameter("daylight", env.daylight)
	bg_mat.set_shader_parameter("twilight", env.twilight)
	bg_mat.set_shader_parameter("sun_dir_x", env.sun_dir_x)
	bg_mat.set_shader_parameter("sun_elev", env.sun_elev)
	bg_mat.set_shader_parameter("storm_k", env.storm_k)
	bg_mat.set_shader_parameter("wind_strength", env.wind_strength)
	bg_mat.set_shader_parameter("wave_amp", env.wave_amp)
	bg_mat.set_shader_parameter("lightning_flash", env.lightning_flash)

	if world != null and world.terrain_mat != null:
		world.terrain_mat.set_shader_parameter("daylight", env.daylight)
		world.terrain_mat.set_shader_parameter("twilight", env.twilight)
		world.terrain_mat.set_shader_parameter("storm_k", env.storm_k)

	# Периодически обновляем каустику на общих материалах NPC
	_mat_caustic_cd -= dt
	if _mat_caustic_cd <= 0.0:
		_mat_caustic_cd = 0.25
		var ca_amt := env.daylight * (1.0 - env.storm_k * 0.65) * 0.65
		for k in CreatureArt._mat_cache:
			var m: ShaderMaterial = CreatureArt._mat_cache[k]
			if m != null:
				m.set_shader_parameter("caustic_amount", ca_amt)

	ov_mat.set_shader_parameter("cam_pos", cam_p)
	ov_mat.set_shader_parameter("cam_zoom", cur_zoom)
	ov_mat.set_shader_parameter("screen_size", vp_size)
	ov_mat.set_shader_parameter("player_pos", focus_pos)
	ov_mat.set_shader_parameter("light_radius", light_r)
	ov_mat.set_shader_parameter("murk", Biomes.murk(focus_pos.x))
	ov_mat.set_shader_parameter("murk_color", Biomes.murk_color(focus_pos.x))
	ov_mat.set_shader_parameter("murk_radius", clampf(240.0 + (player.current_size() * 1.35 if not in_title else 140.0), 240.0, 920.0))
	ov_mat.set_shader_parameter("damage_flash", dmg_flash)
	ov_mat.set_shader_parameter("bleed_level", bleed_l)
	ov_mat.set_shader_parameter("cold_level", cold_l)
	ov_mat.set_shader_parameter("suffocate_level", suff_l)
	ov_mat.set_shader_parameter("camo_level", camo_l)
	ov_mat.set_shader_parameter("pressure_level", press_l)
	ov_mat.set_shader_parameter("daylight", env.daylight)
	ov_mat.set_shader_parameter("storm_k", env.storm_k)
	ov_mat.set_shader_parameter("wind_strength", env.wind_strength)
	ov_mat.set_shader_parameter("wave_amp", env.wave_amp)
	ov_mat.set_shader_parameter("lightning_flash", env.lightning_flash)

	# До 32 ближайших источников света: батискаф, фонари дайверов, гидротермальные источники, биолюминесценция
	var lights: Array[Vector4] = []
	var max_r: float = maxf(vp_size.x, vp_size.y) / maxf(0.16, cur_zoom) + 550.0
	var max_r2 := max_r * max_r

	for ml in maritime.dynamic_lights:
		var p: Vector2 = ml.pos
		if p.distance_squared_to(cam_p) <= max_r2:
			lights.append(Vector4(p.x, p.y, float(ml.r), float(ml.s)))
			if lights.size() >= 32: break
	if lights.size() < 32:
		for fl in flora.glow_lights:
			var p: Vector2 = fl.pos
			if p.distance_squared_to(cam_p) <= max_r2:
				lights.append(Vector4(p.x, p.y, float(fl.r), float(fl.s)))
				if lights.size() >= 32: break
	if lights.size() < 32:
		for el in eco.get_biolum_lights(cam_p, max_r):
			var p: Vector2 = el.pos
			lights.append(Vector4(p.x, p.y, float(el.r), float(el.s)))
			if lights.size() >= 32: break
	var count := lights.size()
	while lights.size() < 32:
		lights.append(Vector4.ZERO)
	ov_mat.set_shader_parameter("lights", lights)
	ov_mat.set_shader_parameter("light_count", count)

# ============================================================ СОХРАНЕНИЯ

func _write_save() -> void:
	if in_title or player == null or not player.alive:
		return
	var data := {
		"sp_id": player.sp_id, "x": player.global_position.x, "y": player.global_position.y,
		"xp": player.xp, "hp": player.hp, "hunger": player.hunger,
		"swim_px": player.total_swim_px, "eaten": player.eaten_count,
		"dmg_taken": player.total_dmg_taken,
		"max_depth_m": player.max_depth_m, "sandbox": player.sandbox_mode,
		"biomes": player.discovered_biomes.keys(), "species": player.discovered_species.keys(),
		"adaptations": player.adaptations.keys()
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))

func _read_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}
