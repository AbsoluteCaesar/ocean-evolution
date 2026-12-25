class_name Player
extends Node2D
## Хардкорный контроллер игрока v2.0:
## стелс и донный камуфляж [C], фланговые/засадные криты, ударная волна прыжка, парение,
## природные адаптации (5 пассивных мутаций), симбиоз со станциями очистки, течения,
## кровотечение, баротравма, крючки, сети, нефть, опыт от еды и плавания, 16 способностей.

signal evolved(new_sp_id: String)
signal evo_ready_changed(is_ready: bool)
signal died(cause: String)
signal biome_discovered(biome_id: int)
signal species_discovered(sp_id: String)
signal message_toast(text: String, col: Color)

const ADAPTATION_INFO := {
	"hydro": ["Гидродинамика", "+12% скорость, -18% расход выносл."],
	"myoglobin": ["Миоглобин глубин", "+22% предел глубины, +25% кислород"],
	"electro": ["Электрорецепция", "Ощущение сердцебиения жертв во тьме и мути"],
	"blubber": ["Закалка и чешуя", "-18% входящий урон, -35% холод и кровь"],
	"apex": ["Инстинкт апекса", "+20% сила укуса и лечение от мяса"],
}

var sp_id: String = "fry"
var sp: Dictionary = {}
var art_info: Dictionary = {}

var mesh_inst: MeshInstance2D
var mat: ShaderMaterial

var vel: Vector2 = Vector2.ZERO
var angle: float = 0.0
var facing: float = 1.0
var anim_time: float = 0.0
var _time_s: float = 0.0

var hp: float = 10.0
var max_hp: float = 10.0
var hunger: float = 100.0
var stamina: float = 100.0
var air: float = 100.0
var max_air: float = 0.0
var xp: float = 0.0
var next_xp: float = 45.0

var alive: bool = true
var sandbox_mode: bool = false
var mouse_steer: bool = false
var in_water: bool = true
var in_cover: bool = false
var stealth_toggle: bool = false
var evo_notified: bool = false

# Прогресс, статистика и природные адаптации
var total_swim_px: float = 0.0
var swim_xp_accum: float = 0.0
var swim_toast_accum: float = 0.0
var swim_mastery: float = 0.0
var eaten_count: int = 0
var total_dmg_taken: float = 0.0
var max_depth_m: float = 0.0
var discovered_biomes: Dictionary = {}
var discovered_species: Dictionary = {}
var adaptations: Dictionary = {} # {id: true}
var current_biome: int = Biomes.FRESH

# Хардкорные состояния выживания и физика прыжков
var bleed_timer: float = 0.0
var bleed_level: float = 0.0
var cold_level: float = 0.0
var suffocate_level: float = 0.0
var camo_level: float = 0.0
var pressure_level: float = 0.0
var oil_timer: float = 0.0
var hooked_timer: float = 0.0
var hook_anchor: Vector2 = Vector2.ZERO
var hook_struggle: float = 0.0
var _hook_space_was: bool = false
var _last_y: float = 200.0
var _decompr_stress: float = 0.0
var _air_peak_y: float = 0.0
var _ambush_ready: bool = false
var _clean_toast_cd: float = 0.0

# Бой, предупреждения и тактильные звуки
var bite_cd: float = 0.0
var invuln_timer: float = 0.0
var damage_flash: float = 0.0
var shake_amount: float = 0.0
var env_warn: String = ""
var env_warn_col: Color = Color(1, 0.25, 0.2)
var _warn_sfx_cd: float = 0.0
var _heart_sfx_cd: float = 0.0
var _tail_sfx_cd: float = 0.0
var _pressure_sfx_cd: float = 0.0
var _bubble_cd: float = 0.0
var _silt_cd: float = 0.0
var _wake_cd: float = 0.0
var _blood_drop_cd: float = 0.0
var _discover_cd: float = 0.0

# Способности (Q)
var ability_cd: float = 0.0
var ability_max_cd: float = 8.0
var ability_active: float = 0.0
var active_kind: String = ""
var sonar_timer: float = 0.0
var power_bite_ready: bool = false

# Ссылки на системы
var flora: Flora
var eco: Ecosystem
var food: FoodSystem
var vfx: VFX

func _ready() -> void:
	z_index = 2
	mesh_inst = MeshInstance2D.new()
	add_child(mesh_inst)

func set_species(id: String, keep_pos: bool = true, reset_xp: bool = true) -> void:
	sp_id = id
	sp = DB.get_sp(id)
	art_info = CreatureArt.get_art(sp)
	mesh_inst.mesh = art_info.mesh
	mat = CreatureArt.get_material(sp, true)
	mat.set_shader_parameter("use_custom_time", true)
	mesh_inst.material = mat
	mesh_inst.modulate = Color.WHITE

	max_hp = float(sp.hp)
	hp = max_hp
	hunger = 100.0
	stamina = 100.0
	max_air = float(sp.air) * (1.25 if adaptations.has("myoglobin") else 1.0)
	air = max_air if max_air > 0.0 else 100.0
	if reset_xp:
		xp = 0.0
	next_xp = DB.evolve_xp(id)
	evo_notified = false
	alive = true
	invuln_timer = 1.6
	bleed_timer = 0.0
	bleed_level = 0.0
	cold_level = 0.0
	suffocate_level = 0.0
	camo_level = 0.0
	pressure_level = 0.0
	oil_timer = 0.0
	hooked_timer = 0.0
	stealth_toggle = false
	_ambush_ready = false
	_decompr_stress = 0.0
	_air_peak_y = 0.0
	ability_cd = 0.0
	ability_active = 0.0
	active_kind = ""
	power_bite_ready = false
	env_warn = ""
	discovered_species[id] = true

	if not keep_pos:
		var b := DB.primary_biome(id)
		global_position = _spawn_pos_for(id, b)
		_last_y = global_position.y
		vel = Vector2.ZERO
		angle = 0.0
		in_water = global_position.y >= 0.0
		current_biome = Biomes.biome_at(global_position.x)
		discovered_biomes[current_biome] = true

	_update_visual_scale()
	evolved.emit(id)
	evo_ready_changed.emit(can_evolve())

func _spawn_pos_for(id: String, biome: int) -> Vector2:
	var s: Dictionary = DB.get_sp(id)
	var x := 4800.0
	match biome:
		Biomes.FRESH: x = 4800.0
		Biomes.SWAMP: x = 19500.0
		Biomes.ESTUARY: x = 33000.0
		Biomes.REEF: x = 39200.0
		Biomes.KELP: x = 55000.0
		Biomes.OPEN: x = 88500.0
		Biomes.TRENCH: x = 79000.0
		Biomes.ARCTIC: x = 105400.0
	var fy := World.floor_at(x)
	if fy < 80.0:
		x += 1800.0
		fy = World.floor_at(x)
	var cy := World.ceil_at(x)
	var top_y: float = maxf(36.0, cy + float(s.size) * 0.5 + 18.0)
	var bot_y: float = fy - float(s.size) * 0.5 - 24.0
	var target_y: float = lerpf(float(s.depth[0]), minf(float(s.depth[1]), bot_y), 0.32)
	if float(s.air) > 0.0:
		target_y = minf(target_y, top_y + 180.0)
	return Vector2(x, clampf(target_y, top_y, maxf(top_y + 10.0, bot_y)))

func current_size() -> float:
	if sp.is_empty():
		return 7.0
	var growth: float = clampf(xp / maxf(1.0, next_xp), 0.0, 1.0)
	var sz: float = float(sp.size) * lerpf(0.92, 1.22, growth)
	if active_kind == "inflate" and ability_active > 0.0:
		sz *= 1.85
	return sz

