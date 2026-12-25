class_name Maritime
extends Node2D
## Судоходство, люди, рыбаки, дайверы, батискаф и морская активность на протяжении всего 120-км мира.

# ============================================================ ПУБЛИЧНЫЙ ИНТЕРФЕЙС
var vfx: VFX
var food: FoodSystem
var dynamic_lights: Array = [] # Array[Dictionary]: {pos: Vector2, r: float, s: float, col: Color}
var danger_zones: Array = []   # Array[Dictionary]: {pos: Vector2, r: float, kind: String}
var oil_slicks: Array = []     # Array[Dictionary]: {x: float, half_w: float}

# ============================================================ ВНУТРЕННИЕ СТРУКТУРЫ (СТРОГАЯ ТИПИЗАЦИЯ GODOT 4.8)

class Tanker:
	var name_str: String = ""
	var x: float = 0.0
	var min_x: float = 0.0
	var max_x: float = 0.0
	var length: float = 2600.0
	var draft: float = 165.0
	var speed: float = 28.0
	var dir: float = 1.0
	var phase: float = 0.0
	var prop_angle: float = 0.0
	var smoke_cd: float = 0.0
	var bubble_cd: float = 0.0
	var prop_hit_cd: float = 0.0
	var hull_col: Color = Color(0.14, 0.16, 0.19)
	var stripe_col: Color = Color(0.76, 0.24, 0.14)

class Trawler:
	var x: float = 0.0
	var min_x: float = 0.0
	var max_x: float = 0.0
	var length: float = 540.0
	var draft: float = 66.0
	var speed: float = 42.0
	var dir: float = 1.0
	var phase: float = 0.0
	var prop_angle: float = 0.0
	var hull_col: Color = Color(0.16, 0.30, 0.42)
	var net_depth: float = 240.0
	var net_trail: float = 520.0
	var rip_timer: float = 0.0
	var net_dmg_cd: float = 0.0
	var prop_hit_cd: float = 0.0
	var smoke_cd: float = 0.0
	var bubble_cd: float = 0.0
	var catch_count: int = 4
	var catch_phases: PackedFloat32Array = PackedFloat32Array()

class Icebreaker:
	var x: float = 100500.0
	var min_x: float = 98500.0
	var max_x: float = 104500.0
	var length: float = 780.0
	var draft: float = 86.0
	var speed: float = 30.0
	var dir: float = 1.0
	var phase: float = 0.0
	var prop_angle: float = 0.0
	var radar_angle: float = 0.0
	var smoke_cd: float = 0.0
	var bubble_cd: float = 0.0
	var ice_fx_cd: float = 0.0
	var prop_hit_cd: float = 0.0

class AnglerSpot:
	var x: float = 0.0
	var home_x: float = 0.0
	var patrol_half: float = 280.0
	var is_pier: bool = false
	var style: String = "wood" # "pier", "wood", "swamp", "motor", "tropical"
	var dir: float = 1.0
	var speed: float = 14.0
	var phase: float = 0.0
	var hook_depth: float = 150.0
	var hook_pos: Vector2 = Vector2.ZERO
	var rod_tip: Vector2 = Vector2.ZERO
	var bobber_pos: Vector2 = Vector2.ZERO
	var hooked_player: bool = false
	var hook_time: float = 0.0
	var hook_cd: float = 0.0
	var startle_timer: float = 0.0
	var rock_impulse: float = 0.0
	var boat_col: Color = Color(0.46, 0.28, 0.16)
	var shirt_col: Color = Color(0.75, 0.28, 0.22)
	var hat_col: Color = Color(0.84, 0.72, 0.44)

class BeachPerson:
	var x: float = 0.0
	var min_x: float = 0.0
	var max_x: float = 0.0
	var dir: float = 1.0
	var speed: float = 0.0
	var pose: int = 0 # 0 = лежит на полотенце, 1 = сидит/загорает, 2 = прогуливается по песку
	var phase: float = 0.0
	var skin_col: Color = Color(0.88, 0.68, 0.54)
	var suit_col: Color = Color(0.88, 0.24, 0.28)
	var towel_col: Color = Color(0.22, 0.68, 0.84)
	var has_surfboard: bool = false
	var board_col: Color = Color(0.96, 0.80, 0.22)
	var board_offset: float = 24.0

class Swimmer:
	var pos: Vector2 = Vector2.ZERO
	var home_shore_x: float = 0.0
	var water_min_x: float = 0.0
	var water_max_x: float = 0.0
	var dir: float = 1.0
	var speed: float = 34.0
	var hp: float = 55.0
	var max_hp: float = 55.0
	var alive: bool = true
	var respawn_timer: float = 0.0
	var panic_timer: float = 0.0
	var flash_timer: float = 0.0
	var splash_cd: float = 0.0
	var phase: float = 0.0
	var has_ring: bool = false
	var ring_col: Color = Color(0.98, 0.36, 0.42)
	var skin_col: Color = Color(0.88, 0.68, 0.54)
	var suit_col: Color = Color(0.18, 0.58, 0.88)

class Diver:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var home_x: float = 0.0
	var min_x: float = 0.0
	var max_x: float = 0.0
	var min_y: float = 80.0
	var max_y: float = 320.0
	var armed: bool = false
	var facing: float = 1.0
	var aim_angle: float = 0.0
	var hp: float = 100.0
	var max_hp: float = 100.0
	var alive: bool = true
	var respawn_timer: float = 0.0
	var phase: float = 0.0
	var wander_timer: float = 0.0
	var wander_target: Vector2 = Vector2.ZERO
	var bubble_cd: float = 0.0
	var fire_cd: float = 0.0
	var aim_telegraph: float = 0.0
	var photo_cd: float = 0.0
	var photo_flash: float = 0.0
	var flash_timer: float = 0.0
	var alerted: bool = false
	var suit_accent: Color = Color(0.18, 0.72, 0.88)

class Harpoon:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var origin: Vector2 = Vector2.ZERO
	var life: float = 2.0
	var dmg: float = 28.0
	var bubble_cd: float = 0.0

class ResearchComplex:
	var ship_x: float = 79400.0
	var ship_length: float = 620.0
	var ship_draft: float = 58.0
	var ship_phase: float = 0.0
	var sub_pos: Vector2 = Vector2(79400.0, 4200.0)
	var sub_dir_y: float = 1.0 # +1 погружается, -1 поднимается
	var sub_facing: float = 1.0
	var sub_pause: float = 0.0
	var sub_light_angle: float = 0.18
	var sub_bubble_cd: float = 0.0
	var sub_phase: float = 0.0

class Seagull:
	var pos: Vector2 = Vector2.ZERO
	var home_x: float = 0.0
	var patrol_r: float = 550.0
	var base_y: float = -160.0
	var speed: float = 75.0
	var dir: float = 1.0
	var phase: float = 0.0
	var glide_timer: float = 0.0
	var gliding: bool = false
	var scale_s: float = 1.0
	var follow_trawler: int = -1
	var alive: bool = true
	var respawn_timer: float = 0.0

class SmokePuff:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var r0: float = 12.0
	var r1: float = 48.0
	var col: Color = Color(0.12, 0.12, 0.14, 0.55)
	var age: float = 0.0
	var life: float = 3.2

class SlickObj:
	var x: float = 0.0
	var min_x: float = 0.0
	var max_x: float = 0.0
	var half_w: float = 340.0
	var drift: float = 12.0
	var phase: float = 0.0
	var tanker_idx: int = 0

# ============================================================ СОСТОЯНИЕ СИСТЕМЫ

var _rng := RandomNumberGenerator.new()
var _time: float = 0.0
var _cam_pos: Vector2 = Vector2(2400.0, 220.0)
var _view_half: Vector2 = Vector2(960.0, 540.0)
var _font: Font
var _maritime_bite_cd: float = 0.0
var _oil_fx_cd: float = 0.0
var _initialized: bool = false

var _tankers: Array[Tanker] = []
var _trawlers: Array[Trawler] = []
var _icebreaker: Icebreaker = null
var _anglers: Array[AnglerSpot] = []
var _beach_people: Array[BeachPerson] = []
var _swimmers: Array[Swimmer] = []
var _divers: Array[Diver] = []
var _harpoons: Array[Harpoon] = []
var _research: ResearchComplex = null
var _seagulls: Array[Seagull] = []
var _smoke: Array[SmokePuff] = []
var _slicks: Array[SlickObj] = []

func _ready() -> void:
	z_index = 1
	_font = ThemeDB.fallback_font

# ============================================================ ИНИЦИАЛИЗАЦИЯ МИРА

func setup(seed_: int) -> void:
	_rng.seed = seed_ + 8811
	_time = 0.0
	_maritime_bite_cd = 0.0
	_oil_fx_cd = 0.0

	_tankers.clear()
	_trawlers.clear()
	_anglers.clear()
	_beach_people.clear()
	_swimmers.clear()
	_divers.clear()
	_harpoons.clear()
	_seagulls.clear()
	_smoke.clear()
	_slicks.clear()
	dynamic_lights.clear()
	danger_zones.clear()
	oil_slicks.clear()

	_setup_tankers_and_slicks()
	_setup_trawlers()
	_setup_icebreaker()
	_setup_anglers()
	_setup_beaches_and_swimmers()
	_setup_divers()
	_setup_research_and_bathyscaphe()
	_setup_seagulls()

	_initialized = true
	queue_redraw()

func _safe_floor(x: float) -> float:
	if World.n <= 0:
		return 400.0
	return World.floor_at(x)

func _safe_has_ice(x: float) -> bool:
	if World.n <= 0:
		return false
	return World.has_ice(x)

func _setup_tankers_and_slicks() -> void:
	var specs: Array = [
		["PACIFIC TITAN", 64800.0, 73000.0, 2600.0, 162.0, 28.0, 1.0, Color(0.13, 0.15, 0.18), Color(0.76, 0.24, 0.14)],
		["OCEAN LEVIATHAN", 85500.0, 90000.0, 2900.0, 178.0, 24.0, -1.0, Color(0.11, 0.14, 0.19), Color(0.84, 0.44, 0.12)],
		["BOREALIS STAR", 93000.0, 97500.0, 2460.0, 154.0, 31.0, 1.0, Color(0.15, 0.17, 0.20), Color(0.18, 0.50, 0.68)]
	]
	for idx: int in range(specs.size()):
		var sp: Array = specs[idx]
		var t := Tanker.new()
		t.name_str = String(sp[0])
		t.length = float(sp[3])
		t.draft = float(sp[4])
		var half_l: float = t.length * 0.5
		var raw_min: float = float(sp[1])
		var raw_max: float = float(sp[2])
		var span: float = raw_max - raw_min
		if span > t.length + 300.0:
			t.min_x = raw_min + half_l
			t.max_x = raw_max - half_l
		else:
			t.min_x = raw_min + half_l * 0.48
			t.max_x = raw_max - half_l * 0.48
		t.x = lerpf(t.min_x, t.max_x, 0.35 + float(idx) * 0.15)
		t.speed = float(sp[5])
		t.dir = float(sp[6])
		t.phase = _rng.randf() * TAU
		t.hull_col = sp[7]
		t.stripe_col = sp[8]
		_tankers.append(t)

		# Нефтяные пятна на маршруте каждого танкера (2 пятна на танкер)
		for k: int in range(2):
			var sl := SlickObj.new()
			sl.tanker_idx = idx
			sl.min_x = raw_min + 220.0
			sl.max_x = raw_max - 220.0
			sl.x = lerpf(sl.min_x, sl.max_x, 0.25 + float(k) * 0.52)
			sl.half_w = _rng.randf_range(260.0, 440.0)
			sl.drift = _rng.randf_range(8.0, 15.0) * (1.0 if k == 0 else -1.0)
			sl.phase = _rng.randf() * TAU
			_slicks.append(sl)
			oil_slicks.append({"x": sl.x, "half_w": sl.half_w})

func _setup_trawlers() -> void:
	var specs: Array = [
		[32500.0, 35800.0, 495.0, 62.0, 38.0, 1.0, 210.0, Color(0.18, 0.34, 0.46)],
		[53000.0, 56800.0, 560.0, 68.0, 44.0, -1.0, 285.0, Color(0.46, 0.22, 0.18)],
		[60200.0, 65500.0, 610.0, 72.0, 46.0, 1.0, 325.0, Color(0.16, 0.36, 0.30)],
		[86000.0, 90200.0, 540.0, 66.0, 42.0, -1.0, 295.0, Color(0.22, 0.28, 0.42)]
	]
	for idx: int in range(specs.size()):
		var sp: Array = specs[idx]
		var tr := Trawler.new()
		tr.min_x = float(sp[0])
		tr.max_x = float(sp[1])
		tr.length = float(sp[2])
		tr.draft = float(sp[3])
		tr.speed = float(sp[4])
		tr.dir = float(sp[5])
		tr.net_depth = float(sp[6])
		tr.net_trail = tr.length * 1.05
		tr.hull_col = sp[7]
		tr.x = lerpf(tr.min_x + 320.0, tr.max_x - 320.0, 0.25 + float(idx) * 0.2)
		tr.phase = _rng.randf() * TAU
		tr.catch_count = _rng.randi_range(4, 7)
		var ph := PackedFloat32Array()
		for c_i: int in range(12):
			ph.append(_rng.randf() * TAU)
		tr.catch_phases = ph
		_trawlers.append(tr)

func _setup_icebreaker() -> void:
	_icebreaker = Icebreaker.new()
	_icebreaker.min_x = 98500.0
	_icebreaker.max_x = 104500.0
	_icebreaker.x = 100200.0
	_icebreaker.length = 780.0
	_icebreaker.draft = 86.0
	_icebreaker.speed = 30.0
	_icebreaker.dir = 1.0
	_icebreaker.phase = _rng.randf() * TAU

func _setup_anglers() -> void:
	# 7 лодок и рыбаков с причалов: Пресное озеро (1150, 6200), Болото (21000, 23800), Эстуарий (33000), Лагуна (39000), Атолл (90500)
	var specs: Array = [
		[1150.0, true, "pier", 1.0, 110.0, Color(0.36, 0.24, 0.14), Color(0.76, 0.30, 0.22), Color(0.84, 0.72, 0.42)],
		[6200.0, false, "wood", 1.0, 175.0, Color(0.46, 0.28, 0.16), Color(0.24, 0.52, 0.34), Color(0.76, 0.64, 0.38)],
		[21000.0, false, "swamp", -1.0, 145.0, Color(0.30, 0.24, 0.16), Color(0.54, 0.44, 0.24), Color(0.42, 0.36, 0.24)],
		[23800.0, true, "pier", 1.0, 130.0, Color(0.30, 0.22, 0.14), Color(0.38, 0.48, 0.28), Color(0.68, 0.56, 0.32)],
		[33000.0, false, "motor", 1.0, 210.0, Color(0.84, 0.88, 0.92), Color(0.20, 0.46, 0.76), Color(0.92, 0.78, 0.24)],
		[39000.0, false, "tropical", -1.0, 185.0, Color(0.18, 0.66, 0.70), Color(0.92, 0.42, 0.24), Color(0.92, 0.84, 0.52)],
		[90500.0, false, "motor", -1.0, 235.0, Color(0.86, 0.90, 0.94), Color(0.82, 0.24, 0.26), Color(0.24, 0.42, 0.66)]
	]
	for sp_v in specs:
		var sp: Array = sp_v
		var a := AnglerSpot.new()
		a.home_x = float(sp[0])
		a.x = a.home_x
		a.is_pier = bool(sp[1])
		a.style = String(sp[2])
		a.dir = float(sp[3])
		a.hook_depth = float(sp[4])
		a.boat_col = sp[5]
		a.shirt_col = sp[6]
		a.hat_col = sp[7]
		a.patrol_half = 0.0 if a.is_pier else _rng.randf_range(240.0, 380.0)
		a.speed = 0.0 if a.is_pier else _rng.randf_range(11.0, 18.0)
		a.phase = _rng.randf() * TAU
		_update_angler_geometry(a)
		_anglers.append(a)

