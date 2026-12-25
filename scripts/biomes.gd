class_name Biomes
extends RefCounted
## Глобальная разметка масштабного мира (120 км x 11 км глубины): биомы, солёность, температура, течения, реалистичная палитра.

const WORLD_W := 120000.0
const BOTTOM := 16800.0
const DEPTH_TO_M := 0.712 # пиксели -> метры (дно впадины ~15 500 px ≈ 11 036 м)
const PX_PER_M := 30.0    # реалистичный масштаб существ: 30 px = 1 метр

enum {FRESH, SWAMP, ESTUARY, REEF, KELP, OPEN, TRENCH, ARCTIC}

const NAMES := [
	"Пресное озеро", "Болото и мангры", "Эстуарий", "Коралловый риф",
	"Лес ламинарии", "Тихий океан", "Марианская впадина", "Ледяной океан"]

const SEGMENTS := [
	[-99999.0, FRESH], [16000.0, SWAMP], [30000.0, ESTUARY], [36000.0, REEF],
	[52000.0, KELP], [64000.0, OPEN], [73000.0, TRENCH], [85000.0, OPEN], [98000.0, ARCTIC]]

# Острова и пляжи: [center_x, half_width, peak_height_above_water, kind, title]
const ISLANDS := [
	[23000.0, 950.0, 95.0, "swamp", "Болотный островок"],
	[42800.0, 1950.0, 185.0, "tropical", "Солнечный пляж"],
	[58400.0, 1300.0, 235.0, "lighthouse", "Остров Маяка"],
	[91500.0, 900.0, 110.0, "atoll", "Тихоокеанский атолл"],
	[112100.0, 1450.0, 220.0, "arctic", "Полярная станция"]]

static func biome_at(x: float) -> int:
	var b: int = FRESH
	for s in SEGMENTS:
		if x >= float(s[0]):
			b = int(s[1])
	return b

static func salinity(x: float) -> float:
	if x < 29500.0:
		return 0.0
	return smoothstep(29500.0, 36000.0, x)

static func is_arctic_cold(x: float) -> bool:
	return x > 99500.0

static func pressure_atm(y: float) -> float:
	var m: float = maxf(0.0, y * DEPTH_TO_M)
	return 1.0 + m / 10.0

static func temperature(x: float, y: float) -> float:
	var t := 16.0
	var b := biome_at(x)
	match b:
		SWAMP: t = 25.0
		ESTUARY: t = 20.0
		REEF: t = 27.5
		KELP: t = 13.0
		OPEN, TRENCH: t = 21.0
		ARCTIC: t = -1.7
	if x > 97000.0 and x < 101500.0:
		t = lerpf(13.0, -1.7, (x - 97000.0) / 4500.0)
	# Реалистичный термоклин (резкое охлаждение ниже 200-1000 м)
	if y > 280.0:
		t = lerpf(t, 1.8, clampf((y - 280.0) / 1850.0, 0.0, 1.0))
	return t

## Океанические течения (добавляют хардкор и реализм в эстуарии, открытом океане и у впадины)
static func current_at(x: float, y: float, time_s: float) -> Vector2:
	if y <= 5.0:
		return Vector2.ZERO
	var b := biome_at(x)
	match b:
		ESTUARY:
			# Приливно-отливное течение в устье реки
			var tide := sin(time_s * 0.08) * 32.0 + 18.0
			return Vector2(tide, sin(x * 0.002 + time_s * 0.5) * 4.0)
		OPEN:
			# Поверхностный пассат и глубинное противотечение
			var dir := 1.0 if y < 800.0 else -0.65
			var spd := (24.0 + 14.0 * sin(time_s * 0.15 + y * 0.002)) * dir
			return Vector2(spd, sin(x * 0.001 + time_s * 0.4) * 5.0)
		TRENCH:
			if y > 9000.0:
				return Vector2(sin(y * 0.003 + time_s * 0.3) * 14.0, -8.0)
			return Vector2(sin(y * 0.002 + time_s * 0.25) * 18.0, 4.0)
		ARCTIC:
			return Vector2(-18.0 + sin(time_s * 0.2) * 10.0, 0.0)
		KELP:
			return Vector2(sin(time_s * 0.55 + x * 0.001) * 18.0, 0.0)
		_:
			return Vector2(sin(time_s * 0.3 + x * 0.001) * 6.0, 0.0)

static func zone_name(y: float) -> String:
	var m := y * DEPTH_TO_M
	if y < 0.0:
		return "Поверхность / Суша"
	if m < 200.0:
		return "Эпипелагиаль (Солнечная)"
	if m < 1000.0:
		return "Мезопелагиаль (Сумеречная)"
	if m < 4000.0:
		return "Батипелагиаль (Полночная)"
	if m < 6000.0:
		return "Абиссопелагиаль (Бездна)"
	return "Хадаль (Марианская бездна)"