func current_real_m() -> float:
	if sp.is_empty():
		return 0.07
	var growth: float = clampf(xp / maxf(1.0, next_xp), 0.0, 1.0)
	return float(sp.real_m) * lerpf(0.92, 1.22, growth)

func max_depth_allowed() -> float:
	var adapt_mult := 1.22 if adaptations.has("myoglobin") else 1.0
	return float(sp.maxd) * (1.0 + swim_mastery * 0.12) * adapt_mult

func has_electroreception() -> bool:
	return bool(sp.get("electro", false)) or adaptations.has("electro")

func can_evolve() -> bool:
	if sp.tier <= 0:
		return false
	return xp >= next_xp and DB.children_of(sp_id).size() > 0

func toggle_stealth() -> void:
	if not alive:
		return
	stealth_toggle = not stealth_toggle
	if stealth_toggle:
		Sfx.play("ink", 1.5, -10.0)
		var mode_txt := "Донный камуфляж (ЗАСАДА +60%)" if bool(sp.get("burrow", false)) else "Тихий ход / скрытность (ЗАСАДА +60%)"
		message_toast.emit(mode_txt, Color(0.55, 0.94, 0.78))
	else:
		message_toast.emit("Режим скрытности выключен", Color(0.72, 0.80, 0.86))

func is_stealthed() -> bool:
	if bleed_timer > 0.0:
		return false
	if active_kind == "camo" and ability_active > 0.0:
		return true
	if stealth_toggle and in_water:
		return true
	return in_cover and current_size() <= 75.0

func is_inflated() -> bool:
	return active_kind == "inflate" and ability_active > 0.0

func mouth_world_pos() -> Vector2:
	var m: Vector2 = art_info.get("mouth", Vector2(46, 0))
	var sc: float = current_size() / 100.0
	if sp.upright:
		return global_position + m * sc
	var flipped_y: float = -1.0 if cos(angle) < 0.0 else 1.0
	return global_position + Vector2(m.x * sc, m.y * sc * flipped_y).rotated(angle)

func light_radius() -> float:
	var r: float = 215.0 + current_size() * 1.25
	if sp.glow.a > 0.01:
		r += 235.0
	if active_kind == "lure" and ability_active > 0.0:
		r += 360.0
	if sonar_timer > 0.0:
		r += 580.0 * clampf(sonar_timer / 4.0, 0.0, 1.0)
	return r

func add_xp(amount: float, _from_swim: bool = false) -> void:
	if not alive or amount <= 0.0:
		return
	xp += amount
	if can_evolve() and not evo_notified:
		evo_notified = true
		evo_ready_changed.emit(true)
		Sfx.play("evolve", 1.15, -3.0)
		if vfx != null:
			vfx.spawn_ring(global_position, current_size() * 0.4, current_size() * 3.5, Color(0.95, 0.72, 0.25, 0.95), 5.0, 1.1)
			vfx.spawn_text(global_position + Vector2(0, -current_size() * 0.7), "ЭВОЛЮЦИЯ ГОТОВА! [E]", Color(1.0, 0.82, 0.35), 20)
		message_toast.emit("Эволюция доступна! Нажми [E], чтобы перейти на следующую ступень.", Color(1.0, 0.82, 0.35))
	_update_visual_scale()

func _unlock_adaptation(aid: String) -> void:
	if adaptations.has(aid) or not ADAPTATION_INFO.has(aid):
		return
	adaptations[aid] = true
	var info: Array = ADAPTATION_INFO[aid]
	if aid == "myoglobin" and float(sp.air) > 0.0:
		max_air = float(sp.air) * 1.25
		air = minf(max_air, air + max_air * 0.25)
	Sfx.play("evolve", 1.28, -5.0)
	if vfx != null:
		vfx.spawn_ring(global_position, current_size() * 0.3, current_size() * 2.6, Color(0.42, 0.96, 0.86, 0.92), 4.0, 0.9)
		vfx.spawn_text(global_position + Vector2(0, -current_size() * 0.8), "АДАПТАЦИЯ: %s!" % String(info[0]), Color(0.45, 0.98, 0.86), 16)
	message_toast.emit("Природная адаптация открыта — %s (%s)!" % [String(info[0]), String(info[1])], Color(0.45, 0.98, 0.86))

func _check_adaptations() -> void:
	if not adaptations.has("hydro") and (total_swim_px / Biomes.PX_PER_M) >= 350.0:
		_unlock_adaptation("hydro")
	if not adaptations.has("myoglobin") and max_depth_m >= 700.0:
		_unlock_adaptation("myoglobin")
	if not adaptations.has("electro") and eaten_count >= 12:
		_unlock_adaptation("electro")
	if not adaptations.has("blubber") and (total_dmg_taken >= 90.0 or discovered_biomes.has(Biomes.ARCTIC)):
		_unlock_adaptation("blubber")
	if not adaptations.has("apex") and eaten_count >= 30:
		_unlock_adaptation("apex")

func _update_visual_scale() -> void:
	var sc: float = current_size() / 100.0
	var sy: float = sc if (sp.upright or cos(angle) >= 0.0) else -sc
	if active_kind == "inflate" and ability_active > 0.0:
		mesh_inst.scale = Vector2(sc * 0.9, sy * 1.22)
	else:
		mesh_inst.scale = Vector2(sc, sy)

# ============================================================ ВНЕШНИЕ ВОЗДЕЙСТВИЯ (СУДА, ЛЮДИ, СЕТИ, ОЧИСТКА)

func receive_cleaning(cleaner_pos: Vector2) -> void:
	if not alive:
		return
	var healed := false
	if hp < max_hp:
		hp = minf(max_hp, hp + max_hp * 0.06)
		healed = true
	if bleed_timer > 0.0:
		bleed_timer = maxf(0.0, bleed_timer - 3.5)
		healed = true
	if oil_timer > 0.0:
		oil_timer = 0.0
		healed = true
	if healed:
		Sfx.play("clean", 1.05, -7.0)
		if vfx != null:
			vfx.spawn_clean_sparkle(cleaner_pos)
			if _clean_toast_cd <= 0.0:
				_clean_toast_cd = 2.8
				vfx.spawn_text(global_position + Vector2(0, -current_size() * 0.5), "+ОЧИСТКА (ГУБАН)", Color(0.38, 0.96, 0.92), 14)

func take_external_hit(dmg: float, cause: String, from_pos: Vector2, cause_bleed: bool = false) -> void:
	_take_damage(dmg, cause, from_pos, cause_bleed)

func get_hooked(hook_pos: Vector2, anchor_pos: Vector2) -> void:
	if not alive or hooked_timer > 0.0 or current_size() > 165.0:
		return
	hooked_timer = 4.2
	hook_anchor = anchor_pos
	hook_struggle = 0.0
	global_position = hook_pos
	bleed_timer = maxf(bleed_timer, 4.0)
	Sfx.play("hook", 1.0, -3.0)
	shake_amount = maxf(shake_amount, 9.0)
	if vfx != null:
		vfx.spawn_text(global_position + Vector2(0, -28), "НА КРЮЧКЕ! ЖМИ ПРОБЕЛ!", Color(1.0, 0.35, 0.25), 18)
	message_toast.emit("ТЫ ПОПАЛСЯ НА РЫБОЛОВНЫЙ КРЮЧОК! Быстро нажимай [ПРОБЕЛ], чтобы оборвать леску!", Color(1.0, 0.42, 0.25))

func apply_net_drag(net_vel: Vector2, dt: float) -> void:
	if not alive:
		return
	vel = vel.lerp(net_vel, minf(1.0, dt * 6.5))
	stamina = maxf(0.0, stamina - 18.0 * dt)
	_take_env_damage(max_hp * 0.045 * dt, "Запутался в рыболовной сети траулера")
	env_warn = "В ТРАЛОВОЙ СЕТИ! Вырывайся рывком [ПРОБЕЛ / Q]!"
	env_warn_col = Color(1.0, 0.38, 0.2)