func _setup_beaches_and_swimmers() -> void:
	var skin_pal: Array = [
		Color(0.94, 0.76, 0.62), Color(0.88, 0.67, 0.52),
		Color(0.76, 0.54, 0.39), Color(0.56, 0.38, 0.26), Color(0.96, 0.80, 0.68)]
	var suit_pal: Array = [
		Color(0.92, 0.24, 0.28), Color(0.16, 0.58, 0.88), Color(0.96, 0.72, 0.14),
		Color(0.22, 0.76, 0.48), Color(0.84, 0.30, 0.76), Color(0.96, 0.46, 0.18)]
	var towel_pal: Array = [
		Color(0.22, 0.68, 0.86), Color(0.94, 0.42, 0.34), Color(0.96, 0.80, 0.22),
		Color(0.32, 0.78, 0.52), Color(0.78, 0.38, 0.84)]

	# Зоны пляжей: [x0, x1, count_people]
	var beach_zones: Array = [
		[180.0, 740.0, 5],       # Песчаный берег пресного озера
		[40950.0, 42150.0, 6],   # Западный пляж Солнечного острова
		[43450.0, 44620.0, 6],   # Восточный пляж Солнечного острова
		[90820.0, 92180.0, 5]    # Тихоокеанский атолл
	]
	for bz_v in beach_zones:
		var bz: Array = bz_v
		var x0: float = float(bz[0])
		var x1: float = float(bz[1])
		var cnt: int = int(bz[2])
		var dry_xs: PackedFloat32Array = PackedFloat32Array()
		var sx: float = x0
		while sx <= x1:
			var fy: float = _safe_floor(sx)
			if fy < -5.0 and fy > -120.0:
				dry_xs.append(sx)
			sx += 28.0
		if dry_xs.is_empty():
			continue
		var dry_min: float = dry_xs[0]
		var dry_max: float = dry_xs[dry_xs.size() - 1]
		for i: int in range(cnt):
			var u: float = (float(i) + _rng.randf_range(0.18, 0.82)) / float(cnt)
			var idx: int = clampi(int(u * float(dry_xs.size() - 1)), 0, dry_xs.size() - 1)
			var bp := BeachPerson.new()
			bp.x = dry_xs[idx]
			bp.min_x = maxf(dry_min + 12.0, bp.x - 130.0)
			bp.max_x = minf(dry_max - 12.0, bp.x + 130.0)
			bp.pose = i % 3
			bp.dir = 1.0 if _rng.randf() < 0.5 else -1.0
			bp.speed = _rng.randf_range(16.0, 26.0) if bp.pose == 2 else 0.0
			bp.phase = _rng.randf() * TAU
			bp.skin_col = skin_pal[_rng.randi() % skin_pal.size()]
			bp.suit_col = suit_pal[_rng.randi() % suit_pal.size()]
			bp.towel_col = towel_pal[_rng.randi() % towel_pal.size()]
			bp.has_surfboard = (x0 > 35000.0) and (_rng.randf() < 0.42)
			bp.board_col = suit_pal[_rng.randi() % suit_pal.size()]
			bp.board_offset = _rng.randf_range(22.0, 34.0) * (1.0 if i % 2 == 0 else -1.0)
			_beach_people.append(bp)

	# Пловцы в воде у пляжей: [water_min, water_max, shore_x, count]
	var swim_zones: Array = [
		[1310.0, 1950.0, 920.0, 3],      # Пресное озеро за причалом
		[39800.0, 40820.0, 40960.0, 4],  # Западная сторона Солнечного пляжа
		[44980.0, 45950.0, 44680.0, 4],  # Восточная сторона Солнечного пляжа
		[90150.0, 90760.0, 90840.0, 2],  # Атолл запад
		[92220.0, 92860.0, 92140.0, 2]   # Атолл восток
	]
	for sz_v in swim_zones:
		var sz: Array = sz_v
		var w0: float = float(sz[0])
		var w1: float = float(sz[1])
		var shore: float = float(sz[2])
		var cnt: int = int(sz[3])
		for i: int in range(cnt):
			var sw := Swimmer.new()
			sw.water_min_x = w0
			sw.water_max_x = w1
			sw.home_shore_x = shore
			var px: float = lerpf(w0 + 40.0, w1 - 40.0, (float(i) + 0.5) / float(cnt))
			sw.pos = Vector2(px, _rng.randf_range(8.0, 20.0))
			sw.dir = 1.0 if _rng.randf() < 0.5 else -1.0
			sw.speed = _rng.randf_range(28.0, 40.0)
			sw.hp = 55.0
			sw.max_hp = 55.0
			sw.phase = _rng.randf() * TAU
			sw.has_ring = _rng.randf() < 0.35
			sw.ring_col = suit_pal[_rng.randi() % suit_pal.size()]
			sw.skin_col = skin_pal[_rng.randi() % skin_pal.size()]
			sw.suit_col = suit_pal[_rng.randi() % suit_pal.size()]
			_swimmers.append(sw)

func _setup_divers() -> void:
	# 8 дайверов: 4 Коралловый риф, 2 Лес ламинарии, 1 Затонувший корабль (66200), 1 Атолл (91500)
	var specs: Array = [
		[38300.0, 37500.0, 39600.0, 90.0, 250.0, false, Color(0.18, 0.78, 0.92)],
		[40150.0, 39300.0, 40650.0, 95.0, 230.0, true, Color(0.95, 0.42, 0.16)],
		[46200.0, 45200.0, 47600.0, 110.0, 310.0, false, Color(0.24, 0.84, 0.68)],
		[48600.0, 47700.0, 49600.0, 140.0, 390.0, true, Color(0.94, 0.30, 0.24)],
		[55400.0, 54500.0, 56700.0, 150.0, 460.0, false, Color(0.32, 0.76, 0.92)],
		[60500.0, 59700.0, 61600.0, 160.0, 480.0, true, Color(0.96, 0.56, 0.14)],
		[66200.0, 65650.0, 66750.0, 420.0, 1450.0, true, Color(0.98, 0.26, 0.26)], # Затонувший сухогруз!
		[90150.0, 89200.0, 90550.0, 120.0, 360.0, true, Color(0.92, 0.68, 0.16)]
	]
	for sp_v in specs:
		var sp: Array = sp_v
		var d := Diver.new()
		d.home_x = float(sp[0])
		d.min_x = float(sp[1])
		d.max_x = float(sp[2])
		d.min_y = float(sp[3])
		d.max_y = float(sp[4])
		d.armed = bool(sp[5])
		d.suit_accent = sp[6]
		var fy: float = _safe_floor(d.home_x)
		var spawn_y: float = clampf(lerpf(d.min_y, d.max_y, 0.5), 75.0, maxf(95.0, fy - 75.0))
		if absf(d.home_x - 66200.0) < 100.0 and fy > 300.0:
			# Держимся прямо рядом с затонувшим кораблём на дне шельфа!
			spawn_y = maxf(180.0, fy - 150.0)
			d.min_y = maxf(120.0, fy - 340.0)
			d.max_y = maxf(180.0, fy - 70.0)
		d.pos = Vector2(d.home_x, spawn_y)
		d.wander_target = d.pos + Vector2(_rng.randf_range(-240.0, 240.0), _rng.randf_range(-60.0, 60.0))
		d.max_hp = 120.0 if d.armed else 85.0
		d.hp = d.max_hp
		d.facing = 1.0 if _rng.randf() < 0.5 else -1.0
		d.aim_angle = 0.0 if d.facing > 0.0 else PI
		d.phase = _rng.randf() * TAU
		_divers.append(d)

func _setup_research_and_bathyscaphe() -> void:
	_research = ResearchComplex.new()
	_research.ship_x = 79400.0
	_research.ship_length = 620.0
	_research.ship_draft = 58.0
	_research.ship_phase = _rng.randf() * TAU
	_research.sub_pos = Vector2(79400.0, 3800.0)
	_research.sub_dir_y = 1.0
	_research.sub_facing = 1.0
	_research.sub_phase = _rng.randf() * TAU

func _setup_seagulls() -> void:
	# 24 чайки: 4 озеро, 6 Солнечный пляж, 4 Остров Маяка, 4 Атолл, 6 над рыболовными траулерами
	var homes: Array = [
		[750.0, 620.0, -135.0, 4],
		[42800.0, 2100.0, -185.0, 6],
		[58400.0, 1400.0, -210.0, 4],
		[91500.0, 1050.0, -165.0, 4]
	]
	for h_v in homes:
		var h: Array = h_v
		var hx: float = float(h[0])
		var hr: float = float(h[1])
		var hy: float = float(h[2])
		var cnt: int = int(h[3])
		for _i: int in range(cnt):
			var g := Seagull.new()
			g.home_x = hx
			g.patrol_r = hr
			g.base_y = hy + _rng.randf_range(-75.0, 65.0)
			g.pos = Vector2(hx + _rng.randf_range(-hr, hr), g.base_y)
			g.speed = _rng.randf_range(62.0, 96.0)
			g.dir = 1.0 if _rng.randf() < 0.5 else -1.0
			g.phase = _rng.randf() * TAU
			g.scale_s = _rng.randf_range(0.85, 1.22)
			g.follow_trawler = -1
			_seagulls.append(g)

	# 6 чаек кружат над рыболовными траулерами
	for k: int in range(6):
		var ti: int = k % maxi(1, _trawlers.size())
		var tx: float = _trawlers[ti].x if ti < _trawlers.size() else 55000.0
		var g := Seagull.new()
		g.home_x = tx
		g.patrol_r = 420.0
		g.base_y = _rng.randf_range(-210.0, -95.0)
		g.pos = Vector2(tx + _rng.randf_range(-320.0, 320.0), g.base_y)
		g.speed = _rng.randf_range(72.0, 105.0)
		g.dir = 1.0 if _rng.randf() < 0.5 else -1.0
		g.phase = _rng.randf() * TAU
		g.scale_s = _rng.randf_range(0.88, 1.18)
		g.follow_trawler = ti
		_seagulls.append(g)

# ============================================================ КАРТА МИРА

func get_map_vessels() -> Array:
	var out: Array = []
	for t: Tanker in _tankers:
		out.append({"x": t.x, "y": 0.0, "kind": "tanker"})
	for tr: Trawler in _trawlers:
		out.append({"x": tr.x, "y": 0.0, "kind": "trawler"})
	if _icebreaker != null:
		out.append({"x": _icebreaker.x, "y": 0.0, "kind": "icebreaker"})
	if _research != null:
		out.append({"x": _research.ship_x, "y": 0.0, "kind": "research"})
		out.append({"x": _research.sub_pos.x, "y": _research.sub_pos.y, "kind": "bathyscaphe"})
	return out

# ============================================================ ОБНОВЛЕНИЕ (TICK)

func tick(dt: float, cam_pos: Vector2, view_half: Vector2, player: Node, eco: Node) -> void:
	if not _initialized:
		setup(4207)
	_time += dt
	_cam_pos = cam_pos
	_view_half = view_half
	_maritime_bite_cd = maxf(0.0, _maritime_bite_cd - dt)
	_oil_fx_cd = maxf(0.0, _oil_fx_cd - dt)

	dynamic_lights.clear()
	danger_zones.clear()

	# Безопасно считываем состояние игрока
	var has_player: bool = false
	var p_pos: Vector2 = Vector2(-99999.0, -99999.0)
	var p_mouth: Vector2 = p_pos
	var p_size: float = 16.0
	var p_diet: String = "omni"
	var p_bite: float = 10.0
	var p_max_hp: float = 100.0
	var p_is_hooked: bool = false
	var p_is_predator: bool = false

	if player != null and is_instance_valid(player):
		var alive_v: Variant = player.get("alive")
		if alive_v is bool and bool(alive_v):
			has_player = true
			if player is Node2D:
				p_pos = (player as Node2D).global_position
			if player.has_method("mouth_world_pos"):
				var mv: Variant = player.call("mouth_world_pos")
				if mv is Vector2:
					p_mouth = mv
			else:
				p_mouth = p_pos
			if player.has_method("current_size"):
				p_size = float(player.call("current_size"))
			var sp_v: Variant = player.get("sp")
			if sp_v is Dictionary:
				var sp_d: Dictionary = sp_v
				p_diet = String(sp_d.get("diet", "omni"))
				p_bite = float(sp_d.get("bite", 10.0))
			var mh_v: Variant = player.get("max_hp")
			if mh_v is float or mh_v is int:
				p_max_hp = maxf(10.0, float(mh_v))
			var hk_v: Variant = player.get("is_hooked")
			var hk2_v: Variant = player.get("hooked")
			var hk3_v: Variant = player.get("hooked_timer")
			p_is_hooked = (hk_v is bool and bool(hk_v)) or (hk2_v is bool and bool(hk2_v)) or (hk3_v is float and float(hk3_v) > 0.0)
			p_is_predator = (p_diet == "carn" or p_diet == "omni")

	_tick_tankers(dt, cam_pos, view_half, has_player, player, p_pos, p_size, p_max_hp)
	# Не даём рыбам и акулам проплывать сквозь сплошной стальной корпус танкера под водой
	if eco != null and eco.get("agents") is Array:
		var agents_arr: Array = eco.get("agents")
		for t: Tanker in _tankers:
			var hl: float = t.length * 0.5 - 65.0
			var keel: float = t.draft + sin(t.phase * 0.72) * 5.0 + 18.0
			if absf(t.x - cam_pos.x) > view_half.x + hl + 600.0:
				continue
			for a in agents_arr:
				var ap: Vector2 = a.pos
				if absf(ap.x - t.x) < hl and ap.y < keel + float(a.size) * 0.22:
					a.pos.y = keel + float(a.size) * 0.22
					if a.vel.y < 0.0:
						a.vel.y = absf(a.vel.y) * 0.4 + 25.0
					if is_instance_valid(a.node):
						a.node.position = a.pos
	_tick_slicks(dt, has_player, player, p_pos)
	_tick_trawlers(dt, cam_pos, view_half, has_player, player, p_pos, p_size, p_max_hp, eco)
	_tick_icebreaker(dt, cam_pos, view_half, has_player, player, p_pos, p_size, p_max_hp)
	_tick_anglers(dt, cam_pos, view_half, has_player, player, p_pos, p_mouth, p_size, p_is_hooked)
	_tick_beaches_and_swimmers(dt, cam_pos, view_half, has_player, player, p_pos, p_mouth, p_size, p_bite, p_is_predator)
	_tick_divers_and_harpoons(dt, cam_pos, view_half, has_player, player, p_pos, p_mouth, p_size, p_bite, p_max_hp, p_is_predator)
	_tick_research_and_bathyscaphe(dt, cam_pos, view_half, has_player, player, p_pos, p_size)
	_tick_seagulls(dt, has_player, player, p_pos, p_mouth, p_size, p_is_predator)
	_tick_smoke(dt)

	queue_redraw()

# ------------------------------------------------------------ 1. ТАНКЕРЫ И НЕФТЬ

func _tick_tankers(dt: float, cam_pos: Vector2, view_half: Vector2, has_player: bool, player: Node, p_pos: Vector2, p_size: float, p_max_hp: float) -> void:
	var cull_x: float = view_half.x + 3600.0
	for t: Tanker in _tankers:
		t.phase += dt
		t.x += t.dir * t.speed * dt
		if t.x >= t.max_x:
			t.x = t.max_x
			t.dir = -1.0
		elif t.x <= t.min_x:
			t.x = t.min_x
			t.dir = 1.0

		t.prop_angle += dt * 11.5
		t.prop_hit_cd = maxf(0.0, t.prop_hit_cd - dt)
		var heave: float = sin(t.phase * 0.72) * 5.0
		var half_l: float = t.length * 0.5
		var stern_x: float = t.x - t.dir * (half_l - 88.0)
		var prop_pos := Vector2(stern_x, t.draft * 0.72 + heave)

		var near_cam: bool = absf(t.x - cam_pos.x) < cull_x
		if near_cam:
			danger_zones.append({"pos": prop_pos, "r": 250.0, "kind": "propeller"})

			# Огни мостика и мачты
			var bridge_light := Vector2(t.x - t.dir * (half_l * 0.62), -245.0 + heave)
			var bow_light := Vector2(t.x + t.dir * (half_l * 0.86), -110.0 + heave)
			if absf(bridge_light.x - cam_pos.x) < view_half.x + 1500.0 and absf(bridge_light.y - cam_pos.y) < view_half.y + 1200.0:
				dynamic_lights.append({"pos": bridge_light, "r": 360.0, "s": 0.85, "col": Color(1.0, 0.86, 0.52)})
			if absf(bow_light.x - cam_pos.x) < view_half.x + 1500.0 and absf(bow_light.y - cam_pos.y) < view_half.y + 1200.0:
				dynamic_lights.append({"pos": bow_light, "r": 260.0, "s": 0.72, "col": Color(0.95, 0.96, 1.0)})

			# Дым из трубы
			t.smoke_cd -= dt
			if t.smoke_cd <= 0.0 and absf(stern_x - cam_pos.x) < view_half.x + 2200.0 and cam_pos.y < view_half.y + 700.0:
				t.smoke_cd = 0.24
				var stack_top := Vector2(t.x - t.dir * (half_l * 0.73), -342.0 + heave)
				_spawn_smoke(stack_top, Vector2(-t.dir * 34.0 + _rng.randf_range(-10.0, 10.0), -58.0), 18.0, 74.0, Color(0.11, 0.11, 0.13, 0.52), 4.2)

			# Кавитационные пузырьки от гребного винта
			t.bubble_cd -= dt
			if t.bubble_cd <= 0.0 and vfx != null and absf(prop_pos.x - cam_pos.x) < view_half.x + 700.0 and absf(prop_pos.y - cam_pos.y) < view_half.y + 600.0:
				t.bubble_cd = 0.07
				vfx.spawn_bubbles(prop_pos + Vector2(-t.dir * 26.0, _rng.randf_range(-24.0, 24.0)), 3, 28.0, 1.45)

		# Взаимодействие с игроком: затягивание и удар винтом + мягкое огибание огромного корпуса
		if has_player and absf(p_pos.x - t.x) < half_l + 380.0 and p_pos.y < t.draft + 280.0:
			var dist_prop: float = p_pos.distance_to(prop_pos)
			if dist_prop < 260.0:
				# Мощное всасывание в струю винта!
				var pull_k: float = clampf(1.0 - dist_prop / 260.0, 0.0, 1.0)
				var pull_dir: Vector2 = (prop_pos - p_pos).normalized()
				var pull_str: float = (210.0 * pull_k) / maxf(0.55, p_size / 85.0)
				var cur_v: Variant = player.get("vel")
				if cur_v is Vector2:
					player.set("vel", (cur_v as Vector2) + pull_dir * pull_str * dt)
				# Урон от вращающихся лопастей!
				var blade_r: float = 54.0 + minf(p_size * 0.25, 48.0)
				if dist_prop < blade_r and t.prop_hit_cd <= 0.0:
					t.prop_hit_cd = 0.65
					var dmg: float = clampf(maxf(22.0, p_max_hp * 0.22), 22.0, 110.0)
					if player.has_method("take_external_hit"):
						player.call("take_external_hit", dmg, "Гребной винт танкера", prop_pos, true)
					if vfx != null:
						vfx.spawn_bubbles(prop_pos, 10, 32.0, 1.5)
						vfx.spawn_bite(p_pos, Color(0.98, 0.22, 0.22, 0.9), 1.4)
					_play_sfx("hurt", 0.72, -1.5)

			# Мягкое выталкивание из сплошного стального корпуса под водой
			var hull_left: float = t.x - half_l + 95.0
			var hull_right: float = t.x + half_l - 95.0
			var keel_y: float = t.draft + heave
			if p_pos.x > hull_left and p_pos.x < hull_right and p_pos.y > -20.0 and p_pos.y < keel_y + p_size * 0.16:
				if player is Node2D:
					var n2d := player as Node2D
					n2d.global_position.y = lerpf(n2d.global_position.y, keel_y + p_size * 0.18 + 6.0, minf(1.0, dt * 8.0))
				var pv: Variant = player.get("vel")
				if pv is Vector2:
					var nv: Vector2 = pv
					if nv.y < 0.0:
						nv.y = absf(nv.y) * 0.25 + 24.0
					player.set("vel", nv)

