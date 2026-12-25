class_name CreatureArt
extends RefCounted
## Процедурная отрисовка существ. Всё строится в нормализованных координатах:
## длина тела = 100 (нос в +50, хвост в -50), y вниз. Меш кешируется на вид.

static var _cache := {}
static var _mat_cache := {}

class MB:
	var v := PackedVector2Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func poly(pts: PackedVector2Array, col: Color, und: float = 1.0, flap: float = 0.0) -> void:
		var tri := Geometry2D.triangulate_polygon(pts)
		if tri.is_empty():
			return
		var b := v.size()
		for p in pts:
			v.append(p)
			c.append(col)
			uv.append(Vector2(flap, und))
		for t in tri:
			idx.append(b + t)

	func poly_flap(pts: PackedVector2Array, col: Color, pivot: Vector2, length: float, und: float = 0.0, sgn: float = 1.0) -> void:
		var tri := Geometry2D.triangulate_polygon(pts)
		if tri.is_empty():
			return
		var b := v.size()
		for p in pts:
			v.append(p)
			c.append(col)
			uv.append(Vector2(clamp(p.distance_to(pivot) / length, 0.0, 1.0) * sgn, und))
		for t in tri:
			idx.append(b + t)

	## Полоса между двумя кривыми с несколькими цветовыми рядами: rows = [[t, Color], ...]
	func bands(top: PackedVector2Array, bot: PackedVector2Array, rows: Array, und: float = 1.0) -> void:
		var b := v.size()
		var nr := rows.size()
		for i in top.size():
			for r in rows:
				v.append(top[i].lerp(bot[i], r[0]))
				c.append(r[1])
				uv.append(Vector2(0.0, und))
		for i in top.size() - 1:
			for r in nr - 1:
				var a0 := b + i * nr + r
				var a1 := b + (i + 1) * nr + r
				idx.append_array([a0, a1, a1 + 1, a0, a1 + 1, a0 + 1])

	func ellipse(ctr: Vector2, rx: float, ry: float, col: Color, rot: float = 0.0, seg: int = 16, und: float = 1.0, flap: float = 0.0) -> void:
		var pts := PackedVector2Array()
		for i in seg:
			var a := TAU * i / seg
			pts.append(ctr + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
		poly(pts, col, und, flap)

	func circle(ctr: Vector2, r: float, col: Color, seg: int = 14, und: float = 1.0) -> void:
		ellipse(ctr, r, r, col, 0.0, seg, und)

	## Лента (линия переменной толщины) — квадами, без триангуляции.
	func ribbon(pts: PackedVector2Array, w0: float, w1: float, col: Color, und: float = 1.0, col2: Color = Color(0, 0, 0, 0), flap_pivot: Vector2 = Vector2.INF, flap_len: float = 1.0, flap_sgn: float = 1.0) -> void:
		var n := pts.size()
		if n < 2:
			return
		var b := v.size()
		var use2 := col2.a > 0.0
		for i in n:
			var t := float(i) / (n - 1)
			var d: Vector2
			if i < n - 1:
				d = (pts[i + 1] - pts[i]).normalized()
			else:
				d = (pts[i] - pts[i - 1]).normalized()
			var nr := Vector2(-d.y, d.x)
			var w: float = lerp(w0, w1, t) * 0.5
			var cc := col.lerp(col2, t) if use2 else col
			for s in [1.0, -1.0]:
				var p: Vector2 = pts[i] + nr * w * s
				v.append(p)
				c.append(cc)
				var fl := 0.0
				if flap_pivot != Vector2.INF:
					fl = clamp(p.distance_to(flap_pivot) / flap_len, 0.0, 1.0) * flap_sgn
				uv.append(Vector2(fl, und))
		for i in n - 1:
			var a := b + i * 2
			idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])

	func tri(a: Vector2, b2: Vector2, c2: Vector2, col: Color, und: float = 1.0) -> void:
		var bb := v.size()
		for p in [a, b2, c2]:
			v.append(p)
			c.append(col)
			uv.append(Vector2(0.0, und))
		idx.append_array([bb, bb + 1, bb + 2])

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

# ============================================================ API

## Возвращает {mesh, anim (параметры шейдера), glow (точки свечения), mouth}
static func get_art(sp: Dictionary) -> Dictionary:
	var id: String = sp.id
	if _cache.has(id):
		return _cache[id]
	var a: Dictionary = sp.art
	var m := MB.new()
	var info := {"anim": {"freq": 8.0, "amp": 2.5, "wave_k": 0.07, "head_x": 25.0, "tail_x": -50.0,
		"flap_amp": 3.0, "flap_freq": 5.0, "mode": 0}, "glow": [], "mouth": Vector2(48, 2)}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	match a.plan:
		"fish": _fish(m, a, info, rng)
		"fry": _fry(m, a, info)
		"eel": _eel(m, a, info, rng)
		"shark": _shark(m, a, info, rng)
		"whale": _whale(m, a, info, rng)
		"seal": _seal(m, a, info, rng)
		"penguin": _penguin(m, a, info)
		"croc": _croc(m, a, info)
		"turtle": _turtle(m, a, info)
		"squid": _squid(m, a, info, rng)
		"octopus": _octopus(m, a, info, rng)
		"cuttle": _cuttle(m, a, info)
		"jelly": _jelly(m, a, info, rng)
		"shrimp": _shrimp(m, a, info)
		"crab": _crab(m, a, info)
		"ray": _ray(m, a, info)
		"frog": _frog(m, a, info)
		"tadpole": _tadpole(m, a, info)
		"larva": _larva(m, a, info)
		"bear": _bear(m, a, info)
		"seahorse": _seahorse(m, a, info)
		"axolotl": _axolotl(m, a, info)
		"nautilus": _nautilus(m, a, info)
		"man_o_war": _man_o_war(m, a, info, rng)
		"flatfish": _flatfish(m, a, info, rng)
		"hippo": _hippo(m, a, info)
	info["mesh"] = m.mesh()
	_cache[id] = info
	return info

static func get_material(sp: Dictionary, unique: bool = false) -> ShaderMaterial:
	var id: String = sp.id
	if not unique and _mat_cache.has(id):
		return _mat_cache[id]
	var info := get_art(sp)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/creature.gdshader")
	for k in info.anim:
		mat.set_shader_parameter(k, info.anim[k])
	if not unique:
		_mat_cache[id] = mat
	return mat

# ============================================================ ВСПОМОГАТЕЛЬНОЕ

static func _dk(c: Color, k: float) -> Color:
	return Color(c.r * (1.0 - k), c.g * (1.0 - k), c.b * (1.0 - k), c.a)

static func _lt(c: Color, k: float) -> Color:
	return Color(lerp(c.r, 1.0, k), lerp(c.g, 1.0, k), lerp(c.b, 1.0, k), c.a)

static func _al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)

class Body:
	var H := 12.0
	var np := 0.55
	var ped := 0.12
	var M := 0.25
	var xn := 50.0
	var xp := -30.0
	var tk := 1.0
	var bk := 1.0
	var custom: Callable

	func setup() -> void:
		M = 0.0
		for i in 60:
			var u := i / 59.0
			M = max(M, pow(u, np) * (1.0 - u))

	func hh(x: float) -> float:
		var u: float = clamp((xn - x) / (xn - xp), 0.0, 1.0)
		if custom.is_valid():
			return custom.call(u)
		return H * (pow(u, np) * (1.0 - u) / M * (1.0 - ped) + ped * u)

	func top(x: float) -> float:
		return -hh(x) * tk

	func bot(x: float) -> float:
		return hh(x) * bk

	func curves(n: int = 24) -> Array:
		var t := PackedVector2Array()
		var b := PackedVector2Array()
		for i in n:
			var x: float = lerp(xn, xp, float(i) / (n - 1))
			t.append(Vector2(x, top(x)))
			b.append(Vector2(x, bot(x)))
		return [t, b]

	func outline(n: int = 24) -> PackedVector2Array:
		var cv := curves(n)
		var t: PackedVector2Array = cv[0]
		var b: PackedVector2Array = cv[1]
		b.reverse()
		return t + b

static func _fin_top(m: MB, bd: Body, x0: float, x1: float, dh: float, sweep: float, col: Color, kind: String = "round", und: float = 1.0) -> void:
	var pts := PackedVector2Array()
	var steps := 8
	for i in steps + 1:
		var s := float(i) / steps
		var x: float = lerp(x0, x1, s)
		var pr := 0.0
		match kind:
			"round": pr = pow(sin(PI * s), 0.7)
			"low": pr = min(1.0, min(s * 5.0, (1.0 - s) * 5.0))
			"front": pr = pow(1.0 - s, 0.6) * min(1.0, s * 8.0)
			"spiny": pr = (0.55 + 0.45 * float(i % 2)) * pow(sin(PI * s), 0.5)
			"sail": pr = pow(sin(PI * min(1.0, s * 1.4)), 0.6) * (1.0 - s * 0.6)
		pts.append(Vector2(x - sweep * pr, bd.top(x) - dh * pr))
	for i in range(steps, -1, -1):
		var x: float = lerp(x0, x1, float(i) / steps)
		pts.append(Vector2(x, bd.top(x) + 1.5))
	m.poly(pts, col, und)

static func _fin_bot(m: MB, bd: Body, x0: float, x1: float, dh: float, sweep: float, col: Color, kind: String = "round", und: float = 1.0) -> void:
	var pts := PackedVector2Array()
	var steps := 8
	for i in steps + 1:
		var s := float(i) / steps
		var x: float = lerp(x0, x1, s)
		var pr := 0.0
		match kind:
			"round": pr = pow(sin(PI * s), 0.7)
			"low": pr = min(1.0, min(s * 5.0, (1.0 - s) * 5.0))
			"front": pr = pow(1.0 - s, 0.6) * min(1.0, s * 8.0)
		pts.append(Vector2(x - sweep * pr, bd.bot(x) + dh * pr))
	for i in range(steps, -1, -1):
		var x: float = lerp(x0, x1, float(i) / steps)
		pts.append(Vector2(x, bd.bot(x) - 1.5))
	m.poly(pts, col, und)

static func _shark_fin(m: MB, bd: Body, x0: float, w: float, dh: float, col: Color, bottom: bool = false) -> void:
	var x1 := x0 - w
	var s := 1.0 if bottom else -1.0
	var by0 := bd.bot(x0) if bottom else bd.top(x0)
	var by1 := bd.bot(x1) if bottom else bd.top(x1)
	var pts := PackedVector2Array([
		Vector2(x0, by0 - s * 1.5),
		Vector2(x0 - w * 0.55, by0 + s * dh * 0.7),
		Vector2(x1 - w * 0.12, by0 + s * dh),
		Vector2(x1 - w * 0.02, by1 + s * dh * 0.75),
		Vector2(x1 + w * 0.06, by1 + s * dh * 0.3),
		Vector2(x1, by1 - s * 1.5)])
	m.poly(pts, col)

static func _tail(m: MB, bd: Body, kind: String, size: float, col: Color) -> void:
	var px := bd.xp + 2.0
	var ph := bd.hh(bd.xp) * 0.9 + 0.5
	var TL: float = maxf(6.0, bd.xp + 50.0) * size
	var TH: float = maxf(bd.H * 0.95, 9.0) * size
	var pts := PackedVector2Array()
	match kind:
		"fork":
			pts = PackedVector2Array([Vector2(px, -ph), Vector2(px - TL * 0.7, -TH * 0.75), Vector2(px - TL, -TH),
				Vector2(px - TL * 0.82, -TH * 0.55), Vector2(px - TL * 0.5, 0), Vector2(px - TL * 0.82, TH * 0.55),
				Vector2(px - TL, TH), Vector2(px - TL * 0.7, TH * 0.75), Vector2(px, ph)])
		"lunate":
			pts = PackedVector2Array([Vector2(px, -ph), Vector2(px - TL * 0.55, -TH * 0.8), Vector2(px - TL * 1.05, -TH * 1.3),
				Vector2(px - TL * 0.62, -TH * 0.45), Vector2(px - TL * 0.45, 0), Vector2(px - TL * 0.62, TH * 0.45),
				Vector2(px - TL * 1.05, TH * 1.3), Vector2(px - TL * 0.55, TH * 0.8), Vector2(px, ph)])
		"round", "veil":
			var big := 1.6 if kind == "veil" else 1.0
			pts.append(Vector2(px, -ph))
			for i in 11:
				var a: float = lerp(-1.25, 1.25, i / 10.0)
				var r := TL * big * (1.0 + (0.25 * sin(a * 6.0) if kind == "veil" else 0.0))
				pts.append(Vector2(px - cos(a) * r, sin(a) * TH * 0.95 * big))
			pts.append(Vector2(px, ph))
		"truncate":
			pts = PackedVector2Array([Vector2(px, -ph), Vector2(px - TL, -TH * 0.95), Vector2(px - TL * 0.92, 0),
				Vector2(px - TL, TH * 0.95), Vector2(px, ph)])
		"heter":
			pts = PackedVector2Array([Vector2(px, -ph), Vector2(px - TL * 0.6, -TH * 0.9), Vector2(px - TL * 1.15, -TH * 1.6),
				Vector2(px - TL * 0.95, -TH * 1.3), Vector2(px - TL * 0.62, -TH * 0.25), Vector2(px - TL * 0.7, TH * 0.3),
				Vector2(px - TL * 0.78, TH * 0.75), Vector2(px - TL * 0.45, TH * 0.55), Vector2(px, ph)])
		"fluke":
			pts = PackedVector2Array([Vector2(px, -ph), Vector2(px - TL * 0.55, -TH * 0.55), Vector2(px - TL * 0.95, -TH * 1.0),
				Vector2(px - TL * 1.05, -TH * 0.85), Vector2(px - TL * 0.8, -TH * 0.2), Vector2(px - TL * 0.7, 0),
				Vector2(px - TL * 0.8, TH * 0.2), Vector2(px - TL * 1.05, TH * 0.85), Vector2(px - TL * 0.95, TH * 1.0),
				Vector2(px - TL * 0.55, TH * 0.55), Vector2(px, ph)])
		"clavus":
			pts.append(Vector2(px + 2, -bd.hh(bd.xp)))
			for i in 9:
				var y: float = lerp(-bd.hh(bd.xp), bd.hh(bd.xp), i / 8.0)
				pts.append(Vector2(px - 7.0 - 2.0 * sin(i * 1.7), y))
			pts.append(Vector2(px + 2, bd.hh(bd.xp)))
		_:
			return
	m.poly(pts, col)