func apply_oil_hazard(dt: float) -> void:
	if not alive:
		return
	oil_timer = 0.8
	stamina = maxf(0.0, stamina - 16.0 * dt)
	_take_env_damage(max_hp * 0.04 * dt, "Отравление в нефтяном пятне танкера")

# ============================================================ ОСНОВНОЙ ТИК

func tick(dt: float, _cam_zoom: float, env: EnvironmentSim = null) -> void:
	_time_s += dt
	if not alive:
		damage_flash = maxf(0.0, damage_flash - dt * 1.5)
		shake_amount = maxf(0.0, shake_amount - dt * 12.0)
		return

	bite_cd = maxf(0.0, bite_cd - dt)
	invuln_timer = maxf(0.0, invuln_timer - dt)
	damage_flash = maxf(0.0, damage_flash - dt * 2.2)
	shake_amount = maxf(0.0, shake_amount - dt * 18.0)
	_warn_sfx_cd = maxf(0.0, _warn_sfx_cd - dt)
	_heart_sfx_cd = maxf(0.0, _heart_sfx_cd - dt)
	_tail_sfx_cd = maxf(0.0, _tail_sfx_cd - dt)
	_pressure_sfx_cd = maxf(0.0, _pressure_sfx_cd - dt)
	_silt_cd = maxf(0.0, _silt_cd - dt)
	_wake_cd = maxf(0.0, _wake_cd - dt)
	_clean_toast_cd = maxf(0.0, _clean_toast_cd - dt)
	ability_cd = maxf(0.0, ability_cd - dt)
	sonar_timer = maxf(0.0, sonar_timer - dt)
	oil_timer = maxf(0.0, oil_timer - dt)

	if ability_active > 0.0:
		ability_active = maxf(0.0, ability_active - dt)
		if ability_active <= 0.0:
			active_kind = ""
			power_bite_ready = false
			mesh_inst.modulate = Color.WHITE
			_update_visual_scale()

	# --- 1. Управление
	var inp := Vector2(
		Input.get_axis("ui_left", "ui_right") + (1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0),
		Input.get_axis("ui_up", "ui_down") + (1.0 if Input.is_key_pressed(KEY_S) else 0.0) - (1.0 if Input.is_key_pressed(KEY_W) else 0.0)
	)
	if inp.length_squared() > 0.01:
		inp = inp.normalized()
	elif mouse_steer or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mpos := get_global_mouse_position()
		var diff := mpos - global_position
		if diff.length() > maxf(14.0, current_size() * 0.25):
			inp = diff.normalized()

	var space_now := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_SHIFT)
	var want_boost := space_now or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if want_boost and stealth_toggle:
		stealth_toggle = false # Рывок автоматически выводит из скрытности!

	# --- Механика рыболовного крючка
	if hooked_timer > 0.0:
		hooked_timer = maxf(0.0, hooked_timer - dt)
		if space_now and not _hook_space_was:
			hook_struggle += 1.0
			Sfx.play("hook", 1.25, -4.0)
			if vfx != null:
				vfx.spawn_bubbles(global_position, 5, 10.0, 0.8)
		_hook_space_was = space_now
		var pull := (hook_anchor - global_position).normalized()
		vel = vel.lerp(pull * 175.0 + inp * 85.0, minf(1.0, dt * 6.0))
		_take_env_damage(max_hp * 0.05 * dt, "Пойман на рыболовный крючок")
		if hook_struggle >= 4.0 or hooked_timer <= 0.0:
			hooked_timer = 0.0
			if hook_struggle >= 4.0:
				Sfx.play("splash", 1.2, -4.0)
				if vfx != null:
					vfx.spawn_text(global_position + Vector2(0, -24), "ЛЕСКА ПОРВАНА!", Color(0.55, 1.0, 0.65), 16)
				vel = -pull * float(sp.speed) * 1.4
	else:
		_hook_space_was = space_now

	# Течения и попутный поток (slipstream!)
	var cur := Biomes.current_at(global_position.x, global_position.y, _time_s) * clampf(1.0 - current_size() / 850.0, 0.25, 0.90)
	var riding_current := in_water and cur.length() > 10.0 and inp.length_squared() > 0.01 and inp.dot(cur.normalized()) > 0.55

	var boosting := false
	var drain_mult: float = (0.82 if adaptations.has("hydro") else 1.0) * (0.84 if riding_current else 1.0) * (0.88 if bool(sp.get("ram_vent", false)) else 1.0)
	if want_boost and stamina > 4.0 and in_water and inp.length_squared() > 0.01 and active_kind != "shell":
		boosting = true
		stamina = maxf(0.0, stamina - 30.0 * drain_mult * dt)
	else:
		var regen_rate: float = (15.0 + swim_mastery * 5.0) * (1.15 if hunger > 45.0 else 0.55)
		if bleed_timer > 0.0:
			regen_rate *= 0.55
		if bool(sp.get("ram_vent", false)) and vel.length() < 28.0:
			regen_rate *= 0.65 # Пелагические акулы и тунцы лучше дышат в движении!
		stamina = minf(100.0, stamina + regen_rate * dt)

	# --- 2. Физика движения + течения + парение летучих рыб
	var base_spd: float = float(sp.speed) * (1.0 + swim_mastery * 0.16) * (1.12 if adaptations.has("hydro") else 1.0)
	if riding_current:
		base_spd *= 1.12
	if stamina < 8.0 and not boosting:
		base_spd *= 0.82
	if oil_timer > 0.0:
		base_spd *= 0.68
	if stealth_toggle:
		base_spd *= 0.42
	if boosting:
		base_spd *= 1.56
	if active_kind == "dash" and ability_active > 0.0:
		base_spd *= 2.35
	elif active_kind == "frenzy" and ability_active > 0.0:
		base_spd *= 1.48
	elif active_kind == "shell" and ability_active > 0.0:
		base_spd *= 0.28
	elif active_kind == "inflate" and ability_active > 0.0:
		base_spd *= 0.65

	var wave_y := env.wave_height_at(global_position.x, _time_s) if env != null else 0.0
	var prev_in_water := in_water
	in_water = global_position.y >= wave_y

	if hooked_timer <= 0.0:
		if in_water:
			var desired := inp * base_spd
			if active_kind == "dash" and ability_active > 0.0:
				var ddir := inp if inp.length_squared() > 0.01 else Vector2.from_angle(angle)
				desired = ddir * base_spd
			var accel: float = clampf(8.2 - current_size() * 0.0055, 2.3, 8.2)
			if inp.length_squared() > 0.01 or (active_kind == "dash" and ability_active > 0.0):
				vel = vel.lerp(desired + cur, minf(1.0, dt * accel))
			else:
				vel = vel.lerp(cur * 0.85, minf(1.0, dt * 3.0))
			if flora != null and global_position.y > 12000.0:
				for v in flora.vents:
					var vp: Vector2 = v.pos
					if absf(global_position.x - vp.x) < 75.0 and global_position.y < vp.y and global_position.y > vp.y - 420.0:
						vel.y -= 175.0 * dt
		else:
			# В воздухе (прыжок над волнами / парение летучей рыбы!)
			_air_peak_y = minf(_air_peak_y, global_position.y)
			var grav: float = 115.0 if bool(sp.get("glider", false)) else 470.0
			vel.y += grav * dt
			vel.x += inp.x * (120.0 if bool(sp.get("glider", false)) else 65.0) * dt
			vel.x *= (1.0 - minf(dt * 0.22, 0.2))

	if in_water != prev_in_water:
		var str_k: float = clampf(current_size() / 70.0, 0.45, 2.8)
		if vfx != null:
			vfx.spawn_splash(global_position.x, str_k)
		if in_water and _air_peak_y < -42.0 and current_size() >= 130.0:
			# МОЩНАЯ УДАРНАЯ ВОЛНА ПРИ ПЛЮХЕ КИТА / АКУЛЫ / ДЕЛЬФИНА!
			Sfx.play("breach", clampf(1.15 - current_size() / 1100.0, 0.48, 1.2), -2.0)
			shake_amount = maxf(shake_amount, clampf(current_size() / 42.0, 5.0, 16.0))
			var shock_r: float = clampf(210.0 + current_size() * 0.85, 210.0, 650.0)
			if vfx != null:
				vfx.spawn_ring(Vector2(global_position.x, 12.0), 25.0, shock_r, Color(0.84, 0.96, 1.0, 0.88), 5.0, 0.75)
				vfx.spawn_text(global_position + Vector2(0, -current_size() * 0.45), "ВОЛНА ПРЫЖКА!", Color(0.75, 0.95, 1.0), 17)
			if eco != null:
				for a in eco.query_radius(global_position, shock_r):
					if a.size < current_size() * 0.55:
						a.stun_timer = maxf(a.stun_timer, 2.6)
		else:
			Sfx.play("splash", clampf(1.25 - current_size() / 900.0, 0.5, 1.4), -5.0)
		if not in_water and vel.y < -60.0:
			_air_peak_y = global_position.y
			vel.y *= 1.15
		elif in_water:
			_air_peak_y = 0.0

	var old_pos := global_position
	global_position += vel * dt
	global_position.x = clampf(global_position.x, 45.0, Biomes.WORLD_W - 45.0)

	# Столкновение с дном, островами/пляжами и льдом
	var r_col: float = current_size() * 0.22 + 3.0
	var floor_y := World.floor_at(global_position.x)
	var fy := floor_y - r_col
	if global_position.y > fy:
		global_position.y = fy
		var n := World.floor_normal(global_position.x)
		var vn := vel.dot(n)
		if vn < 0.0:
			vel -= n * vn * 1.15
		if fy < -4.0 and max_air <= 0.0:
			vel.x += signf(n.x) * 90.0 * dt
			_take_env_damage(max_hp * 0.08 * dt, "Выбросился на берег")
	var top_lim := World.top_limit(global_position.x)
	if top_lim > 0.0:
		var ice_y := top_lim + r_col
		if global_position.y < ice_y:
			global_position.y = ice_y
			if vel.y < 0.0:
				vel.y = 0.0

	# Анимация, каустика на спине и шейдерный камуфляж!
	var spd_now := vel.length()
	var spd_ratio: float = clampf(spd_now / maxf(1.0, float(sp.speed)), 0.0, 2.2)
	anim_time += dt * (0.6 + spd_ratio * 1.35)
	var stealthed_now := is_stealthed()
	if stealthed_now:
		_ambush_ready = true
	camo_level = lerpf(camo_level, 1.0 if stealthed_now else 0.0, minf(1.0, dt * 4.5))

	if mat != null:
		mat.set_shader_parameter("custom_time", anim_time)
		var fl := clampf(damage_flash * 0.85, 0.0, 0.85)
		mat.set_shader_parameter("flash_color", Color(0.95, 0.14, 0.12, fl))
		var d_light := env.daylight if env != null else 1.0
		var st_k := env.storm_k if env != null else 0.0
		mat.set_shader_parameter("caustic_amount", d_light * (1.0 - st_k * 0.65) * 0.72)
		var camo_sh: float = 0.0
		if stealthed_now:
			camo_sh = 0.92 if (bool(sp.get("burrow", false)) or active_kind == "camo") else 0.45
		mat.set_shader_parameter("camo_blend", camo_sh)
		mat.set_shader_parameter("camo_tint", Biomes.ground_color(global_position.x))

	if not sp.upright and spd_now > 10.0:
		var target_ang := vel.angle()
		var turn_s: float = clampf(12.0 - current_size() * 0.0085, 3.6, 12.0)
		angle = lerp_angle(angle, target_ang, minf(1.0, dt * turn_s))
		rotation = angle
	elif sp.upright:
		rotation = clampf(vel.x * 0.0012, -0.25, 0.25)
	_update_visual_scale()

	if active_kind == "camo" and ability_active > 0.0:
		mesh_inst.modulate = Color(0.7, 0.90, 0.98, 0.22)
	elif active_kind == "frenzy" and ability_active > 0.0:
		mesh_inst.modulate = Color(1.4, 0.65, 0.65, 1.0)
	elif active_kind == "shell" and ability_active > 0.0:
		mesh_inst.modulate = Color(0.72, 0.82, 0.72, 1.0)
	elif oil_timer > 0.0:
		mesh_inst.modulate = Color(0.38, 0.36, 0.40, 1.0)
	elif power_bite_ready:
		mesh_inst.modulate = Color(1.28, 1.02, 0.70, 1.0)
	elif stealthed_now:
		var a_st := 0.38 if bool(sp.get("burrow", false)) else 0.62
		mesh_inst.modulate = Color(0.78, 0.94, 0.86, a_st)
	else:
		mesh_inst.modulate = Color.WHITE

	# Тактильные водные эффекты: пузыри, кильватер у поверхности, облако ила у дна, звук взмаха хвоста!
	_bubble_cd -= dt
	if in_water and (boosting or active_kind == "dash") and _bubble_cd <= 0.0:
		_bubble_cd = 0.07
		if vfx != null:
			var tail_p := global_position - Vector2.from_angle(angle) * current_size() * 0.45
			vfx.spawn_bubbles(tail_p, 2, current_size() * 0.14, clampf(current_size() / 65.0, 0.35, 1.6))
	if in_water and (boosting or spd_ratio > 0.95) and _tail_sfx_cd <= 0.0:
		_tail_sfx_cd = clampf(0.45 + current_size() / 700.0, 0.42, 1.15)
		Sfx.play("tail_beat", clampf(1.35 - current_size() / 850.0, 0.45, 1.45), -13.0 if not boosting else -9.5)
	if in_water and _silt_cd <= 0.0 and spd_now > 55.0 and (floor_y - global_position.y) < maxf(44.0, current_size() * 0.85):
		_silt_cd = 0.24
		if vfx != null:
			vfx.spawn_silt(Vector2(global_position.x, floor_y - 4.0), Biomes.ground_color(global_position.x), clampf(current_size() / 110.0, 0.45, 1.8))
	if in_water and _wake_cd <= 0.0 and spd_now > 65.0 and global_position.y < maxf(26.0, current_size() * 0.40) and not World.has_ice(global_position.x):
		_wake_cd = 0.18
		if vfx != null:
			vfx.spawn_wake(global_position.x, signf(vel.x), clampf(current_size() / 80.0, 0.5, 2.0))

	# --- 3. ОПЫТ И МАСТЕРСТВО ОТ ПЛАВАНИЯ
	var moved := global_position.distance_to(old_pos)
	if moved > 0.2 and in_water:
		total_swim_px += moved
		swim_mastery = clampf(total_swim_px / 110000.0, 0.0, 1.0)
		var rate: float = (next_xp * 0.0092) / maxf(80.0, float(sp.speed))
		var mult := 1.45 if boosting else 1.0
		var d_xp: float = moved * rate * mult
		swim_xp_accum += d_xp
		swim_toast_accum += d_xp
		if swim_xp_accum >= 1.0:
			var grant := floorf(swim_xp_accum)
			swim_xp_accum -= grant
			add_xp(grant, true)
		if swim_toast_accum >= maxf(5.0, next_xp * 0.08):
			var show_amt := int(round(swim_toast_accum))
			swim_toast_accum = 0.0
			if vfx != null:
				vfx.spawn_text(global_position + Vector2(0, -current_size() * 0.55), "+%d XP плавание" % show_amt, Color(0.62, 0.92, 1.0), 14)

	# --- 4. Открытия биомов, видов и природных адаптаций
	var depth_m: float = maxf(0.0, global_position.y * Biomes.DEPTH_TO_M)
	if depth_m > max_depth_m:
		max_depth_m = depth_m
	var b := Biomes.biome_at(global_position.x)
	if b != current_biome:
		current_biome = b
		if not discovered_biomes.has(b):
			discovered_biomes[b] = true
			var bonus: float = maxf(14.0, next_xp * 0.16)
			add_xp(bonus)
			Sfx.play("evolve", 1.35, -7.0)
			biome_discovered.emit(b)
			message_toast.emit("Открыт биом: %s! (+%d XP)" % [Biomes.NAMES[b], int(bonus)], Color(0.95, 0.85, 0.45))

	in_cover = flora.is_in_cover(global_position) if flora != null else false

	_discover_cd -= dt
	if _discover_cd <= 0.0 and eco != null:
		_discover_cd = 0.55
		_check_adaptations()
		for a in eco.query_radius(global_position, maxf(340.0, current_size() * 3.0)):
			var aid: String = a.sp.id
			if not discovered_species.has(aid):
				discovered_species[aid] = true
				species_discovered.emit(aid)

	# --- 5. Питание и бой
	_handle_feeding_and_combat(dt)

	# --- 6. Хардкорное выживание
	_handle_survival(dt, boosting)

	if active_kind == "lure" and ability_active > 0.0 and eco != null:
		for a in eco.query_radius(global_position, 620.0):
			if a.size < current_size() * 0.95:
				a.lure_timer = 1.2
				a.lure_target = mouth_world_pos()