func _tick_slicks(dt: float, has_player: bool, player: Node, p_pos: Vector2) -> void:
	oil_slicks.clear()
	for sl: SlickObj in _slicks:
		sl.phase += dt
		sl.x += sl.drift * dt
		if sl.x < sl.min_x:
			sl.x = sl.min_x
			sl.drift = absf(sl.drift)
		elif sl.x > sl.max_x:
			sl.x = sl.max_x
			sl.drift = -absf(sl.drift)
		oil_slicks.append({"x": sl.x, "half_w": sl.half_w})

		if has_player and p_pos.y > -12.0 and p_pos.y < 42.0 and absf(p_pos.x - sl.x) < sl.half_w:
			if player.has_method("apply_oil_hazard"):
				player.call("apply_oil_hazard", dt)
			if _oil_fx_cd <= 0.0 and vfx != null:
				_oil_fx_cd = 0.28
				vfx.spawn_bite(Vector2(p_pos.x, maxf(4.0, p_pos.y)), Color(0.08, 0.06, 0.12, 0.85), 0.55)

# ------------------------------------------------------------ 2. РЫБОЛОВНЫЕ ТРАУЛЕРЫ И СЕТИ

func _trawler_net_points(tr: Trawler) -> Dictionary:
	var heave: float = sin(tr.phase * 1.15) * 4.5
	var stern_x: float = tr.x - tr.dir * (tr.length * 0.48)
	var gantry_pos := Vector2(stern_x, -62.0 + heave)
	var mouth_x: float = stern_x - tr.dir * (tr.net_trail * 0.44)
	var mouth_y: float = tr.net_depth * 0.82 + sin(tr.phase * 1.4) * 10.0
	var pocket_x: float = stern_x - tr.dir * (tr.net_trail * 1.12)
	var pocket_y: float = tr.net_depth + 46.0 + sin(tr.phase * 1.4 - 0.9) * 14.0
	var fy_m: float = _safe_floor(mouth_x)
	var fy_p: float = _safe_floor(pocket_x)
	mouth_y = minf(mouth_y, maxf(110.0, fy_m - 75.0))
	pocket_y = minf(pocket_y, maxf(135.0, fy_p - 55.0))
	var mouth_half_h: float = 68.0
	return {
		"gantry": gantry_pos,
		"mouth_top": Vector2(mouth_x, mouth_y - mouth_half_h),
		"mouth_bot": Vector2(mouth_x, mouth_y + mouth_half_h),
		"mouth_ctr": Vector2(mouth_x, mouth_y),
		"pocket": Vector2(pocket_x, pocket_y),
		"heave": heave
	}

func _tick_trawlers(dt: float, cam_pos: Vector2, view_half: Vector2, has_player: bool, player: Node, p_pos: Vector2, p_size: float, p_max_hp: float, eco: Node) -> void:
	var cull_x: float = view_half.x + 3600.0
	var has_eco: bool = eco != null and is_instance_valid(eco) and eco.has_method("query_radius")

	for tr: Trawler in _trawlers:
		tr.phase += dt
		tr.x += tr.dir * tr.speed * dt
		if tr.x >= tr.max_x - tr.length * 0.5:
			tr.x = tr.max_x - tr.length * 0.5
			tr.dir = -1.0
		elif tr.x <= tr.min_x + tr.length * 0.5:
			tr.x = tr.min_x + tr.length * 0.5
			tr.dir = 1.0

		tr.prop_angle += dt * 15.0
		tr.rip_timer = maxf(0.0, tr.rip_timer - dt)
		tr.net_dmg_cd = maxf(0.0, tr.net_dmg_cd - dt)
		tr.prop_hit_cd = maxf(0.0, tr.prop_hit_cd - dt)

		var net: Dictionary = _trawler_net_points(tr)
		var heave: float = float(net["heave"])
		var mouth_ctr: Vector2 = net["mouth_ctr"]
		var pocket: Vector2 = net["pocket"]
		var net_mid: Vector2 = mouth_ctr.lerp(pocket, 0.58)
		var prop_pos := Vector2(tr.x - tr.dir * (tr.length * 0.43), tr.draft * 0.72 + heave)

		var near_cam: bool = absf(tr.x - cam_pos.x) < cull_x
		if near_cam:
			danger_zones.append({"pos": prop_pos, "r": 105.0, "kind": "propeller"})
			if tr.rip_timer <= 0.0:
				danger_zones.append({"pos": net_mid, "r": 210.0, "kind": "trawl_net"})

			var deck_light := Vector2(tr.x - tr.dir * (tr.length * 0.16), -118.0 + heave)
			if absf(deck_light.x - cam_pos.x) < view_half.x + 1200.0 and absf(deck_light.y - cam_pos.y) < view_half.y + 1000.0:
				dynamic_lights.append({"pos": deck_light, "r": 280.0, "s": 0.80, "col": Color(1.0, 0.88, 0.58)})

			tr.smoke_cd -= dt
			if tr.smoke_cd <= 0.0 and absf(tr.x - cam_pos.x) < view_half.x + 1800.0 and cam_pos.y < view_half.y + 600.0:
				tr.smoke_cd = 0.32
				var stack_p := Vector2(tr.x - tr.dir * (tr.length * 0.12), -148.0 + heave)
				_spawn_smoke(stack_p, Vector2(-tr.dir * 26.0 + _rng.randf_range(-8.0, 8.0), -44.0), 10.0, 42.0, Color(0.24, 0.25, 0.28, 0.42), 3.0)

			tr.bubble_cd -= dt
			if tr.bubble_cd <= 0.0 and vfx != null and absf(prop_pos.x - cam_pos.x) < view_half.x + 600.0 and absf(prop_pos.y - cam_pos.y) < view_half.y + 500.0:
				tr.bubble_cd = 0.10
				vfx.spawn_bubbles(prop_pos + Vector2(-tr.dir * 12.0, 0.0), 2, 14.0, 0.95)

		# Ловля проплывающих средних NPC в траловую сеть!
		if near_cam and has_eco and tr.rip_timer <= 0.0:
			var caught_list: Variant = eco.call("query_radius", net_mid, 195.0)
			if caught_list is Array:
				var arr: Array = caught_list
				for a_v in arr:
					if a_v == null:
						continue
					var a_hp: float = float(a_v.get("hp"))
					if a_hp <= 0.0:
						continue
					var a_sz: float = float(a_v.get("size"))
					var a_sp_v: Variant = a_v.get("sp")
					var a_sp: Dictionary = a_sp_v if a_sp_v is Dictionary else {}
					if a_sz < 14.0 or a_sz > 135.0 or bool(a_sp.get("bottom", false)) or bool(a_sp.get("jelly", false)):
						continue
					var a_pos: Vector2 = a_v.get("pos")
					if _point_in_trawl_net(a_pos, mouth_ctr, pocket, 74.0):
						# Затягиваем рыбу в мешок трала
						var to_pocket: Vector2 = (pocket - a_pos)
						var a_vel: Vector2 = a_v.get("vel")
						a_v.set("vel", a_vel.lerp(Vector2(tr.dir * tr.speed, 0.0) + to_pocket.normalized() * 65.0, minf(1.0, dt * 6.0)))
						if a_pos.distance_to(pocket) < 58.0:
							a_v.set("hp", 0.0)
							tr.catch_count = mini(12, tr.catch_count + 1)
							if vfx != null and absf(pocket.x - cam_pos.x) < view_half.x + 300.0:
								vfx.spawn_bubbles(pocket, 4, 22.0, 0.8)

		# Взаимодействие с игроком
		if has_player:
			# Винт траулера
			var dp: float = p_pos.distance_to(prop_pos)
			if dp < 38.0 + minf(p_size * 0.2, 30.0) and tr.prop_hit_cd <= 0.0:
				tr.prop_hit_cd = 0.7
				var pdmg: float = clampf(maxf(14.0, p_max_hp * 0.14), 14.0, 65.0)
				if player.has_method("take_external_hit"):
					player.call("take_external_hit", pdmg, "Винт рыболовного траулера", prop_pos, true)
				_play_sfx("hurt", 0.9, -3.0)

			# Попадание в траловую сеть!
			if tr.rip_timer <= 0.0 and p_pos.distance_to(net_mid) < 260.0:
				if _point_in_trawl_net(p_pos, mouth_ctr, pocket, 72.0 + minf(p_size * 0.15, 28.0)):
					if p_size >= 190.0:
						# Гигантское существо РВЁТ траловую сеть!
						tr.rip_timer = 18.0
						if player.has_method("add_xp"):
							player.call("add_xp", 40.0)
						if food != null:
							food.spawn_meat(pocket, mini(5, maxi(2, tr.catch_count)), 16.0, 14.0, 1.1)
						tr.catch_count = 0
						_play_sfx("bite", 0.65, -1.0)
						_play_sfx("splash", 0.85, -2.5)
						if vfx != null:
							vfx.spawn_ring(net_mid, 30.0, 240.0, Color(0.95, 0.82, 0.35, 0.9), 5.0, 0.8)
							vfx.spawn_bubbles(net_mid, 18, 65.0, 1.5)
							vfx.spawn_text(p_pos + Vector2(0, -p_size * 0.55), "СЕТЬ РАЗОРВАНА! +40 XP", Color(1.0, 0.92, 0.38), 19)
					elif p_size > 11.0:
						var net_vel := Vector2(tr.dir * tr.speed, 0.0)
						# Лёгкая тяга внутрь мешка + скорость траулера
						var pull_in: Vector2 = (pocket - p_pos).normalized() * 32.0
						if player.has_method("apply_net_drag"):
							player.call("apply_net_drag", net_vel + pull_in, dt)
						else:
							var pv: Variant = player.get("vel")
							if pv is Vector2:
								player.set("vel", (pv as Vector2).lerp(net_vel + pull_in, minf(1.0, dt * 4.5)))
						# Лёгкий урон от сдавливания/удушья в сети
						if tr.net_dmg_cd <= 0.0:
							tr.net_dmg_cd = 1.05
							var ndmg: float = clampf(maxf(4.0, p_max_hp * 0.065), 4.0, 26.0)
							if player.has_method("take_external_hit"):
								player.call("take_external_hit", ndmg, "Попал в траловую сеть", pocket, false)
							if vfx != null:
								vfx.spawn_bubbles(p_pos, 5, 18.0, 0.9)
								vfx.spawn_text(p_pos + Vector2(0, -p_size * 0.55 - 14.0), "В СЕТИ! ВЫРЫВАЙСЯ!", Color(1.0, 0.62, 0.28), 15)

func _point_in_trawl_net(p: Vector2, mouth_ctr: Vector2, pocket: Vector2, mouth_r: float) -> bool:
	var seg: Vector2 = pocket - mouth_ctr
	var seg_len2: float = maxf(1.0, seg.length_squared())
	var t: float = (p - mouth_ctr).dot(seg) / seg_len2
	if t < -0.05 or t > 1.08:
		return false
	var closest: Vector2 = mouth_ctr + seg * clampf(t, 0.0, 1.0)
	var rad: float = lerpf(mouth_r, 34.0, clampf(t, 0.0, 1.0))
	return p.distance_to(closest) <= rad

# ------------------------------------------------------------ 3. АРКТИЧЕСКИЙ ЛЕДОКОЛ

func _tick_icebreaker(dt: float, cam_pos: Vector2, view_half: Vector2, has_player: bool, player: Node, p_pos: Vector2, p_size: float, p_max_hp: float) -> void:
	if _icebreaker == null:
		return
	var ib: Icebreaker = _icebreaker
	ib.phase += dt
	ib.radar_angle += dt * 3.8
	ib.prop_angle += dt * 13.0
	ib.prop_hit_cd = maxf(0.0, ib.prop_hit_cd - dt)
	ib.x += ib.dir * ib.speed * dt
	if ib.x >= ib.max_x - ib.length * 0.5:
		ib.x = ib.max_x - ib.length * 0.5
		ib.dir = -1.0
	elif ib.x <= ib.min_x + ib.length * 0.5:
		ib.x = ib.min_x + ib.length * 0.5
		ib.dir = 1.0

	var heave: float = sin(ib.phase * 0.85) * 3.5
	var stern_x: float = ib.x - ib.dir * (ib.length * 0.44)
	var bow_x: float = ib.x + ib.dir * (ib.length * 0.48)
	var prop_pos := Vector2(stern_x, ib.draft * 0.74 + heave)

	if absf(ib.x - cam_pos.x) < view_half.x + 3600.0:
		danger_zones.append({"pos": prop_pos, "r": 145.0, "kind": "propeller"})
		# Прожектор на носу/мостике ледокола!
		var spot_pos := Vector2(ib.x + ib.dir * (ib.length * 0.56), -48.0 + heave)
		if absf(spot_pos.x - cam_pos.x) < view_half.x + 1600.0 and absf(spot_pos.y - cam_pos.y) < view_half.y + 1200.0:
			dynamic_lights.append({"pos": spot_pos, "r": 460.0, "s": 0.95, "col": Color(0.92, 0.96, 1.0)})

		ib.smoke_cd -= dt
		if ib.smoke_cd <= 0.0 and absf(ib.x - cam_pos.x) < view_half.x + 1800.0 and cam_pos.y < view_half.y + 700.0:
			ib.smoke_cd = 0.25
			var stack_p := Vector2(ib.x - ib.dir * 38.0, -225.0 + heave)
			_spawn_smoke(stack_p, Vector2(-ib.dir * 28.0 + _rng.randf_range(-8.0, 8.0), -54.0), 12.0, 48.0, Color(0.82, 0.86, 0.90, 0.40), 3.4)

		ib.bubble_cd -= dt
		if ib.bubble_cd <= 0.0 and vfx != null and absf(prop_pos.x - cam_pos.x) < view_half.x + 650.0 and absf(prop_pos.y - cam_pos.y) < view_half.y + 550.0:
			ib.bubble_cd = 0.09
			vfx.spawn_bubbles(prop_pos + Vector2(-ib.dir * 16.0, 0.0), 2, 18.0, 1.15)

		# Крошение льда у носа ледокола
		ib.ice_fx_cd -= dt
		if ib.ice_fx_cd <= 0.0 and vfx != null and _safe_has_ice(bow_x) and absf(bow_x - cam_pos.x) < view_half.x + 550.0 and cam_pos.y < view_half.y + 400.0:
			ib.ice_fx_cd = 0.35
			vfx.spawn_splash(bow_x, 0.72)

	if has_player:
		var dp: float = p_pos.distance_to(prop_pos)
		if dp < 44.0 + minf(p_size * 0.22, 34.0) and ib.prop_hit_cd <= 0.0:
			ib.prop_hit_cd = 0.7
			var dmg: float = clampf(maxf(18.0, p_max_hp * 0.18), 18.0, 85.0)
			if player.has_method("take_external_hit"):
				player.call("take_external_hit", dmg, "Винт ледокола", prop_pos, true)
			_play_sfx("hurt", 0.78, -2.0)

# ------------------------------------------------------------ 4. ЛОДКИ И РЫБАКИ С УДОЧКАМИ

func _update_angler_geometry(a: AnglerSpot) -> void:
	var wave: float = sin(a.phase * 1.9) * (0.0 if a.is_pier else 3.2)
	var base_y: float = -24.0 if a.is_pier else wave
	var bend: float = 18.0 if a.hooked_player else (sin(a.phase * 1.3) * 2.5)
	a.rod_tip = Vector2(a.x + a.dir * 86.0, base_y - 68.0 + bend)
	var bob_x: float = a.x + a.dir * 116.0 + sin(a.phase * 1.1) * 6.0
	var bob_y: float = 9.0 if a.hooked_player else (sin(a.phase * 2.4) * 2.4)
	a.bobber_pos = Vector2(bob_x, bob_y)
	var fy: float = _safe_floor(bob_x)
	var max_d: float = clampf(a.hook_depth, 85.0, maxf(95.0, fy - 24.0))
	a.hook_pos = Vector2(bob_x + sin(a.phase * 1.5) * 14.0, max_d + cos(a.phase * 1.2) * 8.0)