static func display_name(x: float, y: float) -> String:
	for isl in ISLANDS:
		if absf(x - float(isl[0])) < float(isl[1]) * 1.15 and y < 500.0:
			return String(isl[4])
	var b := biome_at(x)
	if b == OPEN and y > 2800.0:
		return "Абиссальная равнина"
	return NAMES[b]

# ---------------------------------------------------------------- реалистичные хардкорные цвета
static var _shallow: Gradient
static var _deep: Gradient
static var _ground: Gradient

static func _make_gradient(pts: Array) -> Gradient:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for p in pts:
		offs.append(clampf((float(p[0]) + 2400.0) / (WORLD_W + 4800.0), 0.0, 1.0))
		cols.append(p[1])
	g.offsets = offs
	g.colors = cols
	return g

static func shallow_gradient() -> Gradient:
	if _shallow == null:
		# Более естественная, суровая и глубокая документальная палитра
		_shallow = _make_gradient([
			[-2400.0, Color(0.18, 0.42, 0.38)], [14500.0, Color(0.16, 0.38, 0.34)],
			[17500.0, Color(0.22, 0.26, 0.11)], [28800.0, Color(0.20, 0.24, 0.10)],
			[33000.0, Color(0.14, 0.34, 0.34)], [37500.0, Color(0.06, 0.48, 0.60)],
			[50500.0, Color(0.07, 0.44, 0.56)], [54000.0, Color(0.06, 0.32, 0.38)],
			[62500.0, Color(0.05, 0.28, 0.40)], [67000.0, Color(0.03, 0.24, 0.46)],
			[96000.0, Color(0.03, 0.22, 0.44)], [101000.0, Color(0.22, 0.38, 0.48)],
			[122400.0, Color(0.25, 0.42, 0.52)]])
	return _shallow

static func deep_gradient() -> Gradient:
	if _deep == null:
		_deep = _make_gradient([
			[-2400.0, Color(0.02, 0.10, 0.12)], [14500.0, Color(0.02, 0.10, 0.12)],
			[17500.0, Color(0.07, 0.08, 0.03)], [28800.0, Color(0.07, 0.08, 0.03)],
			[33000.0, Color(0.03, 0.10, 0.12)], [37500.0, Color(0.01, 0.12, 0.26)],
			[54000.0, Color(0.01, 0.09, 0.16)], [67000.0, Color(0.005, 0.04, 0.12)],
			[96000.0, Color(0.005, 0.04, 0.12)], [101000.0, Color(0.015, 0.07, 0.14)],
			[122400.0, Color(0.015, 0.07, 0.14)]])
	return _deep

static func ground_gradient() -> Gradient:
	if _ground == null:
		_ground = _make_gradient([
			[-2400.0, Color(0.46, 0.40, 0.28)], [15000.0, Color(0.42, 0.38, 0.26)],
			[17000.0, Color(0.18, 0.15, 0.09)], [29200.0, Color(0.19, 0.16, 0.10)],
			[33500.0, Color(0.36, 0.32, 0.24)], [37500.0, Color(0.84, 0.76, 0.56)],
			[50500.0, Color(0.76, 0.70, 0.52)], [53500.0, Color(0.34, 0.33, 0.28)],
			[63500.0, Color(0.28, 0.27, 0.26)], [73000.0, Color(0.18, 0.17, 0.19)],
			[85500.0, Color(0.18, 0.18, 0.20)], [96500.0, Color(0.28, 0.30, 0.32)],
			[102000.0, Color(0.40, 0.45, 0.50)], [122400.0, Color(0.44, 0.48, 0.54)]])
	return _ground

static func shallow_color(x: float) -> Color:
	return shallow_gradient().sample(clampf((x + 2400.0) / (WORLD_W + 4800.0), 0.0, 1.0))

static func ground_color(x: float) -> Color:
	return ground_gradient().sample(clampf((x + 2400.0) / (WORLD_W + 4800.0), 0.0, 1.0))

static func murk(x: float) -> float:
	if x > 16000.0 and x < 30000.0:
		return 0.65 * smoothstep(16000.0, 18000.0, x) * (1.0 - smoothstep(28000.0, 30000.0, x))
	if x < 16000.0:
		return 0.16
	if x < 36000.0:
		return 0.34
	if x > 99000.0:
		return 0.14
	return 0.08

static func murk_color(x: float) -> Color:
	if x > 15500.0 and x < 30500.0:
		return Color(0.18, 0.21, 0.09)
	if x > 98000.0:
		return Color(0.28, 0.42, 0.52)
	return shallow_color(x).darkened(0.25)