func _handle_feeding_and_combat(_dt: float) -> void:
	var mouth := mouth_world_pos()
	var sz := current_size()
	var eat_r: float = maxf(14.0, sz * 0.34)
	if sp.diet == "filter":
		eat_r = maxf(36.0, sz * 0.50)

	if food != null:
		var got := food.consume_near(mouth, eat_r, sp.diet, sz)
		if got.count > 0:
			add_xp(got.xp)
			hunger = minf(100.0, hunger + got.food)
			var heal_k := 0.028 if (got.ate_meat and adaptations.has("apex")) else 0.015
			hp = minf(max_hp, hp + max_hp * heal_k * got.count)
			if got.ate_meat:
				Sfx.play("bite", clampf(1.25 - sz / 700.0, 0.55, 1.4), -5.0)
			else:
				Sfx.play("pop", clampf(1.3 - sz / 900.0, 0.6, 1.5), -8.0)
			if vfx != null and got.xp >= 5.0:
				vfx.spawn_text(mouth + Vector2(0, -16), "+%d XP" % int(round(got.xp)), Color(0.75, 0.98, 0.65), 14)

	if eco == null:
		return

	var check_r: float = sz * 0.90 + 95.0
	var near := eco.query_radius(global_position, check_r)
	for a in near:
		if a.hp <= 0.0:
			continue
		var dist_mouth := mouth.distance_to(a.pos)
		var dist_body := global_position.distance_to(a.pos)
		var touch_mouth: float = sz * 0.32 + a.size * 0.35 + 5.0
		var touch_body: float = sz * 0.30 + a.size * 0.30

		var can_eat_live: bool = (sp.diet in ["carn", "omni"]) or (sp.diet == "filter" and a.size <= 18.0) or (sp_id == "turtle" and a.sp.jelly)
		if can_eat_live and dist_mouth <= touch_mouth and bite_cd <= 0.0:
			if a.sp.jelly and sp_id != "turtle" and sz < 160.0:
				_take_damage(float(a.sp.sting) * 1.25, "Ожог медузы (%s)" % a.sp.name, a.pos, false)
				bite_cd = 0.5
				continue
			var swallow_ratio := 0.58 if active_kind != "frenzy" else 0.68
			if a.size <= sz * swallow_ratio or (sp_id == "turtle" and a.sp.jelly):
				a.hp = 0.0
				eaten_count += 1
				bite_cd = 0.16
				_ambush_ready = false
				stealth_toggle = false
				var xp_gain: float = maxf(7.0, a.size * 1.25 + a.max_hp * 0.35)
				var food_gain: float = clampf(14.0 + a.size * 0.58, 14.0, 68.0)
				add_xp(xp_gain)
				hunger = minf(100.0, hunger + food_gain)
				hp = minf(max_hp, hp + max_hp * (0.09 if adaptations.has("apex") else 0.07))
				eco.add_blood_scent(a.pos, 950.0, 9.0)
				Sfx.play("gulp", clampf(1.3 - sz / 750.0, 0.5, 1.45), -3.5)
				if vfx != null:
					vfx.spawn_bite(a.pos, Color(0.85, 0.14, 0.16, 0.88), clampf(a.size / 35.0, 0.45, 1.6))
					vfx.spawn_text(a.pos + Vector2(0, -14), "+%d XP (%s)" % [int(round(xp_gain)), a.sp.name], Color(1.0, 0.88, 0.38), 15)
				continue
			elif a.size <= sz * 2.15:
				var dmg: float = maxf(2.0, float(sp.bite)) * (1.0 + clampf(xp / maxf(1.0, next_xp), 0.0, 1.0) * 0.25)
				if adaptations.has("apex"):
					dmg *= 1.20
				var col_txt := Color(1.0, 0.82, 0.32)
				var prefix := ""
				# Засадный крит из камуфляжа / скрытности!
				if _ambush_ready and (is_stealthed() or active_kind == "camo"):
					dmg *= 1.60
					a.stun_timer = maxf(a.stun_timer, 0.85)
					prefix = "ЗАСАДА! "
					col_txt = Color(0.45, 1.0, 0.72)
					_ambush_ready = false
					stealth_toggle = false
				else:
					# Фланговый удар в хвост/бок жертвы!
					var attack_dir := (a.pos - global_position).normalized()
					var prey_dir := Vector2.from_angle(a.angle)
					if attack_dir.dot(prey_dir) > 0.35:
						dmg *= 1.35
						prefix = "ФЛАНГ! "
				if power_bite_ready:
					dmg *= 3.0
					power_bite_ready = false
					ability_active = 0.0
					active_kind = ""
					a.stun_timer = 1.3
					prefix = "КРИТ x3! "
					col_txt = Color(1.0, 0.35, 0.20)
				elif active_kind == "dash" and ability_active > 0.0:
					dmg *= 2.2
					a.stun_timer = 0.9
					prefix = "ТАРАН! "
				elif active_kind == "frenzy" and ability_active > 0.0:
					dmg *= 1.65
				bite_cd = 0.42 if active_kind != "frenzy" else 0.28
				var bleed_p: float = float(sp.bleed) + (0.20 if prefix != "" else 0.0)
				var do_bleed: bool = bleed_p > 0.0 and randf() < bleed_p
				var do_venom: bool = bool(sp.get("venom", false))
				var killed := eco.damage_agent(a, dmg, (a.pos - global_position).normalized(), do_bleed, do_venom)
				Sfx.play("bite", clampf(1.2 - sz / 750.0, 0.45, 1.4), -3.0)
				if vfx != null:
					vfx.spawn_bite(a.pos, Color(0.88, 0.14, 0.16, 0.92), clampf(sz / 60.0, 0.5, 1.8))
					if killed:
						eaten_count += 1
						var k_xp: float = maxf(14.0, a.size * 1.45 + a.max_hp * 0.52)
						add_xp(k_xp)
						hunger = minf(100.0, hunger + 32.0)
						hp = minf(max_hp, hp + max_hp * (0.14 if adaptations.has("apex") else 0.11))
						vfx.spawn_text(a.pos + Vector2(0, -18), "+%d XP %s!" % [int(round(k_xp)), a.sp.name], Color(1.0, 0.88, 0.32), 17)
					else:
						var tag_s := " [КРОВЬ]" if do_bleed else (" [ЯД]" if do_venom else "")
						vfx.spawn_text(a.pos + Vector2(0, -16), "%s-%d%s" % [prefix, int(round(dmg)), tag_s], col_txt, 15)
				continue

		if dist_body <= touch_body:
			if a.sp.jelly and sp_id != "turtle" and sz < 160.0:
				_take_damage(float(a.sp.sting) * 1.25, "Ожог медузы (%s)" % a.sp.name, a.pos, false)
			elif float(a.sp.aggr) > 0.25 and a.sp.diet in ["carn", "omni"] and a.size > sz * 1.12 and a.bite_cd <= 0.0 and a.stun_timer <= 0.0 and a.fear_timer <= 0.0:
				if is_inflated():
					a.bite_cd = 1.2
					a.fear_timer = 3.0
					eco.damage_agent(a, maxf(14.0, float(sp.bite) * 2.2), (a.pos - global_position).normalized(), true)
					Sfx.play("bite", 1.3, -4.0)
					if vfx != null:
						vfx.spawn_text(a.pos + Vector2(0, -18), "ШИПЫ!", Color(1.0, 0.88, 0.25), 16)
				else:
					a.bite_cd = 0.78
					var incoming: float = maxf(5.0, float(a.sp.bite) * 1.25)
					if a.lunge_timer > 0.0:
						incoming *= 1.45
					if a.size > sz * 2.2:
						incoming *= 1.80
					var inf_bleed: bool = float(a.sp.bleed) > 0.0 and randf() < float(a.sp.bleed)
					_take_damage(incoming, "Растерзан(а) хищником: %s" % a.sp.name, a.pos, inf_bleed)