func _tick_anglers(dt: float, cam_pos: Vector2, view_half: Vector2, has_player: bool, player: Node, p_pos: Vector2, p_mouth: Vector2, p_size: float, p_is_hooked: bool) -> void:
	for a: AnglerSpot in _anglers:
		a.phase += dt
		a.hook_cd = maxf(0.0, a.hook_cd - dt)
		a.startle_timer = maxf(0.0, a.startle_timer - dt)
		a.rock_impulse = lerpf(a.rock_impulse, 0.0, minf(1.0, dt * 3.5))

		if not a.is_pier and not a.hooked_player:
			a.x += a.dir * a.speed * dt
			if a.x >= a.home_x + a.patrol_half:
				a.x = a.home_x + a.patrol_half
				a.dir = -1.0
			elif a.x <= a.home_x - a.patrol_half:
				a.x = a.home_x - a.patrol_half
				a.dir = 1.0

		_update_angler_geometry(a)

		# Фонарь на болотных лодках и причале
		if (a.style == "swamp" or (a.is_pier and a.home_x > 20000.0)) and absf(a.x - cam_pos.x) < view_half.x + 1200.0 and absf(cam_pos.y) < view_half.y + 1000.0:
			dynamic_lights.append({"pos": Vector2(a.x - a.dir * 26.0, -34.0), "r": 240.0, "s": 0.78, "col": Color(1.0, 0.78, 0.34)})

		if not has_player:
			if a.hooked_player:
				a.hooked_player = false
				a.hook_cd = 6.0
			continue

		# Отслеживаем подсечённого игрока
		if a.hooked_player:
			a.hook_time += dt
			a.hook_pos = p_mouth
			a.bobber_pos = Vector2(lerpf(a.rod_tip.x, p_mouth.x, 0.45), clampf(p_mouth.y * 0.12, -2.0, 18.0))
			if (a.hook_time > 0.35 and not p_is_hooked) or p_pos.distance_to(a.rod_tip) > 460.0 or a.hook_time > 9.0:
				a.hooked_player = false
				a.hook_time = 0.0
				a.hook_cd = 7.5
				if vfx != null:
					vfx.spawn_splash(a.bobber_pos.x, 0.65)
					vfx.spawn_bubbles(p_mouth, 6, 16.0, 0.85)
			continue

		# Проверка зацепа игрока за наживку!
		if a.hook_cd <= 0.0 and not p_is_hooked and p_size >= 10.0 and p_size <= 165.0:
			var catch_r: float = maxf(18.0, p_size * 0.28)
			if p_mouth.distance_to(a.hook_pos) <= catch_r or p_pos.distance_to(a.hook_pos) <= maxf(14.0, p_size * 0.22):
				if player.has_method("get_hooked"):
					player.call("get_hooked", a.hook_pos, a.rod_tip)
					a.hooked_player = true
					a.hook_time = 0.0
					a.startle_timer = 2.5
					_play_sfx("splash", 1.15, -3.5)
					if vfx != null:
						vfx.spawn_splash(a.bobber_pos.x, 0.8)
						vfx.spawn_ring(a.hook_pos, 8.0, 75.0, Color(1.0, 0.82, 0.28, 0.9), 3.0, 0.55)
						vfx.spawn_text(p_pos + Vector2(0, -p_size * 0.6), "НА КРЮЧКЕ! ВЫРЫВАЙСЯ!", Color(1.0, 0.65, 0.22), 16)
				else:
					a.hook_cd = 4.0

		# Крупный хищник может качнуть лодку снизу!
		if not a.is_pier and p_size > 165.0 and absf(p_pos.x - a.x) < 95.0 and p_pos.y > -20.0 and p_pos.y < 65.0 and a.startle_timer <= 0.0:
			a.startle_timer = 3.2
			a.rock_impulse = 0.42 if p_pos.x >= a.x else -0.42
			_play_sfx("splash", 0.78, -2.5)
			if vfx != null:
				vfx.spawn_splash(a.x, 1.35)

# ------------------------------------------------------------ 5. ПЛЯЖНИКИ И ПЛОВЦЫ

func _tick_beaches_and_swimmers(dt: float, cam_pos: Vector2, view_half: Vector2, has_player: bool, player: Node, p_pos: Vector2, p_mouth: Vector2, p_size: float, p_bite: float, p_is_predator: bool) -> void:
	for bp: BeachPerson in _beach_people:
		bp.phase += dt
		if bp.pose == 2 and bp.speed > 0.1:
			bp.x += bp.dir * bp.speed * dt
			if bp.x >= bp.max_x:
				bp.x = bp.max_x
				bp.dir = -1.0
			elif bp.x <= bp.min_x:
				bp.x = bp.min_x
				bp.dir = 1.0

	var cull_x: float = view_half.x + 1400.0
	for sw: Swimmer in _swimmers:
		if not sw.alive:
			sw.respawn_timer -= dt
			if sw.respawn_timer <= 0.0:
				sw.alive = true
				sw.hp = sw.max_hp
				sw.panic_timer = 0.0
				sw.pos = Vector2(lerpf(sw.water_min_x, sw.water_max_x, _rng.randf_range(0.25, 0.75)), _rng.randf_range(8.0, 20.0))
			continue

		sw.phase += dt
		sw.panic_timer = maxf(0.0, sw.panic_timer - dt)
		sw.flash_timer = maxf(0.0, sw.flash_timer - dt)

		var spd: float = sw.speed
		if sw.panic_timer > 0.0:
			spd = sw.speed * 2.45
			sw.dir = 1.0 if sw.home_shore_x > sw.pos.x else -1.0
		elif has_player and p_is_predator and p_size >= 75.0 and sw.pos.distance_to(p_pos) < 340.0:
			sw.panic_timer = 9.0
			sw.dir = 1.0 if sw.home_shore_x > sw.pos.x else -1.0
			spd = sw.speed * 2.45

		sw.pos.x += sw.dir * spd * dt
		if sw.pos.x < sw.water_min_x:
			sw.pos.x = sw.water_min_x
			if sw.panic_timer <= 0.0:
				sw.dir = 1.0
		elif sw.pos.x > sw.water_max_x:
			sw.pos.x = sw.water_max_x
			if sw.panic_timer <= 0.0:
				sw.dir = -1.0
		sw.pos.y = 12.0 + sin(sw.phase * (6.5 if sw.panic_timer > 0.0 else 3.2)) * 3.5

		# Всплески от гребков пловца
		sw.splash_cd -= dt
		if sw.splash_cd <= 0.0 and vfx != null and absf(sw.pos.x - cam_pos.x) < cull_x and absf(sw.pos.y - cam_pos.y) < view_half.y + 450.0:
			sw.splash_cd = 0.45 if sw.panic_timer > 0.0 else _rng.randf_range(1.1, 2.0)
			vfx.spawn_bubbles(sw.pos + Vector2(-sw.dir * 14.0, 5.0), 2, 10.0, 0.7)
			if sw.panic_timer > 0.0:
				vfx.spawn_splash(sw.pos.x, 0.42)

		# Охота крупного хищника на пловцов!
		if has_player and p_is_predator and p_size >= 75.0 and _maritime_bite_cd <= 0.0:
			var reach: float = p_size * 0.34 + 26.0
			if p_mouth.distance_to(sw.pos) <= reach or p_pos.distance_to(sw.pos) <= p_size * 0.32 + 18.0:
				_maritime_bite_cd = 0.42
				var dmg: float = maxf(24.0, p_bite * 1.45)
				if p_size >= 145.0:
					dmg = sw.max_hp + 20.0
				sw.hp -= dmg
				sw.flash_timer = 0.22
				sw.panic_timer = 12.0
				# Соседние пловцы в панике плывут к берегу!
				for other: Swimmer in _swimmers:
					if other.alive and other.pos.distance_to(sw.pos) < 680.0:
						other.panic_timer = 12.0
				_play_sfx("bite", clampf(1.15 - p_size / 850.0, 0.5, 1.25), -2.5)
				if vfx != null:
					vfx.spawn_bite(sw.pos, Color(0.96, 0.16, 0.18, 0.92), 1.35)
					vfx.spawn_splash(sw.pos.x, 1.15)
				if sw.hp <= 0.0:
					sw.alive = false
					sw.respawn_timer = _rng.randf_range(38.0, 52.0)
					_reward_player_kill(player, sw.pos, 90.0, 32.0, 0.10, "Пловец", 4, 24.0, 22.0, 1.35)
				elif vfx != null:
					vfx.spawn_text(sw.pos + Vector2(0, -24.0), "-%d" % int(round(dmg)), Color(1.0, 0.48, 0.32), 15)

# ------------------------------------------------------------ 6. ДАЙВЕРЫ И ГАРПУНЫ

func _tick_divers_and_harpoons(dt: float, cam_pos: Vector2, view_half: Vector2, has_player: bool, player: Node, p_pos: Vector2, p_mouth: Vector2, p_size: float, p_bite: float, p_max_hp: float, p_is_predator: bool) -> void:
	var light_cull_x: float = view_half.x + 1500.0
	var light_cull_y: float = view_half.y + 1100.0

	for d: Diver in _divers:
		if not d.alive:
			d.respawn_timer -= dt
			if d.respawn_timer <= 0.0:
				d.alive = true
				d.hp = d.max_hp
				d.alerted = false
				d.fire_cd = 1.5
				d.aim_telegraph = 0.0
				var fy_r: float = _safe_floor(d.home_x)
				d.pos = Vector2(d.home_x, clampf(lerpf(d.min_y, d.max_y, 0.5), 80.0, maxf(95.0, fy_r - 85.0)))
				d.vel = Vector2.ZERO
			continue

		d.phase += dt
		d.fire_cd = maxf(0.0, d.fire_cd - dt)
		d.photo_cd = maxf(0.0, d.photo_cd - dt)
		d.photo_flash = maxf(0.0, d.photo_flash - dt)
		d.flash_timer = maxf(0.0, d.flash_timer - dt)

		var dist_p: float = d.pos.distance_to(p_pos) if has_player else 99999.0
		var threat_near: bool = has_player and p_size >= 70.0 and p_is_predator and (dist_p < 420.0 or (d.alerted and dist_p < 620.0))
		if threat_near:
			d.alerted = true
		elif dist_p > 740.0:
			d.alerted = false

		var desired_vel := Vector2.ZERO
		if d.alerted and has_player:
			var to_p: Vector2 = p_pos - d.pos
			var ang_to_p: float = to_p.angle()
			d.aim_angle = lerp_angle(d.aim_angle, ang_to_p, minf(1.0, dt * 7.0))
			d.facing = 1.0 if cos(d.aim_angle) >= 0.0 else -1.0

			if d.armed:
				# Гарпунщик держит дистанцию ~230 px и стреляет гарпуном!
				if dist_p < 200.0:
					desired_vel = -to_p.normalized() * 84.0
				elif dist_p > 340.0:
					desired_vel = to_p.normalized() * 54.0
				else:
					desired_vel = Vector2(0.0, sin(d.phase * 2.2) * 28.0)

				if dist_p < 480.0 and d.fire_cd <= 0.0:
					d.aim_telegraph += dt
					if d.aim_telegraph >= 0.55:
						d.aim_telegraph = 0.0
						d.fire_cd = 2.6
						_fire_harpoon(d, p_pos, p_max_hp)
				else:
					d.aim_telegraph = maxf(0.0, d.aim_telegraph - dt * 2.0)
			else:
				# Мирный дайвер-фотограф в панике отплывает от крупного хищника к поверхности!
				desired_vel = (-to_p.normalized() + Vector2(0.0, -0.55)).normalized() * 98.0
		else:
			d.aim_telegraph = 0.0
			# Спокойное патрулирование рифа / водорослей / затонувшего корабля
			d.wander_timer -= dt
			if d.wander_timer <= 0.0 or d.pos.distance_to(d.wander_target) < 42.0:
				d.wander_timer = _rng.randf_range(3.2, 6.5)
				var tx: float = _rng.randf_range(d.min_x, d.max_x)
				var fy_t: float = _safe_floor(tx)
				var ty: float = clampf(_rng.randf_range(d.min_y, d.max_y), 70.0, maxf(85.0, fy_t - 62.0))
				d.wander_target = Vector2(tx, ty)
			desired_vel = (d.wander_target - d.pos).normalized() * 52.0

			# Мирные дайверы с интересом освещают и фотографируют небольших/средних рыб!
			if has_player and p_size < 70.0 and dist_p < 290.0:
				var look_ang: float = (p_pos - d.pos).angle()
				d.aim_angle = lerp_angle(d.aim_angle, look_ang, minf(1.0, dt * 5.0))
				d.facing = 1.0 if cos(d.aim_angle) >= 0.0 else -1.0
				desired_vel *= 0.35
				if not d.armed and dist_p < 210.0 and d.photo_cd <= 0.0:
					d.photo_cd = 22.0
					d.photo_flash = 0.25
					if vfx != null:
						vfx.spawn_ring(d.pos + Vector2.from_angle(d.aim_angle) * 26.0, 6.0, 95.0, Color(0.95, 0.98, 1.0, 0.85), 3.0, 0.35)
					if player.has_method("add_xp"):
						player.call("add_xp", 6.0)
						if vfx != null:
							vfx.spawn_text(p_pos + Vector2(0, -p_size * 0.6), "+6 XP Фото дайвера!", Color(0.75, 0.96, 1.0), 13)
			elif d.vel.length_squared() > 25.0:
				d.aim_angle = lerp_angle(d.aim_angle, d.vel.angle(), minf(1.0, dt * 4.5))
				d.facing = 1.0 if cos(d.aim_angle) >= 0.0 else -1.0

		d.vel = d.vel.lerp(desired_vel, minf(1.0, dt * 4.2))
		d.pos += d.vel * dt
		d.pos.x = clampf(d.pos.x, d.min_x - 160.0, d.max_x + 160.0)
		var fy_cur: float = _safe_floor(d.pos.x)
		d.pos.y = clampf(d.pos.y, 55.0, maxf(68.0, fy_cur - 44.0))

		# Подводный фонарик дайвера (добавляем в dynamic_lights!)
		if absf(d.pos.x - cam_pos.x) < light_cull_x and absf(d.pos.y - cam_pos.y) < light_cull_y:
			var beam_focus: Vector2 = d.pos + Vector2.from_angle(d.aim_angle) * 145.0
			dynamic_lights.append({
				"pos": beam_focus,
				"r": 340.0 if d.photo_flash <= 0.0 else 480.0,
				"s": 0.92,
				"col": Color(0.86, 0.96, 1.0)
			})

		# Пузырьки из акваланга
		d.bubble_cd -= dt
		if d.bubble_cd <= 0.0 and vfx != null and absf(d.pos.x - cam_pos.x) < view_half.x + 550.0 and absf(d.pos.y - cam_pos.y) < view_half.y + 450.0:
			d.bubble_cd = 0.22 if d.alerted else 0.36
			var head_p: Vector2 = d.pos + Vector2.from_angle(d.aim_angle) * 18.0 + Vector2(0.0, -6.0)
			vfx.spawn_bubbles(head_p, 2, 6.0, 0.72)

		# Охота крупного хищника на дайвера!
		if has_player and p_is_predator and p_size >= 70.0 and _maritime_bite_cd <= 0.0:
			var reach: float = p_size * 0.35 + 30.0
			if p_mouth.distance_to(d.pos) <= reach or p_pos.distance_to(d.pos) <= p_size * 0.32 + 22.0:
				_maritime_bite_cd = 0.42
				var dmg: float = maxf(24.0, p_bite * 1.35)
				if p_size >= 195.0:
					dmg = maxf(dmg, d.max_hp * 0.75)
				d.hp -= dmg
				d.flash_timer = 0.22
				d.alerted = true
				d.vel += (d.pos - p_pos).normalized() * 145.0
				_play_sfx("bite", clampf(1.15 - p_size / 850.0, 0.5, 1.25), -2.5)
				if vfx != null:
					vfx.spawn_bite(d.pos, Color(0.95, 0.18, 0.20, 0.92), 1.45)
					vfx.spawn_bubbles(d.pos, 8, 22.0, 1.0)
				if d.hp <= 0.0:
					d.alive = false
					d.respawn_timer = _rng.randf_range(46.0, 62.0)
					var xp_v: float = 185.0 if d.armed else 125.0
					var title: String = "Дайвер-гарпунщик" if d.armed else "Дайвер"
					_reward_player_kill(player, d.pos, xp_v, 44.0, 0.14, title, 6, 32.0, 26.0, 1.55)
				elif vfx != null:
					vfx.spawn_text(d.pos + Vector2(0, -26.0), "-%d" % int(round(dmg)), Color(1.0, 0.55, 0.30), 15)

	# Полет гарпунов
	var hi: int = _harpoons.size() - 1
	while hi >= 0:
		var h: Harpoon = _harpoons[hi]
		h.life -= dt
		h.pos += h.vel * dt
		h.bubble_cd -= dt
		if h.bubble_cd <= 0.0 and vfx != null and absf(h.pos.x - cam_pos.x) < view_half.x + 400.0:
			h.bubble_cd = 0.04
			vfx.spawn_bubbles(h.pos, 1, 3.0, 0.55)

		var hit_done: bool = false
		if h.life <= 0.0 or h.pos.y < 0.0 or h.pos.y >= _safe_floor(h.pos.x) or h.pos.distance_to(h.origin) > 760.0:
			hit_done = true
		elif has_player:
			var hit_r: float = maxf(18.0, p_size * 0.30)
			if h.pos.distance_to(p_pos) <= hit_r:
				hit_done = true
				if player.has_method("take_external_hit"):
					player.call("take_external_hit", h.dmg, "Гарпун дайвера", h.pos, true)
				_play_sfx("hurt", 1.15, -1.5)
				if vfx != null:
					vfx.spawn_bite(h.pos, Color(0.98, 0.18, 0.22, 0.95), 1.35)
					vfx.spawn_ring(h.pos, 8.0, 62.0, Color(1.0, 0.32, 0.28, 0.9), 3.0, 0.45)

		if hit_done:
			_harpoons.remove_at(hi)
		hi -= 1

func _fire_harpoon(d: Diver, target_pos: Vector2, p_max_hp: float) -> void:
	var h := Harpoon.new()
	var dir_v: Vector2 = (target_pos - d.pos).normalized()
	h.origin = d.pos + dir_v * 32.0
	h.pos = h.origin
	h.vel = dir_v * 640.0
	h.life = 1.45
	h.dmg = clampf(maxf(20.0, p_max_hp * 0.16), 20.0, 82.0)
	_harpoons.append(h)
	_play_sfx("dash", 1.55, -3.5)
	if vfx != null:
		vfx.spawn_bubbles(h.origin, 6, 10.0, 0.8)

# ------------------------------------------------------------ 7. НАУЧНОЕ СУДНО И БАТИСКАФ