static func _eye(m: MB, pos: Vector2, r: float, iris: Color = Color(0.85, 0.75, 0.3)) -> void:
	m.circle(pos, r * 1.18, Color(0.08, 0.08, 0.08, 0.9))
	m.circle(pos, r, iris)
	m.circle(pos, r * 0.62, Color(0.02, 0.02, 0.03))
	m.circle(pos + Vector2(r * 0.3, -r * 0.32), r * 0.24, Color(1, 1, 1, 0.9), 8)

static func _pect(m: MB, p: Vector2, l: float, col: Color, ang: float = 0.45, wide: float = 0.22) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var t := float(i) / 9.0
		pts.append(p + Vector2(-l * t, -sin(t * PI) * l * wide * 0.8).rotated(ang))
	for i in range(8, 0, -1):
		var t := float(i) / 9.0
		pts.append(p + Vector2(-l * t, sin(t * PI) * l * wide).rotated(ang))
	m.poly_flap(pts, col, p, l, 1.0, 1.0)

# ============================================================ РЫБА

static func _make_body(a: Dictionary) -> Body:
	var bd := Body.new()
	bd.H = a.get("h", 0.25) * 50.0
	bd.np = a.get("np", 0.55)
	bd.ped = a.get("ped", 0.12)
	bd.xp = a.get("end", -30.0)
	bd.tk = a.get("tk", 1.0)
	bd.bk = a.get("bk", 1.0)
	if a.get("tail", "fork") == "none":
		bd.xp = -50.0
		bd.ped = 0.02
	bd.setup()
	return bd