func _handle_survival(dt: float, boosting: bool) -> void:
	var warns: Array[String] = []
	var w_col := Color(1.0, 0.28, 0.22)

	# 1. Кровотечение (аксолотль и адаптация «Закалка» быстрее останавливают кровь!)
	if bleed_timer > 0.0:
		var clot_rate := 1.0 * (1.8 if bool(sp.get("regen", false)) else 1.0) * (1.35 if adaptations.has("blubber") else 1.0)
		bleed_timer = maxf(0.0, bleed_timer - dt * clot_rate)
		bleed_level = lerpf(bleed_level, clampf(bleed_timer / 4.0, 0.25, 1.0), dt * 4.0)
		_take_env_damage(max_hp * 0.032 * dt, "Истёк кровью")
		warns.append("КРОВОТЕЧЕНИЕ! Кровь привлекает акул!")
		_blood_drop_cd -= dt
		if _blood_drop_cd <= 0.0:
			_blood_drop_cd = 0.22
			if vfx != null:
				vfx.spawn_bite(global_position, Color(0.75, 0.04, 0.06, 0.78), clampf(current_size() / 65.0, 0.35, 1.3))
			if eco != null:
				eco.add_blood_scent(global_position, 1550.0, 10.0)
	else:
		bleed_level = maxf(0.0, bleed_level - dt * 1.8)

	# 2. Голод и регенерация
	var drain: float = (1.35 if not boosting else 2.65) * (0.8 if sp.tier <= 1 else 1.0)
	hunger = maxf(0.0, hunger - drain * dt)
	if hunger <= 0.0:
		_take_env_damage(max_hp * 0.04 * dt, "Голодная смерть")
	elif hunger >= 60.0 and hp < max_hp and bleed_timer <= 0.0 and env_warn == "":
		var heal_r := 0.065 if bool(sp.get("regen", false)) else 0.022
		hp = minf(max_hp, hp + max_hp * heal_r * dt)

	# 3. Кислород
	if max_air > 0.0:
		var has_ice := World.has_ice(global_position.x)
		var can_breathe: bool = (global_position.y <= maxf(28.0, current_size() * 0.30) and not has_ice) or (bool(sp.get("icebreaker", false)) and global_position.y <= World.ceil_at(global_position.x) + current_size() * 0.45 + 16.0)
		if can_breathe:
			if air < max_air * 0.85:
				Sfx.play("breath", clampf(1.1 - current_size() / 1200.0, 0.55, 1.25), -5.0)
				if vfx != null:
					vfx.spawn_bubbles(global_position + Vector2(0, -18), 8, 18.0, 1.3)
			air = minf(max_air, air + max_air * 0.65 * dt)
			suffocate_level = maxf(0.0, suffocate_level - dt * 2.5)
		else:
			air = maxf(0.0, air - dt * (1.25 if boosting else 1.0))
			if air < max_air * 0.25:
				suffocate_level = lerpf(suffocate_level, clampf(1.0 - air / (max_air * 0.25), 0.0, 1.0), dt * 3.0)
			else:
				suffocate_level = maxf(0.0, suffocate_level - dt * 2.0)
			if air <= 0.0:
				_take_env_damage(max_hp * 0.095 * dt, "Задохнулся под водой (гипоксия)")
	else:
		suffocate_level = maxf(0.0, suffocate_level - dt * 2.0)

	# 4. Давление и баротравма
	var lim_d := max_depth_allowed()
	var depth_ratio: float = global_position.y / maxf(1.0, lim_d)
	pressure_level = lerpf(pressure_level, clampf((depth_ratio - 0.82) / 0.28, 0.0, 1.0), dt * 3.0)
	if global_position.y > lim_d:
		var over: float = clampf((global_position.y - lim_d) / maxf(240.0, lim_d * 0.30), 0.2, 3.0)
		warns.append("КРИТИЧЕСКОЕ ДАВЛЕНИЕ (%.0f ATM)!" % Biomes.pressure_atm(global_position.y))
		w_col = Color(0.95, 0.20, 0.42)
		shake_amount = maxf(shake_amount, 3.5 * over)
		if _pressure_sfx_cd <= 0.0:
			_pressure_sfx_cd = 2.6
			Sfx.play("pressure_creak", 0.95, -6.0)
		_take_env_damage(max_hp * (0.055 + 0.08 * over) * dt, "Раздавлен давлением глубин (%d м)" % int(global_position.y * Biomes.DEPTH_TO_M))
	var climb_rate := (_last_y - global_position.y) / maxf(0.005, dt)
	_last_y = global_position.y
	if global_position.y > 2200.0 and climb_rate > 340.0 and max_air <= 0.0:
		_decompr_stress = minf(1.0, _decompr_stress + dt * 0.55)
		if _decompr_stress > 0.45:
			warns.append("БАРОТРАВМА! Всплывай медленнее!")
			_take_env_damage(max_hp * 0.035 * dt, "Баротравма при резком всплытии")
	else:
		_decompr_stress = maxf(0.0, _decompr_stress - dt * 0.4)

	# 5. Солёность
	var sal := Biomes.salinity(global_position.x)
	if not sp.salt and sal > 0.55:
		warns.append("ОСМОТИЧЕСКИЙ ШОК: СОЛЁНАЯ ВОДА!")
		w_col = Color(1.0, 0.58, 0.18)
		_take_env_damage(max_hp * 0.07 * (sal - 0.4) * dt, "Осмотический шок в солёной воде")
	elif not sp.fresh and sal < 0.45:
		warns.append("ОСМОТИЧЕСКИЙ ШОК: ПРЕСНАЯ ВОДА!")
		w_col = Color(0.32, 0.80, 1.0)
		_take_env_damage(max_hp * 0.07 * (0.6 - sal) * dt, "Осмотический шок в пресной воде")

	# 6. Холод Арктики
	if not sp.cold and Biomes.is_arctic_cold(global_position.x):
		var cold_k := 0.65 if adaptations.has("blubber") else 1.0
		cold_level = minf(1.0, cold_level + dt * 0.55 * cold_k)
		warns.append("ГИПОТЕРМИЯ! ЛЕДЯНАЯ ВОДА (%.1f°C)!" % Biomes.temperature(global_position.x, global_position.y))
		w_col = Color(0.55, 0.86, 1.0)
		_take_env_damage(max_hp * 0.07 * cold_k * dt, "Погиб от переохлаждения в Ледяном океане")
	else:
		cold_level = maxf(0.0, cold_level - dt * 0.8)

	if oil_timer > 0.0:
		warns.append("НЕФТЯНОЕ ПЯТНО! Ядовитая плёнка на поверхности!")
	if hooked_timer > 0.0:
		warns.append("НА КРЮЧКЕ РЫБАКА! Быстро жми [ПРОБЕЛ]!")
	if max_air > 0.0 and air < max_air * 0.24:
		warns.append("ГИПОКСИЯ! СРОЧНО ВСПЛЫВАЙ!")
	if hunger < 18.0:
		warns.append("ИСТОЩЕНИЕ! НАЙДИ ДОБЫЧУ!")

	env_warn = "  •  ".join(warns)
	env_warn_col = w_col

	# Реалистичное двойное сердцебиение при критическом состоянии!
	var critical: bool = hp < max_hp * 0.28 or bleed_timer > 0.0 or suffocate_level > 0.35
	if critical and _heart_sfx_cd <= 0.0:
		_heart_sfx_cd = 0.78 if hp < max_hp * 0.20 else 1.05
		Sfx.play("heartbeat", 1.0, -5.5)
	elif not warns.is_empty() and _warn_sfx_cd <= 0.0:
		_warn_sfx_cd = 1.6
		Sfx.play("warn", 0.92, -9.0)