func _tick_research_and_bathyscaphe(dt: float, cam_pos: Vector2, view_half: Vector2, has_player: bool, player: Node, p_pos: Vector2, p_size: float) -> void:
	if _research == null:
		return
	var r: ResearchComplex = _research
	r.ship_phase += dt
	r.sub_phase += dt

	# Плавное погружение и подъём батискафа в Марианской впадине (y = 2000..14800)
	if r.sub_pause > 0.0:
		r.sub_pause -= dt
	else:
		var spd_y: float = 72.0
		r.sub_pos.y += r.sub_dir_y * spd_y * dt
		var floor_lim: float = minf(14800.0, _safe_floor(r.sub_pos.x) - 135.0)
		if r.sub_pos.y >= floor_lim:
			r.sub_pos.y = floor_lim
			r.sub_dir_y = -1.0
			r.sub_pause = 3.2
		elif r.sub_pos.y <= 2000.0:
			r.sub_pos.y = 2000.0
			r.sub_dir_y = 1.0
			r.sub_pause = 2.6

	var target_x: float = r.ship_x + sin(r.sub_phase * 0.16) * 320.0
	var dx_sub: float = target_x - r.sub_pos.x
	r.sub_pos.x += dx_sub * minf(1.0, dt * 0.8)
	if absf(dx_sub) > 12.0:
		r.sub_facing = 1.0 if dx_sub >= 0.0 else -1.0
	r.sub_light_angle = sin(r.sub_phase * 0.65) * 0.24 + 0.14

	# Огни научного судна на поверхности
	if absf(r.ship_x - cam_pos.x) < view_half.x + 1500.0 and absf(cam_pos.y) < view_half.y + 1200.0:
		dynamic_lights.append({"pos": Vector2(r.ship_x, -120.0), "r": 340.0, "s": 0.85, "col": Color(0.92, 0.96, 1.0)})

	# Двойные мощные прожекторы батискафа освещают кромешную тьму впадины!
	if absf(r.sub_pos.x - cam_pos.x) < view_half.x + 1800.0 and absf(r.sub_pos.y - cam_pos.y) < view_half.y + 1400.0:
		var beam_dir := Vector2(r.sub_facing * cos(r.sub_light_angle), sin(r.sub_light_angle))
		dynamic_lights.append({"pos": r.sub_pos + Vector2(r.sub_facing * 48.0, 8.0), "r": 320.0, "s": 0.92, "col": Color(1.0, 0.95, 0.72)})
		dynamic_lights.append({"pos": r.sub_pos + beam_dir * 260.0, "r": 580.0, "s": 1.0, "col": Color(0.88, 0.97, 1.0)})
		dynamic_lights.append({"pos": r.sub_pos + beam_dir * 480.0, "r": 460.0, "s": 0.82, "col": Color(0.74, 0.92, 1.0)})

		r.sub_bubble_cd -= dt
		if r.sub_bubble_cd <= 0.0 and vfx != null:
			r.sub_bubble_cd = 0.24
			vfx.spawn_bubbles(r.sub_pos + Vector2(-r.sub_facing * 72.0, -6.0), 2, 12.0, 0.85)

	# Мягкое отталкивание от титанового корпуса батискафа
	if has_player:
		var dist_sub: float = p_pos.distance_to(r.sub_pos)
		var min_d: float = 74.0 + p_size * 0.26
		if dist_sub < min_d and dist_sub > 0.1:
			var push: Vector2 = (p_pos - r.sub_pos) / dist_sub
			if player is Node2D:
				(player as Node2D).global_position = r.sub_pos + push * min_d
			var pv: Variant = player.get("vel")
			if pv is Vector2:
				player.set("vel", (pv as Vector2) + push * 90.0 * dt)

# ------------------------------------------------------------ 8. ЧАЙКИ

func _tick_seagulls(dt: float, has_player: bool, player: Node, p_pos: Vector2, p_mouth: Vector2, p_size: float, p_is_predator: bool) -> void:
	for g: Seagull in _seagulls:
		if not g.alive:
			g.respawn_timer -= dt
			if g.respawn_timer <= 0.0:
				g.alive = true
				g.pos = Vector2(g.home_x + _rng.randf_range(-g.patrol_r, g.patrol_r), g.base_y)
			continue

		if g.follow_trawler >= 0 and g.follow_trawler < _trawlers.size():
			g.home_x = _trawlers[g.follow_trawler].x

		g.phase += dt
		g.glide_timer -= dt
		if g.glide_timer <= 0.0:
			g.gliding = not g.gliding
			g.glide_timer = _rng.randf_range(1.4, 3.2) if g.gliding else _rng.randf_range(0.9, 2.2)

		g.pos.x += g.dir * g.speed * dt
		if g.pos.x > g.home_x + g.patrol_r:
			g.dir = -1.0
		elif g.pos.x < g.home_x - g.patrol_r:
			g.dir = 1.0

		var swoop: float = sin(g.phase * 0.65) * 42.0 + cos(g.phase * 1.45) * 14.0
		g.pos.y = minf(-18.0, g.base_y + swoop)

		# Выпрыгнувший из воды хищник может схватить низколетящую чайку!
		if has_player and p_is_predator and p_pos.y < -6.0 and p_size >= 55.0 and _maritime_bite_cd <= 0.0:
			if p_mouth.distance_to(g.pos) <= p_size * 0.36 + 20.0:
				_maritime_bite_cd = 0.35
				g.alive = false
				g.respawn_timer = 32.0
				_play_sfx("gulp", 1.15, -3.0)
				if vfx != null:
					vfx.spawn_bite(g.pos, Color(0.96, 0.96, 0.98, 0.95), 0.9)
				_reward_player_kill(player, g.pos, 38.0, 18.0, 0.06, "Чайка", 2, 14.0, 14.0, 0.9)

# ------------------------------------------------------------ ДЫМ И ОБЩИЕ ХЕЛПЕРЫ

