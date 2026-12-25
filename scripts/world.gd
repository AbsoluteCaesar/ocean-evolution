class_name World
extends Node2D
## Рельеф масштабного мира (120 км x 15.5 км): континенты, 5 островов с пляжами, Марианская впадина и арктические льды.

const STEP := 16.0
const X0 := -2400.0
const X1 := 122400.0

static var floor_arr := PackedFloat32Array()
static var ceil_arr := PackedFloat32Array()   # нижняя кромка льда (0 = льда нет)
static var icetop_arr := PackedFloat32Array() # верх льда (<= 0)
static var n := 0
static var noise := FastNoiseLite.new()
static var noise2 := FastNoiseLite.new()

const FLOOR_PTS := [
	[-2400.0, -380.0], [-700.0, -180.0], [200.0, -35.0], [1100.0, 65.0], [2400.0, 260.0],
	[5500.0, 720.0], [9500.0, 880.0], [13500.0, 640.0], [15800.0, 340.0],
	[18500.0, 260.0], [21800.0, 320.0], [24200.0, 310.0], [27500.0, 380.0], [29800.0, 320.0],
	[33000.0, 680.0], [36000.0, 420.0], [39200.0, 310.0], [40800.0, 140.0],
	[44800.0, 150.0], [47200.0, 380.0], [50500.0, 580.0], [52200.0, 780.0],
	[55500.0, 960.0], [57000.0, 480.0], [59800.0, 520.0], [62500.0, 1080.0],
	[64500.0, 1450.0], [67800.0, 2800.0], [71500.0, 4300.0], [73500.0, 5200.0],
	[75500.0, 9800.0], [77400.0, 14400.0], [79000.0, 15450.0], [80600.0, 15380.0],
	[82200.0, 11200.0], [84400.0, 5200.0], [86800.0, 4200.0], [89800.0, 3400.0],
	[93200.0, 3800.0], [96500.0, 2900.0], [99200.0, 1950.0], [103500.0, 1550.0],
	[107500.0, 2350.0], [110400.0, 950.0], [113800.0, 1150.0], [116800.0, 1850.0],
	[119200.0, 320.0], [120200.0, -110.0], [122400.0, -390.0]]

const AMP_PTS := [
	[-2400.0, 12.0], [1000.0, 18.0], [16000.0, 22.0], [30000.0, 45.0], [36000.0, 65.0],
	[52000.0, 95.0], [64000.0, 220.0], [73500.0, 480.0], [83500.0, 480.0],
	[86500.0, 240.0], [98000.0, 160.0], [119000.0, 90.0], [122400.0, 20.0]]

# 5 огромных арктических айсбергов: [x, half_w, keel_depth]
const BERGS := [
	[101800.0, 920.0, 980.0],
	[105400.0, 760.0, 860.0],
	[108600.0, 880.0, 1080.0],
	[115600.0, 820.0, 920.0],
	[118100.0, 540.0, 640.0]]

static func _interp(pts: Array, x: float) -> float:
	if x <= float(pts[0][0]):
		return float(pts[0][1])
	for i in range(1, pts.size()):
		if x <= float(pts[i][0]):
			var a: Array = pts[i - 1]
			var b: Array = pts[i]
			var t: float = (x - float(a[0])) / (float(b[0]) - float(a[0]))
			t = (1.0 - cos(t * PI)) * 0.5
			return lerpf(float(a[1]), float(b[1]), t)
	return float(pts[pts.size() - 1][1])