func _take_damage(amount: float, cause: String, from_pos: Vector2, cause_bleed: bool = false) -> void:
	if not alive or invuln_timer > 0.0:
		return
	var dmg := amount
	if adaptations.has("blubber"):
		dmg *= 0.82
	if active_kind == "shell" and ability_active > 0.0:
		dmg *= 0.15
		cause_bleed = false
	hp -= dmg
	total_dmg_taken += dmg
	invuln_timer = 0.38
	damage_flash = 0.95
	stealth_toggle = false
	if cause_bleed:
		bleed_timer = maxf(bleed_timer, 4.5 if adaptations.has("blubber") else 6.5)
	shake_amount = clampf(6.0 + dmg / maxf(1.0, max_hp) * 16.0, 6.0, 22.0)
	var push := (global_position - from_pos).normalized()
	vel += push * clampf(165.0 + float(sp.speed) * 0.4, 120.0, 340.0)
	Sfx.play("hurt", clampf(1.2 - current_size() / 900.0, 0.5, 1.3), -2.0)
	if vfx != null:
		vfx.spawn_bite(global_position, Color(0.92, 0.10, 0.12, 0.92), clampf(current_size() / 45.0, 0.5, 1.9))
		vfx.spawn_text(global_position + Vector2(0, -current_size() * 0.5), "-%d HP%s" % [int(ceil(dmg)), " [КРОВЬ]" if cause_bleed else ""], Color(1.0, 0.26, 0.26), 16)
	if hp <= 0.0:
		_die(cause)