static func _fish(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var bd := _make_body(a)
	var c1: Color = a.get("c1", Color(0.4, 0.5, 0.6))
	var c2: Color = a.get("c2", Color(0.9, 0.9, 0.9))
	var c3: Color = a.get("c3", c1)
	var fc := _al(c3, 0.88)
	var tail: String = a.get("tail", "fork")
	var H := bd.H
	# --- хвост и спинные/анальные плавники (позади тела)
	var tail_col := fc
	if a.get("pattern", "") == "tang":
		tail_col = Color(0.95, 0.82, 0.1)
	_tail(m, bd, tail, a.get("ts", 1.0), tail_col)
	var dorsal: String = a.get("dorsal", "single")
	var dx: float = a.get("dx", 2.0)
	match dorsal:
		"single":
			var dw: float = a.get("dw", 26.0)
			_fin_top(m, bd, dx + dw * 0.5, dx - dw * 0.5, H * 0.75, 6.0, fc)
		"small":
			_fin_top(m, bd, dx + 6.0, dx - 6.0, H * 0.5, 3.0, fc)
		"double":
			_fin_top(m, bd, 18.0, 2.0, H * 0.8, 4.0, fc, "spiny" if a.get("pattern", "") == "stripes" else "round")
			_fin_top(m, bd, -2.0, -16.0, H * 0.6, 3.0, fc)
		"triple":
			_fin_top(m, bd, 22.0, 10.0, H * 0.6, 2.0, fc)
			_fin_top(m, bd, 7.0, -6.0, H * 0.6, 2.0, fc)
			_fin_top(m, bd, -9.0, -22.0, H * 0.5, 2.0, fc)
		"spiny":
			_fin_top(m, bd, 22.0, -18.0, H * 0.55, 3.0, fc, "spiny")
		"long_low":
			_fin_top(m, bd, 22.0, bd.xp + 2.0, H * 0.35, 1.0, fc, "low")
		"angel":
			_fin_top(m, bd, 18.0, bd.xp + 4.0, H * 1.1, 18.0, fc, "sail")
			_fin_bot(m, bd, 10.0, bd.xp + 4.0, H * 1.0, 16.0, fc, "front")
		"sail_small":
			_fin_top(m, bd, 28.0, 14.0, H * 1.1, 4.0, fc, "front")
		"sail_huge":
			_fin_top(m, bd, 30.0, -22.0, H * 2.45, 6.0, fc, "sail")
			for si in 9:
				var sx: float = lerpf(26.0, -18.0, float(si) / 8.0)
				m.ribbon(PackedVector2Array([Vector2(sx, bd.top(sx)), Vector2(sx - 4.0, bd.top(sx) - H * (2.1 - float(si) * 0.14))]), 0.8, 0.4, _lt(c3, 0.25))
		"lion":
			for li in 11:
				var sx: float = lerpf(28.0, -20.0, float(li) / 10.0)
				var sy: float = bd.top(sx)
				var sp_h: float = H * (1.55 + 0.35 * sin(float(li) * 0.6))
				var s_col: Color = c1 if li % 2 == 0 else c2
				m.ribbon(PackedVector2Array([Vector2(sx, sy + 1.0), Vector2(sx - 5.0 - float(li) * 0.6, sy - sp_h)]), 2.2, 0.5, s_col)
			for li in 6:
				var sx: float = lerpf(6.0, -22.0, float(li) / 5.0)
				var sy: float = bd.bot(sx)
				m.ribbon(PackedVector2Array([Vector2(sx, sy - 1.0), Vector2(sx - 5.0, sy + H * 1.15)]), 1.8, 0.5, c2 if li % 2 == 0 else c1)
		"mola":
			_fin_top(m, bd, -18.0, -32.0, H * 0.95, 10.0, fc, "round")
			_fin_bot(m, bd, -18.0, -32.0, H * 0.95, 10.0, fc, "round")
		"spikes":
			for sx in [22.0, 12.0, 2.0]:
				var by := bd.top(sx)
				m.tri(Vector2(sx + 2.0, by + 1), Vector2(sx - 2.5, by - H * 0.9), Vector2(sx - 2.0, by + 1), _dk(c1, 0.3))
			_fin_top(m, bd, -6.0, -20.0, H * 0.5, 2.0, fc)
	if a.get("anal", true) and dorsal != "angel" and dorsal != "mola" and dorsal != "lion":
		if a.get("anal_long", false):
			_fin_bot(m, bd, 5.0, bd.xp + 2.0, H * 0.4, 1.0, fc, "low")
		else:
			_fin_bot(m, bd, -8.0, -20.0, H * 0.45, 3.0, fc)
	# --- тело
	var cv := bd.curves(26)
	var mid := c1.lerp(c2, 0.55)
	m.bands(cv[0], cv[1], [[0.0, _dk(c1, 0.12)], [0.25, c1], [0.55, mid], [1.0, c2]])
	_pattern(m, bd, a, rng)
	if a.get("remora", false):
		m.ellipse(Vector2(31.0, bd.top(31.0) + 0.6), 11.0, 2.0, _dk(c1, 0.32), 0.0, 12, 0.0)
		for ri in 6:
			var rx: float = 23.0 + float(ri) * 3.0
			m.ribbon(PackedVector2Array([Vector2(rx, bd.top(rx) - 1.0), Vector2(rx, bd.top(rx) + 2.0)]), 0.8, 0.8, _lt(c2, 0.2), 0.0)
	if a.has("throat"):
		m.ellipse(Vector2(bd.xn - 12.0, bd.bot(bd.xn - 12.0) * 0.5), 7.0, bd.hh(bd.xn - 12.0) * 0.45, a.throat)
	if a.has("line"):
		var lp := PackedVector2Array()
		for i in 12:
			var x: float = lerp(bd.xn - 14.0, bd.xp, i / 11.0)
			lp.append(Vector2(x, -bd.hh(x) * 0.1))
		m.ribbon(lp, 1.6, 0.6, a.line)
	if a.get("scutes", false):
		for i in 10:
			var x: float = lerp(30.0, bd.xp + 2.0, i / 9.0)
			m.ellipse(Vector2(x, bd.top(x) + 1.0), 2.2, 1.4, _lt(c1, 0.4), 0.0, 6)
			m.ellipse(Vector2(x, 0.0), 2.0, 1.2, _lt(c1, 0.35), 0.0, 6)
	if a.get("finlets", false):
		var flc: Color = a.get("finlet_c", fc)
		for i in 5:
			var x: float = lerp(-14.0, bd.xp + 1.0, i / 4.0)
			var t := bd.top(x)
			var b := bd.bot(x)
			m.tri(Vector2(x + 1.5, t + 0.5), Vector2(x - 1.5, t - 2.6), Vector2(x - 1.2, t + 0.5), flc)
			m.tri(Vector2(x + 1.5, b - 0.5), Vector2(x - 1.5, b + 2.6), Vector2(x - 1.2, b - 0.5), flc)
	if a.get("spines", false):
		for i in 16:
			var x: float = lerp(bd.xn - 6.0, bd.xp + 6.0, i / 15.0)
			for s in [-1.0, 1.0]:
				var y: float = bd.top(x) if s < 0 else bd.bot(x)
				m.tri(Vector2(x + 1.2, y - s * 0.5), Vector2(x - 0.5, y + s * 3.0), Vector2(x - 1.2, y - s * 0.5), _al(_dk(c1, 0.3), 0.8))
	# --- жабры
	var gx := bd.xn - (bd.xn - bd.xp) * 0.24
	var gp := PackedVector2Array()
	for i in 7:
		var t := float(i) / 6.0
		var y: float = lerp(bd.top(gx) * 0.7, bd.bot(gx) * 0.7, t)
		gp.append(Vector2(gx - sin(t * PI) * 3.0, y))
	m.ribbon(gp, 0.9, 0.9, _al(_dk(c1, 0.45), 0.55))
	# --- рот
	_mouth(m, bd, a, info)
	# --- грудной плавник / крылья летучей рыбы / веер крылатки
	if a.get("wings", false):
		var px := bd.xn - (bd.xn - bd.xp) * 0.26
		_pect(m, Vector2(px, bd.bot(px) * 0.1), 46.0, Color(0.68, 0.86, 0.98, 0.72), 0.22, 0.30)
		_pect(m, Vector2(px - 22.0, bd.bot(px - 22.0) * 0.45), 22.0, Color(0.68, 0.86, 0.98, 0.62), 0.38, 0.24)
	elif dorsal == "lion":
		var px := bd.xn - (bd.xn - bd.xp) * 0.28
		for wi in 6:
			var ang: float = 0.2 + float(wi) * 0.22
			m.ribbon(PackedVector2Array([Vector2(px, 2.0), Vector2(px - cos(ang) * 28.0, 2.0 + sin(ang) * 28.0)]), 2.4, 0.5, c2 if wi % 2 == 0 else c1, 0.0, Color(0, 0, 0, 0), Vector2(px, 2.0), 28.0, 1.0)
	elif a.get("pect", true):
		var px := bd.xn - (bd.xn - bd.xp) * 0.3
		_pect(m, Vector2(px, bd.bot(px) * 0.3), H * 0.9 + 3.0, _al(_lt(c3, 0.1), 0.8))
	# --- глаз / прозрачный купол бочкоглаза
	var ex := bd.xn - (bd.xn - bd.xp) * 0.12
	var er: float = a.get("eye", 3.5)
	if a.get("barreleye", false):
		m.ellipse(Vector2(36.0, -5.5), 14.0, 10.5, Color(0.55, 0.85, 0.95, 0.28), -0.05, 18, 0.0)
		m.ellipse(Vector2(36.0, -7.5), 10.0, 5.5, Color(0.85, 0.98, 1.0, 0.22), -0.05, 14, 0.0)
		m.ellipse(Vector2(38.0, -6.0), 3.6, 5.2, Color(0.18, 0.96, 0.42, 0.95), 0.0, 12, 0.0)
		m.ellipse(Vector2(38.0, -8.5), 2.8, 2.0, Color(0.75, 1.0, 0.65, 0.98), 0.0, 10, 0.0)
		info.glow.append(Vector2(38.0, -7.5))
	else:
		_eye(m, Vector2(ex, bd.top(ex) * 0.35), er, a.get("ec", Color(0.85, 0.78, 0.45)))
	# --- усы
	if a.has("barbels"):
		var bl: float = a.barbels
		for k in [0, 1]:
			var bp := PackedVector2Array()
			for i in 8:
				var t := float(i) / 7.0
				bp.append(Vector2(bd.xn - 3.0 - t * bl * (0.8 + 0.2 * k), 1.5 + t * bl * (0.35 + 0.25 * k) + sin(t * 3.0) * 2.0))
			m.ribbon(bp, 1.3, 0.3, _dk(c1, 0.2), 1.0)
	if a.has("sword"):
		var sl: float = a.sword
		m.poly(PackedVector2Array([Vector2(bd.xn - 4, -2.0), Vector2(bd.xn + sl, -0.4), Vector2(bd.xn + sl, 0.3), Vector2(bd.xn - 4, 1.5)]), _dk(c1, 0.1), 0.0)
		info.mouth = Vector2(bd.xn + sl * 0.6, 0.0)
	if a.has("snout"):
		var sn: float = a.snout
		m.poly(PackedVector2Array([Vector2(bd.xn - 6, -1.8), Vector2(bd.xn + sn, -0.6), Vector2(bd.xn + sn, 0.6), Vector2(bd.xn - 6, 2.0)]), _dk(c1, 0.05), 0.0)
		info.mouth = Vector2(bd.xn + sn * 0.5, 0.5)
	if a.get("lure", false):
		var lp := PackedVector2Array()
		for i in 10:
			var t := float(i) / 9.0
			lp.append(Vector2(bd.xn - 10.0 + t * 26.0, bd.top(bd.xn - 10.0) - sin(t * 2.2) * H * 0.9 - t * 4.0))
		m.ribbon(lp, 1.4, 0.8, _dk(c1, 0.1), 0.0)
		var tip := lp[lp.size() - 1]
		m.circle(tip, 3.4, Color(0.6, 1.0, 0.95), 12, 0.0)
		m.circle(tip, 1.6, Color(1, 1, 1), 8, 0.0)
		info.glow.append(tip)
	if a.get("pattern", "") == "photophores":
		var pc: Color = a.get("pc", Color(0.5, 0.9, 1.0))
		for i in 7:
			var x: float = lerp(bd.xn - 12.0, bd.xp + 6.0, i / 6.0)
			m.circle(Vector2(x, bd.bot(x) * 0.7), 1.3, pc, 8)
		info.glow.append(Vector2(0, bd.bot(0) * 0.7))
	info.mouth = info.mouth if a.has("sword") or a.has("snout") else Vector2(bd.xn - 2.0, 1.0)
	var big: float = 1.0 + max(0.0, (bd.H - 12.0) / 30.0)
	info.anim.amp = 2.2 * big
	info.anim.head_x = bd.xn - (bd.xn - bd.xp) * 0.3
	if tail == "none":
		info.anim.amp = 3.5
		info.anim.wave_k = 0.1

static func _pattern(m: MB, bd: Body, a: Dictionary, rng: RandomNumberGenerator) -> void:
	var pat: String = a.get("pattern", "none")
	var pc: Color = a.get("pc", Color(0.1, 0.1, 0.1))
	var span := bd.xn - bd.xp
	match pat:
		"stripes", "bars":
			var nb := 5 if pat == "stripes" else 8
			var w := 4.0 if pat == "stripes" else 2.2
			for i in nb:
				var xc: float = lerp(bd.xn - span * 0.3, bd.xp + 6.0, float(i) / (nb - 1))
				var pts := PackedVector2Array()
				for k in 4:
					var x: float = xc + w * 0.5 - w * k / 3.0
					pts.append(Vector2(x, bd.top(x) + 0.5))
				for k in 4:
					var x: float = xc - w * 0.5 + w * k / 3.0 + 1.5
					pts.append(Vector2(x, lerp(bd.top(x), bd.bot(x), 0.72 if pat == "stripes" else 0.45)))
				m.poly(pts, _al(pc, 0.75))
		"clown":
			for xc in [bd.xn - 13.0, bd.xn - span * 0.5, bd.xp + 3.0]:
				for layer in [[6.5, Color(0.05, 0.05, 0.05)], [4.5, Color(1, 1, 1)]]:
					var w: float = layer[0]
					var pts := PackedVector2Array()
					for k in 5:
						var x: float = xc + w * 0.5 - w * k / 4.0
						pts.append(Vector2(x, bd.top(x) + 0.3))
					for k in 5:
						var x: float = xc - w * 0.5 + w * k / 4.0
						pts.append(Vector2(x, bd.bot(x) - 0.3))
					m.poly(pts, layer[1])
		"spots", "mottle":
			var cnt := 26 if pat == "spots" else 12
			for i in cnt:
				var x := rng.randf_range(bd.xp + 4.0, bd.xn - 8.0)
				var y := rng.randf_range(bd.top(x) * 0.85, bd.bot(x) * 0.5)
				var r := rng.randf_range(0.9, 2.0) * (1.0 + bd.H / 25.0) * (2.0 if pat == "mottle" else 1.0)
				m.ellipse(Vector2(x, y), r, r * 0.8, _al(pc, 0.7 if pat == "spots" else 0.45), rng.randf() * 3.0, 8)
		"line", "dots_line":
			if pat == "line":
				var lp := PackedVector2Array()
				for i in 12:
					var x: float = lerp(bd.xn - 8.0, bd.xp, i / 11.0)
					lp.append(Vector2(x, -bd.hh(x) * 0.05))
				m.ribbon(lp, bd.H * 0.3, bd.H * 0.15, _al(pc, 0.8))
			else:
				for i in 7:
					var x: float = lerp(bd.xn - 18.0, bd.xp + 10.0, i / 6.0)
					m.circle(Vector2(x, -bd.hh(x) * 0.2), 1.2, _al(pc, 0.8), 8)
		"waves":
			for k in 9:
				var x0: float = lerp(bd.xn - 15.0, bd.xp + 4.0, k / 8.0)
				var lp := PackedVector2Array()
				for i in 6:
					var t := float(i) / 5.0
					var x := x0 - t * 3.0 + sin(t * 9.0) * 1.2
					lp.append(Vector2(x, lerp(bd.top(x) + 0.5, bd.top(x) * 0.15, t)))
				m.ribbon(lp, 1.3, 0.8, _al(pc, 0.8))
		"scales":
			for i in 9:
				for j in 4:
					var x: float = lerp(bd.xn - 14.0, bd.xp + 4.0, i / 8.0) + (j % 2) * 2.5
					var y: float = lerp(bd.top(x) * 0.8, bd.bot(x) * 0.7, j / 3.0)
					m.ellipse(Vector2(x, y), 2.3 * (1.0 + bd.H / 30.0), 1.7 * (1.0 + bd.H / 30.0), _al(pc, 0.22), 0.0, 8)
		"tang":
			var lp := PackedVector2Array()
			for i in 12:
				var t := float(i) / 11.0
				var x: float = lerp(bd.xn - 12.0, bd.xp + 2.0, t)
				lp.append(Vector2(x, lerp(bd.top(x) * 0.55, bd.bot(x) * 0.1, sin(t * PI) * 0.8)))
			m.ribbon(lp, bd.H * 0.35, bd.H * 0.15, pc)
		"cleaner":
			var lp := PackedVector2Array()
			for i in 12:
				var t := float(i) / 11.0
				var x: float = lerpf(bd.xn - 4.0, bd.xp, t)
				lp.append(Vector2(x, 0.0))
			m.ribbon(lp, bd.H * 0.45, bd.H * 0.95, Color(0.05, 0.06, 0.10))
			m.ribbon(lp, bd.H * 0.18, bd.H * 0.28, Color(0.22, 0.88, 1.0))
		"zebra":
			for zi in 8:
				var xc: float = lerpf(bd.xn - 10.0, bd.xp + 6.0, float(zi) / 7.0)
				var pts := PackedVector2Array([
					Vector2(xc + 2.2, bd.top(xc) + 0.3), Vector2(xc - 2.2, bd.top(xc) + 0.3),
					Vector2(xc - 1.6, bd.bot(xc) - 0.3), Vector2(xc + 2.6, bd.bot(xc) - 0.3)])
				m.poly(pts, _al(pc, 0.88))

static func _mouth(m: MB, bd: Body, a: Dictionary, info: Dictionary) -> void:
	var kind: String = a.get("mouth", "")
	var c1: Color = a.get("c1", Color.GRAY)
	var dark := _dk(c1, 0.6)
	match kind:
		"", "big", "teeth":
			var l := 7.0 if kind == "" else 12.0
			var lp := PackedVector2Array([Vector2(bd.xn + 0.5, 0.8), Vector2(bd.xn - l * 0.5, 1.6), Vector2(bd.xn - l, 1.2 + bd.H * 0.05)])
			m.ribbon(lp, 1.1, 0.6, _al(dark, 0.8))
			if kind == "teeth":
				for i in 5:
					var x := bd.xn - 1.0 - i * l / 5.0
					m.tri(Vector2(x, 1.0), Vector2(x - 1.0, 2.8), Vector2(x - 2.0, 1.2), Color(0.97, 0.95, 0.9))
					m.tri(Vector2(x - 1.0, 2.2), Vector2(x - 1.8, 0.4), Vector2(x - 2.6, 2.0), Color(0.97, 0.95, 0.9))
		"viper":
			var mouth := PackedVector2Array([Vector2(bd.xn + 2, -1), Vector2(bd.xn - 15, 2.5), Vector2(bd.xn + 3, 8)])
			m.poly(mouth, Color(0.06, 0.03, 0.08))
			for i in 6:
				var x := bd.xn + 1.0 - float(i) * 2.4
				var fang: float = 5.5 - float(i) * 0.55
				m.tri(Vector2(x + 0.6, 0.0), Vector2(x, fang), Vector2(x - 0.6, 0.0), Color(0.92, 0.98, 1.0))
				m.tri(Vector2(x + 0.5, 6.2), Vector2(x + 0.4, 6.2 - fang * 1.15), Vector2(x - 0.5, 6.2), Color(0.92, 0.98, 1.0))
			m.ribbon(PackedVector2Array([Vector2(bd.xn - 4, 4), Vector2(bd.xn + 8, 12), Vector2(bd.xn + 16, 8)]), 0.8, 0.5, Color(0.3, 0.95, 0.9))
			m.circle(Vector2(bd.xn + 16, 8), 2.2, Color(0.45, 1.0, 0.95), 8, 0.0)
			info.glow.append(Vector2(bd.xn + 16, 8))
		"angler":
			var mouth := PackedVector2Array([Vector2(bd.xn + 2, -2), Vector2(bd.xn - 16, 2), Vector2(bd.xn + 3, 10)])
			m.poly(mouth, Color(0.08, 0.02, 0.03))
			for i in 7:
				var t := float(i) / 6.0
				var p1 := Vector2(bd.xn + 2, -2).lerp(Vector2(bd.xn - 15, 2), t)
				var p2 := Vector2(bd.xn + 3, 10).lerp(Vector2(bd.xn - 15, 2), t)
				m.tri(p1 + Vector2(1, 0), p1 + Vector2(0, 4.5 - t * 2.5), p1 + Vector2(-1.2, 0), Color(0.95, 0.95, 0.85))
				m.tri(p2 + Vector2(1, 0), p2 + Vector2(0, -4.0 + t * 2.0), p2 + Vector2(-1.2, 0), Color(0.95, 0.95, 0.85))
		"gulper":
			m.poly(PackedVector2Array([Vector2(50, -1), Vector2(28, -4), Vector2(30, 4), Vector2(52, 12), Vector2(56, 4)]), Color(0.12, 0.1, 0.12), 0.0)

# ============================================================ МАЛЁК

static func _fry(m: MB, a: Dictionary, info: Dictionary) -> void:
	var bd := Body.new()
	bd.H = 11.0
	bd.np = 0.42
	bd.ped = 0.05
	bd.xp = -50.0
	bd.setup()
	var c1: Color = a.c1
	var c2: Color = a.c2
	# плавниковая кайма
	var fin := PackedVector2Array()
	for i in 14:
		var x: float = lerp(5.0, -50.0, i / 13.0)
		fin.append(Vector2(x, bd.top(x) - 3.5 * sin(PI * i / 13.0) - 1.0))
	for i in range(13, -1, -1):
		var x: float = lerp(0.0, -50.0, i / 13.0)
		fin.append(Vector2(x, bd.bot(x) + 3.0 * sin(PI * i / 13.0) + 1.0))
	m.poly(fin, Color(0.9, 0.95, 0.95, 0.35))
	var cv := bd.curves(22)
	m.bands(cv[0], cv[1], [[0.0, _al(c1, 0.85)], [0.5, _al(c1.lerp(c2, 0.5), 0.75)], [1.0, _al(c2, 0.8)]])
	# хребет
	var sp := PackedVector2Array()
	for i in 10:
		var x: float = lerp(30.0, -46.0, i / 9.0)
		sp.append(Vector2(x, -bd.hh(x) * 0.1))
	m.ribbon(sp, 1.2, 0.5, Color(0.5, 0.55, 0.5, 0.5))
	m.ellipse(Vector2(18, 5.5), 10.0, 5.0, Color(1.0, 0.72, 0.3, 0.9))
	m.ellipse(Vector2(20, 4.5), 4.0, 2.0, Color(1, 0.9, 0.6, 0.8))
	_eye(m, Vector2(37, -1.5), a.get("eye", 8.0), Color(0.75, 0.8, 0.7))
	info.mouth = Vector2(48, 1)
	info.anim.amp = 3.0
	info.anim.head_x = 25.0
	info.anim.freq = 12.0

# ============================================================ УГОРЬ

static func _eel(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var bd := Body.new()
	bd.H = a.get("h", 0.08) * 50.0
	bd.np = 0.35
	bd.ped = 0.0
	bd.xp = -50.0
	bd.custom = func(u: float) -> float:
		return bd.H * (pow(min(u * 8.0, 1.0), 0.5) * (1.0 - pow(u, 3.0) * 0.85))
	var c1: Color = a.c1
	var c2: Color = a.c2
	var c3: Color = a.get("c3", c1)
	if a.get("crest", false):
		_fin_top(m, bd, 44.0, -50.0, bd.H * 1.8, 0.0, _al(c3, 0.9), "low")
		for i in 6:
			var x := 44.0 - i * 3.0
			m.ribbon(PackedVector2Array([Vector2(x, bd.top(x)), Vector2(x - 4.0, bd.top(x) - 16.0 + i)]), 1.4, 0.6, c3)
	elif a.get("sea_snake", false):
		# Уплощённый плавательный хвост морской змеи
		_fin_top(m, bd, -26.0, -50.0, bd.H * 1.35, 0.0, _al(c1, 0.92), "low")
		_fin_bot(m, bd, -26.0, -50.0, bd.H * 1.35, 0.0, _al(c2, 0.92), "low")
	else:
		_fin_top(m, bd, 20.0, -50.0, bd.H * 0.7, 0.0, _al(c3, 0.85), "low")
	if not a.get("sea_snake", false):
		_fin_bot(m, bd, 0.0 if not a.get("anal_fin", false) else 30.0, -50.0, bd.H * (0.6 if not a.get("anal_fin", false) else 1.1), 0.0, _al(c3.lerp(c2, 0.5), 0.85), "low")
	var cv := bd.curves(40)
	m.bands(cv[0], cv[1], [[0.0, _dk(c1, 0.15)], [0.35, c1], [0.75, c1.lerp(c2, 0.7)], [1.0, c2]])
	if a.get("sea_snake", false):
		for si in 14:
			var sx: float = lerpf(44.0, -46.0, float(si) / 13.0)
			m.poly(PackedVector2Array([
				Vector2(sx + 1.8, bd.top(sx)), Vector2(sx - 1.8, bd.top(sx)),
				Vector2(sx - 1.8, bd.bot(sx)), Vector2(sx + 1.8, bd.bot(sx))]), Color(0.08, 0.09, 0.12))
	_pattern(m, bd, a, rng)
	if a.get("frilled", false):
		for fi in 6:
			var gx: float = 38.0 - float(fi) * 2.1
			m.ribbon(PackedVector2Array([Vector2(gx, bd.top(gx) * 0.85), Vector2(gx - 1.5, bd.bot(gx) * 0.85)]), 1.5, 1.3, Color(0.55, 0.16, 0.20, 0.9))
	if a.get("mouth", "") == "gulper":
		_mouth(m, bd, a, info)
		m.circle(Vector2(-50, 0), 2.5, Color(1.0, 0.4, 0.6), 8, 1.0)
		info.glow.append(Vector2(-50, 0))
	else:
		var lp := PackedVector2Array([Vector2(50.5, 0.3), Vector2(45, 1.0), Vector2(41, 1.2)])
		m.ribbon(lp, 0.9, 0.5, _dk(c1, 0.6))
		if a.get("mouth", "") == "teeth":
			for i in 4:
				var x := 49.0 - i * 2.0
				m.tri(Vector2(x, 0.5), Vector2(x - 0.6, 2.2), Vector2(x - 1.2, 0.6), Color(1, 1, 0.95))
		if not a.get("sea_snake", false):
			_pect(m, Vector2(38, bd.bot(38) * 0.3), bd.H * 1.3, _al(c3, 0.8), 0.5)
	_eye(m, Vector2(46, bd.top(46) * 0.4), a.get("eye", 2.5), Color(0.8, 0.7, 0.3))
	info.mouth = Vector2(49, 0.5)
	info.anim.amp = max(3.5, bd.H * 0.9)
	info.anim.wave_k = 0.11
	info.anim.head_x = 42.0
	info.anim.freq = 6.0

# ============================================================ АКУЛА

static func _shark(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var bd := Body.new()
	bd.H = a.get("h", 0.2) * 50.0
	bd.np = a.get("np", 0.72)
	bd.ped = 0.1
	bd.xp = -28.0
	bd.bk = 0.92
	bd.setup()
	var c1: Color = a.c1
	var c2: Color = a.c2
	var c3: Color = a.get("c3", c1)
	var small: bool = a.get("small_fins", false)
	var fk := 0.55 if small else 1.0
	if a.get("whip_tail", false):
		# Лисья акула: гигантский хлыстообразный верхний хвост!
		var px := bd.xp + 2.0
		var ph := bd.hh(bd.xp) * 0.9 + 0.5
		m.poly(PackedVector2Array([
			Vector2(px, -ph), Vector2(px - 22.0, -bd.H * 1.2), Vector2(px - 58.0, -bd.H * 1.95),
			Vector2(px - 44.0, -bd.H * 1.25), Vector2(px - 14.0, -bd.H * 0.1),
			Vector2(px - 16.0, bd.H * 0.75), Vector2(px - 9.0, bd.H * 0.55), Vector2(px, ph)]), c3)
	else:
		_tail(m, bd, "heter", 1.05, c3)
	_shark_fin(m, bd, 10.0, 16.0, bd.H * 1.2 * fk, c3)
	_shark_fin(m, bd, -16.0, 6.0, bd.H * 0.45 * fk, c3)
	_shark_fin(m, bd, -14.0, 6.0, bd.H * 0.4 * fk, c3, true)
	_shark_fin(m, bd, 2.0, 7.0, bd.H * 0.45 * fk, c3, true)
	var cv := bd.curves(28)
	m.bands(cv[0], cv[1], [[0.0, _dk(c1, 0.15)], [0.3, c1], [0.5, c1.lerp(c2, 0.2)], [0.62, c2], [1.0, c2]])
	if a.get("whale_shark", false):
		# Клетчатый узор белых пятен и тонких линий китовой акулы
		for i in 7:
			var lx: float = lerpf(28.0, -24.0, float(i) / 6.0)
			m.ribbon(PackedVector2Array([Vector2(lx, bd.top(lx) * 0.92), Vector2(lx, bd.bot(lx) * 0.15)]), 0.65, 0.55, Color(0.92, 0.95, 0.98, 0.48))
		for i in 38:
			var sx := rng.randf_range(-26.0, 38.0)
			var sy := rng.randf_range(bd.top(sx) * 0.88, bd.bot(sx) * 0.18)
			m.circle(Vector2(sx, sy), rng.randf_range(0.75, 1.45), Color(0.94, 0.96, 0.98, 0.78), 7)
	if a.has("tips"):
		var tc: Color = a.tips
		m.ellipse(Vector2(-6.5, bd.top(10.0) - bd.H * 1.05 * fk), 2.8, 1.8, tc, 0.35, 8)
		m.ellipse(Vector2(-49.0, -bd.H * 1.38), 2.8, 1.8, tc, 0.55, 8)
	if a.get("scars", false):
		for i in 6:
			var x := rng.randf_range(-20.0, 35.0)
			var y := rng.randf_range(bd.top(x) * 0.7, 0.0)
			m.ribbon(PackedVector2Array([Vector2(x, y), Vector2(x - 5.0, y + 1.5)]), 0.8, 0.4, _lt(c1, 0.35))
	# жаберные щели
	for i in 5:
		var gx := 30.0 - i * 2.4
		m.ribbon(PackedVector2Array([Vector2(gx, bd.top(gx) * 0.45), Vector2(gx - 1.2, bd.bot(gx) * 0.25)]), 0.7, 0.5, _al(_dk(c1, 0.5), 0.7))
	# рот
	var mp := PackedVector2Array([Vector2(46.0, bd.bot(46.0) * 0.65), Vector2(41.0, bd.bot(41.0) * 0.8), Vector2(35.0, bd.bot(35.0) * 0.55)])
	m.ribbon(mp, 1.2, 0.8, Color(0.25, 0.1, 0.1, 0.85))
	if not a.get("whale_shark", false):
		for i in 5:
			var p := mp[0].lerp(mp[2], i / 5.0)
			m.tri(p + Vector2(0.8, 0), p + Vector2(0, -1.6), p + Vector2(-0.8, 0), Color(1, 1, 0.95, 0.9))
	if a.get("goblin", false):
		# Вытянутый рострум-клинок и выдвижная пасть акулы-домового
		m.poly(PackedVector2Array([Vector2(44, -bd.H * 0.5), Vector2(72, -bd.H * 0.28), Vector2(72, -bd.H * 0.06), Vector2(45, bd.H * 0.05)]), _lt(c1, 0.14), 0.0)
		m.poly(PackedVector2Array([Vector2(48, bd.H * 0.12), Vector2(58, bd.H * 0.35), Vector2(54, bd.H * 0.82), Vector2(40, bd.H * 0.75)]), Color(0.65, 0.24, 0.28), 0.0)
		for ti in 6:
			var tx: float = 55.0 - float(ti) * 2.2
			m.tri(Vector2(tx + 0.5, bd.H * 0.36), Vector2(tx, bd.H * 0.72), Vector2(tx - 0.5, bd.H * 0.36), Color(1, 0.98, 0.92), 0.0)
	if a.has("saw"):
		# Зубчатая пила рыбы-пилы!
		var sl: float = float(a.saw)
		m.poly(PackedVector2Array([Vector2(46, -1.8), Vector2(46 + sl, -0.7), Vector2(46 + sl, 0.7), Vector2(46, 1.8)]), _dk(c1, 0.08), 0.0)
		for ti in 9:
			var tx: float = 52.0 + float(ti) * (sl - 8.0) / 8.0
			m.tri(Vector2(tx - 0.8, -1.0), Vector2(tx + 0.2, -4.4), Vector2(tx + 1.0, -1.0), Color(0.92, 0.90, 0.82), 0.0)
			m.tri(Vector2(tx - 0.8, 1.0), Vector2(tx + 0.2, 4.4), Vector2(tx + 1.0, 1.0), Color(0.92, 0.90, 0.82), 0.0)
	if a.get("hammer", false):
		m.poly(PackedVector2Array([Vector2(44, -bd.H * 1.15), Vector2(51.5, -bd.H * 1.05), Vector2(51.5, bd.H * 0.7),
			Vector2(46, bd.H * 0.75), Vector2(43, 0)]), _dk(c1, 0.05), 0.0)
		_eye(m, Vector2(48.5, -bd.H * 0.9), a.get("eye", 2.0), Color(0.15, 0.15, 0.12))
	else:
		_eye(m, Vector2(40.0, bd.top(40.0) * 0.4), a.get("eye", 2.2), Color(0.1, 0.1, 0.1))
	# грудной плавник
	var pp := Vector2(25.0, bd.bot(25.0) * 0.55)
	var pl := bd.H * 1.6 * fk + 4.0
	m.poly_flap(PackedVector2Array([pp + Vector2(3, -1), pp + Vector2(-pl * 0.55, pl * 0.75), pp + Vector2(-pl * 0.78, pl * 0.9),
		pp + Vector2(-pl * 0.55, pl * 0.4), pp + Vector2(-6, 1)]), _dk(c3, 0.05), pp, pl, 1.0)
	info.mouth = Vector2(46.0 + float(a.get("saw", 0.0)) * 0.65 + (14.0 if a.get("goblin", false) else 0.0), 2.0)
	info.anim.amp = 2.6
	info.anim.head_x = 18.0
	info.anim.freq = 5.0
	info.anim.wave_k = 0.05

# ============================================================ КИТЫ

static func _whale(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var bd := Body.new()
	bd.H = a.get("h", 0.2) * 50.0
	bd.np = 0.42
	bd.ped = 0.07
	bd.xp = -34.0
	var head: String = a.get("head", "round")
	match head:
		"square":
			bd.custom = func(u: float) -> float:
				if u < 0.035:
					return bd.H * 0.92 * pow(u / 0.035, 0.35)
				if u < 0.42:
					return bd.H * (0.92 + 0.08 * (u - 0.035) / 0.385)
				var k := (u - 0.42) / 0.58
				return bd.H * ((1.0 - pow(k, 1.4)) * 0.93 + 0.07)
		"bow":
			bd.np = 0.38
			bd.tk = 1.15
		"melon":
			bd.np = 0.32
		"beak":
			bd.xn = 42.0
			bd.np = 0.38
	bd.setup()
	var c1: Color = a.c1
	var c2: Color = a.c2
	_tail(m, bd, "fluke", 1.0, _dk(c1, 0.05))
	match a.get("dorsal", "small"):
		"small":
			_shark_fin(m, bd, -12.0, 6.0, bd.H * 0.35, _dk(c1, 0.05))
		"curved":
			_shark_fin(m, bd, 4.0, 10.0, bd.H * 0.8, _dk(c1, 0.05))
		"tall":
			var x0 := 6.0
			var by := bd.top(x0)
			m.poly(PackedVector2Array([Vector2(x0, by + 1.5), Vector2(x0 - 6.0, by - bd.H * 1.9), Vector2(x0 - 8.0, by - bd.H * 1.95),
				Vector2(x0 - 9.0, bd.top(x0 - 9.0) + 1.5)]), c1)
		"hump":
			for i in 4:
				var x := -6.0 - i * 6.0
				m.ellipse(Vector2(x, bd.top(x) + 0.5), 3.0, 1.6, _dk(c1, 0.05), 0.0, 8)
	var cv := bd.curves(30)
	var t_mid := 0.55
	if a.get("patch", "") == "orca":
		m.bands(cv[0], cv[1], [[0.0, c1], [0.58, c1], [0.66, c2], [1.0, c2]])
	else:
		m.bands(cv[0], cv[1], [[0.0, _dk(c1, 0.12)], [0.3, c1], [t_mid, c1.lerp(c2, 0.5)], [1.0, c2]])
	if head == "beak":
		m.poly(PackedVector2Array([Vector2(40, -bd.H * 0.15), Vector2(50, -bd.H * 0.05), Vector2(51, bd.H * 0.15), Vector2(40, bd.H * 0.35)]), c1.lerp(c2, 0.4))
	if head == "square":
		m.poly(PackedVector2Array([Vector2(44, bd.H * 0.86), Vector2(12, bd.H * 1.02), Vector2(12, bd.H * 0.92), Vector2(44, bd.H * 0.78)]), _lt(c2, 0.2))
		for i in 6:
			var x := 40.0 - i * 4.5
			m.tri(Vector2(x, bd.H * 0.82), Vector2(x - 0.8, bd.H * 0.7), Vector2(x - 1.6, bd.H * 0.82), Color(1, 1, 0.95))
	if a.get("patch", "") == "orca":
		m.ellipse(Vector2(28, -bd.H * 0.32), 7.0, 2.6, c2, -0.15)
		m.ellipse(Vector2(-4, -bd.H * 0.6), 7.0, 2.0, Color(0.45, 0.45, 0.48), 0.1)
		var bp := PackedVector2Array()
		for i in 8:
			var x: float = lerp(-6.0, -24.0, i / 7.0)
			bp.append(Vector2(x, lerp(bd.bot(x) * 0.2, bd.bot(x) * 0.6, i / 7.0)))
		m.ribbon(bp, bd.H * 0.5, 0.5, c2)
	if a.get("grooves", false):
		for i in 5:
			var lp := PackedVector2Array()
			for k in 8:
				var x: float = lerp(46.0, 8.0, k / 7.0)
				lp.append(Vector2(x, bd.bot(x) * (0.6 + i * 0.09)))
			m.ribbon(lp, 0.7, 0.5, _al(_lt(c2, 0.4), 0.7))
	if a.get("spots", false):
		for i in 30:
			var x := rng.randf_range(-30.0, 40.0)
			var y := rng.randf_range(bd.top(x) * 0.9, bd.bot(x) * 0.3)
			m.ellipse(Vector2(x, y), rng.randf_range(0.6, 1.6), rng.randf_range(0.5, 1.2), _al(_lt(c1, 0.35), 0.6), 0.0, 6)
	if a.get("wrinkles", false):
		for i in 10:
			var x := rng.randf_range(-28.0, 10.0)
			m.ribbon(PackedVector2Array([Vector2(x, bd.top(x) * 0.6), Vector2(x - 2.0, bd.bot(x) * 0.2)]), 0.6, 0.4, _al(_dk(c1, 0.3), 0.5))
	if a.get("chin", false):
		m.ellipse(Vector2(40, bd.bot(40) * 0.55), 7.0, bd.H * 0.32, Color(0.92, 0.92, 0.9), 0.15)
	if a.get("knobs", false):
		for i in 6:
			m.circle(Vector2(46.0 - i * 3.0, bd.top(46.0 - i * 3.0) + 1.0), 0.9, _dk(c1, 0.2), 6)
	# рот
	var mx0 := 50.0 if head != "beak" else 50.5
	var my := bd.H * 0.12 if head != "square" else bd.H * 0.7
	var mlen := 16.0 if head == "bow" else (22.0 if a.get("grooves", false) else 10.0)
	var mp := PackedVector2Array()
	for i in 6:
		var t := float(i) / 5.0
		mp.append(Vector2(mx0 - t * mlen, my + sin(t * PI) * (-bd.H * 0.35 if head == "bow" else bd.H * 0.06) + t * 1.5))
	m.ribbon(mp, 1.0, 0.7, _al(_dk(c1, 0.6), 0.85))
	# дыхало
	m.ellipse(Vector2(28.0, bd.top(28.0) + 0.8), 1.4, 0.6, _dk(c1, 0.6), 0.0, 8)
	# глаз
	var ex := mx0 - mlen - 2.0
	_eye(m, Vector2(ex, my + 1.0 - bd.H * 0.1), 1.5 + bd.H * 0.05, Color(0.15, 0.12, 0.1))
	if a.get("tusk", false):
		var tp := PackedVector2Array()
		for i in 12:
			var t := float(i) / 11.0
			tp.append(Vector2(48.0 + t * 48.0, -1.0 - t * 2.0))
		m.ribbon(tp, 2.4, 0.6, Color(0.95, 0.92, 0.82), 0.0)
		for i in 10:
			var x := 52.0 + i * 4.4
			m.ribbon(PackedVector2Array([Vector2(x, -2.0 - (x - 48.0) / 24.0), Vector2(x + 1.5, -0.2 - (x - 48.0) / 24.0)]), 0.5, 0.5, Color(0.6, 0.55, 0.45), 0.0)
		info.mouth = Vector2(80, -2.5)
	else:
		info.mouth = Vector2(48, my)
	var fl: float = a.get("flip", 15.0)
	var pp := Vector2(mx0 - mlen - 6.0, bd.bot(mx0 - mlen - 6.0) * 0.55)
	var fcol := c1.lerp(c2, 0.3) if not a.get("knobs", false) else Color(0.9, 0.9, 0.9)
	_pect(m, pp, fl, fcol, 0.65, 0.18)
	info.anim.amp = 3.2
	info.anim.head_x = 12.0
	info.anim.freq = 3.0
	info.anim.wave_k = 0.035
	info.anim.flap_amp = 2.0
	info.anim.flap_freq = 3.0

# ============================================================ ТЮЛЕНЬ

static func _seal(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var bd := Body.new()
	bd.H = 13.0
	bd.np = 0.4
	bd.ped = 0.18
	bd.xp = -36.0
	bd.custom = func(u: float) -> float:
		var head := 0.62 * pow(min(u / 0.06, 1.0), 0.5)
		var neck := smoothstep(0.1, 0.22, u) * 0.4
		var body := (1.0 - pow(max(u - 0.3, 0.0) / 0.7, 1.6) * 0.82)
		return bd.H * min(head + neck, body)
	var c1: Color = a.c1
	var c2: Color = a.c2
	var pc: Color = a.get("pc", _dk(c1, 0.4))
	# задние ласты (или лопатообразный хвост ламантина / хвост калана)
	if a.get("manatee", false):
		m.ellipse(Vector2(-40, 0), 14.0, 12.0, _dk(c1, 0.12), 0.0, 18, 1.0)
	elif a.get("otter", false):
		m.ribbon(PackedVector2Array([Vector2(-30, 1), Vector2(-46, 2), Vector2(-60, 0)]), 8.5, 3.2, _dk(c1, 0.15), 1.0)
	else:
		for s in [-1.0, 1.0]:
			var base := Vector2(-34, s * 2.0)
			m.poly_flap(PackedVector2Array([base + Vector2(2, -2), base + Vector2(-14, s * 3.0 - 4.0), base + Vector2(-17, s * 5.0),
				base + Vector2(-13, s * 7.0 + 2.0), base + Vector2(2, 2)]), _dk(c1, 0.15), base, 17.0, 1.0, s)
	var cv := bd.curves(26)
	m.bands(cv[0], cv[1], [[0.0, _dk(c1, 0.1)], [0.4, c1], [0.75, c1.lerp(c2, 0.7)], [1.0, c2]])
	if not a.get("walrus", false) and not a.get("manatee", false) and not a.get("otter", false):
		var sp_cnt := 34 if a.get("leopard", false) else 22
		for i in sp_cnt:
			var x := rng.randf_range(-30.0, 36.0)
			var y := rng.randf_range(bd.top(x) * 0.85, bd.bot(x) * 0.45)
			m.ellipse(Vector2(x, y), rng.randf_range(0.9, 2.2), rng.randf_range(0.7, 1.5), _al(pc, 0.72), rng.randf() * 3.0, 6)
	if a.get("walrus", false):
		# Мощные бивни и пышные усы моржа!
		m.ellipse(Vector2(47, 4), 5.5, 4.2, _lt(c2, 0.1), 0.0, 10, 0.0)
		m.poly(PackedVector2Array([Vector2(46, 4), Vector2(49, 4), Vector2(47, 25), Vector2(44, 24)]), Color(0.96, 0.93, 0.84), 0.0)
		m.poly(PackedVector2Array([Vector2(42, 4), Vector2(45, 4), Vector2(43, 22), Vector2(40, 21)]), Color(0.92, 0.89, 0.78), 0.0)
		for k in 5:
			m.ribbon(PackedVector2Array([Vector2(47, 3.0 + k * 0.5), Vector2(54, 4.0 + k * 1.4)]), 0.6, 0.3, Color(0.86, 0.80, 0.70, 0.9), 0.0)
	if a.get("otter", false):
		m.ellipse(Vector2(44, -2), 7.5, 6.2, _lt(c2, 0.15), 0.0, 12, 0.0)
		m.circle(Vector2(38, -8), 2.4, _dk(c1, 0.15), 8, 0.0)
	m.ellipse(Vector2(50.5, 0.5), 1.6, 1.2, Color(0.1, 0.08, 0.08), 0.0, 8)
	for k in 3:
		m.ribbon(PackedVector2Array([Vector2(48, 2.0 + k * 0.6), Vector2(54, 1.0 + k * 2.2), Vector2(58, 1.5 + k * 3.5)]), 0.4, 0.2, Color(0.9, 0.9, 0.85, 0.8))
	_eye(m, Vector2(44.5, -2.6), 2.4, Color(0.1, 0.07, 0.05))
	_pect(m, Vector2(22, bd.bot(22.0) * 0.6), 13.0, _dk(c1, 0.1), 0.9, 0.25)
	info.mouth = Vector2(49, 1.5)
	info.anim.amp = 3.0
	info.anim.head_x = 10.0
	info.anim.freq = 4.0
	info.anim.wave_k = 0.04

# ============================================================ ПИНГВИН

static func _penguin(m: MB, a: Dictionary, info: Dictionary) -> void:
	var bd := Body.new()
	bd.H = 17.0
	bd.np = 0.5
	bd.ped = 0.15
	bd.xn = 42.0
	bd.xp = -40.0
	bd.setup()
	var black := Color(0.1, 0.12, 0.16)
	var white := Color(0.97, 0.97, 0.95)
	# лапки
	m.poly_flap(PackedVector2Array([Vector2(-34, 4), Vector2(-48, 8), Vector2(-49, 12), Vector2(-38, 10)]), Color(0.95, 0.55, 0.15), Vector2(-34, 6), 15.0, 0.0, 1.0)
	m.poly(PackedVector2Array([Vector2(-38, -2), Vector2(-50, 0), Vector2(-38, 3)]), black)
	var cv := bd.curves(24)
	m.bands(cv[0], cv[1], [[0.0, black], [0.42, black], [0.52, white], [1.0, Color(0.92, 0.92, 0.9)]])
	m.ellipse(Vector2(31, 2.5), 5.5, 3.0, Color(1.0, 0.75, 0.2, 0.85), 0.3)
	m.poly(PackedVector2Array([Vector2(40, -3), Vector2(55, 0.5), Vector2(40, 2.5)]), Color(0.15, 0.13, 0.12), 0.0)
	m.poly(PackedVector2Array([Vector2(41, 0.5), Vector2(52, 0.9), Vector2(41, 2.4)]), Color(1.0, 0.55, 0.2), 0.0)
	_eye(m, Vector2(35, -5), 2.0, Color(0.15, 0.1, 0.08))
	m.ribbon(PackedVector2Array([Vector2(16, -2), Vector2(4, 8), Vector2(-8, 14)]), 6.0, 2.0, black, 0.0, Color(0, 0, 0, 0), Vector2(16, -2), 26.0, 1.0)
	info.mouth = Vector2(52, 1)
	info.anim.amp = 1.2
	info.anim.head_x = 0.0
	info.anim.freq = 6.0
	info.anim.flap_amp = 5.0
	info.anim.flap_freq = 9.0

# ============================================================ КРОКОДИЛ / МОЗАЗАВР / МОРСКАЯ ИГУАНА

static func _croc(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	var c3: Color = a.get("c3", _dk(c1, 0.3))
	var fl: bool = a.get("flippers", false)
	var ig: bool = a.get("iguana", false)
	var bd := Body.new()
	bd.xn = 50.0 if not ig else 38.0
	bd.xp = -50.0
	bd.custom = func(u: float) -> float:
		var x := bd.xn - u * (bd.xn - bd.xp)
		if fl:
			if x > 30.0: return lerp(2.0, 6.5, (50.0 - x) / 20.0)
			if x > 20.0: return 6.5 + (30.0 - x) * 0.1
			if x > -15.0: return 8.0 + sin((20.0 - x) / 35.0 * PI) * 2.0
			return lerp(8.0, 1.5, (-15.0 - x) / 35.0)
		if ig:
			if x > 22.0: return lerpf(3.2, 6.5, (38.0 - x) / 16.0)
			if x > -12.0: return 7.2 + sin((22.0 - x) / 34.0 * PI) * 1.4
			return lerpf(6.5, 0.8, (-12.0 - x) / 38.0)
		if x > 28.0: return lerp(2.0, 4.6, (50.0 - x) / 22.0)
		if x > 18.0: return lerp(4.6, 5.8, (28.0 - x) / 10.0)
		if x > 12.0: return 5.2
		if x > -12.0: return 6.5 + sin((12.0 - x) / 24.0 * PI) * 1.2
		return lerp(6.0, 0.6, (-12.0 - x) / 38.0)
	var legc := _dk(c1, 0.08)
	if fl:
		for p in [[Vector2(14, 6), 16.0, 1.0], [Vector2(-14, 6), 12.0, -1.0]]:
			var pv: Vector2 = p[0]
			var l: float = p[1]
			m.poly_flap(PackedVector2Array([pv + Vector2(3, -1), pv + Vector2(-l * 0.5, l * 0.6), pv + Vector2(-l * 0.8, l * 0.7),
				pv + Vector2(-l * 0.6, l * 0.3), pv + Vector2(-4, 1)]), legc, pv, l, 0.0, p[2])
		m.poly(PackedVector2Array([Vector2(-44, 0), Vector2(-56, -9), Vector2(-53, 0), Vector2(-58, 12), Vector2(-46, 1)]), legc)
	else:
		for p in [[Vector2(10, 5), 1.0], [Vector2(-10, 5), -1.0]]:
			var pv: Vector2 = p[0]
			m.ribbon(PackedVector2Array([pv, pv + Vector2(-3, 5), pv + Vector2(-8, 7)]), 3.5, 2.0, legc, 0.0, Color(0, 0, 0, 0), pv, 10.0, p[1])
			m.poly_flap(PackedVector2Array([pv + Vector2(-7, 6), pv + Vector2(-12, 7), pv + Vector2(-11, 9), pv + Vector2(-6, 8.5)]), legc, pv, 12.0, 0.0, p[1])
	var cv := bd.curves(44)
	var top: PackedVector2Array = cv[0]
	for i in top.size():
		top[i].y *= 0.8
	m.bands(top, cv[1], [[0.0, _dk(c1, 0.2)], [0.4, c1], [0.62, c1.lerp(c2, 0.6)], [1.0, c2]])
	# гребень
	var spine_n := 22 if ig else 18
	for i in spine_n:
		var x: float = lerp(26.0 if ig else 14.0, -46.0, float(i) / float(spine_n - 1))
		var y := -bd.hh(x) * 0.8
		var hgt: float = (3.4 if ig else 1.6) if x > -12.0 else 2.4 - (x + 12.0) * -0.02
		m.tri(Vector2(x + 1.2, y + 0.3), Vector2(x - 0.3, y - hgt), Vector2(x - 1.4, y + 0.3), c3)
	# пасть и зубы
	if not ig:
		m.ribbon(PackedVector2Array([Vector2(50, 0.6), Vector2(36, 0.8), Vector2(24, 1.8), Vector2(20, 1.0)]), 0.8, 0.6, _dk(c1, 0.6), 0.0)
		for i in 9:
			var x := 48.0 - i * 3.0
			m.tri(Vector2(x, 0.4), Vector2(x - 0.7, 2.0), Vector2(x - 1.4, 0.5), Color(0.98, 0.96, 0.88), 0.0)
			m.tri(Vector2(x - 1.5, 1.2), Vector2(x - 2.1, -0.4), Vector2(x - 2.7, 1.1), Color(0.98, 0.96, 0.88), 0.0)
		m.ellipse(Vector2(23, -4.4), 2.6, 1.6, _dk(c1, 0.1), 0.0, 10, 0.0)
		_eye(m, Vector2(23.5, -4.6), 1.4, Color(0.85, 0.7, 0.2))
		m.circle(Vector2(49, -1.6), 0.8, _dk(c1, 0.6), 6, 0.0)
		info.mouth = Vector2(46, 1)
	else:
		m.ribbon(PackedVector2Array([Vector2(38, 1.0), Vector2(28, 1.4)]), 0.8, 0.6, _dk(c1, 0.6), 0.0)
		_eye(m, Vector2(30.0, -3.2), 1.7, Color(0.85, 0.55, 0.18))
		info.mouth = Vector2(37, 1)
	info.anim.amp = 3.5
	info.anim.head_x = 8.0
	info.anim.freq = 4.0
	info.anim.wave_k = 0.07
	info.anim.flap_amp = 3.0
	info.anim.flap_freq = 4.0

# ============================================================ ЧЕРЕПАХА

static func _turtle(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	var c3: Color = a.get("c3", _dk(c1, 0.3))
	var snap: bool = a.get("snapping", false)
	# задний ласт и хвост
	m.poly_flap(PackedVector2Array([Vector2(-20, 4), Vector2(-34, 10), Vector2(-36, 14), Vector2(-24, 10)]), c2, Vector2(-20, 5), 16.0, 0.0, -1.0)
	if snap:
		m.ribbon(PackedVector2Array([Vector2(-26, 2), Vector2(-40, 3), Vector2(-54, 2)]), 5.0, 1.4, c2, 1.0)
	else:
		m.poly(PackedVector2Array([Vector2(-26, 2), Vector2(-38, 3), Vector2(-26, 5)]), c2, 0.0)
	# голова и шея
	m.ribbon(PackedVector2Array([Vector2(22, 0), Vector2(32, 1), Vector2(38, 1)]), 9.0, 8.0, c2, 0.0)
	m.ellipse(Vector2(41, 0.5), 8.5 if snap else 8.0, 6.2 if snap else 5.5, c2, 0.0, 16, 0.0)
	for i in 6:
		m.ellipse(Vector2(38.0 + (i % 3) * 3.0, -1.5 + (i / 3) * 3.0), 1.3, 1.0, _dk(c2, 0.3), 0.0, 6, 0.0)
	if snap:
		# Крючковидный клюв и розовая приманка-червячок грифовой черепахи!
		m.poly(PackedVector2Array([Vector2(47, -1), Vector2(53, 2.5), Vector2(46, 3.5)]), _dk(c2, 0.35), 0.0)
		m.ribbon(PackedVector2Array([Vector2(46, 3.5), Vector2(52, 4.5), Vector2(55, 2.5)]), 1.2, 0.7, Color(0.95, 0.38, 0.52), 0.0)
	else:
		m.ribbon(PackedVector2Array([Vector2(48.5, 1.5), Vector2(44, 3.0)]), 0.7, 0.5, _dk(c2, 0.6), 0.0)
	_eye(m, Vector2(43, -1.5), 1.6, Color(0.85, 0.65, 0.2) if snap else Color(0.2, 0.15, 0.1))
	# панцирь
	var sh := PackedVector2Array()
	for i in 21:
		var t := float(i) / 20.0
		var x: float = lerp(26.0, -28.0, t)
		var ridge := (sin(t * PI * 9.0) * 2.2) if snap else 0.0
		sh.append(Vector2(x, -pow(sin(t * PI), 0.75) * 19.0 - 1.0 - maxf(0.0, ridge)))
	for i in 11:
		var t := float(i) / 10.0
		sh.append(Vector2(lerp(-28.0, 26.0, t), 5.0 + sin(t * PI) * 2.5))
	m.poly(sh, c1, 0.0)
	m.poly(PackedVector2Array([Vector2(24, 3), Vector2(-26, 3), Vector2(-24, 6.5), Vector2(22, 6.5)]), Color(0.85, 0.8, 0.55), 0.0)
	# щитки
	var sc := [[Vector2(10, -11), 6.5], [Vector2(-3, -13), 7.0], [Vector2(-16, -10), 6.0], [Vector2(18, -4), 4.0], [Vector2(-22, -3), 3.5], [Vector2(4, -3), 4.5], [Vector2(-10, -3), 4.5]]
	for s in sc:
		var pts := PackedVector2Array()
		for k in 6:
			var ang := TAU * k / 6.0 + 0.5
			pts.append(s[0] + Vector2(cos(ang) * s[1] * 1.2, sin(ang) * s[1] * 0.85))
		m.poly(pts, _lt(c1, 0.12), 0.0)
		m.circle(s[0], s[1] * 0.35, _al(c3, 0.5), 6, 0.0)
	# передний ласт
	var fp := Vector2(16, 4)
	m.poly_flap(PackedVector2Array([fp + Vector2(4, -2), fp + Vector2(-8, 10), fp + Vector2(-26, 20), fp + Vector2(-30, 21),
		fp + Vector2(-18, 12), fp + Vector2(-4, 4)]), _dk(c2, 0.08), fp, 32.0, 0.0, 1.0)
	info.mouth = Vector2(48, 1)
	info.anim.amp = 0.0
	info.anim.flap_amp = 7.0
	info.anim.flap_freq = 2.5

# ============================================================ КАЛЬМАР / КРАКЕН / МАГНАПИННА

static func _squid(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	var c3: Color = a.get("c3", _dk(c1, 0.3))
	var giant: bool = a.get("giant", false)
	var kraken: bool = a.get("kraken", false)
	var magna: bool = a.get("magnapinna", false)
	# щупальца
	var arm_len := 76.0 if magna else (42.0 if giant else 34.0)
	for i in 8:
		var y0 := -5.0 + i * 1.4
		var pts := PackedVector2Array()
		var spread := (i - 3.5) * (2.6 if magna else 1.6)
		for k in 12:
			var t := float(k) / 11.0
			if magna:
				# Локтевой изгиб призрачных длинных нитей Магнапинны!
				var elbow := Vector2(-6.0 - minf(t * 2.5, 0.45) * 28.0, y0 + spread * (4.5 if t > 0.25 else t * 18.0))
				if t > 0.25:
					elbow.x -= (t - 0.25) * arm_len
				pts.append(elbow + Vector2(0.0, sin(t * 5.0 + i) * 1.8))
			else:
				pts.append(Vector2(-6.0 - t * arm_len, y0 + spread * t * 2.0 + sin(t * 3.0 + i) * 2.0 * t))
		m.ribbon(pts, 1.4 if magna else 3.2, 0.35 if magna else 0.5, c2.lerp(c1, 0.3), 1.0, _al(c2, 0.8))
	if not magna:
		for s in [-1.0, 1.0]:
			var pts := PackedVector2Array()
			var tl := arm_len * (1.6 if giant else 1.35)
			for k in 16:
				var t := float(k) / 15.0
				pts.append(Vector2(-6.0 - t * tl, s * (2.0 + t * 6.0) + sin(t * 5.0) * 2.0 * t))
			m.ribbon(pts, 1.6, 1.0, c2.lerp(c1, 0.2), 1.0)
			var end := pts[pts.size() - 1]
			m.ellipse(end + Vector2(-2, 0), 4.0, 2.0, c2.lerp(c1, 0.4), 0.0, 10)
			if kraken:
				for k in 4:
					m.circle(pts[4 + k * 3], 1.0, Color(1.0, 0.4, 0.5), 6)
	# мантия
	var bd := Body.new()
	bd.xn = 50.0
	bd.xp = -4.0
	bd.custom = func(u: float) -> float:
		return 10.0 * pow(sin(min(u * 1.15, 1.0) * PI * 0.5), 1.3) * (1.0 - smoothstep(0.85, 1.0, u) * 0.3)
	# плавники
	var fc := _al(_dk(c1, 0.08), 0.88 if magna else 0.92)
	if magna:
		m.ellipse(Vector2(34, -14), 16.0, 10.0, fc, -0.25, 14, 0.0)
		m.ellipse(Vector2(34, 14), 16.0, 10.0, fc, 0.25, 14, 0.0)
		info.glow.append(Vector2(28, 0))
	else:
		m.poly(PackedVector2Array([Vector2(50, 0), Vector2(36, -16), Vector2(26, -6)]), fc, 0.0)
		m.poly(PackedVector2Array([Vector2(50, 0), Vector2(36, 16), Vector2(26, 6)]), fc, 0.0)
	var cv := bd.curves(22)
	m.bands(cv[0], cv[1], [[0.0, _dk(c1, 0.1)], [0.5, c1], [1.0, c1.lerp(c2, 0.5)]], 0.0)
	for i in 30:
		var x := rng.randf_range(2.0, 44.0)
		var y := rng.randf_range(bd.top(x) * 0.85, bd.bot(x) * 0.85)
		m.circle(Vector2(x, y), rng.randf_range(0.4, 1.1), _al(c3, 0.6), 6, 0.0)
	# голова
	m.ellipse(Vector2(-4, 0), 6.5, 7.5, c1.lerp(c2, 0.3), 0.0, 14, 0.0)
	var er := 4.2 if giant else 3.0
	_eye(m, Vector2(-3, -1), er, Color(0.8, 0.65, 0.2) if not kraken else Color(1.0, 0.2, 0.25))
	if kraken:
		for i in 8:
			var x := rng.randf_range(6.0, 44.0)
			m.circle(Vector2(x, rng.randf_range(-5.0, 5.0)), 0.9, Color(1.0, 0.4, 0.55), 6, 0.0)
		info.glow.append(Vector2(20, 0))
		info.glow.append(Vector2(-3, -1))
	info.mouth = Vector2(44, 0)
	info.anim.amp = 3.0 if not giant else 4.0
	info.anim.head_x = -6.0
	info.anim.tail_x = -90.0
	info.anim.freq = 4.0
	info.anim.wave_k = 0.09

# ============================================================ ОСЬМИНОГ

static func _octopus(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	var c3: Color = a.get("c3", _lt(c1, 0.4))
	var webbed: bool = a.get("webbed", false)
	var dumbo: bool = a.get("dumbo", false)
	var arm_tips := []
	for i in 8:
		var pts := PackedVector2Array()
		var y0 := 2.0 + (i - 3.5) * 1.6
		var curl := 1.0 if i % 2 == 0 else -1.0
		var L := 52.0 if not dumbo else 36.0
		for k in 16:
			var t := float(k) / 15.0
			var ang := (i - 3.5) * 0.09 + sin(t * 4.0 + i * 1.3) * 0.25 * t
			var p := Vector2(6.0 - t * L, y0 + (i - 3.5) * t * 4.0)
			p.y += sin(ang + t * 2.0) * 3.0 * t
			if t > 0.8:
				p += Vector2(0, curl * (t - 0.8) * 12.0)
			pts.append(p)
		arm_tips.append(pts)
	if webbed or dumbo:
		var web := PackedVector2Array()
		web.append(Vector2(8, -6))
		for i in 8:
			var pts: PackedVector2Array = arm_tips[i]
			web.append(pts[9 if webbed else 8])
		web.append(Vector2(8, 8))
		m.poly(web, _al(c2, 0.85), 1.0)
	for i in 8:
		var pts: PackedVector2Array = arm_tips[i]
		m.ribbon(pts, 6.5, 0.6, c1.lerp(c2, 0.25), 1.0, c2)
		if not webbed:
			for k in range(2, 13, 2):
				m.circle(pts[k] + Vector2(0, 1.2), 0.7, _al(c3, 0.85), 6)
	# мантия
	m.ellipse(Vector2(26, -3), 24.0, 15.0, c1, -0.12, 22, 0.0)
	m.ellipse(Vector2(22, 2), 16.0, 8.0, _al(c2, 0.35), -0.1, 16, 0.0)
	for i in 14:
		m.circle(Vector2(rng.randf_range(10.0, 44.0), rng.randf_range(-14.0, 6.0)), rng.randf_range(0.6, 1.4), _al(_dk(c1, 0.25), 0.6), 6, 0.0)
	if dumbo:
		for s in [-1.0, 1.0]:
			m.poly_flap(PackedVector2Array([Vector2(30, -12 * s - 2), Vector2(38, -24 * s - 2), Vector2(46, -20 * s - 2), Vector2(40, -10 * s - 2)]), _dk(c1, 0.05), Vector2(32, -12 * s), 14.0, 0.0, s)
	_eye(m, Vector2(8, -6), 3.2, Color(0.9, 0.75, 0.3) if not webbed else Color(0.8, 0.1, 0.1))
	if webbed:
		info.glow.append(Vector2(-40, 2))
		info.glow.append(Vector2(30, -14))
	info.mouth = Vector2(46, -2)
	info.anim.amp = 3.5
	info.anim.head_x = 4.0
	info.anim.tail_x = -50.0
	info.anim.freq = 3.0
	info.anim.wave_k = 0.1
	info.anim.flap_amp = 3.0

# ============================================================ КАРАКАТИЦА

static func _cuttle(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	var c3: Color = a.get("c3", _lt(c1, 0.3))
	var bd := Body.new()
	bd.xn = 26.0
	bd.xp = -46.0
	bd.custom = func(u: float) -> float:
		return 13.0 * pow(sin(u * PI), 0.55) + 0.5
	# бахрома
	var fr := PackedVector2Array()
	for i in 24:
		var x: float = lerp(24.0, -46.0, i / 23.0)
		fr.append(Vector2(x, bd.top(x) - 3.0 * pow(sin(PI * i / 23.0), 0.4)))
	for i in range(23, -1, -1):
		var x: float = lerp(24.0, -46.0, i / 23.0)
		fr.append(Vector2(x, bd.bot(x) + 3.0 * pow(sin(PI * i / 23.0), 0.4)))
	m.poly(fr, _al(_lt(c1, 0.35), 0.75))
	# руки
	for i in 6:
		var y0 := -3.0 + i * 1.2
		m.ribbon(PackedVector2Array([Vector2(36, y0), Vector2(43, y0 + (i - 2.5) * 0.8), Vector2(50, y0 + (i - 2.5) * 1.6)]), 2.6, 0.6, c2.lerp(c1, 0.4), 0.3)
	m.ellipse(Vector2(31, 0), 7.5, 7.0, c1.lerp(c2, 0.35), 0.0, 14, 0.2)
	var cv := bd.curves(22)
	m.bands(cv[0], cv[1], [[0.0, _dk(c1, 0.15)], [0.45, c1], [1.0, c1.lerp(c2, 0.6)]])
	for i in 9:
		var x: float = lerp(18.0, -40.0, i / 8.0)
		var lp := PackedVector2Array()
		for k in 5:
			var t := float(k) / 4.0
			lp.append(Vector2(x + sin(t * 6.0) * 1.2, lerp(bd.top(x) * 0.9, bd.top(x) * 0.1, t)))
		m.ribbon(lp, 1.6, 0.8, _al(c3, 0.8))
	m.circle(Vector2(29, -2.5), 3.4, Color(0.9, 0.85, 0.6), 14, 0.2)
	m.ribbon(PackedVector2Array([Vector2(27, -3.4), Vector2(28.4, -2.2), Vector2(29.6, -3.4), Vector2(31, -2.2)]), 1.0, 1.0, Color(0.05, 0.05, 0.05), 0.2)
	info.mouth = Vector2(48, 0)
	info.anim.amp = 1.0
	info.anim.head_x = 30.0
	info.anim.freq = 9.0
	info.anim.wave_k = 0.35

# ============================================================ МЕДУЗА (вертикальная)

static func _jelly(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	var moon: bool = a.get("moon", false)
	var nt := 12 if not moon else 20
	for i in nt:
		var x0: float = lerp(-18.0, 18.0, float(i) / (nt - 1))
		var pts := PackedVector2Array()
		var L := rng.randf_range(45.0, 75.0) if not moon else rng.randf_range(6.0, 10.0)
		for k in 10:
			var t := float(k) / 9.0
			pts.append(Vector2(x0 * (1.0 - t * 0.2) + sin(t * 5.0 + i) * 2.0, -4.0 + t * L))
		m.ribbon(pts, 0.9, 0.3, _al(c2, 0.7))
	if not moon:
		for i in 4:
			var x0 := -6.0 + i * 4.0
			var pts := PackedVector2Array()
			for k in 12:
				var t := float(k) / 11.0
				pts.append(Vector2(x0 + sin(t * 9.0 + i) * 2.5, -4.0 + t * 42.0))
			m.ribbon(pts, 4.5, 1.0, _al(c1, 0.8))
	var bell := PackedVector2Array()
	for i in 21:
		var t := float(i) / 20.0
		var ang := PI + t * PI
		bell.append(Vector2(cos(ang) * 21.0, sin(ang) * 26.0 - 4.0))
	for i in 10:
		var t := float(i) / 9.0
		bell.append(Vector2(lerp(21.0, -21.0, t), -4.0 + sin(t * PI * 8.0) * 1.2 + 1.0))
	m.poly(bell, c1)
	m.ellipse(Vector2(0, -16), 13.0, 9.0, _al(Color(1, 1, 1), 0.25))
	if moon:
		for i in 4:
			var ang := TAU * i / 4.0
			m.ellipse(Vector2(cos(ang) * 6.0, -12.0 + sin(ang) * 4.0), 3.5, 2.5, Color(0.7, 0.5, 0.95, 0.7))
	info.glow.append(Vector2(0, -14))
	info.mouth = Vector2(0, 0)
	info.anim.mode = 1
	info.anim.freq = 2.2
	info.anim.amp = 4.0

# ============================================================ КРЕВЕТКА / КРИЛЬ / БОКОПЛАВ

static func _shrimp(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var amph: bool = a.get("amphipod", false)
	var mantis: bool = a.get("mantis", false)
	var isopod: bool = a.get("isopod", false)
	if isopod:
		# Гигантский глубоководный изопод — 7 броневых пластин
		for i in 7:
			var px: float = 34.0 - float(i) * 11.0
			m.ribbon(PackedVector2Array([Vector2(px, 6), Vector2(px - 2, 16), Vector2(px - 5, 22)]), 2.0, 0.9, _dk(c1, 0.16), 0.0)
			var w: float = 13.0 - absf(float(i) - 3.0) * 1.3
			m.ellipse(Vector2(px, 0.0), 8.5, w, _lt(c1, 0.07 if i % 2 == 0 else -0.05), 0.0, 14, 0.2)
		m.ellipse(Vector2(-42, 2), 12.0, 9.0, _dk(c1, 0.08), 0.0, 14, 0.2)
		m.ellipse(Vector2(42, 1), 9.0, 9.5, c1, 0.0, 14, 0.0)
		m.ribbon(PackedVector2Array([Vector2(48, 0), Vector2(68, -10), Vector2(82, -8)]), 1.2, 0.4, _dk(c1, 0.15), 0.0)
		_eye(m, Vector2(45, -3), 3.0, Color(0.1, 0.08, 0.12))
		info.mouth = Vector2(49, 4)
		info.anim.amp = 0.8
		info.anim.flap_amp = 2.0
		info.anim.flap_freq = 9.0
		return
	# усики
	m.ribbon(PackedVector2Array([Vector2(46, -4), Vector2(70, -16), Vector2(92, -12)]), 0.9, 0.4, _al(c1, 0.8), 0.0)
	m.ribbon(PackedVector2Array([Vector2(46, -2), Vector2(66, -6), Vector2(84, 2)]), 0.8, 0.4, _al(c1, 0.8), 0.0)
	# ножки
	for i in 6:
		var x := 30.0 - i * 9.0
		var p := Vector2(x, 6.0 + i * 0.8)
		m.ribbon(PackedVector2Array([p, p + Vector2(-2, 7), p + Vector2(-4, 11)]), 1.4, 0.6, _al(_dk(c1, 0.1), 0.9), 0.0, Color(0, 0, 0, 0), p, 11.0, 1.0 if i % 2 == 0 else -1.0)
	if mantis:
		# Радужные ударные клешни-дубинки рака-богомола!
		m.ribbon(PackedVector2Array([Vector2(36, 4), Vector2(50, 14), Vector2(44, 20)]), 4.2, 5.2, Color(0.98, 0.35, 0.12), 0.0)
		m.ellipse(Vector2(45, 19), 5.5, 4.0, Color(0.18, 0.86, 0.96), 0.2, 10, 0.0)
	# сегменты брюшка
	var segs := 6
	for i in segs:
		var t := float(i) / segs
		var ang := (t * 0.45) if mantis else (t * 1.2 if not amph else t * 2.2)
		var ctr := Vector2(10.0 - sin(ang) * (70.0 if mantis else 40.0), (1.0 - cos(ang)) * (14.0 if mantis else 22.0))
		var r := 11.0 - t * 4.5
		var seg_c: Color = Color.from_hsv(fposmod(0.38 + float(i) * 0.08, 1.0), 0.78, 0.82) if mantis else _lt(c1, 0.08 * (i % 2))
		m.ellipse(ctr, r * 0.9, r, seg_c, ang, 12)
	var tail_c := Vector2(10.0 - sin(0.45 if mantis else (1.2 if not amph else 2.2)) * (70.0 if mantis else 40.0), (1.0 - cos(0.45 if mantis else (1.2 if not amph else 2.2))) * (14.0 if mantis else 22.0))
	if not amph:
		m.poly(PackedVector2Array([tail_c + Vector2(2, -2), tail_c + Vector2(-14, 8), tail_c + Vector2(-8, 14), tail_c + Vector2(4, 3)]), Color(0.16, 0.45, 0.95) if mantis else _al(c1, 0.85))
	# головогрудь
	m.ellipse(Vector2(28, 0), 22.0, 11.0, c1, -0.05, 18)
	m.ellipse(Vector2(28, -3), 18.0, 5.0, _lt(c1, 0.2), -0.05, 14)
	m.poly(PackedVector2Array([Vector2(44, -6), Vector2(62, -9), Vector2(46, -2)]), _dk(c1, 0.05), 0.0)
	if mantis:
		m.ribbon(PackedVector2Array([Vector2(44, -6), Vector2(50, -14)]), 1.6, 1.4, Color(0.95, 0.45, 0.2), 0.0)
		_eye(m, Vector2(51, -15), 4.0, Color(0.25, 0.98, 0.85))
	else:
		_eye(m, Vector2(46, -5), 3.5, Color(0.05, 0.05, 0.05))
	info.mouth = Vector2(48, 2)
	info.anim.amp = 1.5
	info.anim.head_x = 10.0
	info.anim.freq = 7.0
	info.anim.flap_amp = 2.5
	info.anim.flap_freq = 12.0

# ============================================================ КРАБ (вид спереди)

static func _crab(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var yeti: bool = a.get("yeti", false)
	for s in [-1.0, 1.0]:
		for i in 3:
			var p := Vector2(s * (12.0 + i * 4.0), -8.0)
			m.ribbon(PackedVector2Array([p, p + Vector2(s * 12.0, -4.0 + i * 2.0), p + Vector2(s * 18.0, 8.0)]), 3.0, 1.6, _dk(c1, 0.1), 0.0, Color(0, 0, 0, 0), p, 18.0, s * (1.0 if i % 2 == 0 else -1.0))
		var cp := Vector2(s * (26.0 if yeti else 20.0), -16.0)
		m.ribbon(PackedVector2Array([Vector2(s * 12.0, -12.0), cp, cp + Vector2(s * (14.0 if yeti else 8.0), -8.0)]), 6.5 if yeti else 4.0, 4.5 if yeti else 3.0, _lt(c1, 0.15) if yeti else c1, 0.0)
		if yeti:
			for fi in 4:
				m.circle(cp + Vector2(s * float(fi) * 4.0, -4.0 - float(fi) * 2.0), 4.2, Color(0.96, 0.94, 0.86, 0.82), 8, 0.0)
		m.ellipse(cp + Vector2(s * 12.0, -12.0), 8.0, 5.5, c1, s * 0.6, 14, 0.0)
		m.poly(PackedVector2Array([cp + Vector2(s * 16.0, -14.0), cp + Vector2(s * 24.0, -20.0), cp + Vector2(s * 18.0, -10.0)]), _dk(c1, 0.15), 0.0)
	m.ellipse(Vector2(0, -12), 20.0, 11.0, c1, 0.0, 20, 0.0)
	m.ellipse(Vector2(0, -15), 15.0, 5.0, _lt(c1, 0.2), 0.0, 16, 0.0)
	for s in [-1.0, 1.0]:
		m.ribbon(PackedVector2Array([Vector2(s * 4.0, -20.0), Vector2(s * 5.0, -27.0)]), 1.6, 1.4, c1, 0.0)
		m.circle(Vector2(s * 5.0, -28.0), 2.2, Color(0.75, 0.72, 0.65) if yeti else Color(0.05, 0.05, 0.05), 8, 0.0)
		m.circle(Vector2(s * 5.5, -28.8), 0.7, Color(1, 1, 1), 6, 0.0)
	info.mouth = Vector2(0, -12)
	info.anim.amp = 0.0
	info.anim.flap_amp = 3.0
	info.anim.flap_freq = 10.0

# ============================================================ МАНТА / ОРЛЯК / СКАТ-ХВОСТОКОЛ

static func _ray(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	var round_disc: bool = a.get("round_disc", false)
	var spotted: bool = a.get("spotted", false)
	var sting_tail: bool = a.get("sting_tail", false)
	var tail_end: float = -82.0 if sting_tail else -70.0
	m.ribbon(PackedVector2Array([Vector2(-26, 0), Vector2(-52, 0), Vector2(tail_end, 1)]), 2.4, 0.4, c1, 1.0)
	if sting_tail:
		m.tri(Vector2(-44, 0), Vector2(-56, -4.5), Vector2(-48, 0.5), Color(0.94, 0.90, 0.75), 1.0)
	if round_disc:
		m.ellipse(Vector2(4, 0), 34.0, 32.0, c1, 0.0, 26, 0.0)
		m.ellipse(Vector2(6, 0), 26.0, 22.0, _lt(c1, 0.1), 0.0, 20, 0.0)
		for i in 18:
			var ang := float(i) * 2.39996
			var rad := 6.0 + float(i % 6) * 3.8
			m.circle(Vector2(4.0 + cos(ang) * rad, sin(ang) * rad), 2.0, _dk(c1, 0.28), 7, 0.0)
		_eye(m, Vector2(20, -7), 2.2, Color(0.85, 0.72, 0.25))
		_eye(m, Vector2(20, 7), 2.2, Color(0.85, 0.72, 0.25))
	else:
		var pts := PackedVector2Array([Vector2(44, -4), Vector2(32, -9), Vector2(14, -26), Vector2(-6, -46), Vector2(-12, -44),
			Vector2(-14, -22), Vector2(-24, -7), Vector2(-28, 0), Vector2(-24, 7), Vector2(-14, 22), Vector2(-12, 44), Vector2(-6, 46),
			Vector2(14, 26), Vector2(32, 9), Vector2(44, 4)])
		var tri := Geometry2D.triangulate_polygon(pts)
		var b := m.v.size()
		for p in pts:
			m.v.append(p)
			m.c.append(c1.lerp(c2, 0.18 * abs(p.y) / 46.0))
			m.uv.append(Vector2(abs(p.y) / 46.0, 0.0))
		for t in tri:
			m.idx.append(b + t)
		for s in [-1.0, 1.0]:
			m.poly_flap(PackedVector2Array([Vector2(26, s * 9), Vector2(10, s * 22), Vector2(4, s * 20), Vector2(18, s * 7)]), _al(c2, 0.72), Vector2(20, 0), 46.0, 0.0, 1.0)
			if not sting_tail:
				m.poly(PackedVector2Array([Vector2(42, s * 4), Vector2(54, s * 9), Vector2(52, s * 12), Vector2(40, s * 8)]), _dk(c1, 0.1), 0.0)
			m.circle(Vector2(36, s * 7), 1.5, Color(0.05, 0.05, 0.05), 8, 0.0)
		if spotted:
			for si in 14:
				var sx := -14.0 + float(si % 5) * 8.0
				var sy := (-18.0 + float(si / 5) * 18.0) * (1.0 - absf(sx - 4.0) / 40.0)
				m.circle(Vector2(sx, sy), 1.35, Color(0.84, 0.90, 0.98, 0.62), 7, 0.0)
		m.ellipse(Vector2(10, 0), 14.0, 5.5, _lt(c1, 0.10), 0.0, 14, 0.0)
	info.mouth = Vector2(44, 0)
	info.anim.amp = 0.0
	info.anim.flap_amp = 9.0 if not round_disc else 4.5
	info.anim.flap_freq = 1.8 if not round_disc else 3.2

# ============================================================ ЛЯГУШКА

static func _frog(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	m.ribbon(PackedVector2Array([Vector2(-14, 4), Vector2(-30, 8), Vector2(-44, 4), Vector2(-56, 6)]), 7.0, 3.0, c1, 0.0, Color(0, 0, 0, 0), Vector2(-14, 4), 42.0, 1.0)
	m.poly_flap(PackedVector2Array([Vector2(-54, 4), Vector2(-64, 0), Vector2(-66, 8), Vector2(-62, 12), Vector2(-54, 9)]), _dk(c1, 0.1), Vector2(-14, 4), 50.0, 0.0, 1.0)
	m.ellipse(Vector2(4, 0), 26.0, 13.0, c1, -0.05, 22, 0.0)
	m.ellipse(Vector2(6, 5), 20.0, 7.0, c2, -0.05, 18, 0.0)
	for i in 7:
		m.circle(Vector2(-14.0 + i * 5.0, -6.0 + (i % 2) * 3.0), 1.8, _dk(c1, 0.35), 8, 0.0)
	m.ellipse(Vector2(28, -1), 12.0, 9.0, c1, 0.0, 16, 0.0)
	m.ribbon(PackedVector2Array([Vector2(12, 7), Vector2(18, 15), Vector2(24, 18)]), 3.0, 2.0, c1, 0.0, Color(0, 0, 0, 0), Vector2(12, 7), 16.0, -1.0)
	m.circle(Vector2(30, -8), 4.5, c1, 12, 0.0)
	_eye(m, Vector2(31, -8.5), 3.2, Color(0.85, 0.7, 0.2))
	m.ribbon(PackedVector2Array([Vector2(40, 1), Vector2(32, 3), Vector2(24, 2)]), 0.9, 0.6, _dk(c1, 0.6), 0.0)
	info.mouth = Vector2(40, 1)
	info.anim.amp = 0.0
	info.anim.flap_amp = 5.0
	info.anim.flap_freq = 6.0

static func _tadpole(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var tp := PackedVector2Array()
	for i in 12:
		var t := float(i) / 11.0
		tp.append(Vector2(lerp(18.0, -50.0, t), 0.0))
	m.ribbon(tp, 22.0, 2.0, _al(_lt(c1, 0.3), 0.6))
	m.ribbon(tp, 8.0, 1.0, c1)
	m.ellipse(Vector2(28, 0), 22.0, 17.0, c1, 0.0, 20, 1.0)
	m.ellipse(Vector2(26, 5), 14.0, 8.0, _lt(c1, 0.15), 0.0, 14, 1.0)
	_eye(m, Vector2(40, -6), 4.0, Color(0.7, 0.6, 0.3))
	info.mouth = Vector2(48, 2)
	info.anim.amp = 6.0
	info.anim.head_x = 15.0
	info.anim.freq = 12.0
	info.anim.wave_k = 0.1

static func _larva(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var lp := PackedVector2Array()
	for i in 14:
		var t := float(i) / 13.0
		lp.append(Vector2(lerp(36.0, -46.0, t), 0.0))
	m.ribbon(lp, 9.0, 4.0, _al(c1, 0.85))
	for i in 7:
		m.ribbon(PackedVector2Array([Vector2(26.0 - i * 10.0, -4), Vector2(26.0 - i * 10.0, 4)]), 1.0, 1.0, _al(_dk(c1, 0.3), 0.6))
	m.ellipse(Vector2(42, 0), 9.0, 7.0, _dk(c1, 0.2), 0.0, 12)
	m.ribbon(PackedVector2Array([Vector2(-46, 0), Vector2(-56, -8)]), 2.0, 1.0, c1)
	m.ribbon(PackedVector2Array([Vector2(-46, 0), Vector2(-56, 8)]), 2.0, 1.0, c1)
	_eye(m, Vector2(46, -2), 2.5, Color(0.1, 0.1, 0.1))
	info.mouth = Vector2(48, 0)
	info.anim.amp = 8.0
	info.anim.head_x = 40.0
	info.anim.freq = 9.0
	info.anim.wave_k = 0.05

# ============================================================ БЕЛЫЙ МЕДВЕДЬ

static func _bear(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	for p in [[Vector2(-20, 8), -1.0], [Vector2(16, 8), 1.0]]:
		var pv: Vector2 = p[0]
		m.ribbon(PackedVector2Array([pv, pv + Vector2(-4, 10), pv + Vector2(-10, 16)]), 9.0, 7.0, _dk(c2, 0.06), 0.0, Color(0, 0, 0, 0), pv, 18.0, p[1])
	m.ellipse(Vector2(-4, 0), 34.0, 15.0, c1, 0.0, 24, 0.0)
	m.ellipse(Vector2(-36, -2), 5.0, 4.0, c1, 0.0, 10, 0.0)
	m.ribbon(PackedVector2Array([Vector2(22, -4), Vector2(34, -6), Vector2(40, -6)]), 15.0, 12.0, c1, 0.0)
	m.ellipse(Vector2(44, -6), 9.0, 7.0, c1, 0.0, 14, 0.0)
	m.ellipse(Vector2(52, -4), 4.5, 3.5, c1, 0.0, 12, 0.0)
	m.circle(Vector2(56, -5), 1.6, Color(0.05, 0.05, 0.05), 8, 0.0)
	m.circle(Vector2(38, -13), 2.8, c2, 8, 0.0)
	m.circle(Vector2(38, -13), 1.4, Color(0.3, 0.25, 0.25), 6, 0.0)
	m.circle(Vector2(47, -9), 1.4, Color(0.05, 0.05, 0.05), 8, 0.0)
	for p in [[Vector2(-14, 8), 1.0], [Vector2(22, 8), -1.0]]:
		var pv: Vector2 = p[0]
		m.ribbon(PackedVector2Array([pv, pv + Vector2(-4, 10), pv + Vector2(-10, 16)]), 9.0, 7.0, c2, 0.0, Color(0, 0, 0, 0), pv, 18.0, p[1])
	info.mouth = Vector2(54, -3)
	info.anim.amp = 0.0
	info.anim.flap_amp = 5.0
	info.anim.flap_freq = 3.5

# ============================================================ МОРСКОЙ КОНЁК (вертикальный)

static func _seahorse(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var body := PackedVector2Array()
	for i in 20:
		var t := float(i) / 19.0
		if t < 0.6:
			body.append(Vector2(sin(t * 5.0) * 6.0, -30.0 + t * 80.0))
		else:
			var k := (t - 0.6) / 0.4
			var ang := k * PI * 1.6
			body.append(Vector2(-cos(ang) * 8.0 + 2.0, 18.0 + sin(ang) * 8.0))
	m.ribbon(body, 16.0, 2.0, c1, 0.0, _dk(c1, 0.2))
	for i in 8:
		m.ribbon(PackedVector2Array([body[i] + Vector2(-4, 0), body[i] + Vector2(4, 0)]), 0.8, 0.8, _dk(c1, 0.25), 0.0)
	m.poly_flap(PackedVector2Array([Vector2(-6, -6), Vector2(-14, -2), Vector2(-14, 8), Vector2(-6, 6)]), _al(_lt(c1, 0.4), 0.7), Vector2(-6, 0), 10.0, 0.0, 1.0)
	m.ellipse(Vector2(4, -34), 8.0, 6.0, c1, 0.3, 14, 0.0)
	m.ribbon(PackedVector2Array([Vector2(8, -34), Vector2(20, -32)]), 4.0, 3.0, c1, 0.0)
	m.tri(Vector2(0, -38), Vector2(2, -46), Vector2(6, -38), _dk(c1, 0.1), 0.0)
	_eye(m, Vector2(6, -36), 2.0, Color(0.2, 0.2, 0.1))
	info.mouth = Vector2(20, -32)
	info.anim.amp = 0.0
	info.anim.flap_amp = 1.5
	info.anim.flap_freq = 14.0

# ============================================================ АКСОЛОТЛЬ

static func _axolotl(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	var gill_c: Color = a.get("gill", Color(0.95, 0.28, 0.44))
	# Полупрозрачная плавниковая кайма хвоста
	var fin := PackedVector2Array()
	for i in 16:
		var x: float = lerpf(16.0, -50.0, float(i) / 15.0)
		fin.append(Vector2(x, -9.5 * sin(PI * float(i) / 15.0) - 2.0))
	for i in range(15, -1, -1):
		var x: float = lerpf(8.0, -50.0, float(i) / 15.0)
		fin.append(Vector2(x, 7.5 * sin(PI * float(i) / 15.0) + 1.0))
	m.poly(fin, _al(_lt(c1, 0.25), 0.65), 1.0)
	# Лапки
	for p in [[Vector2(16, 6), 1.0], [Vector2(-6, 6), -1.0]]:
		var pv: Vector2 = p[0]
		m.ribbon(PackedVector2Array([pv, pv + Vector2(-4, 7), pv + Vector2(-8, 10)]), 3.0, 1.8, c1, 0.0, Color(0, 0, 0, 0), pv, 12.0, p[1])
	# Тело и хвост
	var tp := PackedVector2Array()
	for i in 18:
		tp.append(Vector2(lerpf(36.0, -48.0, float(i) / 17.0), 0.0))
	m.ribbon(tp, 14.0, 2.2, c1, 1.0, c2)
	# Голова
	m.ellipse(Vector2(37, 0), 12.0, 9.5, c1, 0.0, 18, 0.0)
	m.ellipse(Vector2(38, 3), 9.0, 5.0, c2, 0.0, 14, 0.0)
	# 6 перистых наружных жабр!
	for gi in 3:
		var ang_up: float = -1.65 - float(gi) * 0.45
		var base := Vector2(28.0 - float(gi) * 2.0, -5.0 + float(gi) * 2.5)
		var tip := base + Vector2(cos(ang_up) * 14.0, sin(ang_up) * 14.0)
		m.ribbon(PackedVector2Array([base, tip]), 2.6, 0.9, gill_c, 0.0)
		for f in 3:
			var fp := base.lerp(tip, 0.35 + float(f) * 0.25)
			m.circle(fp + Vector2(-2, -1), 1.6, _lt(gill_c, 0.2), 6, 0.0)
	_eye(m, Vector2(43, -2.5), 2.3, Color(0.12, 0.08, 0.1))
	m.ribbon(PackedVector2Array([Vector2(49, 1.5), Vector2(44, 3.0), Vector2(39, 2.5)]), 0.8, 0.6, _dk(c1, 0.45), 0.0)
	info.mouth = Vector2(48, 1.5)
	info.anim.amp = 3.2
	info.anim.head_x = 18.0
	info.anim.freq = 6.5

# ============================================================ НАУТИЛУС

static func _nautilus(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	# Десятки тонких щупалец спереди
	for i in 12:
		var y0: float = -4.0 + float(i) * 1.3
		var pts := PackedVector2Array([
			Vector2(18, y0), Vector2(32, y0 + (float(i) - 5.5) * 1.1),
			Vector2(46, y0 + (float(i) - 5.5) * 2.0)])
		m.ribbon(pts, 1.8, 0.4, Color(0.95, 0.88, 0.78), 1.0)
	# Мягкое тело и капюшон
	m.ellipse(Vector2(14, 4), 12.0, 10.0, Color(0.92, 0.84, 0.74), 0.1, 14, 0.0)
	m.poly(PackedVector2Array([Vector2(8, -14), Vector2(30, -10), Vector2(26, -1), Vector2(6, -3)]), c2, 0.0)
	_eye(m, Vector2(20, 2), 3.4, Color(0.12, 0.10, 0.08))
	# Спиральная камерная раковина
	m.ellipse(Vector2(-8, -4), 26.0, 23.0, c1, 0.0, 26, 0.0)
	for si in 10:
		var ang: float = -0.3 + float(si) * 0.56
		var p0 := Vector2(-8, -4)
		var p1 := p0 + Vector2(cos(ang) * 25.0, sin(ang) * 22.0)
		m.ribbon(PackedVector2Array([p0, p0.lerp(p1, 0.55) + Vector2(0, -3), p1]), 2.6, 3.6, _al(c2, 0.82), 0.0)
	m.circle(Vector2(-8, -4), 6.5, _dk(c2, 0.25), 14, 0.0)
	info.mouth = Vector2(44, 3)
	info.anim.amp = 1.6
	info.anim.head_x = 18.0
	info.anim.tail_x = 50.0
	info.anim.freq = 4.5

# ============================================================ ПОРТУГАЛЬСКИЙ КОРАБЛИК (вертикальный)

static func _man_o_war(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	# Длинные жгучие щупальца сифонофоры
	for i in 14:
		var x0: float = lerpf(-22.0, 22.0, float(i) / 13.0)
		var pts := PackedVector2Array()
		var L: float = rng.randf_range(52.0, 92.0)
		for k in 12:
			var t := float(k) / 11.0
			pts.append(Vector2(x0 + sin(t * 7.0 + float(i)) * 4.5, -2.0 + t * L))
		m.ribbon(pts, 1.3, 0.4, _al(c2, 0.78))
	# Воздушный поплавок-парус (пневматофор)
	var float_pts := PackedVector2Array([
		Vector2(-28, -4), Vector2(-22, -22), Vector2(-6, -30), Vector2(12, -28),
		Vector2(26, -16), Vector2(28, -4), Vector2(14, 2), Vector2(-14, 2)])
	m.poly(float_pts, c1)
	m.poly(PackedVector2Array([Vector2(-18, -20), Vector2(-4, -34), Vector2(10, -30), Vector2(20, -18)]), Color(0.95, 0.35, 0.65, 0.65))
	info.glow.append(Vector2(0, -14))
	info.mouth = Vector2(0, 6)
	info.anim.mode = 1
	info.anim.freq = 1.8
	info.anim.amp = 5.0

# ============================================================ КАМБАЛА (ДОННАЯ ПЛОСКАЯ РЫБА)

static func _flatfish(m: MB, a: Dictionary, info: Dictionary, rng: RandomNumberGenerator) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	var pc: Color = a.get("pc", _dk(c1, 0.35))
	# Плавниковая оторочка по всему краю
	m.ellipse(Vector2(-2, 0), 42.0, 25.0, _al(c2, 0.85), 0.0, 26, 1.0)
	m.ellipse(Vector2(0, 0), 36.0, 19.0, c1, 0.0, 24, 1.0)
	m.poly(PackedVector2Array([Vector2(-35, -5), Vector2(-50, -12), Vector2(-48, 0), Vector2(-50, 12), Vector2(-35, 5)]), _dk(c1, 0.1), 1.0)
	# Камуфляжные пятна песка и гальки
	for i in 28:
		var sx := rng.randf_range(-28.0, 28.0)
		var sy := rng.randf_range(-14.0, 14.0)
		m.ellipse(Vector2(sx, sy), rng.randf_range(1.5, 3.6), rng.randf_range(1.0, 2.5), _al(pc if i % 2 == 0 else _lt(c2, 0.25), 0.68), rng.randf() * 3.0, 7)
	# Оба глаза на верхней стороне (анатомическая фишка камбалы!)
	_eye(m, Vector2(24, -6), 3.0, Color(0.88, 0.78, 0.35))
	_eye(m, Vector2(27, -1), 2.8, Color(0.88, 0.78, 0.35))
	info.mouth = Vector2(38, 2)
	info.anim.amp = 2.8
	info.anim.head_x = 18.0
	info.anim.freq = 6.5

# ============================================================ БЕГЕМОТ

static func _hippo(m: MB, a: Dictionary, info: Dictionary) -> void:
	var c1: Color = a.c1
	var c2: Color = a.c2
	# Дальние ноги
	for px in [-24.0, 14.0]:
		m.ribbon(PackedVector2Array([Vector2(px, 10), Vector2(px - 2, 22)]), 11.0, 9.0, _dk(c1, 0.22), 0.0, Color(0, 0, 0, 0), Vector2(px, 10), 16.0, 1.0)
	# Массивное бочкообразное тело
	m.ellipse(Vector2(-6, 0), 36.0, 19.0, c1, 0.0, 24, 0.0)
	m.ellipse(Vector2(-6, 7), 30.0, 10.0, c2, 0.0, 20, 0.0)
	m.ribbon(PackedVector2Array([Vector2(-40, 2), Vector2(-47, 8)]), 3.0, 1.5, _dk(c1, 0.15), 1.0)
	# Огромная голова и квадратная морда
	m.ellipse(Vector2(30, -2), 16.0, 13.0, c1, 0.05, 18, 0.0)
	m.ellipse(Vector2(44, 1), 11.0, 10.0, c1.lerp(c2, 0.35), 0.0, 16, 0.0)
	# Мощные нижние клыки и пасть
	m.ribbon(PackedVector2Array([Vector2(54, 4), Vector2(36, 6), Vector2(28, 3)]), 1.6, 1.2, Color(0.45, 0.15, 0.20), 0.0)
	m.tri(Vector2(46, 5), Vector2(48, -2), Vector2(50, 5), Color(0.96, 0.94, 0.86), 0.0)
	m.tri(Vector2(40, 5), Vector2(41.5, 0), Vector2(43, 5), Color(0.96, 0.94, 0.86), 0.0)
	# Маленькие ушки, высоко посаженные глаза и ноздри (как у настоящего гиппопотама!)
	m.circle(Vector2(22, -14), 3.0, _dk(c1, 0.1), 8, 0.0)
	_eye(m, Vector2(32, -11), 2.2, Color(0.18, 0.12, 0.10))
	m.circle(Vector2(51, -5), 1.6, _dk(c1, 0.55), 8, 0.0)
	# Ближние ноги
	for px in [-16.0, 20.0]:
		m.ribbon(PackedVector2Array([Vector2(px, 10), Vector2(px - 2, 22)]), 11.0, 9.0, c1, 0.0, Color(0, 0, 0, 0), Vector2(px, 10), 16.0, -1.0)
	info.mouth = Vector2(52, 3)
	info.anim.amp = 0.0
	info.anim.flap_amp = 4.0
	info.anim.flap_freq = 3.2

