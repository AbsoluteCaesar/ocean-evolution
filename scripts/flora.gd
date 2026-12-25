class_name Flora
extends Node2D
## Подводная флора, кораллы, скалы, гидротермальные источники и надводное оформление 5 островов и пляжей (120 км мир).

const CHUNK_W := 3000.0

var sway_mat: ShaderMaterial
var glow_lights: Array = []   # [{pos: Vector2, r: float, s: float, col: Color}]
var vents: Array = []         # [{pos: Vector2, power: float}]
var cover_buckets := {}       # int(x / 500) -> Array of Vector3(x, y, radius)
var edible_spots: Array = []  # Array[Vector2]

class MeshBuf:
	var v := PackedVector2Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func poly(pts: PackedVector2Array, col: Color, phase: float = 0.0, root_y: float = 0.0, flex: float = 0.0) -> void:
		var tri := Geometry2D.triangulate_polygon(pts)
		if tri.is_empty():
			return
		var b := v.size()
		for p in pts:
			v.append(p)
			c.append(col)
			var h: float = maxf(0.0, root_y - p.y) * flex if flex > 0.0 else 0.0
			uv.append(Vector2(phase, h))
		for t in tri:
			idx.append(b + t)

	func ribbon(pts: PackedVector2Array, w0: float, w1: float, col0: Color, col1: Color, phase: float = 0.0, flex: float = 1.0, hang: bool = false) -> void:
		var n := pts.size()
		if n < 2:
			return
		var b := v.size()
		var root := pts[0]
		for i in n:
			var t := float(i) / (n - 1)
			var d := (pts[i + 1] - pts[i]).normalized() if i < n - 1 else (pts[i] - pts[i - 1]).normalized()
			var nr := Vector2(-d.y, d.x)
			var w: float = lerpf(w0, w1, t) * 0.5
			var cc := col0.lerp(col1, t)
			var h: float = absf(pts[i].y - root.y) * flex if hang else maxf(0.0, root.y - pts[i].y) * flex
			for s in [1.0, -1.0]:
				v.append(pts[i] + nr * w * s)
				c.append(cc)
				uv.append(Vector2(phase, h))
		for i in n - 1:
			var a := b + i * 2
			idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])

	func circle(ctr: Vector2, r: float, col: Color, seg: int = 10, phase: float = 0.0, root_y: float = 0.0, flex: float = 0.0) -> void:
		var pts := PackedVector2Array()
		for i in seg:
			var a := TAU * i / seg
			pts.append(ctr + Vector2(cos(a) * r, sin(a) * r))
		poly(pts, col, phase, root_y, flex)

	func ellipse(ctr: Vector2, rx: float, ry: float, col: Color, rot: float = 0.0, seg: int = 12, phase: float = 0.0, root_y: float = 0.0, flex: float = 0.0) -> void:
		var pts := PackedVector2Array()
		for i in seg:
			var a := TAU * i / seg
			pts.append(ctr + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
		poly(pts, col, phase, root_y, flex)

	func build() -> ArrayMesh:
		if idx.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

func build(seed_: int) -> void:
	sway_mat = ShaderMaterial.new()
	sway_mat.shader = preload("res://shaders/sway.gdshader")
	sway_mat.set_shader_parameter("strength", 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 505
	var cx := -1200.0
	while cx < 121200.0:
		_build_chunk(cx, minf(cx + CHUNK_W, 121200.0), rng)
		cx += CHUNK_W

func _add_cover(pos: Vector2, rad: float) -> void:
	var k := int(floor(pos.x / 500.0))
	if not cover_buckets.has(k):
		cover_buckets[k] = []
	cover_buckets[k].append(Vector3(pos.x, pos.y, rad))

func is_in_cover(pos: Vector2) -> bool:
	var k := int(floor(pos.x / 500.0))
	for dk in [-1, 0, 1]:
		if cover_buckets.has(k + dk):
			for v: Vector3 in cover_buckets[k + dk]:
				var dx := pos.x - v.x
				var dy := pos.y - v.y
				if dx * dx + dy * dy <= v.z * v.z:
					return true
	return false

func _build_chunk(x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var bg_static := MeshBuf.new()
	var bg_sway := MeshBuf.new()
	var fg_sway := MeshBuf.new()

	# --- 1. Камни на дне и на скалистых островах
	var rx := x0 + rng.randf_range(50.0, 180.0)
	while rx < x1:
		var fy := World.floor_at(rx)
		var b := Biomes.biome_at(rx)
		if fy > 18.0:
			_add_rock(bg_static, Vector2(rx, fy), b, rng)
		rx += rng.randf_range(210.0, 460.0)

	# --- 2. Знаковые объекты и постройки на островах / пляжах
	if x0 <= 1150.0 and x1 > 1150.0:
		_add_wooden_pier(bg_static, 820.0, 1280.0)
	if x0 <= 23000.0 and x1 > 23000.0:
		_add_swamp_shack(bg_static, Vector2(23000.0, World.floor_at(23000.0)))
		_add_wooden_pier(bg_static, 23680.0, 24150.0)
	if x0 <= 42800.0 and x1 > 42800.0:
		_add_tropical_beach_props(bg_static, bg_sway, 42800.0, 1950.0, rng)
		_add_wooden_pier(bg_static, 44350.0, 44950.0)
	if x0 <= 58400.0 and x1 > 58400.0:
		_add_lighthouse_island(bg_static, bg_sway, 58400.0, 1300.0, rng)
		_add_wooden_pier(bg_static, 59400.0, 59920.0)
	if x0 <= 66200.0 and x1 > 66200.0:
		_add_shipwreck(bg_static, Vector2(66200.0, World.floor_at(66200.0)))
	if x0 <= 87500.0 and x1 > 87500.0:
		_add_whale_fall(bg_static, bg_sway, Vector2(87500.0, World.floor_at(87500.0)), rng)
	if x0 <= 91500.0 and x1 > 91500.0:
		_add_tropical_beach_props(bg_static, bg_sway, 91500.0, 880.0, rng)
	if x0 <= 112100.0 and x1 > 112100.0:
		_add_polar_station(bg_static, Vector2(112100.0, World.floor_at(112100.0)))

	# --- 3. Растительность (подводная и надводная на суше)
	var x := x0 + rng.randf_range(20.0, 55.0)
	while x < x1:
		var fy := World.floor_at(x)
		var b := Biomes.biome_at(x)
		var phase := x * 0.017 + rng.randf_range(-0.5, 0.5)

		# Если суша над водой — деревья / кусты островов
		if fy < -12.0:
			if x > 36000.0 and x < 52000.0 or (x > 90000.0 and x < 93000.0):
				if fy < -34.0 and rng.randf() < 0.45:
					_add_palm_tree(bg_static, bg_sway, Vector2(x, fy), phase, rng)
			elif x > 55000.0 and x < 62000.0 or x < 1000.0:
				if fy < -26.0 and rng.randf() < 0.55:
					_add_pine_tree(bg_static, Vector2(x, fy), rng)
			elif b == Biomes.SWAMP:
				if rng.randf() < 0.45:
					_add_mangrove_roots(bg_static, bg_sway, Vector2(x, fy), phase, rng)
			x += rng.randf_range(115.0, 210.0)
			continue

		match b:
			Biomes.FRESH:
				if fy > 22.0:
					var r := rng.randf()
					if r < 0.36:
						_add_reeds(bg_sway, Vector2(x, fy), phase, rng, false)
					elif r < 0.68:
						_add_waterweed(bg_sway, Vector2(x, fy), phase, rng)
					elif r < 0.86 and fy < 720.0:
						_add_lily_pad(bg_sway, fg_sway, Vector2(x, fy), phase, rng)
					else:
						_add_moss_tuft(bg_sway, Vector2(x, fy), phase, Color(0.16, 0.44, 0.22), rng)
				x += rng.randf_range(58.0, 115.0)

			Biomes.SWAMP:
				if fy > 22.0:
					var r := rng.randf()
					if r < 0.28:
						_add_mangrove_roots(bg_static, bg_sway, Vector2(x, fy), phase, rng)
					elif r < 0.58:
						_add_reeds(bg_sway, Vector2(x, fy), phase, rng, true)
					elif r < 0.80:
						_add_lily_pad(bg_sway, fg_sway, Vector2(x, fy), phase, rng)
					else:
						_add_swamp_spore(bg_sway, Vector2(x, fy), phase, rng)
				x += rng.randf_range(62.0, 125.0)

			Biomes.ESTUARY:
				if fy > 22.0:
					if rng.randf() < 0.72:
						_add_eelgrass(bg_sway, Vector2(x, fy), phase, rng)
					else:
						_add_sponge(bg_static, Vector2(x, fy), rng)
				x += rng.randf_range(62.0, 120.0)

			Biomes.REEF:
				if fy > 48.0:
					var r := rng.randf()
					if r < 0.32:
						_add_branch_coral(bg_static, Vector2(x, fy), rng)
					elif r < 0.54:
						_add_anemone(bg_sway, Vector2(x, fy), phase, rng)
					elif r < 0.74:
						_add_sea_fan(bg_sway, Vector2(x, fy), phase, rng)
					elif r < 0.88:
						_add_brain_coral(bg_static, Vector2(x, fy), rng)
					else:
						_add_sponge(bg_static, Vector2(x, fy), rng)
				x += rng.randf_range(52.0, 102.0)

			Biomes.KELP:
				if fy > 85.0:
					var r := rng.randf()
					if r < 0.58:
						_add_giant_kelp(bg_sway, fg_sway, Vector2(x, fy), phase, rng)
					elif r < 0.82:
						_add_red_algae(bg_sway, Vector2(x, fy), phase, rng)
					else:
						_add_anemone(bg_sway, Vector2(x, fy), phase, rng)
				x += rng.randf_range(60.0, 118.0)

			Biomes.OPEN:
				if fy > 180.0 and fy < 4600.0:
					if rng.randf() < 0.55:
						_add_deep_pen(bg_sway, Vector2(x, fy), phase, rng)
					else:
						_add_sea_fan(bg_sway, Vector2(x, fy), phase, rng)
				if rng.randf() < 0.24:
					_add_sargassum(fg_sway, x, phase, rng)
				x += rng.randf_range(160.0, 290.0)

			Biomes.TRENCH:
				if fy > 13200.0 and x > 76800.0 and x < 81800.0 and rng.randf() < 0.36:
					_add_hydrothermal_vent(bg_static, bg_sway, Vector2(x, fy), phase, rng)
					x += rng.randf_range(210.0, 360.0)
				else:
					_add_deep_pen(bg_sway, Vector2(x, fy), phase, rng)
					x += rng.randf_range(130.0, 230.0)

			Biomes.ARCTIC:
				if fy > 50.0:
					if rng.randf() < 0.52:
						_add_arctic_kelp(bg_sway, Vector2(x, fy), phase, rng)
					else:
						_add_ice_coral(bg_static, Vector2(x, fy), rng)
				var cy := World.ceil_at(x)
				if cy > 22.0 and rng.randf() < 0.42:
					_add_brinicle(bg_static, Vector2(x, cy), rng)
				x += rng.randf_range(95.0, 185.0)

	_add_mesh_node(bg_static, -3, null)
	_add_mesh_node(bg_sway, -1, sway_mat)
	_add_mesh_node(fg_sway, 2, sway_mat)

func _add_mesh_node(buf: MeshBuf, z: int, mat: Material) -> void:
	var m := buf.build()
	if m == null:
		return
	var mi := MeshInstance2D.new()
	mi.mesh = m
	mi.z_index = z
	if mat != null:
		mi.material = mat
	add_child(mi)

# ============================================================ ОСТРОВА, ПЛЯЖИ И ПОСТРОЙКИ

func _add_wooden_pier(m: MeshBuf, x0: float, x1: float) -> void:
	var wood := Color(0.32, 0.23, 0.15)
	var wood_dk := Color(0.22, 0.15, 0.10)
	var deck_y := -24.0
	# Настил причала
	m.poly(PackedVector2Array([Vector2(x0, deck_y - 7.0), Vector2(x1, deck_y - 7.0), Vector2(x1, deck_y + 4.0), Vector2(x0, deck_y + 4.0)]), wood)
	# Сваи в дно
	var sx := x0 + 25.0
	while sx <= x1 - 10.0:
		var fy := maxf(World.floor_at(sx) + 20.0, 40.0)
		m.ribbon(PackedVector2Array([Vector2(sx, deck_y - 16.0), Vector2(sx, fy)]), 11.0, 10.0, wood_dk, wood_dk.darkened(0.35))
		sx += 68.0
	# Кнехты
	m.poly(PackedVector2Array([Vector2(x1 - 24, deck_y - 15), Vector2(x1 - 14, deck_y - 15), Vector2(x1 - 14, deck_y - 7), Vector2(x1 - 24, deck_y - 7)]), Color(0.22, 0.24, 0.26))

func _add_palm_tree(m_st: MeshBuf, m_sw: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(115.0, 185.0)
	var lean := rng.randf_range(-52.0, 52.0)
	var trunk := PackedVector2Array()
	for k in 8:
		var t := float(k) / 7.0
		trunk.append(p + Vector2(lean * pow(t, 1.4), -h * t + 8.0))
	m_st.ribbon(trunk, 14.0, 6.5, Color(0.34, 0.24, 0.16), Color(0.46, 0.35, 0.22))
	var top := trunk[trunk.size() - 1]
	# Кокосы
	for cx in [-5.0, 4.0]:
		m_st.circle(top + Vector2(cx, 6.0), 4.5, Color(0.30, 0.20, 0.10), 7)
	# Пальмовые ветви
	for i in 7:
		var ang: float = lerpf(-2.9, -0.25, float(i) / 6.0)
		var l := rng.randf_range(58.0, 92.0)
		var pts := PackedVector2Array()
		for k in 6:
			var t := float(k) / 5.0
			pts.append(top + Vector2(cos(ang) * l * t, sin(ang) * l * t + t * t * 38.0))
		var c0 := Color(0.18, 0.44, 0.16)
		var c1 := Color(0.32, 0.62, 0.22)
		m_sw.ribbon(pts, 14.0, 2.5, c0, c1, phase + i * 0.25, 0.35)

func _add_pine_tree(m: MeshBuf, p: Vector2, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(85.0, 145.0)
	m.ribbon(PackedVector2Array([p + Vector2(0, 8), p + Vector2(0, -h * 0.8)]), 10.0, 4.0, Color(0.24, 0.18, 0.12), Color(0.24, 0.18, 0.12))
	for tier in 4:
		var ty := p.y - h * (0.28 + tier * 0.20)
		var tw := (42.0 - tier * 8.0) * rng.randf_range(0.85, 1.15)
		var th := h * 0.28
		var col := Color(0.11, 0.24, 0.15).lightened(tier * 0.05)
		m.poly(PackedVector2Array([Vector2(p.x - tw, ty), Vector2(p.x, ty - th), Vector2(p.x + tw, ty)]), col)

func _add_tropical_beach_props(m_st: MeshBuf, _m_sw: MeshBuf, cx: float, hw: float, rng: RandomNumberGenerator) -> void:
	# Пляжные зонтики, лежаки и вышка спасателя на песчаных берегах
	var spots := [cx - hw * 0.72, cx - hw * 0.56, cx + hw * 0.54, cx + hw * 0.69]
	var cols := [Color(0.86, 0.22, 0.22), Color(0.16, 0.54, 0.82), Color(0.92, 0.68, 0.14), Color(0.20, 0.68, 0.44)]
	for i in spots.size():
		var ux: float = spots[i]
		var uy: float = World.floor_at(ux)
		if uy > -6.0:
			continue
		var uc: Color = cols[i % cols.size()]
		m_st.ribbon(PackedVector2Array([Vector2(ux, uy + 4), Vector2(ux + 4, uy - 44)]), 3.0, 2.5, Color(0.75, 0.75, 0.78), Color(0.85, 0.85, 0.88))
		m_st.poly(PackedVector2Array([Vector2(ux - 28, uy - 34), Vector2(ux - 10, uy - 48), Vector2(ux + 16, uy - 48), Vector2(ux + 32, uy - 34)]), uc)
		m_st.poly(PackedVector2Array([Vector2(ux - 8, uy - 47), Vector2(ux + 12, uy - 47), Vector2(ux + 10, uy - 34), Vector2(ux - 6, uy - 34)]), Color(0.96, 0.96, 0.94))
	# Домик / хижина на холме острова
	var hx := cx
	var hy := World.floor_at(hx)
	if hy < -40.0:
		m_st.poly(PackedVector2Array([Vector2(hx - 48, hy + 8), Vector2(hx - 48, hy - 44), Vector2(hx + 48, hy - 44), Vector2(hx + 48, hy + 8)]), Color(0.46, 0.34, 0.22))
		m_st.poly(PackedVector2Array([Vector2(hx - 62, hy - 42), Vector2(hx, hy - 82), Vector2(hx + 62, hy - 42)]), Color(0.62, 0.48, 0.24))
		m_st.poly(PackedVector2Array([Vector2(hx - 24, hy - 28), Vector2(hx - 6, hy - 28), Vector2(hx - 6, hy - 14), Vector2(hx - 24, hy - 14)]), Color(0.98, 0.84, 0.45))

func _add_lighthouse_island(m_st: MeshBuf, _m_sw: MeshBuf, cx: float, _hw: float, _rng: RandomNumberGenerator) -> void:
	var py := World.floor_at(cx)
	# Высокий красно-белый маяк на утёсе
	var h := 215.0
	var bw := 32.0
	var tw := 17.0
	for i in 5:
		var t0 := float(i) / 5.0
		var t1 := float(i + 1) / 5.0
		var w0: float = lerpf(bw, tw, t0)
		var w1: float = lerpf(bw, tw, t1)
		var y0: float = py - h * t0 + 12.0
		var y1: float = py - h * t1 + 12.0
		var col := Color(0.90, 0.90, 0.88) if i % 2 == 0 else Color(0.76, 0.16, 0.14)
		m_st.poly(PackedVector2Array([Vector2(cx - w0, y0), Vector2(cx + w0, y0), Vector2(cx + w1, y1), Vector2(cx - w1, y1)]), col)
	var top := Vector2(cx, py - h + 12.0)
	# Фонарная кабина и купол
	m_st.poly(PackedVector2Array([top + Vector2(-tw - 5, 0), top + Vector2(tw + 5, 0), top + Vector2(tw + 5, -7), top + Vector2(-tw - 5, -7)]), Color(0.18, 0.20, 0.24))
	m_st.poly(PackedVector2Array([top + Vector2(-tw + 2, -7), top + Vector2(tw - 2, -7), top + Vector2(tw - 2, -32), top + Vector2(-tw + 2, -32)]), Color(1.0, 0.92, 0.52, 0.95))
	m_st.poly(PackedVector2Array([top + Vector2(-tw - 2, -32), top + Vector2(0, -52), top + Vector2(tw + 2, -32)]), Color(0.68, 0.14, 0.12))
	# Домик смотрителя рядом
	var kx := cx - 86.0
	var ky := World.floor_at(kx)
	m_st.poly(PackedVector2Array([Vector2(kx - 42, ky + 14), Vector2(kx - 42, ky - 36), Vector2(kx + 42, ky - 36), Vector2(kx + 42, ky + 14)]), Color(0.80, 0.80, 0.78))
	m_st.poly(PackedVector2Array([Vector2(kx - 50, ky - 35), Vector2(kx, ky - 64), Vector2(kx + 50, ky - 35)]), Color(0.28, 0.24, 0.24))
	m_st.poly(PackedVector2Array([Vector2(kx - 16, ky - 24), Vector2(kx + 4, ky - 24), Vector2(kx + 4, ky - 10), Vector2(kx - 16, ky - 10)]), Color(1.0, 0.86, 0.45))
	glow_lights.append({"pos": top + Vector2(0, -20), "r": 320.0, "s": 0.9, "col": Color(1.0, 0.92, 0.55)})

func _add_swamp_shack(m: MeshBuf, p: Vector2) -> void:
	var wood := Color(0.28, 0.22, 0.15)
	m.poly(PackedVector2Array([p + Vector2(-46, 12), p + Vector2(-46, -42), p + Vector2(46, -42), p + Vector2(46, 12)]), wood)
	m.poly(PackedVector2Array([p + Vector2(-56, -40), p + Vector2(0, -72), p + Vector2(56, -40)]), Color(0.20, 0.24, 0.14))
	m.poly(PackedVector2Array([p + Vector2(-12, -26), p + Vector2(12, -26), p + Vector2(12, -10), p + Vector2(-12, -10)]), Color(1.0, 0.78, 0.30))

func _add_polar_station(m: MeshBuf, p: Vector2) -> void:
	# Полярная научная станция (оранжевый купол, модули, радиомачта)
	m.poly(PackedVector2Array([p + Vector2(-115, 16), p + Vector2(-115, -42), p + Vector2(45, -42), p + Vector2(45, 16)]), Color(0.84, 0.34, 0.12))
	m.poly(PackedVector2Array([p + Vector2(-115, -42), p + Vector2(45, -42), p + Vector2(35, -54), p + Vector2(-105, -54)]), Color(0.24, 0.28, 0.34))
	for i in 4:
		var wx := p.x - 95.0 + i * 34.0
		m.poly(PackedVector2Array([Vector2(wx, p.y - 28), Vector2(wx + 20, p.y - 28), Vector2(wx + 20, p.y - 12), Vector2(wx, p.y - 12)]), Color(1.0, 0.90, 0.55))
	# Геодезический купол и радиовышка
	m.ellipse(p + Vector2(100, -10), 46.0, 38.0, Color(0.88, 0.90, 0.92), 0.0, 14)
	m.ribbon(PackedVector2Array([p + Vector2(158, 12), p + Vector2(158, -165)]), 6.0, 2.0, Color(0.65, 0.18, 0.16), Color(0.90, 0.90, 0.92))
	m.circle(p + Vector2(158, -168), 5.0, Color(1.0, 0.22, 0.22), 8)
	glow_lights.append({"pos": p + Vector2(158, -168), "r": 180.0, "s": 0.7, "col": Color(1.0, 0.25, 0.22)})

# ============================================================ ПОДВОДНЫЕ ЭЛЕМЕНТЫ

func _add_rock(m: MeshBuf, p: Vector2, biome: int, rng: RandomNumberGenerator) -> void:
	var rx := rng.randf_range(26.0, 95.0)
	var ry := rng.randf_range(16.0, 56.0)
	var col := Biomes.ground_color(p.x).darkened(rng.randf_range(0.18, 0.38))
	if biome == Biomes.TRENCH:
		col = Color(0.12, 0.13, 0.16)
	elif biome == Biomes.ARCTIC:
		col = Color(0.34, 0.40, 0.46)
	var pts := PackedVector2Array()
	var seg := 10
	for i in seg:
		var a := PI + PI * float(i) / (seg - 1)
		var jr := rng.randf_range(0.82, 1.16)
		pts.append(p + Vector2(cos(a) * rx * jr, sin(a) * ry * jr + 10.0))
	pts.append(p + Vector2(rx * 1.1, 22.0))
	pts.append(p + Vector2(-rx * 1.1, 22.0))
	m.poly(pts, col)
	m.ellipse(p + Vector2(-rx * 0.22, -ry * 0.42), rx * 0.36, ry * 0.2, col.lightened(0.16), -0.2, 8)

func _add_reeds(m: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator, swamp: bool) -> void:
	var count := rng.randi_range(5, 9)
	var max_h: float = minf(p.y + rng.randf_range(-15.0, 55.0), rng.randf_range(140.0, 380.0))
	var base_c := Color(0.18, 0.24, 0.10) if swamp else Color(0.14, 0.38, 0.16)
	var tip_c := Color(0.34, 0.40, 0.16) if swamp else Color(0.32, 0.58, 0.22)
	for i in count:
		var ox := rng.randf_range(-28.0, 28.0)
		var h := max_h * rng.randf_range(0.65, 1.05)
		var lean := rng.randf_range(-24.0, 24.0)
		var pts := PackedVector2Array()
		for k in 7:
			var t := float(k) / 6.0
			pts.append(p + Vector2(ox + lean * t * t + sin(t * 2.5 + i) * 6.0, -h * t + 6.0))
		m.ribbon(pts, 6.0, 1.8, base_c, tip_c, phase + i * 0.25, 0.7)
		if h > 160.0 and i % 3 == 0:
			var tip := pts[pts.size() - 2]
			m.ellipse(tip, 4.5, 13.0, Color(0.32, 0.18, 0.09), 0.0, 8, phase + i * 0.25, p.y, 0.7)
	_add_cover(p + Vector2(0, -max_h * 0.45), maxf(48.0, max_h * 0.42))
	edible_spots.append(p + Vector2(0, -max_h * 0.5))

func _add_waterweed(m: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var stalks := rng.randi_range(3, 6)
	var h := rng.randf_range(75.0, 195.0)
	var c0 := Color(0.11, 0.34, 0.18)
	var c1 := Color(0.28, 0.62, 0.30)
	for s in stalks:
		var ox := rng.randf_range(-22.0, 22.0)
		var sh := h * rng.randf_range(0.6, 1.1)
		var pts := PackedVector2Array()
		for k in 8:
			var t := float(k) / 7.0
			var pos := p + Vector2(ox + sin(t * 4.5 + s) * 10.0, -sh * t + 5.0)
			pts.append(pos)
			if k > 0:
				for side in [-1.0, 1.0]:
					var lp := pos + Vector2(side * rng.randf_range(8.0, 16.0), -4.0)
					m.ellipse(pos.lerp(lp, 0.55), 8.5, 3.2, c0.lerp(c1, t), side * -0.45, 7, phase + s * 0.3, p.y, 0.95)
		m.ribbon(pts, 4.2, 1.5, c0, c1, phase + s * 0.3, 0.95)
	_add_cover(p + Vector2(0, -h * 0.45), 55.0)
	edible_spots.append(p + Vector2(0, -h * 0.6))

func _add_lily_pad(m_stem: MeshBuf, m_pad: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	if p.y < 30.0 or p.y > 700.0:
		return
	var stem := PackedVector2Array()
	var lean := rng.randf_range(-40.0, 40.0)
	for k in 9:
		var t := float(k) / 8.0
		stem.append(Vector2(p.x + lean * sin(t * PI * 0.7) + sin(t * 5.0) * 6.0, lerpf(p.y + 4.0, 2.0, t)))
	m_stem.ribbon(stem, 4.0, 2.5, Color(0.14, 0.28, 0.12), Color(0.24, 0.44, 0.18), phase, 0.3)
	var top := stem[stem.size() - 1]
	var r := rng.randf_range(26.0, 48.0)
	var pad_c := Color(0.20, 0.46, 0.18).lerp(Color(0.26, 0.38, 0.14), rng.randf() * 0.5)
	m_pad.ellipse(top + Vector2(0, 1.0), r, 6.0, pad_c.darkened(0.25), 0.0, 12, phase, top.y + 8.0, 0.3)
	m_pad.ellipse(top + Vector2(0, -2.0), r * 0.94, 4.5, pad_c, 0.0, 12, phase, top.y + 8.0, 0.3)
	if rng.randf() < 0.42:
		var fc := Color(0.94, 0.68, 0.78) if rng.randf() < 0.65 else Color(0.95, 0.94, 0.85)
		for a in [-0.6, -0.25, 0.0, 0.25, 0.6]:
			m_pad.ellipse(top + Vector2(a * 16.0, -7.0 - (1.0 - absf(a)) * 4.0), 6.0, 3.0, fc, a * 1.4, 7, phase, top.y + 8.0, 0.3)
		m_pad.circle(top + Vector2(0, -7.0), 3.5, Color(0.96, 0.80, 0.20), 7, phase, top.y + 8.0, 0.3)

func _add_mangrove_roots(m_st: MeshBuf, m_sw: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var bark := Color(0.22, 0.16, 0.10)
	var bark_lt := Color(0.32, 0.24, 0.15)
	var trunk_x := p.x + rng.randf_range(-20.0, 20.0)
	var top_y := minf(p.y - 135.0, rng.randf_range(-180.0, -140.0))
	m_st.ribbon(PackedVector2Array([Vector2(trunk_x, top_y + 10.0), Vector2(trunk_x + 4.0, -25.0), Vector2(trunk_x, maxf(38.0, p.y))]), 24.0, 18.0, bark_lt, bark)
	m_st.ribbon(PackedVector2Array([Vector2(trunk_x, top_y + 38.0), Vector2(trunk_x - 38.0, top_y + 8.0)]), 10.0, 5.0, bark_lt, bark)
	m_st.ribbon(PackedVector2Array([Vector2(trunk_x, top_y + 34.0), Vector2(trunk_x + 42.0, top_y + 4.0)]), 10.0, 5.0, bark_lt, bark)
	var c_dk := Color(0.14, 0.24, 0.10, 0.95)
	var c_mid := Color(0.20, 0.32, 0.13, 0.95)
	var c_lt := Color(0.28, 0.42, 0.17, 0.90)
	var puffs := [
		[Vector2(-46, 12), 48.0, 26.0, c_dk], [Vector2(48, 10), 50.0, 27.0, c_dk],
		[Vector2(0, 6), 62.0, 32.0, c_mid], [Vector2(-26, -12), 46.0, 26.0, c_mid],
		[Vector2(28, -10), 48.0, 25.0, c_mid], [Vector2(0, -22), 42.0, 22.0, c_lt]]
	for pf in puffs:
		var pos_pf: Vector2 = Vector2(trunk_x, top_y) + pf[0]
		m_sw.ellipse(pos_pf, float(pf[1]) * rng.randf_range(0.88, 1.12), float(pf[2]) * rng.randf_range(0.88, 1.12), pf[3], 0.0, 12, phase, top_y + 55.0, 0.22)
	for v_i in rng.randi_range(3, 5):
		var vx := trunk_x + rng.randf_range(-65.0, 65.0)
		var vl := rng.randf_range(45.0, 95.0)
		var vy0 := top_y + 20.0
		m_sw.ribbon(PackedVector2Array([Vector2(vx, vy0), Vector2(vx + rng.randf_range(-5, 5), vy0 + vl * 0.5), Vector2(vx + rng.randf_range(-8, 8), vy0 + vl)]),
			3.2, 1.0, Color(0.28, 0.36, 0.18, 0.8), Color(0.38, 0.45, 0.24, 0.45), phase + v_i * 0.5, 0.45, true)
	if p.y > 0.0:
		for i in rng.randi_range(5, 7):
			var spread := (float(i) - 2.6) * rng.randf_range(24.0, 40.0)
			var end_x := trunk_x + spread
			var end_y := World.floor_at(end_x) + 12.0
			var pts := PackedVector2Array()
			for k in 8:
				var t := float(k) / 7.0
				pts.append(Vector2(lerpf(trunk_x, end_x, pow(t, 0.72)), lerpf(-15.0, end_y, t)))
			m_st.ribbon(pts, 11.0, 5.0, bark_lt, bark.darkened(0.22))
		_add_cover(Vector2(trunk_x, p.y * 0.55), 88.0)

func _add_swamp_spore(m: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(50.0, 110.0)
	var pts := PackedVector2Array([p + Vector2(0, 4), p + Vector2(6, -h * 0.5), p + Vector2(-4, -h)])
	m.ribbon(pts, 4.5, 2.0, Color(0.18, 0.24, 0.12), Color(0.48, 0.70, 0.26), phase, 0.8)
	var tip := pts[2]
	m.circle(tip, 6.5, Color(0.68, 0.92, 0.36, 0.85), 8, phase, p.y, 0.8)
	glow_lights.append({"pos": tip, "r": 120.0, "s": 0.45, "col": Color(0.65, 0.90, 0.32)})
	edible_spots.append(tip)

func _add_moss_tuft(m: MeshBuf, p: Vector2, phase: float, col: Color, rng: RandomNumberGenerator) -> void:
	for i in 7:
		var ox := rng.randf_range(-20.0, 20.0)
		var h := rng.randf_range(24.0, 58.0)
		m.ribbon(PackedVector2Array([p + Vector2(ox, 4), p + Vector2(ox + rng.randf_range(-10.0, 10.0), -h)]), 5.0, 1.5, col.darkened(0.2), col.lightened(0.22), phase + i * 0.2, 0.9)
	edible_spots.append(p + Vector2(0, -25.0))

func _add_eelgrass(m: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(80.0, 195.0)
	for i in rng.randi_range(6, 10):
		var ox := rng.randf_range(-30.0, 30.0)
		var bh := h * rng.randf_range(0.6, 1.05)
		var pts := PackedVector2Array()
		for k in 6:
			var t := float(k) / 5.0
			pts.append(p + Vector2(ox + sin(t * 2.5 + i) * 8.0, -bh * t + 5.0))
		m.ribbon(pts, 5.5, 1.4, Color(0.12, 0.32, 0.22), Color(0.28, 0.58, 0.36), phase + i * 0.18, 1.0)
	_add_cover(p + Vector2(0, -h * 0.4), 52.0)
	edible_spots.append(p + Vector2(0, -h * 0.5))

func _add_branch_coral(m: MeshBuf, p: Vector2, rng: RandomNumberGenerator) -> void:
	var palette := [Color("e85c6c"), Color("e88a3a"), Color("cc4eb8"), Color("34b8aa"), Color("deb83c"), Color("d84646")]
	var col: Color = palette[rng.randi() % palette.size()]
	var h := rng.randf_range(55.0, 125.0)
	_branch_rec(m, p + Vector2(0, 6), -PI * 0.5 + rng.randf_range(-0.18, 0.18), h * 0.48, 12.0, col, 3, rng)
	_add_cover(p + Vector2(0, -h * 0.45), maxf(48.0, h * 0.52))
	edible_spots.append(p + Vector2(0, -h * 0.65))

func _branch_rec(m: MeshBuf, start: Vector2, ang: float, length: float, width: float, col: Color, depth: int, rng: RandomNumberGenerator) -> void:
	var end := start + Vector2(cos(ang), sin(ang)) * length
	var mid := start.lerp(end, 0.5) + Vector2(-sin(ang), cos(ang)) * rng.randf_range(-6.0, 6.0)
	m.ribbon(PackedVector2Array([start, mid, end]), width, width * 0.68, col.darkened(0.18 * (3 - depth) * 0.4), col.lightened(0.14 * (3 - depth) * 0.5))
	m.circle(end, width * 0.42, col.lightened(0.22), 7)
	if depth <= 1:
		return
	var forks := 2 if rng.randf() < 0.7 else 3
	for i in forks:
		var da: float = lerpf(-0.58, 0.58, float(i) / maxf(1.0, float(forks - 1))) + rng.randf_range(-0.14, 0.14)
		_branch_rec(m, end, ang + da, length * rng.randf_range(0.65, 0.82), width * 0.66, col, depth - 1, rng)

func _add_brain_coral(m: MeshBuf, p: Vector2, rng: RandomNumberGenerator) -> void:
	var cols := [Color("cc9e3e"), Color("bc6888"), Color("44a488"), Color("b87846")]
	var col: Color = cols[rng.randi() % cols.size()]
	var rx := rng.randf_range(28.0, 58.0)
	var ry := rx * rng.randf_range(0.55, 0.78)
	m.ellipse(p + Vector2(0, -ry * 0.3), rx, ry, col.darkened(0.25), 0.0, 14)
	m.ellipse(p + Vector2(0, -ry * 0.42), rx * 0.9, ry * 0.82, col, 0.0, 14)
	for i in 5:
		var y := p.y - ry * (0.2 + i * 0.16)
		var hw := rx * sqrt(maxf(0.05, 1.0 - pow(i / 4.5, 2.0))) * 0.7
		m.ribbon(PackedVector2Array([Vector2(p.x - hw, y), Vector2(p.x, y - 4.0), Vector2(p.x + hw, y)]), 2.4, 2.4, col.lightened(0.28), col.darkened(0.22))

func _add_anemone(m: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var cols := [Color("e24f96"), Color("48d4bc"), Color("9e64e2"), Color("e29438")]
	var col: Color = cols[rng.randi() % cols.size()]
	m.ellipse(p + Vector2(0, 2), 20.0, 9.0, col.darkened(0.45), 0.0, 10)
	for i in 12:
		var ang: float = lerpf(-2.45, -0.68, float(i) / 11.0) + rng.randf_range(-0.08, 0.08)
		var l := rng.randf_range(26.0, 52.0)
		var pts := PackedVector2Array()
		for k in 5:
			var t := float(k) / 4.0
			pts.append(p + Vector2(cos(ang) * l * t, sin(ang) * l * t - 2.0))
		m.ribbon(pts, 5.2, 2.4, col.darkened(0.15), col.lightened(0.32), phase + i * 0.35, 1.2)
		m.circle(pts[4], 3.2, Color(0.98, 0.94, 0.84, 0.9), 6, phase + i * 0.35, p.y, 1.2)
	_add_cover(p + Vector2(0, -24.0), 46.0)

func _add_sea_fan(m: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var cols := [Color("d43e52"), Color("de9220"), Color("9c44cc"), Color("2eb2c2")]
	var col: Color = cols[rng.randi() % cols.size()]
	var h := rng.randf_range(70.0, 150.0)
	for i in 7:
		var ang: float = lerpf(-2.2, -0.94, float(i) / 6.0)
		var l := h * (0.72 + 0.32 * sin(PI * float(i) / 6.0))
		var pts := PackedVector2Array()
		for k in 6:
			var t := float(k) / 5.0
			pts.append(p + Vector2(cos(ang) * l * t, sin(ang) * l * t + 4.0))
		m.ribbon(pts, 5.0, 1.8, col.darkened(0.2), col.lightened(0.25), phase, 0.75)

func _add_sponge(m: MeshBuf, p: Vector2, rng: RandomNumberGenerator) -> void:
	var cols := [Color("d8b232"), Color("aa44cc"), Color("d86828")]
	var col: Color = cols[rng.randi() % cols.size()]
	for i in rng.randi_range(2, 4):
		var ox := (i - 1.0) * 14.0
		var h := rng.randf_range(35.0, 75.0)
		var w := rng.randf_range(12.0, 18.0)
		m.ribbon(PackedVector2Array([p + Vector2(ox, 6), p + Vector2(ox + rng.randf_range(-4.0, 4.0), -h)]), w, w * 0.85, col.darkened(0.2), col)
		m.ellipse(p + Vector2(ox, -h), w * 0.38, 3.2, col.darkened(0.55), 0.0, 8)

func _add_giant_kelp(m_bg: MeshBuf, m_fg: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var target: MeshBuf = m_fg if rng.randf() < 0.25 else m_bg
	var max_h: float = maxf(120.0, p.y - rng.randf_range(25.0, 120.0))
	var h: float = minf(max_h, rng.randf_range(380.0, 860.0))
	var c0 := Color(0.18, 0.28, 0.08)
	var c1 := Color(0.44, 0.56, 0.14)
	var pts := PackedVector2Array()
	var segs := 18
	for k in segs:
		var t := float(k) / (segs - 1)
		var pt := p + Vector2(sin(t * 5.0 + phase) * 18.0, -h * t + 6.0)
		pts.append(pt)
		if k > 1:
			var side := 1.0 if k % 2 == 0 else -1.0
			var bl := rng.randf_range(34.0, 66.0) * (0.65 + 0.35 * sin(t * PI))
			var leaf := PackedVector2Array([pt, pt + Vector2(side * bl * 0.45, -14.0), pt + Vector2(side * bl, -8.0), pt + Vector2(side * bl * 0.55, 6.0)])
			target.poly(leaf, c0.lerp(c1, t), phase, p.y, 0.85)
			target.circle(pt + Vector2(side * 6.0, -2.0), 4.0, Color(0.68, 0.60, 0.16), 6, phase, p.y, 0.85)
	target.ribbon(pts, 7.5, 3.0, c0.darkened(0.25), c1, phase, 0.85)
	_add_cover(p + Vector2(0, -h * 0.35), 80.0)
	_add_cover(p + Vector2(0, -h * 0.72), 80.0)
	edible_spots.append(p + Vector2(0, -h * 0.55))

func _add_red_algae(m: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	for i in rng.randi_range(4, 7):
		var ox := rng.randf_range(-20.0, 20.0)
		var h := rng.randf_range(38.0, 90.0)
		m.ribbon(PackedVector2Array([p + Vector2(ox, 4), p + Vector2(ox + rng.randf_range(-14.0, 14.0), -h * 0.5), p + Vector2(ox + rng.randf_range(-22.0, 22.0), -h)]),
			8.0, 2.5, Color(0.40, 0.10, 0.16), Color(0.76, 0.24, 0.30), phase + i * 0.22, 1.0)
	edible_spots.append(p + Vector2(0, -40.0))

func _add_sargassum(m: MeshBuf, x: float, phase: float, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(50.0, 120.0)
	m.ellipse(Vector2(x, 6.0), w * 0.5, 9.0, Color(0.42, 0.38, 0.12, 0.88), 0.0, 12, phase, 40.0, 0.4)
	for i in 5:
		var ox := rng.randf_range(-w * 0.38, w * 0.38)
		var d := rng.randf_range(22.0, 56.0)
		m.ribbon(PackedVector2Array([Vector2(x + ox, 8.0), Vector2(x + ox + rng.randf_range(-12.0, 12.0), 8.0 + d)]), 5.0, 1.8, Color(0.48, 0.42, 0.14, 0.85), Color(0.32, 0.28, 0.09, 0.65), phase + i * 0.4, 0.6, true)
	edible_spots.append(Vector2(x, 22.0))

func _add_deep_pen(m: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var palette := [Color(0.18, 0.90, 1.0), Color(0.80, 0.32, 1.0), Color(0.24, 0.98, 0.64), Color(1.0, 0.44, 0.68)]
	var gc: Color = palette[rng.randi() % palette.size()]
	var h := rng.randf_range(60.0, 150.0)
	var pts := PackedVector2Array()
	for k in 7:
		var t := float(k) / 6.0
		var pt := p + Vector2(sin(t * 3.0 + phase) * 10.0, -h * t + 5.0)
		pts.append(pt)
		if k >= 2:
			for s in [-1.0, 1.0]:
				m.ellipse(pt + Vector2(s * 12.0, -3.0), 9.0, 3.0, Color(gc.r, gc.g, gc.b, 0.85), s * -0.4, 6, phase, p.y, 0.85)
	m.ribbon(pts, 4.5, 1.8, gc.darkened(0.55), gc, phase, 0.85)
	var tip := pts[pts.size() - 1]
	m.circle(tip, 5.5, Color(1, 1, 1, 0.9), 7, phase, p.y, 0.85)
	glow_lights.append({"pos": tip, "r": rng.randf_range(160.0, 260.0), "s": 0.72, "col": gc})

func _add_hydrothermal_vent(m_st: MeshBuf, m_sw: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(150.0, 300.0)
	var base_w := rng.randf_range(48.0, 84.0)
	var top_w := base_w * 0.40
	var pts := PackedVector2Array([
		p + Vector2(-base_w * 0.5, 18.0), p + Vector2(-base_w * 0.36, -h * 0.45),
		p + Vector2(-top_w * 0.55, -h), p + Vector2(top_w * 0.55, -h),
		p + Vector2(base_w * 0.38, -h * 0.48), p + Vector2(base_w * 0.5, 18.0)])
	m_st.poly(pts, Color(0.11, 0.10, 0.12))
	m_st.ribbon(PackedVector2Array([p + Vector2(-4, -h * 0.1), p + Vector2(3, -h * 0.55), p + Vector2(0, -h + 4)]), 7.5, 4.0, Color(1.0, 0.34, 0.06), Color(1.0, 0.72, 0.20))
	var nozzle := p + Vector2(0, -h)
	m_st.ellipse(nozzle, top_w * 0.45, 7.5, Color(1.0, 0.50, 0.12), 0.0, 10)
	vents.append({"pos": nozzle, "power": rng.randf_range(0.85, 1.35)})
	glow_lights.append({"pos": nozzle + Vector2(0, -24.0), "r": 420.0, "s": 0.96, "col": Color(1.0, 0.45, 0.14)})
	for i in rng.randi_range(6, 12):
		var ox := rng.randf_range(-base_w * 1.2, base_w * 1.2)
		var wh := rng.randf_range(45.0, 105.0)
		var wp := Vector2(p.x + ox, World.floor_at(p.x + ox))
		var wpts := PackedVector2Array([wp + Vector2(0, 6), wp + Vector2(ox * 0.14, -wh * 0.55), wp + Vector2(ox * 0.22, -wh)])
		m_sw.ribbon(wpts, 6.0, 4.2, Color(0.72, 0.72, 0.66), Color(0.90, 0.90, 0.86), phase + i * 0.3, 0.65)
		m_sw.ellipse(wpts[2] + Vector2(0, -6.0), 6.0, 11.0, Color(0.94, 0.16, 0.20), 0.0, 8, phase + i * 0.3, wp.y, 0.65)

func _add_arctic_kelp(m: MeshBuf, p: Vector2, phase: float, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(75.0, 185.0)
	for i in rng.randi_range(3, 6):
		var ox := rng.randf_range(-20.0, 20.0)
		var bh := h * rng.randf_range(0.6, 1.05)
		var pts := PackedVector2Array([p + Vector2(ox, 4), p + Vector2(ox + rng.randf_range(-14.0, 14.0), -bh * 0.55), p + Vector2(ox + rng.randf_range(-22.0, 22.0), -bh)])
		m.ribbon(pts, 11.0, 3.0, Color(0.24, 0.20, 0.12), Color(0.48, 0.40, 0.18), phase + i * 0.3, 0.85)
	_add_cover(p + Vector2(0, -h * 0.4), 52.0)

func _add_ice_coral(m: MeshBuf, p: Vector2, rng: RandomNumberGenerator) -> void:
	var col := Color(0.66, 0.82, 0.94) if rng.randf() < 0.55 else Color(0.88, 0.62, 0.72)
	_branch_rec(m, p + Vector2(0, 6), -PI * 0.5, rng.randf_range(26.0, 45.0), 8.5, col, 3, rng)

func _add_brinicle(m: MeshBuf, p: Vector2, rng: RandomNumberGenerator) -> void:
	var l := rng.randf_range(50.0, 185.0)
	var w := rng.randf_range(14.0, 32.0)
	var pts := PackedVector2Array([p + Vector2(-w * 0.5, -4), p + Vector2(w * 0.5, -4), p + Vector2(w * 0.18, l * 0.65), p + Vector2(0, l), p + Vector2(-w * 0.2, l * 0.6)])
	m.poly(pts, Color(0.62, 0.82, 0.94, 0.80))
	m.ribbon(PackedVector2Array([p + Vector2(-2, 0), p + Vector2(0, l * 0.85)]), 3.0, 0.8, Color(0.90, 0.96, 1.0, 0.85), Color(0.68, 0.88, 0.98, 0.4))

func _add_shipwreck(m: MeshBuf, p: Vector2) -> void:
	var hull_c := Color(0.18, 0.16, 0.16)
	var rust := Color(0.34, 0.18, 0.12)
	# Затонувший стальной сухогруз на склоне шельфа
	var hull := PackedVector2Array([p + Vector2(-260, 24), p + Vector2(-220, -90), p + Vector2(180, -68), p + Vector2(275, -110), p + Vector2(230, 30)])
	m.poly(hull, hull_c)
	m.ribbon(PackedVector2Array([p + Vector2(-222, -84), p + Vector2(182, -62), p + Vector2(276, -104)]), 12.0, 8.0, rust, rust)
	m.poly(PackedVector2Array([p + Vector2(-140, -84), p + Vector2(-140, -165), p + Vector2(-45, -160), p + Vector2(-45, -78)]), Color(0.24, 0.24, 0.26))
	m.ribbon(PackedVector2Array([p + Vector2(70, -68), p + Vector2(96, -240)]), 12.0, 5.0, rust, hull_c)
	_add_cover(p + Vector2(0, -48), 180.0)

func _add_whale_fall(m_st: MeshBuf, m_sw: MeshBuf, p: Vector2, rng: RandomNumberGenerator) -> void:
	var bone := Color(0.76, 0.74, 0.68, 0.88)
	var bone_dk := Color(0.52, 0.50, 0.46, 0.88)
	var spine := PackedVector2Array()
	for i in 12:
		var t := float(i) / 11.0
		spine.append(p + Vector2(lerpf(-260.0, 210.0, t), -16.0 - sin(t * PI) * 28.0))
	m_st.ribbon(spine, 9.0, 20.0, bone_dk, bone)
	for i in 9:
		var bx := -110.0 + i * 28.0
		var rh := 60.0 + sin(float(i) / 8.0 * PI) * 52.0
		m_st.ribbon(PackedVector2Array([p + Vector2(bx, -10), p + Vector2(bx - 12, -rh * 0.65), p + Vector2(bx + 14, -rh)]), 9.0, 3.5, bone_dk, bone)
	m_st.ellipse(p + Vector2(250, -26), 62.0, 28.0, bone, 0.08, 14)
	m_st.circle(p + Vector2(244, -30), 10.0, Color(0.10, 0.12, 0.15), 8)
	for i in 7:
		var gx := p.x + rng.randf_range(-190.0, 240.0)
		var gp := Vector2(gx, p.y - rng.randf_range(20.0, 62.0))
		m_sw.circle(gp, 6.5, Color(0.32, 0.92, 0.88, 0.9), 8, gx * 0.02, p.y, 0.4)
		glow_lights.append({"pos": gp, "r": 170.0, "s": 0.68, "col": Color(0.32, 0.92, 0.88)})
	edible_spots.append(p + Vector2(0, -35.0))