func _take_env_damage(amount: float, cause: String) -> void:
	if not alive:
		return
	hp -= amount
	total_dmg_taken += amount
	damage_flash = maxf(damage_flash, 0.35)
	if hp <= 0.0:
		_die(cause)

func _die(cause: String) -> void:
	if not alive:
		return
	alive = false
	hp = 0.0
	Sfx.play("hurt", 0.62, 0.0)
	if vfx != null:
		vfx.spawn_bite(global_position, Color(0.92, 0.12, 0.14, 0.95), clampf(current_size() / 30.0, 0.8, 2.8))
	died.emit(cause)

# ============================================================ 16 АКТИВНЫХ СПОСОБНОСТЕЙ (Q)

func trigger_ability() -> void:
	if not alive or ability_cd > 0.0:
		return
	var ab: String = sp.ability
	if ab == "":
		return
	var sz := current_size()
	if hooked_timer > 0.0:
		hooked_timer = 0.0
		if vfx != null:
			vfx.spawn_text(global_position + Vector2(0, -24), "ЛЕСКА ПОРВАНА!", Color(0.6, 1.0, 0.7), 16)
	match ab:
		"dash":
			active_kind = "dash"; ability_active = 0.55; ability_max_cd = 5.0; ability_cd = ability_max_cd
			Sfx.play("dash", clampf(1.2 - sz / 700.0, 0.55, 1.35), -2.0)
			if vfx != null:
				vfx.spawn_bubbles(global_position, 14, sz * 0.25, 1.2)
				vfx.spawn_text(global_position + Vector2(0, -sz * 0.5), "РЫВОК!", Color(0.7, 0.95, 1.0), 16)
		"ink":
			ability_max_cd = 8.0; ability_cd = ability_max_cd
			vel -= Vector2.from_angle(angle) * float(sp.speed) * 1.4
			Sfx.play("ink", 1.0, -2.5)
			if vfx != null: vfx.spawn_ink(global_position, maxf(95.0, sz * 1.45))
			if eco != null:
				for a in eco.query_radius(global_position, maxf(260.0, sz * 3.2)):
					a.blind_timer = 6.0; a.fear_timer = 3.2
		"camo":
			active_kind = "camo"; ability_active = 6.0; ability_max_cd = 11.0; ability_cd = ability_max_cd
			_ambush_ready = true
			Sfx.play("ink", 1.4, -5.0)
			if vfx != null:
				vfx.spawn_ring(global_position, sz * 0.3, sz * 1.8, Color(0.65, 0.92, 1.0, 0.7), 3.0, 0.6)
				vfx.spawn_text(global_position + Vector2(0, -sz * 0.5), "МАСКИРОВКА", Color(0.7, 0.95, 1.0), 15)
		"inflate":
			active_kind = "inflate"; ability_active = 4.5; ability_max_cd = 9.0; ability_cd = ability_max_cd
			Sfx.play("pop", 0.65, -1.5)
			if vfx != null:
				vfx.spawn_ring(global_position, sz * 0.4, sz * 2.0, Color(1.0, 0.88, 0.32, 0.85), 4.0, 0.5)
				vfx.spawn_text(global_position + Vector2(0, -sz * 0.7), "ШИПЫ!", Color(1.0, 0.88, 0.32), 16)
		"shock":
			ability_max_cd = 8.5; ability_cd = ability_max_cd
			var r := maxf(260.0, sz * 2.3)
			Sfx.play("shock", 1.0, -2.0)
			if vfx != null:
				vfx.spawn_ring(global_position, 20.0, r, Color(0.45, 0.92, 1.0, 0.95), 5.0, 0.5)
				for k in 6:
					var ang := TAU * float(k) / 6.0 + randf() * 0.5
					vfx.spawn_lightning(global_position, global_position + Vector2.from_angle(ang) * r * 0.85)
			if eco != null:
				for a in eco.query_radius(global_position, r):
					a.stun_timer = 2.8
					if vfx != null: vfx.spawn_lightning(global_position, a.pos)
					if eco.damage_agent(a, maxf(28.0, float(sp.bite) * 2.2), (a.pos - global_position).normalized(), false):
						eaten_count += 1; add_xp(maxf(12.0, a.size * 1.25))
		"power_bite":
			active_kind = "power_bite"; power_bite_ready = true; ability_active = 5.0; ability_max_cd = 8.0; ability_cd = ability_max_cd
			Sfx.play("roar", 1.35, -4.0)
			if vfx != null:
				vfx.spawn_ring(global_position, sz * 0.2, sz * 1.5, Color(1.0, 0.40, 0.22, 0.85), 3.5, 0.5)
				vfx.spawn_text(global_position + Vector2(0, -sz * 0.5), "ЗАХВАТ x3!", Color(1.0, 0.52, 0.24), 16)
		"shell":
			active_kind = "shell"; ability_active = 4.2; ability_max_cd = 9.0; ability_cd = ability_max_cd
			Sfx.play("bite", 0.7, -4.0)
			if vfx != null:
				vfx.spawn_ring(global_position, sz * 0.3, sz * 1.3, Color(0.75, 0.90, 0.58, 0.85), 4.0, 0.5)
				vfx.spawn_text(global_position + Vector2(0, -sz * 0.5), "ПАНЦИРЬ -85%", Color(0.75, 0.92, 0.62), 15)
		"sonar":
			sonar_timer = 7.5; ability_max_cd = 9.0; ability_cd = ability_max_cd
			Sfx.play("sonar", clampf(1.15 - sz / 1400.0, 0.6, 1.2), -2.5)
			if vfx != null:
				vfx.spawn_ring(global_position, sz * 0.3, 2200.0, Color(0.32, 0.94, 1.0, 0.9), 4.5, 1.45)
				vfx.spawn_ring(global_position, sz * 0.1, 1500.0, Color(0.55, 1.0, 1.0, 0.55), 2.5, 1.25)
		"lure":
			active_kind = "lure"; ability_active = 7.0; ability_max_cd = 10.0; ability_cd = ability_max_cd
			Sfx.play("sonar", 1.55, -5.0)
			if vfx != null:
				vfx.spawn_ring(mouth_world_pos(), 8.0, 340.0, Color(0.45, 1.0, 0.92, 0.9), 3.5, 0.9)
				vfx.spawn_text(mouth_world_pos() + Vector2(0, -24), "ПРИМАНКА", Color(0.45, 1.0, 0.92), 15)
		"fear":
			ability_max_cd = 10.0; ability_cd = ability_max_cd
			var r := maxf(520.0, sz * 2.3)
			Sfx.play("roar", clampf(1.05 - sz / 1400.0, 0.48, 1.1), -1.0)
			shake_amount = maxf(shake_amount, 8.0)
			if vfx != null: vfx.spawn_ring(global_position, sz * 0.3, r, Color(1.0, 0.55, 0.22, 0.9), 6.0, 0.85)
			if eco != null:
				for a in eco.query_radius(global_position, r):
					if a.size <= sz * 1.15:
						a.fear_timer = 5.5; a.stun_timer = 1.2
		"frenzy":
			active_kind = "frenzy"; ability_active = 5.5; ability_max_cd = 11.0; ability_cd = ability_max_cd
			Sfx.play("roar", 1.15, -2.0)
			if vfx != null:
				vfx.spawn_ring(global_position, sz * 0.2, sz * 2.0, Color(0.98, 0.18, 0.18, 0.95), 5.0, 0.7)
				vfx.spawn_text(global_position + Vector2(0, -sz * 0.5), "КРОВАВАЯ ЯРОСТЬ!", Color(1.0, 0.32, 0.28), 18)
		"krakenfear":
			ability_max_cd = 11.0; ability_cd = ability_max_cd
			var r := maxf(760.0, sz * 1.9)
			Sfx.play("roar", 0.52, 0.0); Sfx.play("ink", 0.65, -2.0)
			shake_amount = maxf(shake_amount, 12.0)
			if vfx != null:
				vfx.spawn_ink(global_position, 280.0)
				vfx.spawn_ring(global_position, sz * 0.3, r, Color(0.95, 0.18, 0.48, 0.95), 8.0, 1.0)
			if eco != null:
				for a in eco.query_radius(global_position, r):
					a.fear_timer = 6.0; a.blind_timer = 6.0; a.stun_timer = 1.6
					eco.damage_agent(a, 150.0, (a.pos - global_position).normalized(), true)
		"tail_slap":
			ability_max_cd = 7.5; ability_cd = ability_max_cd
			var r := maxf(240.0, sz * 1.9)
			Sfx.play("tail_slap", clampf(1.1 - sz / 1200.0, 0.6, 1.2), -2.0)
			shake_amount = maxf(shake_amount, 7.0)
			if vfx != null:
				vfx.spawn_ring(global_position, sz * 0.25, r, Color(0.68, 0.94, 1.0, 0.92), 6.0, 0.62)
				vfx.spawn_bubbles(global_position, 16, sz * 0.35, 1.1)
				vfx.spawn_text(global_position + Vector2(0, -sz * 0.55), "УДАР ХВОСТОМ!", Color(0.68, 0.95, 1.0), 17)
			if eco != null:
				for a in eco.query_radius(global_position, r):
					a.stun_timer = 2.6
					if eco.damage_agent(a, maxf(26.0, float(sp.bite) * 1.6), (a.pos - global_position).normalized(), true):
						eaten_count += 1; add_xp(maxf(12.0, a.size * 1.2))
		"sonic_punch":
			ability_max_cd = 6.5; ability_cd = ability_max_cd
			var hit_p := mouth_world_pos() + Vector2.from_angle(angle) * maxf(26.0, sz * 0.65)
			Sfx.play("sonic_punch", 1.0, -1.5)
			shake_amount = maxf(shake_amount, 9.0)
			if vfx != null:
				vfx.spawn_sonic_flash(hit_p)
				vfx.spawn_text(hit_p + Vector2(0, -28), "КАВИТАЦИОННЫЙ УДАР!", Color(0.45, 0.98, 1.0), 16)
			if eco != null:
				for a in eco.query_radius(hit_p, maxf(160.0, sz * 3.5)):
					a.stun_timer = 3.0
					if eco.damage_agent(a, maxf(48.0, float(sp.bite) * 3.2), (a.pos - global_position).normalized(), true):
						eaten_count += 1; add_xp(maxf(18.0, a.size * 1.4))
		"venom_cloud":
			ability_max_cd = 9.0; ability_cd = ability_max_cd
			var r := maxf(220.0, sz * 2.2)
			Sfx.play("venom", 1.0, -3.0)
			if vfx != null:
				vfx.spawn_venom(global_position, r * 0.6)
				vfx.spawn_text(global_position + Vector2(0, -sz * 0.55), "ОБЛАКО ЯДА!", Color(0.55, 0.96, 0.32), 16)
			if eco != null:
				for a in eco.query_radius(global_position, r):
					a.fear_timer = maxf(a.fear_timer, 4.0)
					eco.damage_agent(a, maxf(16.0, float(sp.bite) * 1.35), (a.pos - global_position).normalized(), false, true)
		"whale_song":
			ability_max_cd = 10.5; ability_cd = ability_max_cd
			sonar_timer = maxf(sonar_timer, 5.5)
			var r := maxf(1100.0, sz * 2.4)
			Sfx.play("whale_song", clampf(1.1 - sz / 1400.0, 0.52, 1.05), -1.0)
			if vfx != null:
				vfx.spawn_ring(global_position, sz * 0.3, r, Color(0.42, 0.84, 1.0, 0.78), 5.0, 1.7)
				vfx.spawn_ring(global_position, sz * 0.1, r * 0.65, Color(0.68, 0.92, 1.0, 0.52), 3.0, 1.3)
				vfx.spawn_text(global_position + Vector2(0, -sz * 0.45), "ПЕСНЬ ГЛУБИН", Color(0.55, 0.90, 1.0), 18)
			if eco != null:
				for a in eco.query_radius(global_position, r):
					if a.size <= 22.0:
						a.lure_timer = 5.5
						a.lure_target = mouth_world_pos()
					elif float(a.sp.aggr) > 0.35 and a.size < sz * 0.9:
						a.fear_timer = 5.0