static func generate(seed_: int) -> void:
	noise.seed = seed_
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.0012
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 5
	noise2.seed = seed_ + 77
	noise2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise2.frequency = 0.0032
	noise2.fractal_octaves = 3
	n = int((X1 - X0) / STEP) + 2
	floor_arr.resize(n)
	ceil_arr.resize(n)
	icetop_arr.resize(n)

	for i in n:
		var x := X0 + i * STEP
		var f := _interp(FLOOR_PTS, x) + noise.get_noise_1d(x) * _interp(AMP_PTS, x)

		# --- Выращиваем 5 островов с пологими пляжами и скалами из-под воды
		for isl in Biomes.ISLANDS:
			var cx: float = float(isl[0])
			var hw: float = float(isl[1])
			var pk: float = float(isl[2])
			var kind: String = String(isl[3])
			var d: float = absf(x - cx)
			var skirt: float = hw * 1.48
			if d < skirt:
				var u: float = 1.0 - d / skirt
				var blend: float = smoothstep(0.0, 1.0, u)
				# Профиль острова: пологие песчаные пляжи у берегов и возвышенность в центре
				var core: float = clampf(1.0 - d / hw, 0.0, 1.0)
				var profile: float = 0.0
				if kind == "tropical" or kind == "atoll":
					# Очень пологий широкий песчаный пляж + холм в центре
					profile = pow(core, 1.35) * pk + sin(core * PI) * 26.0
				elif kind == "lighthouse" or kind == "arctic":
					# Крутой скалистый берег с плато наверху
					profile = pow(core, 0.65) * pk
				else:
					profile = pow(core, 0.9) * pk
				var island_y: float = 180.0 * (1.0 - core) - profile + noise2.get_noise_1d(x * 1.5) * (14.0 * core + 8.0)
				if d < hw * 0.96:
					f = minf(f, island_y)
				else:
					f = lerpf(f, minf(f, island_y), blend)

		floor_arr[i] = f

		# --- Арктический лёд и айсберги (свободно вокруг Полярного острова и в полыньях!)
		var th := 0.0
		var top := 0.0
		if x > 98400.0 and x < 119600.0 and f > 120.0:
			var k: float = clampf((x - 98400.0) / 2800.0, 0.0, 1.0)
			var nn := noise2.get_noise_1d(x) * 0.5 + 0.5
			th = (48.0 + 105.0 * nn) * k
			if k < 1.0 and noise.get_noise_1d(x * 2.5 + 9000.0) > k * 0.85 - 0.25:
				th = 0.0
			# Полыньи для дыхания китов, тюленей и белых медведей
			if fposmod(x + noise.get_noise_1d(x + 500.0) * 320.0, 2900.0) < 460.0:
				th = 0.0
			# Открытая вода у полярной станции
			if absf(x - 112100.0) < 2100.0:
				th = 0.0
			top = -th * 0.16
			for b in BERGS:
				var d: float = absf(x - float(b[0]))
				var half: float = float(b[1])
				if d < half:
					var p := pow(1.0 - pow(d / half, 2.0), 0.55)
					var ridge := 0.85 + 0.3 * absf(noise2.get_noise_1d(x * 1.8))
					var bt: float = float(b[2]) * p * ridge
					if bt > th:
						th = bt
						top = minf(top, -bt * 0.44)
			th *= clampf((119400.0 - x) / 650.0, 0.0, 1.0)
			top *= clampf((119400.0 - x) / 650.0, 0.0, 1.0)
			th = minf(th, f - 180.0)
			if th < 14.0:
				th = 0.0
				top = 0.0
		ceil_arr[i] = th
		icetop_arr[i] = top

static func _sample(arr: PackedFloat32Array, x: float) -> float:
	var f: float = clampf((x - X0) / STEP, 0.0, n - 1.001)
	var i := int(f)
	return lerpf(arr[i], arr[i + 1], f - i)

static func floor_at(x: float) -> float:
	return _sample(floor_arr, x)

static func ceil_at(x: float) -> float:
	return _sample(ceil_arr, x)

static func icetop_at(x: float) -> float:
	return _sample(icetop_arr, x)

static func has_ice(x: float) -> bool:
	return ceil_at(x) > 1.0

static func is_land(x: float) -> bool:
	return floor_at(x) < 2.0

static func floor_normal(x: float) -> Vector2:
	var a := floor_at(x - 14.0)
	var b := floor_at(x + 14.0)
	return Vector2(a - b, -28.0).normalized()

static func top_limit(x: float) -> float:
	var c := ceil_at(x)
	return c if c > 1.0 else -100000.0

# ---------------------------------------------------------------- отрисовка

var terrain_mat: ShaderMaterial
var ice_mat: ShaderMaterial

func build_visuals() -> void:
	var noise_tex := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.frequency = 0.025
	fn.fractal_octaves = 4
	noise_tex.noise = fn
	noise_tex.seamless = true
	noise_tex.width = 256
	noise_tex.height = 256
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/terrain.gdshader")
	terrain_mat.set_shader_parameter("noise_tex", noise_tex)
	ice_mat = ShaderMaterial.new()
	ice_mat.shader = load("res://shaders/ice.gdshader")
	ice_mat.set_shader_parameter("noise_tex", noise_tex)
	var cx := X0
	while cx < X1:
		_build_chunk(cx, minf(cx + 3000.0, X1))
		cx += 3000.0