func _play_sfx(snd_name: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if not is_inside_tree():
		return
	var sfx_node: Node = get_node_or_null("/root/Sfx")
	if sfx_node != null and sfx_node.has_method("play"):
		sfx_node.call("play", snd_name, pitch, vol_db)

func _spawn_smoke(pos: Vector2, vel: Vector2, r0: float, r1: float, col: Color, life: float) -> void:
	if _smoke.size() >= 120:
		_smoke.pop_front()
	var s := SmokePuff.new()
	s.pos = pos
	s.vel = vel
	s.r0 = r0
	s.r1 = r1
	s.col = col
	s.age = 0.0
	s.life = life
	_smoke.append(s)

func _tick_smoke(dt: float) -> void:
	var i: int = _smoke.size() - 1
	while i >= 0:
		var s: SmokePuff = _smoke[i]
		s.age += dt
		if s.age >= s.life:
			_smoke.remove_at(i)
		else:
			s.vel.x += sin(s.age * 1.8 + s.r0) * 14.0 * dt
			s.pos += s.vel * dt
		i -= 1

func _reward_player_kill(player: Node, pos: Vector2, xp_gain: float, food_gain: float, heal_frac: float, label: String, meat_cnt: int, meat_xp: float, meat_food: float, meat_scale: float) -> void:
	if player.has_method("add_xp"):
		player.call("add_xp", xp_gain)
	var h_v: Variant = player.get("hunger")
	if h_v is float or h_v is int:
		player.set("hunger", minf(100.0, float(h_v) + food_gain))
	var hp_v: Variant = player.get("hp")
	var mhp_v: Variant = player.get("max_hp")
	if (hp_v is float or hp_v is int) and (mhp_v is float or mhp_v is int):
		player.set("hp", minf(float(mhp_v), float(hp_v) + float(mhp_v) * heal_frac))
	var ec_v: Variant = player.get("eaten_count")
	if ec_v is int:
		player.set("eaten_count", int(ec_v) + 1)
	if food != null:
		food.spawn_meat(pos, meat_cnt, meat_xp, meat_food, meat_scale)
	if vfx != null:
		vfx.spawn_text(pos + Vector2(0, -24.0), "+%d XP %s!" % [int(round(xp_gain)), label], Color(1.0, 0.90, 0.36), 17)

# ============================================================ ПРОЦЕДУРНАЯ ВЕКТОРНАЯ ОТРИСОВКА

func _draw() -> void:
	if not _initialized:
		return
	var cull_big: float = _view_half.x + 3600.0
	var cull_med: float = _view_half.x + 1400.0
	var cull_y: float = _view_half.y + 900.0

	# 1. Нефтяные пятна на поверхности воды
	if absf(_cam_pos.y) < cull_y + 400.0:
		for sl: SlickObj in _slicks:
			if absf(sl.x - _cam_pos.x) < cull_big:
				_draw_oil_slick(sl)

	# 2. Гигантские нефтяные танкеры
	if absf(_cam_pos.y) < cull_y + 900.0:
		for t: Tanker in _tankers:
			if absf(t.x - _cam_pos.x) < cull_big:
				_draw_tanker(t)

	# 3. Рыболовные траулеры и подводные траловые сети
	if absf(_cam_pos.y) < cull_y + 1100.0:
		for tr: Trawler in _trawlers:
			if absf(tr.x - _cam_pos.x) < cull_big:
				_draw_trawler(tr)

	# 4. Арктический ледокол
	if _icebreaker != null and absf(_icebreaker.x - _cam_pos.x) < cull_big and absf(_cam_pos.y) < cull_y + 800.0:
		_draw_icebreaker(_icebreaker)

	# 5. Научное судно, трос и батискаф в Марианской впадине
	if _research != null and absf(_research.ship_x - _cam_pos.x) < cull_big:
		_draw_research_complex(_research)

	# 6. Малые рыбацкие лодки, причальные рыбаки, лески и крючки
	if absf(_cam_pos.y) < cull_y + 650.0:
		for a: AnglerSpot in _anglers:
			if absf(a.x - _cam_pos.x) < cull_med:
				_draw_angler(a)

	# 7. Отдыхающие на пляжах и пловцы в воде
	if absf(_cam_pos.y) < cull_y + 450.0:
		for bp: BeachPerson in _beach_people:
			if absf(bp.x - _cam_pos.x) < cull_med:
				_draw_beach_person(bp)
		for sw: Swimmer in _swimmers:
			if sw.alive and absf(sw.pos.x - _cam_pos.x) < cull_med:
				_draw_swimmer(sw)

	# 8. Дайверы и летящие гарпуны
	for d: Diver in _divers:
		if d.alive and absf(d.pos.x - _cam_pos.x) < cull_med and absf(d.pos.y - _cam_pos.y) < cull_y:
			_draw_diver(d)
	for h: Harpoon in _harpoons:
		if absf(h.pos.x - _cam_pos.x) < cull_med and absf(h.pos.y - _cam_pos.y) < cull_y:
			_draw_harpoon(h)

	# 9. Выхлопной дым судов
	for s: SmokePuff in _smoke:
		if absf(s.pos.x - _cam_pos.x) < cull_med and absf(s.pos.y - _cam_pos.y) < cull_y:
			var u: float = clampf(s.age / maxf(0.01, s.life), 0.0, 1.0)
			var r: float = lerpf(s.r0, s.r1, u)
			var a_col: float = s.col.a * (1.0 - u) * minf(1.0, u * 5.0)
			draw_circle(s.pos, r, Color(s.col.r, s.col.g, s.col.b, a_col))

	# 10. Чайки в небе
	if _cam_pos.y < cull_y + 500.0:
		for g: Seagull in _seagulls:
			if g.alive and absf(g.pos.x - _cam_pos.x) < cull_med:
				_draw_seagull(g)

# ------------------------------------------------------------ ХЕЛПЕРЫ ГЕОМЕТРИИ

func _tp(base: Vector2, lx: float, ly: float, dir: float) -> Vector2:
	return Vector2(base.x + lx * dir, base.y + ly)

func _tpoly(base: Vector2, local_pts: Array, dir: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p_v in local_pts:
		var lp: Vector2 = p_v
		out.append(Vector2(base.x + lp.x * dir, base.y + lp.y))
	return out

func _draw_ellipse(ctr: Vector2, rx: float, ry: float, col: Color, rot: float = 0.0, segs: int = 14) -> void:
	var pts := PackedVector2Array()
	for i: int in range(segs):
		var a: float = TAU * float(i) / float(segs)
		pts.append(ctr + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	draw_colored_polygon(pts, col)

func _draw_propeller(pos: Vector2, radius: float, ang: float, dir: float) -> void:
	# Вал и ступица
	draw_line(pos + Vector2(dir * radius * 0.9, 0.0), pos, Color(0.24, 0.24, 0.26), maxf(4.0, radius * 0.22), true)
	# 4 бронзовые вращающиеся лопасти
	var bronze := Color(0.76, 0.54, 0.20)
	var bronze_hi := Color(0.94, 0.74, 0.34)
	for k: int in range(4):
		var ba: float = ang + float(k) * (PI * 0.5)
		var blade_h: float = sin(ba) * radius
		var blade_w: float = maxf(3.0, absf(cos(ba)) * radius * 0.30)
		var tip := pos + Vector2(-dir * 3.0, blade_h)
		var col: Color = bronze_hi if cos(ba) > 0.0 else bronze.darkened(0.22)
		var pts := PackedVector2Array([
			pos + Vector2(-blade_w * 0.4, 0.0),
			pos + Vector2(blade_w * 0.4, 0.0),
			tip + Vector2(blade_w, -signf(blade_h) * radius * 0.14),
			tip,
			tip + Vector2(-blade_w, -signf(blade_h) * radius * 0.14)
		])
		if absf(blade_h) > 3.5:
			draw_colored_polygon(pts, col)
	# Ореол кавитации вокруг винта
	draw_circle(pos + Vector2(-dir * radius * 0.5, 0.0), radius * 0.85, Color(0.78, 0.94, 1.0, 0.14))
	draw_circle(pos, maxf(4.5, radius * 0.24), Color(0.45, 0.32, 0.14))

# ------------------------------------------------------------ ОТРИСОВКА НЕФТЯНОГО ПЯТНА

func _draw_oil_slick(sl: SlickObj) -> void:
	var segs: int = 16
	var top_pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	for i: int in range(segs + 1):
		var u: float = float(i) / float(segs)
		var x: float = lerpf(sl.x - sl.half_w, sl.x + sl.half_w, u)
		var env: float = sin(u * PI)
		var wave: float = sin(x * 0.018 + _time * 2.1 + sl.phase) * 3.0
		var thick: float = (6.0 + 18.0 * env) * (0.85 + 0.15 * sin(x * 0.03 + sl.phase))
		top_pts.append(Vector2(x, -2.0 + wave * 0.5))
		bot_pts.append(Vector2(x, thick + wave))
	var poly := PackedVector2Array()
	poly.append_array(top_pts)
	var bi: int = bot_pts.size() - 1
	while bi >= 0:
		poly.append(bot_pts[bi])
		bi -= 1
	draw_colored_polygon(poly, Color(0.04, 0.03, 0.06, 0.86))

	# Радужный бензиновый перелив на поверхности
	for k: int in range(5):
		var u0: float = 0.12 + float(k) * 0.16
		var cx: float = lerpf(sl.x - sl.half_w, sl.x + sl.half_w, u0) + sin(_time * 1.2 + float(k)) * 18.0
		var sheen_col: Color = Color(0.42, 0.18, 0.62, 0.34) if k % 2 == 0 else Color(0.14, 0.58, 0.52, 0.30)
		_draw_ellipse(Vector2(cx, 3.0), sl.half_w * 0.14, 4.5, sheen_col, 0.0, 10)

	# Свисающие капли вязкой нефти
	for k: int in range(7):
		var u: float = 0.1 + float(k) * 0.13
		var gx: float = lerpf(sl.x - sl.half_w, sl.x + sl.half_w, u)
		var gy: float = 18.0 + fposmod(sin(float(k) * 2.7 + _time * 0.9) * 14.0 + 14.0, 22.0)
		draw_circle(Vector2(gx, gy), 3.5 + float(k % 3) * 1.4, Color(0.06, 0.04, 0.08, 0.72))

# ------------------------------------------------------------ ОТРИСОВКА ГИГАНТСКОГО ТАНКЕРА

func _draw_tanker(t: Tanker) -> void:
	var heave: float = sin(t.phase * 0.72) * 5.0
	var base := Vector2(t.x, heave)
	var d: float = t.dir
	var hl: float = t.length * 0.5
	var dr: float = t.draft
	var deck_y: float = -112.0

	# 1. Подводная ржаво-красная часть корпуса + бульбообразный нос (VLCC!)
	var anti_foul := Color(0.48, 0.14, 0.11)
	var anti_dk := Color(0.30, 0.09, 0.08)
	var lower_hull: PackedVector2Array = _tpoly(base, [
		Vector2(-hl + 65.0, 2.0),
		Vector2(hl - 60.0, 2.0),
		Vector2(hl + 36.0, dr * 0.42),
		Vector2(hl + 44.0, dr * 0.72),
		Vector2(hl + 8.0, dr),
		Vector2(-hl + 140.0, dr),
		Vector2(-hl + 110.0, dr * 0.62),
		Vector2(-hl + 15.0, dr * 0.26)
	], d)
	draw_colored_polygon(lower_hull, anti_foul)
	# Тень киля
	var keel_band: PackedVector2Array = _tpoly(base, [
		Vector2(-hl + 140.0, dr - 26.0),
		Vector2(hl + 14.0, dr - 26.0),
		Vector2(hl + 8.0, dr),
		Vector2(-hl + 140.0, dr)
	], d)
	draw_colored_polygon(keel_band, anti_dk)

	# Руль пера за винтом и сам гребной винт
	var rudder: PackedVector2Array = _tpoly(base, [
		Vector2(-hl + 28.0, dr * 0.30),
		Vector2(-hl + 68.0, dr * 0.30),
		Vector2(-hl + 62.0, dr * 0.94),
		Vector2(-hl + 24.0, dr * 0.94)
	], d)
	draw_colored_polygon(rudder, Color(0.24, 0.10, 0.09))
	_draw_propeller(_tp(base, -hl + 88.0, dr * 0.72, d), 44.0, t.prop_angle, d)

	# 2. Верхний стальной борт (тёмный графит)
	var upper_hull: PackedVector2Array = _tpoly(base, [
		Vector2(-hl + 4.0, deck_y),
		Vector2(hl - 24.0, deck_y),
		Vector2(hl + 28.0, deck_y - 26.0),
		Vector2(hl - 18.0, 4.0),
		Vector2(-hl + 16.0, 4.0)
	], d)
	draw_colored_polygon(upper_hull, t.hull_col)

	# Светлая ватерлиния (линия Плимсоля) + ржавые подтёки + секции борта
	draw_line(_tp(base, -hl + 18.0, 2.0, d), _tp(base, hl - 22.0, 2.0, d), Color(0.88, 0.88, 0.86, 0.88), 7.0)
	draw_line(_tp(base, -hl + 12.0, deck_y + 14.0, d), _tp(base, hl - 18.0, deck_y + 14.0, d), t.stripe_col, 8.0)

	# Вертикальные сварные швы корпуса и подтёки ржавчины
	var sx: float = -hl + 140.0
	while sx < hl - 140.0:
		draw_line(_tp(base, sx, deck_y + 20.0, d), _tp(base, sx, dr * 0.85, d), Color(0.06, 0.07, 0.09, 0.30), 2.0)
		sx += 155.0

	# Якорь и клюз на носу
	var anchor_p: Vector2 = _tp(base, hl - 95.0, deck_y + 44.0, d)
	draw_circle(anchor_p, 11.0, Color(0.06, 0.07, 0.09))
	draw_line(anchor_p, anchor_p + Vector2(0.0, 28.0), Color(0.32, 0.34, 0.38), 5.0)
	draw_arc(anchor_p + Vector2(0.0, 22.0), 14.0, 0.25, PI - 0.25, 8, Color(0.32, 0.34, 0.38), 4.5)

	# Белая пена буруна у носа
	var bow_foam: Vector2 = _tp(base, hl - 22.0, 0.0, d)
	_draw_ellipse(bow_foam, 62.0, 11.0, Color(0.88, 0.96, 1.0, 0.52), 0.0, 12)

	# 3. Трубопроводы, люки и гидравлические краны на огромной палубе
	var pipe_y: float = deck_y - 12.0
	draw_line(_tp(base, -hl * 0.45, pipe_y, d), _tp(base, hl * 0.74, pipe_y, d), Color(0.68, 0.70, 0.74), 7.0)
	draw_line(_tp(base, -hl * 0.45, pipe_y - 10.0, d), _tp(base, hl * 0.74, pipe_y - 10.0, d), t.stripe_col.lightened(0.1), 5.0)
	draw_line(_tp(base, -hl * 0.45, pipe_y - 18.0, d), _tp(base, hl * 0.74, pipe_y - 18.0, d), Color(0.86, 0.72, 0.22), 4.0)

	# Палубные люки и манифолды
	for m_i: int in range(6):
		var mx: float = lerpf(-hl * 0.36, hl * 0.64, float(m_i) / 5.0)
		var hatch: PackedVector2Array = _tpoly(base, [
			Vector2(mx - 42.0, deck_y), Vector2(mx + 42.0, deck_y),
			Vector2(mx + 36.0, deck_y - 26.0), Vector2(mx - 36.0, deck_y - 26.0)
		], d)
		draw_colored_polygon(hatch, Color(0.24, 0.27, 0.32))

	# Два палубных крана
	for cx: float in [-hl * 0.02, hl * 0.38]:
		var crane_base: PackedVector2Array = _tpoly(base, [
			Vector2(cx - 16.0, deck_y), Vector2(cx + 16.0, deck_y),
			Vector2(cx + 12.0, deck_y - 72.0), Vector2(cx - 12.0, deck_y - 72.0)
		], d)
		draw_colored_polygon(crane_base, Color(0.82, 0.66, 0.18))
		draw_line(_tp(base, cx, deck_y - 68.0, d), _tp(base, cx + 115.0, deck_y - 124.0, d), Color(0.86, 0.70, 0.20), 7.0, true)
		draw_line(_tp(base, cx + 115.0, deck_y - 124.0, d), _tp(base, cx + 115.0, deck_y - 40.0, d), Color(0.25, 0.25, 0.28), 2.2)

	# Носовая сигнальная мачта
	draw_line(_tp(base, hl * 0.85, deck_y - 18.0, d), _tp(base, hl * 0.85, deck_y - 115.0, d), Color(0.85, 0.87, 0.90), 5.0)
	draw_circle(_tp(base, hl * 0.85, deck_y - 118.0, d), 5.5, Color(1.0, 0.96, 0.82))

	# 4. Многоярусная кормовая надстройка и капитанский мостик!
	var bx0: float = -hl * 0.84
	var bx1: float = -hl * 0.50
	var super_white := Color(0.88, 0.90, 0.92)
	var super_sh := Color(0.70, 0.74, 0.78)
	for tier: int in range(4):
		var inset: float = float(tier) * 22.0
		var ty0: float = deck_y - float(tier) * 42.0
		var ty1: float = ty0 - 44.0
		var tier_poly: PackedVector2Array = _tpoly(base, [
			Vector2(bx0 + inset * 0.6, ty0), Vector2(bx1 - inset, ty0),
			Vector2(bx1 - inset, ty1), Vector2(bx0 + inset * 0.6, ty1)
		], d)
		draw_colored_polygon(tier_poly, super_white if tier % 2 == 0 else super_sh)
		# Светящиеся иллюминаторы каждого яруса
		var wx: float = bx0 + inset * 0.6 + 24.0
		while wx < bx1 - inset - 20.0:
			var win: PackedVector2Array = _tpoly(base, [
				Vector2(wx, ty1 + 12.0), Vector2(wx + 16.0, ty1 + 12.0),
				Vector2(wx + 16.0, ty1 + 26.0), Vector2(wx, ty1 + 26.0)
			], d)
			draw_colored_polygon(win, Color(1.0, 0.88, 0.48, 0.92))
			wx += 32.0

	# Выступающий козырёк ходового мостика
	var bridge_y: float = deck_y - 172.0
	var bridge_poly: PackedVector2Array = _tpoly(base, [
		Vector2(bx0 + 38.0, bridge_y), Vector2(bx1 - 24.0, bridge_y),
		Vector2(bx1 - 12.0, bridge_y - 36.0), Vector2(bx0 + 48.0, bridge_y - 36.0)
	], d)
	draw_colored_polygon(bridge_poly, Color(0.92, 0.94, 0.96))
	var glass_poly: PackedVector2Array = _tpoly(base, [
		Vector2(bx0 + 54.0, bridge_y - 10.0), Vector2(bx1 - 18.0, bridge_y - 10.0),
		Vector2(bx1 - 16.0, bridge_y - 28.0), Vector2(bx0 + 56.0, bridge_y - 28.0)
	], d)
	draw_colored_polygon(glass_poly, Color(0.16, 0.36, 0.48))

	# Радарная мачта на крыше мостика + ходовые огни
	var mast_x: float = (bx0 + bx1) * 0.5 + 10.0
	draw_line(_tp(base, mast_x, bridge_y - 36.0, d), _tp(base, mast_x, bridge_y - 125.0, d), Color(0.86, 0.88, 0.90), 5.5)
	var r_span: float = 22.0 * absf(cos(_time * 2.4))
	draw_line(_tp(base, mast_x - r_span, bridge_y - 98.0, d), _tp(base, mast_x + r_span, bridge_y - 98.0, d), Color(0.95, 0.95, 0.95), 4.0)
	draw_circle(_tp(base, mast_x, bridge_y - 128.0, d), 5.5, Color(1.0, 0.24, 0.22))

	# Массивная дымовая труба
	var fx: float = -hl * 0.73
	var funnel: PackedVector2Array = _tpoly(base, [
		Vector2(fx - 34.0, deck_y - 140.0), Vector2(fx + 34.0, deck_y - 140.0),
		Vector2(fx + 22.0, deck_y - 230.0), Vector2(fx - 26.0, deck_y - 230.0)
	], d)
	draw_colored_polygon(funnel, t.stripe_col)
	var funnel_cap: PackedVector2Array = _tpoly(base, [
		Vector2(fx - 27.0, deck_y - 210.0), Vector2(fx + 24.0, deck_y - 210.0),
		Vector2(fx + 22.0, deck_y - 232.0), Vector2(fx - 26.0, deck_y - 232.0)
	], d)
	draw_colored_polygon(funnel_cap, Color(0.14, 0.14, 0.16))

	# Оранжевая спасательная шлюпка свободного падения на корме
	var boat_p: Vector2 = _tp(base, -hl * 0.87, deck_y - 42.0, d)
	_draw_ellipse(boat_p, 26.0, 10.0, Color(0.96, 0.42, 0.12), -0.35 * d, 10)

	# Название танкера на борту
	if _font != null:
		var lbl_p: Vector2 = _tp(base, hl * 0.42, deck_y + 52.0, d)
		draw_string(_font, lbl_p - Vector2(65.0, 0.0), t.name_str, HORIZONTAL_ALIGNMENT_CENTER, 140.0, 18, Color(0.92, 0.92, 0.90, 0.88))

# ------------------------------------------------------------ ОТРИСОВКА РЫБОЛОВНОГО ТРАУЛЕРА И СЕТИ

func _draw_trawler(tr: Trawler) -> void:
	var net: Dictionary = _trawler_net_points(tr)
	var heave: float = float(net["heave"])
	var base := Vector2(tr.x, heave)
	var d: float = tr.dir
	var hl: float = tr.length * 0.5
	var dr: float = tr.draft
	var deck_y: float = -48.0

	# --- 1. ПОДВОДНАЯ ТРАЛОВАЯ СЕТЬ (или порванные лохмотья!)
	var gantry: Vector2 = net["gantry"]
	var m_top: Vector2 = net["mouth_top"]
	var m_bot: Vector2 = net["mouth_bot"]
	var pocket: Vector2 = net["pocket"]

	if tr.rip_timer > 0.0:
		# Разорванные болтающиеся обрывки сети
		for k: int in range(5):
			var off: float = (float(k) - 2.0) * 18.0
			var end_p: Vector2 = m_top.lerp(m_bot, float(k) / 4.0) + Vector2(-d * 95.0, sin(_time * 4.5 + float(k)) * 22.0 + off * 0.3)
			draw_line(gantry, end_p, Color(0.55, 0.58, 0.52, 0.55), 2.2, true)
	else:
		# Стальные ваера (тросы) от кормового портала к траловым доскам
		draw_line(gantry, m_top, Color(0.32, 0.36, 0.40, 0.82), 2.8, true)
		draw_line(gantry + Vector2(0.0, 14.0), m_bot, Color(0.32, 0.36, 0.40, 0.82), 2.8, true)

		# Прозрачный силуэт мешка сети
		var net_poly := PackedVector2Array([
			m_top,
			m_top.lerp(pocket, 0.55) + Vector2(0.0, -24.0),
			pocket + Vector2(-d * 38.0, -26.0),
			pocket + Vector2(-d * 56.0, 0.0),
			pocket + Vector2(-d * 38.0, 26.0),
			m_bot.lerp(pocket, 0.55) + Vector2(0.0, 24.0),
			m_bot
		])
		draw_colored_polygon(net_poly, Color(0.14, 0.22, 0.24, 0.36))

		# Пойманные трепыхающиеся серебристые рыбы в кутке сети!
		for fi: int in range(tr.catch_count):
			var ph: float = tr.catch_phases[fi] if fi < tr.catch_phases.size() else float(fi)
			var u: float = 0.65 + fposmod(ph * 0.21, 0.32)
			var wy: float = sin(ph * 3.1) * 18.0 + sin(_time * 9.5 + ph) * 5.0
			var fp: Vector2 = m_top.lerp(m_bot, 0.5).lerp(pocket + Vector2(-d * 24.0, 0.0), u) + Vector2(cos(_time * 6.0 + ph) * 6.0, wy)
			var fang: float = sin(_time * 11.0 + ph) * 0.45
			_draw_ellipse(fp, 13.0, 4.5, Color(0.76, 0.86, 0.92, 0.92), fang, 8)
			var tail_p: Vector2 = fp - Vector2.from_angle(fang) * 14.0
			draw_line(fp, tail_p, Color(0.58, 0.72, 0.80, 0.9), 3.0)

		# Крестообразная плетёная сетка (диагональные ромбы!)
		var mesh_col := Color(0.66, 0.72, 0.64, 0.68)
		var rings: int = 8
		for ri: int in range(rings + 1):
			var u: float = float(ri) / float(rings)
			var top_p: Vector2 = m_top.lerp(pocket + Vector2(-d * 34.0, -22.0), u)
			var bot_p: Vector2 = m_bot.lerp(pocket + Vector2(-d * 34.0, 22.0), u)
			draw_line(top_p, bot_p, mesh_col, 1.4, true)
			if ri < rings:
				var u2: float = float(ri + 1) / float(rings)
				var top_n: Vector2 = m_top.lerp(pocket + Vector2(-d * 34.0, -22.0), u2)
				var bot_n: Vector2 = m_bot.lerp(pocket + Vector2(-d * 34.0, 22.0), u2)
				for row: int in range(4):
					var v0: float = float(row) / 4.0
					var v1: float = float(row + 1) / 4.0
					draw_line(top_p.lerp(bot_p, v0), top_n.lerp(bot_n, v1), mesh_col, 1.3, true)
					draw_line(top_p.lerp(bot_p, v1), top_n.lerp(bot_n, v0), mesh_col, 1.3, true)

		# Верхняя подбора с оранжевыми поплавками + нижняя с грузилами
		draw_line(m_top, pocket + Vector2(-d * 36.0, -24.0), Color(0.84, 0.86, 0.82, 0.85), 2.5, true)
		draw_line(m_bot, pocket + Vector2(-d * 36.0, 24.0), Color(0.26, 0.28, 0.32, 0.9), 3.5, true)
		for fl_i: int in range(6):
			var fu: float = float(fl_i) / 5.0
			var fl_p: Vector2 = m_top.lerp(pocket + Vector2(-d * 30.0, -24.0), fu * 0.78)
			draw_circle(fl_p, 6.2, Color(0.96, 0.42, 0.12))
			draw_circle(fl_p + Vector2(-1.5, -1.5), 2.2, Color(1.0, 0.76, 0.48))
			var wt_p: Vector2 = m_bot.lerp(pocket + Vector2(-d * 30.0, 24.0), fu * 0.78)
			draw_circle(wt_p, 5.0, Color(0.18, 0.20, 0.24))

	# --- 2. КОРПУС ТРАУЛЕРА
	var lower_h: PackedVector2Array = _tpoly(base, [
		Vector2(-hl + 18.0, 0.0), Vector2(hl - 16.0, 0.0),
		Vector2(hl - 46.0, dr), Vector2(-hl + 44.0, dr)
	], d)
	draw_colored_polygon(lower_h, Color(0.46, 0.16, 0.13))
	_draw_propeller(_tp(base, -hl + 38.0, dr * 0.72, d), 22.0, tr.prop_angle, d)

	var upper_h: PackedVector2Array = _tpoly(base, [
		Vector2(-hl, deck_y), Vector2(hl - 16.0, deck_y),
		Vector2(hl + 14.0, deck_y - 24.0), Vector2(hl - 14.0, 3.0),
		Vector2(-hl + 14.0, 3.0)
	], d)
	draw_colored_polygon(upper_h, tr.hull_col)
	draw_line(_tp(base, -hl + 10.0, 1.0, d), _tp(base, hl - 14.0, 1.0, d), Color(0.92, 0.92, 0.90), 4.5)
	draw_line(_tp(base, -hl + 4.0, deck_y + 10.0, d), _tp(base, hl - 6.0, deck_y + 6.0, d), Color(0.90, 0.88, 0.82), 4.0)

	# Резиновые кранцы-покрышки вдоль борта
	for ti: int in range(4):
		var tx: float = lerpf(-hl * 0.55, hl * 0.45, float(ti) / 3.0)
		draw_circle(_tp(base, tx, -14.0, d), 8.5, Color(0.10, 0.10, 0.12))

	# Рубка и надстройка
	var cabin: PackedVector2Array = _tpoly(base, [
		Vector2(-hl * 0.18, deck_y), Vector2(hl * 0.42, deck_y),
		Vector2(hl * 0.36, deck_y - 76.0), Vector2(-hl * 0.14, deck_y - 76.0)
	], d)
	draw_colored_polygon(cabin, Color(0.90, 0.90, 0.88))
	var cab_win: PackedVector2Array = _tpoly(base, [
		Vector2(hl * 0.02, deck_y - 46.0), Vector2(hl * 0.36, deck_y - 46.0),
		Vector2(hl * 0.34, deck_y - 66.0), Vector2(hl * 0.04, deck_y - 66.0)
	], d)
	draw_colored_polygon(cab_win, Color(1.0, 0.88, 0.46, 0.92))

	# Дымовая труба, мачта и кормовой А-образный траловый портал
	var stack: PackedVector2Array = _tpoly(base, [
		Vector2(-hl * 0.18, deck_y - 68.0), Vector2(-hl * 0.06, deck_y - 68.0),
		Vector2(-hl * 0.09, deck_y - 102.0), Vector2(-hl * 0.21, deck_y - 102.0)
	], d)
	draw_colored_polygon(stack, Color(0.84, 0.36, 0.16))
	draw_line(_tp(base, hl * 0.18, deck_y - 76.0, d), _tp(base, hl * 0.18, deck_y - 148.0, d), Color(0.82, 0.84, 0.86), 4.0)
	draw_circle(_tp(base, hl * 0.18, deck_y - 150.0, d), 4.5, Color(1.0, 0.92, 0.54))

	# А-портал на корме
	draw_line(_tp(base, -hl * 0.88, deck_y, d), _tp(base, -hl * 0.96, deck_y - 64.0, d), Color(0.82, 0.62, 0.18), 6.0)
	draw_line(_tp(base, -hl * 0.68, deck_y, d), _tp(base, -hl * 0.96, deck_y - 64.0, d), Color(0.82, 0.62, 0.18), 5.0)
	draw_circle(_tp(base, -hl * 0.56, deck_y - 14.0, d), 14.0, Color(0.28, 0.30, 0.34))

# ------------------------------------------------------------ ОТРИСОВКА АРКТИЧЕСКОГО ЛЕДОКОЛА

func _draw_icebreaker(ib: Icebreaker) -> void:
	var heave: float = sin(ib.phase * 0.85) * 3.5
	var base := Vector2(ib.x, heave)
	var d: float = ib.dir
	var hl: float = ib.length * 0.5
	var dr: float = ib.draft
	var deck_y: float = -76.0

	# Подводный корпус с усиленным наклонным ледорезным носом!
	var lower: PackedVector2Array = _tpoly(base, [
		Vector2(-hl + 36.0, 0.0), Vector2(hl + 18.0, 0.0),
		Vector2(hl - 72.0, dr), Vector2(-hl + 58.0, dr)
	], d)
	draw_colored_polygon(lower, Color(0.14, 0.16, 0.19))
	_draw_propeller(_tp(base, -hl + 50.0, dr * 0.74, d), 28.0, ib.prop_angle, d)

	# Усиленный чёрный ледовый пояс на ватерлинии
	var belt: PackedVector2Array = _tpoly(base, [
		Vector2(-hl + 22.0, -24.0), Vector2(hl + 34.0, -24.0),
		Vector2(hl + 14.0, 14.0), Vector2(-hl + 32.0, 14.0)
	], d)
	draw_colored_polygon(belt, Color(0.11, 0.12, 0.15))

	# Ярко-оранжевый полярный борт
	var upper: PackedVector2Array = _tpoly(base, [
		Vector2(-hl + 4.0, deck_y), Vector2(hl + 12.0, deck_y - 8.0),
		Vector2(hl + 52.0, deck_y - 26.0), Vector2(hl + 32.0, -22.0),
		Vector2(-hl + 22.0, -22.0)
	], d)
	draw_colored_polygon(upper, Color(0.90, 0.32, 0.10))
	draw_line(_tp(base, -hl + 8.0, deck_y + 12.0, d), _tp(base, hl + 26.0, deck_y + 4.0, d), Color(0.96, 0.96, 0.96), 5.0)

	# Вертолётная площадка на корме + полярный вертолёт!
	var heli_pad: PackedVector2Array = _tpoly(base, [
		Vector2(-hl + 8.0, deck_y), Vector2(-hl * 0.42, deck_y),
		Vector2(-hl * 0.42, deck_y - 10.0), Vector2(-hl + 8.0, deck_y - 10.0)
	], d)
	draw_colored_polygon(heli_pad, Color(0.28, 0.32, 0.36))
	var hc: Vector2 = _tp(base, -hl * 0.70, deck_y - 28.0, d)
	_draw_ellipse(hc, 28.0, 11.0, Color(0.94, 0.95, 0.96), 0.0, 10)
	_draw_ellipse(hc + Vector2(d * 10.0, -2.0), 10.0, 6.0, Color(0.20, 0.44, 0.62), 0.0, 8)
	draw_line(hc - Vector2(d * 24.0, 0.0), hc - Vector2(d * 56.0, 6.0), Color(0.90, 0.32, 0.12), 5.0)
	draw_line(hc + Vector2(-42.0, -16.0), hc + Vector2(42.0, -16.0), Color(0.18, 0.20, 0.24), 3.0)

	# Белая многоярусная полярная надстройка
	var sup1: PackedVector2Array = _tpoly(base, [
		Vector2(-hl * 0.36, deck_y), Vector2(hl * 0.44, deck_y),
		Vector2(hl * 0.36, deck_y - 68.0), Vector2(-hl * 0.32, deck_y - 68.0)
	], d)
	draw_colored_polygon(sup1, Color(0.92, 0.94, 0.96))
	var sup2: PackedVector2Array = _tpoly(base, [
		Vector2(-hl * 0.16, deck_y - 68.0), Vector2(hl * 0.36, deck_y - 68.0),
		Vector2(hl * 0.30, deck_y - 118.0), Vector2(-hl * 0.12, deck_y - 118.0)
	], d)
	draw_colored_polygon(sup2, Color(0.86, 0.90, 0.94))
	# Окна мостика
	var bwin: PackedVector2Array = _tpoly(base, [
		Vector2(hl * 0.02, deck_y - 84.0), Vector2(hl * 0.33, deck_y - 84.0),
		Vector2(hl * 0.31, deck_y - 104.0), Vector2(hl * 0.02, deck_y - 104.0)
	], d)
	draw_colored_polygon(bwin, Color(1.0, 0.90, 0.50, 0.94))

	# Труба и радарная башня
	var stack: PackedVector2Array = _tpoly(base, [
		Vector2(-hl * 0.22, deck_y - 68.0), Vector2(-hl * 0.04, deck_y - 68.0),
		Vector2(-hl * 0.08, deck_y - 148.0), Vector2(-hl * 0.24, deck_y - 148.0)
	], d)
	draw_colored_polygon(stack, Color(0.90, 0.32, 0.10))
	draw_line(_tp(base, hl * 0.14, deck_y - 118.0, d), _tp(base, hl * 0.14, deck_y - 196.0, d), Color(0.22, 0.24, 0.28), 6.0)
	var rw: float = 24.0 * absf(cos(ib.radar_angle))
	draw_line(_tp(base, hl * 0.14 - rw, deck_y - 178.0, d), _tp(base, hl * 0.14 + rw, deck_y - 178.0, d), Color(0.96, 0.96, 0.98), 4.5)

	# Мощный луч прожектора на носу!
	var lamp: Vector2 = _tp(base, hl * 0.32, deck_y - 102.0, d)
	var cone := PackedVector2Array([
		lamp,
		lamp + Vector2(d * 520.0, -55.0),
		lamp + Vector2(d * 540.0, 145.0)
	])
	draw_colored_polygon(cone, Color(0.90, 0.96, 1.0, 0.16))
	draw_circle(lamp, 6.5, Color(1.0, 0.98, 0.85))

# ------------------------------------------------------------ ОТРИСОВКА НАУЧНОГО СУДНА И БАТИСКАФА

func _draw_research_complex(r: ResearchComplex) -> void:
	var heave: float = sin(r.ship_phase * 0.95) * 4.0
	var ship_base := Vector2(r.ship_x, heave)
	var hl: float = r.ship_length * 0.5
	var crane_tip := Vector2(r.ship_x - hl * 0.72, -108.0 + heave)
	var sub_shackle := r.sub_pos + Vector2(0.0, -54.0)

	# 1. Тяжёлый стальной кабель-трос (рисуем только видимый по Y отрезок!)
	var y_top: float = maxf(crane_tip.y, _cam_pos.y - _view_half.y - 320.0)
	var y_bot: float = minf(sub_shackle.y, _cam_pos.y + _view_half.y + 320.0)
	if y_bot > y_top:
		var total_h: float = maxf(1.0, sub_shackle.y - crane_tip.y)
		var segs: int = 12
		var pts := PackedVector2Array()
		for i: int in range(segs + 1):
			var cy: float = lerpf(y_top, y_bot, float(i) / float(segs))
			var u: float = clampf((cy - crane_tip.y) / total_h, 0.0, 1.0)
			var cx: float = lerpf(crane_tip.x, sub_shackle.x, u) + sin(u * PI) * sin(_time * 0.5 + cy * 0.001) * 18.0
			pts.append(Vector2(cx, cy))
		draw_polyline(pts, Color(0.46, 0.52, 0.58, 0.78), 3.2, true)

	# 2. Научно-исследовательское судно на поверхности
	if absf(_cam_pos.y) < _view_half.y + 800.0:
		var lower: PackedVector2Array = _tpoly(ship_base, [
			Vector2(-hl + 24.0, 0.0), Vector2(hl - 20.0, 0.0),
			Vector2(hl - 52.0, r.ship_draft), Vector2(-hl + 44.0, r.ship_draft)
		], 1.0)
		draw_colored_polygon(lower, Color(0.14, 0.44, 0.56))
		var upper: PackedVector2Array = _tpoly(ship_base, [
			Vector2(-hl, -58.0), Vector2(hl - 16.0, -58.0),
			Vector2(hl + 18.0, -76.0), Vector2(hl - 18.0, 3.0), Vector2(-hl + 18.0, 3.0)
		], 1.0)
		draw_colored_polygon(upper, Color(0.92, 0.94, 0.96))
		draw_line(_tp(ship_base, -hl + 12.0, -24.0, 1.0), _tp(ship_base, hl - 4.0, -24.0, 1.0), Color(0.12, 0.56, 0.68), 8.0)
		draw_line(_tp(ship_base, -hl + 12.0, -14.0, 1.0), _tp(ship_base, hl - 8.0, -14.0, 1.0), Color(0.95, 0.46, 0.14), 4.0)

		# Надстройка, белый купол радара и кормовой кран-лебёдка
		var lab: PackedVector2Array = _tpoly(ship_base, [
			Vector2(-hl * 0.18, -58.0), Vector2(hl * 0.46, -58.0),
			Vector2(hl * 0.40, -142.0), Vector2(-hl * 0.12, -142.0)
		], 1.0)
		draw_colored_polygon(lab, Color(0.88, 0.92, 0.95))
		draw_colored_polygon(_tpoly(ship_base, [
			Vector2(hl * 0.04, -108.0), Vector2(hl * 0.40, -108.0),
			Vector2(hl * 0.38, -128.0), Vector2(hl * 0.04, -128.0)
		], 1.0), Color(1.0, 0.90, 0.54))
		# Спутниковый купол (radome)
		draw_circle(_tp(ship_base, hl * 0.14, -162.0, 1.0), 18.0, Color(0.96, 0.97, 0.99))
		# Кран лебёдки на корме
		draw_line(_tp(ship_base, -hl * 0.56, -58.0, 1.0), crane_tip, Color(0.94, 0.52, 0.14), 7.5)
		draw_line(_tp(ship_base, -hl * 0.84, -58.0, 1.0), crane_tip, Color(0.94, 0.52, 0.14), 6.5)
		draw_circle(_tp(ship_base, -hl * 0.46, -72.0, 1.0), 16.0, Color(0.24, 0.28, 0.34))

	# 3. Глубоководный жёлтый БАТИСКАФ в Марианской впадине!
	if absf(r.sub_pos.y - _cam_pos.y) < _view_half.y + 700.0:
		var sp: Vector2 = r.sub_pos
		var sf: float = r.sub_facing
		var ang: float = r.sub_light_angle

		# Двойные мощные лучи прожекторов в кромешной тьме бездны
		for beam_i: int in range(2):
			var ba: float = ang + (0.14 if beam_i == 1 else -0.06)
			var l_src: Vector2 = sp + Vector2(sf * 58.0, -6.0 + float(beam_i) * 24.0)
			var bdir := Vector2(sf * cos(ba), sin(ba))
			var perp := Vector2(-bdir.y, bdir.x)
			var cone := PackedVector2Array([
				l_src,
				l_src + bdir * 520.0 + perp * 125.0,
				l_src + bdir * 520.0 - perp * 125.0
			])
			draw_colored_polygon(cone, Color(0.84, 0.96, 1.0, 0.16))
			var inner_cone := PackedVector2Array([
				l_src,
				l_src + bdir * 340.0 + perp * 58.0,
				l_src + bdir * 340.0 - perp * 58.0
			])
			draw_colored_polygon(inner_cone, Color(0.96, 1.0, 0.88, 0.18))

		# Стальная рама-салазки и манипуляторы
		draw_line(sp + Vector2(-58.0, 56.0), sp + Vector2(62.0, 56.0), Color(0.22, 0.24, 0.28), 7.0)
		draw_line(sp + Vector2(-42.0, 32.0), sp + Vector2(-46.0, 56.0), Color(0.26, 0.28, 0.32), 5.0)
		draw_line(sp + Vector2(36.0, 32.0), sp + Vector2(44.0, 56.0), Color(0.26, 0.28, 0.32), 5.0)
		# Шарнирная рука-манипулятор
		var arm_j: Vector2 = sp + Vector2(sf * 74.0, 40.0 + sin(_time * 1.4) * 5.0)
		var arm_t: Vector2 = arm_j + Vector2(sf * 34.0, 12.0 + cos(_time * 1.8) * 6.0)
		draw_line(sp + Vector2(sf * 44.0, 34.0), arm_j, Color(0.56, 0.60, 0.64), 5.0, true)
		draw_line(arm_j, arm_t, Color(0.72, 0.76, 0.80), 4.0, true)
		draw_circle(arm_j, 4.5, Color(0.92, 0.42, 0.14))

		# Верхний ярко-жёлтый поплавковый корпус
		_draw_ellipse(sp + Vector2(0.0, -14.0), 86.0, 34.0, Color(0.96, 0.78, 0.12), 0.0, 18)
		_draw_ellipse(sp + Vector2(0.0, -24.0), 74.0, 15.0, Color(1.0, 0.88, 0.34), 0.0, 14)
		# Тёмная полоса и рубка-люк сверху
		draw_line(sp + Vector2(-74.0, -10.0), sp + Vector2(74.0, -10.0), Color(0.16, 0.18, 0.22), 7.0)
		var tower := PackedVector2Array([
			sp + Vector2(-18.0, -44.0), sp + Vector2(18.0, -44.0),
			sp + Vector2(14.0, -64.0), sp + Vector2(-14.0, -64.0)
		])
		draw_colored_polygon(tower, Color(0.94, 0.56, 0.10))

		# Сферическая титановая гондола с ярким иллюминатором!
		var sphere_c: Vector2 = sp + Vector2(sf * 16.0, 24.0)
		draw_circle(sphere_c, 32.0, Color(0.84, 0.66, 0.10))
		draw_circle(sphere_c, 28.0, Color(0.96, 0.80, 0.16))
		var win_c: Vector2 = sphere_c + Vector2(sf * 13.0, -2.0)
		draw_circle(win_c, 15.0, Color(0.18, 0.22, 0.28))
		draw_circle(win_c, 12.0, Color(0.68, 0.94, 1.0, 0.95))
		draw_circle(win_c + Vector2(sf * -2.0, -3.0), 4.5, Color(1.0, 1.0, 1.0, 0.85))
		# Кормовой движитель
		_draw_ellipse(sp + Vector2(-sf * 78.0, -8.0), 12.0, 18.0, Color(0.24, 0.26, 0.30), 0.0, 10)
		# Светодиоды-фары
		draw_circle(sp + Vector2(sf * 58.0, -6.0), 6.0, Color(1.0, 0.98, 0.82))
		draw_circle(sp + Vector2(sf * 58.0, 18.0), 6.0, Color(1.0, 0.98, 0.82))

# ------------------------------------------------------------ ОТРИСОВКА ЛОДОК И РЫБАКОВ

func _draw_angler(a: AnglerSpot) -> void:
	var wave: float = 0.0 if a.is_pier else sin(a.phase * 1.9) * 3.2
	var base := Vector2(a.x, -24.0 if a.is_pier else wave)
	var d: float = a.dir
	var rock: float = a.rock_impulse * sin(_time * 10.0)

	# 1. Лодка (или ящик/табурет на причале)
	if a.is_pier:
		var box := PackedVector2Array([
			base + Vector2(-18.0, -4.0), base + Vector2(18.0, -4.0),
			base + Vector2(18.0, -20.0), base + Vector2(-18.0, -20.0)
		])
		draw_colored_polygon(box, Color(0.42, 0.28, 0.16))
		# Ведро для улова рядом
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-d * 30.0 - 8.0, -4.0), base + Vector2(-d * 30.0 + 8.0, -4.0),
			base + Vector2(-d * 30.0 + 10.0, -20.0), base + Vector2(-d * 30.0 - 10.0, -20.0)
		]), Color(0.64, 0.68, 0.72))
	else:
		var hull: PackedVector2Array = _tpoly(base, [
			Vector2(-68.0, -22.0 + rock * 24.0),
			Vector2(66.0, -24.0 - rock * 24.0),
			Vector2(78.0, -14.0 - rock * 24.0),
			Vector2(54.0, 12.0 - rock * 14.0),
			Vector2(-56.0, 12.0 + rock * 14.0)
		], d)
		draw_colored_polygon(hull, a.boat_col)
		var trim: PackedVector2Array = _tpoly(base, [
			Vector2(-68.0, -22.0 + rock * 24.0),
			Vector2(78.0, -14.0 - rock * 24.0),
			Vector2(74.0, -8.0 - rock * 24.0),
			Vector2(-64.0, -15.0 + rock * 24.0)
		], d)
		draw_colored_polygon(trim, a.boat_col.lightened(0.25))
		if a.style == "motor":
			# Подвесной мотор на корме
			draw_colored_polygon(_tpoly(base, [
				Vector2(-74.0, -26.0), Vector2(-60.0, -26.0),
				Vector2(-60.0, -8.0), Vector2(-74.0, -8.0)
			], d), Color(0.18, 0.20, 0.24))
			draw_line(_tp(base, -68.0, -8.0, d), _tp(base, -68.0, 18.0, d), Color(0.24, 0.26, 0.30), 5.0)
		elif a.style == "tropical":
			# Солнечный тент над тропической лодкой
			draw_line(_tp(base, -34.0, -20.0, d), _tp(base, -34.0, -76.0, d), Color(0.84, 0.84, 0.86), 3.0)
			draw_line(_tp(base, 24.0, -20.0, d), _tp(base, 24.0, -76.0, d), Color(0.84, 0.84, 0.86), 3.0)
			draw_line(_tp(base, -42.0, -76.0, d), _tp(base, 32.0, -76.0, d), Color(0.95, 0.44, 0.18), 7.0)
		elif a.style == "swamp":
			# Тёплый фонарь на шесте болотной лодки
			var lp: Vector2 = _tp(base, -44.0, -44.0, d)
			draw_line(_tp(base, -44.0, -18.0, d), lp, Color(0.32, 0.24, 0.16), 3.0)
			draw_circle(lp + Vector2(0.0, 4.0), 6.0, Color(1.0, 0.82, 0.34))

	# 2. Силуэт рыбака в шляпе!
	var hip: Vector2 = base + Vector2(d * 8.0, -20.0)
	var shoulder: Vector2 = hip + Vector2(d * 2.0, -26.0)
	var head: Vector2 = shoulder + Vector2(d * 2.0, -12.0)
	var hand: Vector2 = shoulder + Vector2(d * 18.0, 2.0)
	# Туловище и руки
	draw_line(hip, shoulder, a.shirt_col, 13.0, true)
	draw_line(shoulder, hand, a.shirt_col.lightened(0.1), 5.5, true)
	# Голова и широкополая рыбацкая шляпа
	draw_circle(head, 7.5, Color(0.90, 0.72, 0.56))
	draw_line(head + Vector2(-14.0, -5.0), head + Vector2(14.0, -5.0), a.hat_col, 4.0, true)
	_draw_ellipse(head + Vector2(0.0, -9.0), 8.5, 4.5, a.hat_col.darkened(0.12), 0.0, 10)

	# 3. Удочка, изогнутая леска, поплавок и блестящий крючок с наживкой!
	var rod_mid: Vector2 = hand.lerp(a.rod_tip, 0.52) + Vector2(0.0, -14.0 if not a.hooked_player else -4.0)
	draw_polyline(PackedVector2Array([hand, rod_mid, a.rod_tip]), Color(0.28, 0.22, 0.14), 3.2, true)

	if a.hook_cd <= 0.0 or a.hooked_player:
		# Леска над водой -> поплавок -> леска под водой -> крючок
		var air_mid: Vector2 = a.rod_tip.lerp(a.bobber_pos, 0.5) + Vector2(-d * 6.0, 12.0 if not a.hooked_player else 2.0)
		draw_polyline(PackedVector2Array([a.rod_tip, air_mid, a.bobber_pos]), Color(0.88, 0.94, 0.98, 0.65), 1.4, true)
		var sub_mid: Vector2 = a.bobber_pos.lerp(a.hook_pos, 0.5) + Vector2(sin(_time * 1.8 + a.phase) * 8.0, 0.0)
		draw_polyline(PackedVector2Array([a.bobber_pos, sub_mid, a.hook_pos]), Color(0.82, 0.92, 0.98, 0.55), 1.3, true)

		# Красно-белый поплавок на воде
		draw_circle(a.bobber_pos + Vector2(0.0, -3.0), 5.5, Color(0.94, 0.18, 0.16))
		draw_circle(a.bobber_pos + Vector2(0.0, 2.0), 5.2, Color(0.96, 0.96, 0.96))

		# Блестящий металлический крючок + розовая приманка (если не в пасти игрока)
		if not a.hooked_player:
			var hp: Vector2 = a.hook_pos
			var glint: float = 0.45 + 0.55 * sin(_time * 5.2 + a.phase)
			draw_circle(hp, 11.0 * glint, Color(1.0, 0.96, 0.72, 0.22 * glint))
			draw_line(hp + Vector2(0.0, -9.0), hp + Vector2(0.0, 5.0), Color(0.86, 0.90, 0.95), 2.2, true)
			draw_arc(hp + Vector2(4.0, 4.0), 4.5, 0.0, PI, 8, Color(0.86, 0.90, 0.95), 2.2)
			# Наживка-червячок
			_draw_ellipse(hp + Vector2(2.0, 3.0 + sin(_time * 7.0 + a.phase) * 1.8), 6.5, 2.8, Color(0.96, 0.48, 0.52), 0.3, 8)

	# Восклицательный знак, если напуган или клюнуло!
	if a.startle_timer > 0.0 and _font != null:
		draw_string(_font, head + Vector2(-6.0, -24.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 16.0, 20, Color(1.0, 0.88, 0.22))

# ------------------------------------------------------------ ОТРИСОВКА ПЛЯЖНИКОВ И ПЛОВЦОВ

func _draw_beach_person(bp: BeachPerson) -> void:
	var fy: float = _safe_floor(bp.x)
	var p := Vector2(bp.x, fy)

	# Доска для сёрфинга, воткнутая в песок рядом
	if bp.has_surfboard:
		var bx: float = bp.x + bp.board_offset
		var by: float = _safe_floor(bx)
		var bctr := Vector2(bx, by - 22.0)
		_draw_ellipse(bctr, 7.5, 25.0, bp.board_col, 0.14 * bp.dir, 10)
		draw_line(bctr + Vector2(0.0, -20.0), bctr + Vector2(0.0, 20.0), Color(0.98, 0.98, 0.98, 0.85), 2.2)

	if bp.pose == 0:
		# Лежит на цветном пляжном полотенце
		draw_line(p + Vector2(-24.0, -1.0), p + Vector2(24.0, -1.0), bp.towel_col, 6.0)
		draw_line(p + Vector2(-14.0, -1.0), p + Vector2(14.0, -1.0), bp.towel_col.lightened(0.35), 3.0)
		draw_line(p + Vector2(-16.0, -6.0), p + Vector2(12.0, -6.0), bp.skin_col, 6.5, true)
		draw_line(p + Vector2(-4.0, -6.0), p + Vector2(6.0, -6.0), bp.suit_col, 7.0, true)
		draw_circle(p + Vector2(16.0, -8.5), 5.2, bp.skin_col)
	elif bp.pose == 1:
		# Сидит на полотенце / загорает
		draw_line(p + Vector2(-18.0, -1.0), p + Vector2(18.0, -1.0), bp.towel_col, 5.5)
		draw_line(p + Vector2(0.0, -5.0), p + Vector2(bp.dir * 14.0, -4.0), bp.skin_col, 5.0, true)
		draw_line(p + Vector2(0.0, -5.0), p + Vector2(-bp.dir * 4.0, -20.0), bp.suit_col, 8.5, true)
		draw_circle(p + Vector2(-bp.dir * 4.0, -28.0), 5.5, bp.skin_col)
	else:
		# Идёт по пляжу!
		var stride: float = sin(bp.phase * 5.2) * 7.5
		var hip := p + Vector2(0.0, -16.0)
		var sh := p + Vector2(0.0, -32.0)
		draw_line(hip, p + Vector2(stride, -1.0), bp.skin_col, 4.2, true)
		draw_line(hip, p + Vector2(-stride, -1.0), bp.skin_col.darkened(0.1), 4.2, true)
		draw_line(hip, sh, bp.suit_col, 8.5, true)
		draw_line(sh, sh + Vector2(-stride * 0.8, 12.0), bp.skin_col, 3.6, true)
		draw_circle(sh + Vector2(0.0, -7.5), 5.5, bp.skin_col)

func _draw_swimmer(sw: Swimmer) -> void:
	var p: Vector2 = sw.pos
	var d: float = sw.dir
	var rate: float = 11.0 if sw.panic_timer > 0.0 else 5.0
	var kick: float = sin(sw.phase * rate) * 7.5
	var stroke: float = cos(sw.phase * rate)
	var tint: Color = Color(1.0, 0.35, 0.35) if sw.flash_timer > 0.0 else Color.WHITE
	var skin: Color = sw.skin_col * tint
	var suit: Color = sw.suit_col * tint

	# Кроль: горизонтальное тело, бьющие ноги, гребущие руки!
	var torso_back := p + Vector2(-d * 14.0, 3.0)
	var torso_front := p + Vector2(d * 10.0, -2.0)
	# Ноги
	draw_line(torso_back, torso_back + Vector2(-d * 16.0, kick), skin, 4.2, true)
	draw_line(torso_back, torso_back + Vector2(-d * 15.0, -kick), skin.darkened(0.12), 4.2, true)
	# Туловище в купальнике
	draw_line(torso_back, torso_front, suit, 8.5, true)
	# Надувной круг (если есть)
	if sw.has_ring:
		_draw_ellipse(p + Vector2(0.0, -2.0), 14.0, 6.5, sw.ring_col, 0.0, 12)
	# Гребок рукой
	var arm_end := torso_front + Vector2(d * (8.0 + stroke * 10.0), -6.0 + sin(sw.phase * rate) * 9.0)
	draw_line(torso_front, arm_end, skin, 3.8, true)
	# Голова над водой
	var head := torso_front + Vector2(d * 7.0, -6.0)
	draw_circle(head, 6.0, skin)
	draw_arc(head + Vector2(0.0, -1.0), 5.8, PI, TAU, 8, Color(0.22, 0.16, 0.12), 3.0)

	# Брызги пены вокруг пловца
	draw_line(p + Vector2(-22.0, -6.0), p + Vector2(22.0, -6.0), Color(0.92, 0.98, 1.0, 0.45), 2.5, true)
	if sw.panic_timer > 0.0 and _font != null:
		draw_string(_font, head + Vector2(-6.0, -18.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 16.0, 18, Color(1.0, 0.25, 0.22))

# ------------------------------------------------------------ ОТРИСОВКА ДАЙВЕРОВ И ГАРПУНОВ

func _draw_diver(dv: Diver) -> void:
	var p: Vector2 = dv.pos
	var ang: float = dv.aim_angle
	var fwd := Vector2.from_angle(ang)
	var up_sign: float = -1.0 if cos(ang) >= 0.0 else 1.0
	var up := Vector2(-fwd.y, fwd.x) * up_sign
	var kick: float = sin(dv.phase * (9.5 if dv.alerted else 4.8)) * 9.5

	# 1. Объёмный луч подводного фонарика!
	var lamp_p: Vector2 = p + fwd * 28.0 - up * 5.0
	var perp := Vector2(-fwd.y, fwd.x)
	var cone_len: float = 340.0 if dv.photo_flash <= 0.0 else 440.0
	var cone_alpha: float = 0.16 if dv.photo_flash <= 0.0 else 0.44
	var cone := PackedVector2Array([
		lamp_p,
		lamp_p + fwd * cone_len + perp * 95.0,
		lamp_p + fwd * cone_len - perp * 95.0
	])
	draw_colored_polygon(cone, Color(0.84, 0.96, 1.0, cone_alpha))
	var inner := PackedVector2Array([
		lamp_p,
		lamp_p + fwd * (cone_len * 0.65) + perp * 42.0,
		lamp_p + fwd * (cone_len * 0.65) - perp * 42.0
	])
	draw_colored_polygon(inner, Color(0.96, 1.0, 0.95, cone_alpha * 1.15))

	# Прицельный луч гарпунщика перед выстрелом
	if dv.armed and dv.aim_telegraph > 0.08:
		var t_a: float = clampf(dv.aim_telegraph / 0.55, 0.2, 0.9)
		draw_line(p + fwd * 36.0, p + fwd * 320.0, Color(1.0, 0.28, 0.22, t_a * 0.65), 1.8, true)

	var tint: Color = Color(1.0, 0.35, 0.35) if dv.flash_timer > 0.0 else Color.WHITE
	var suit_c: Color = Color(0.11, 0.14, 0.20) * tint
	var accent_c: Color = dv.suit_accent * tint

	# 2. Ноги и подвижные ласты!
	var hip: Vector2 = p - fwd * 14.0
	var sh: Vector2 = p + fwd * 12.0
	var foot1: Vector2 = hip - fwd * 22.0 + up * kick
	var foot2: Vector2 = hip - fwd * 20.0 - up * kick
	draw_line(hip, foot1, suit_c, 6.2, true)
	draw_line(hip, foot2, suit_c.darkened(0.2), 6.0, true)
	# Ласты
	var fin1 := PackedVector2Array([foot1, foot1 - fwd * 18.0 + up * 5.0, foot1 - fwd * 18.0 - up * 5.0])
	var fin2 := PackedVector2Array([foot2, foot2 - fwd * 17.0 + up * 4.5, foot2 - fwd * 17.0 - up * 4.5])
	draw_colored_polygon(fin1, accent_c)
	draw_colored_polygon(fin2, accent_c.darkened(0.25))

	# 3. Жёлтый баллон акваланга за спиной!
	var tank_ctr: Vector2 = p - fwd * 2.0 + up * 10.5
	_draw_ellipse(tank_ctr, 14.0, 5.2, Color(0.96, 0.78, 0.14) * tint, ang, 10)
	draw_circle(tank_ctr + fwd * 13.0, 3.2, Color(0.76, 0.80, 0.84))

	# 4. Гидрокостюм, грузовой пояс, голова и маска
	draw_line(hip, sh, suit_c, 12.0, true)
	draw_line(hip + fwd * 4.0, sh - fwd * 3.0, accent_c, 3.4, true)
	var head: Vector2 = sh + fwd * 9.5
	draw_circle(head, 7.6, Color(0.10, 0.12, 0.16) * tint)
	# Голубое стекло маски
	var mask_p: Vector2 = head + fwd * 4.5 - up * 1.5
	_draw_ellipse(mask_p, 4.0, 5.2, Color(0.55, 0.90, 1.0), ang, 8)

	# 5. Рука с фонарём + гарпунное ружьё (у вооружённого) или подводная камера
	var hand_p: Vector2 = sh + fwd * 16.0 - up * 5.5
	draw_line(sh, hand_p, suit_c, 4.8, true)
	if dv.armed:
		# Гарпунное ружьё и стальной наконечник
		draw_line(hand_p - fwd * 6.0, hand_p + fwd * 30.0, Color(0.24, 0.26, 0.30), 4.2, true)
		if dv.fire_cd < 1.2:
			draw_line(hand_p + fwd * 24.0, hand_p + fwd * 44.0, Color(0.88, 0.92, 0.96), 2.4, true)
			draw_circle(hand_p + fwd * 44.0, 2.8, Color(0.95, 0.36, 0.24))
	else:
		# Подводный фонарь/камера
		draw_circle(hand_p + fwd * 4.0, 4.2, Color(0.92, 0.96, 1.0))

	# Полоска HP при ранении
	if dv.hp < dv.max_hp:
		var ratio: float = clampf(dv.hp / maxf(1.0, dv.max_hp), 0.0, 1.0)
		var bar_p := p + Vector2(-22.0, -30.0)
		draw_rect(Rect2(bar_p, Vector2(44.0, 5.0)), Color(0.08, 0.08, 0.10, 0.8))
		draw_rect(Rect2(bar_p, Vector2(44.0 * ratio, 5.0)), Color(0.95, 0.28, 0.26))

func _draw_harpoon(h: Harpoon) -> void:
	var dir_v: Vector2 = h.vel.normalized()
	var tail: Vector2 = h.pos - dir_v * 34.0
	# Тонкий линь гарпуна
	draw_line(h.origin, tail, Color(0.84, 0.92, 0.98, 0.42), 1.3, true)
	# Стальное древко и зазубренный наконечник
	draw_line(tail, h.pos, Color(0.88, 0.92, 0.96), 3.0, true)
	var perp := Vector2(-dir_v.y, dir_v.x)
	var tip := PackedVector2Array([
		h.pos + dir_v * 8.0,
		h.pos - dir_v * 5.0 + perp * 4.5,
		h.pos - dir_v * 2.0,
		h.pos - dir_v * 5.0 - perp * 4.5
	])
	draw_colored_polygon(tip, Color(0.98, 0.34, 0.24))

# ------------------------------------------------------------ ОТРИСОВКА ЧАЕК

func _draw_seagull(g: Seagull) -> void:
	var p: Vector2 = g.pos
	var d: float = g.dir
	var sc: float = g.scale_s
	var flap: float = -3.0 if g.gliding else sin(g.phase * 11.5) * 12.0

	# Дальнее крыло
	var w_back_mid := p + Vector2(-d * 5.0 * sc, (-7.0 + flap * 0.7) * sc)
	var w_back_tip := p + Vector2(-d * 18.0 * sc, (-5.0 + flap * 1.15) * sc)
	draw_polyline(PackedVector2Array([p, w_back_mid, w_back_tip]), Color(0.76, 0.80, 0.86), 3.2 * sc, true)
	draw_line(w_back_mid.lerp(w_back_tip, 0.6), w_back_tip, Color(0.18, 0.20, 0.24), 2.8 * sc, true)

	# Белое обтекаемое тело и клюв
	_draw_ellipse(p, 11.0 * sc, 4.0 * sc, Color(0.96, 0.97, 0.99), 0.0, 10)
	draw_line(p + Vector2(d * 10.0 * sc, -1.0 * sc), p + Vector2(d * 16.0 * sc, 0.5 * sc), Color(0.96, 0.74, 0.16), 2.4 * sc, true)

	# Ближнее крыло с тёмным кончиком
	var w_mid := p + Vector2(-d * 2.0 * sc, (-8.0 + flap * 0.85) * sc)
	var w_tip := p + Vector2(-d * 19.0 * sc, (-4.0 + flap * 1.35) * sc)
	draw_polyline(PackedVector2Array([p + Vector2(d * 2.0 * sc, 0.0), w_mid, w_tip]), Color(0.90, 0.92, 0.95), 3.8 * sc, true)
	draw_line(w_mid.lerp(w_tip, 0.62), w_tip, Color(0.15, 0.17, 0.20), 3.2 * sc, true)