func _ground_col(x: float, y: float) -> Color:
	if y < 14.0:
		# Береговая линия и острова над водой
		if x > 98000.0:
			return Color(0.86, 0.90, 0.95) if y < -12.0 else Color(0.55, 0.62, 0.68)
		if x > 36000.0 and x < 52000.0 or (x > 89500.0 and x < 93500.0):
			# Золотистый пляжный песок + тропическая зелень на вершине
			return Color(0.24, 0.44, 0.18) if y < -82.0 else Color(0.88, 0.78, 0.54)
		if x > 55500.0 and x < 61000.0:
			# Скалистый остров Маяка (гранит + северная трава)
			return Color(0.24, 0.34, 0.20) if y < -125.0 else Color(0.38, 0.37, 0.35)
		if x > 16000.0 and x < 30000.0:
			return Color(0.20, 0.28, 0.12) if y < -18.0 else Color(0.28, 0.24, 0.15)
		# Песчаный берег пресного озера
		return Color(0.28, 0.44, 0.20) if y < -28.0 else Color(0.76, 0.68, 0.48)
	return Biomes.ground_color(x)

func _build_chunk(x0: float, x1: float) -> void:
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var x := x0
	var rows := 4
	var col_i := 0
	while x <= x1 + 0.1:
		var f := floor_at(x)
		var g := _ground_col(x, f)
		var rim := g.lightened(0.14)
		verts.append(Vector2(x, f - 2.0)); cols.append(rim)
		verts.append(Vector2(x, f + 18.0)); cols.append(g)
		verts.append(Vector2(x, f + 340.0)); cols.append(g.darkened(0.48))
		verts.append(Vector2(x, Biomes.BOTTOM + 600.0)); cols.append(g.darkened(0.84))
		if col_i > 0:
			var b := (col_i - 1) * rows
			var c := col_i * rows
			for r in rows - 1:
				idx.append_array([b + r, c + r, c + r + 1, b + r, c + r + 1, b + r + 1])
		col_i += 1
		x += 24.0
	var mi := MeshInstance2D.new()
	mi.mesh = _mesh(verts, cols, idx)
	mi.material = terrain_mat
	mi.z_index = -2
	add_child(mi)

	# --- Лёд
	verts = PackedVector2Array()
	cols = PackedColorArray()
	idx = PackedInt32Array()
	x = x0
	var prev_ok := false
	while x <= x1 + 0.1:
		var th := ceil_at(x)
		var ok := th > 1.0
		if ok:
			var top := icetop_at(x)
			var ti := verts.size()
			verts.append(Vector2(x, top - 3.0)); cols.append(Color(0.96, 0.98, 1.0, 1))
			verts.append(Vector2(x, minf(top + 14.0, 0.0))); cols.append(Color(0.82, 0.90, 0.96, 1))
			verts.append(Vector2(x, 2.0)); cols.append(Color(0.56, 0.74, 0.86, 0.97))
			verts.append(Vector2(x, th)); cols.append(Color(0.32, 0.56, 0.72, 0.94))
			if prev_ok:
				var b := ti - 4
				for r in 3:
					idx.append_array([b + r, ti + r, ti + r + 1, b + r, ti + r + 1, b + r + 1])
		prev_ok = ok
		x += 18.0
	if idx.size() > 0:
		var im := MeshInstance2D.new()
		im.mesh = _mesh(verts, cols, idx)
		im.material = ice_mat
		im.z_index = 3
		add_child(im)

func _mesh(verts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

static func floor_texture() -> ImageTexture:
	var w := 4096
	var img := Image.create(w, 1, false, Image.FORMAT_RF)
	for i in w:
		var x := X0 + (X1 - X0) * float(i) / float(w - 1)
		img.set_pixel(i, 0, Color(floor_at(x) / 20000.0, 0, 0))
	return ImageTexture.create_from_image(img)

static func ice_texture() -> ImageTexture:
	var w := 8192
	var img := Image.create(w, 1, false, Image.FORMAT_RF)
	for i in w:
		var x := X0 + (X1 - X0) * float(i) / float(w - 1)
		img.set_pixel(i, 0, Color(ceil_at(x) / 2000.0, 0, 0))
	return ImageTexture.create_from_image(img)
