class_name VFX
extends Node2D
## Частицы, пузырьки, морской снег, гидротермальный дым, чернила, сонар, молнии, всплески и всплывающий текст.

const MOTE_COUNT := 115

var _motes: Array = []    # [{pos, vel, size, phase, kind}]
var _parts: Array = []    # [{pos, vel, r, r_end, col, age, life, kind}]
var _rings: Array = []    # [{pos, r0, r1, col, w, age, life}]
var _bolts: Array = []    # [{pts: PackedVector2Array, col, age, life}]
var _texts: Array = []    # [{pos, vel, text, col, size, age, life}]
var _visible_glows: Array = [] # [{pos, r, col}]
var _glow_tex: GradientTexture2D
var _rng := RandomNumberGenerator.new()
var _font: Font
var _vent_timer := 0.0
var _time := 0.0

func _ready() -> void:
	z_index = 4
	_rng.seed = 9001
	_font = ThemeDB.fallback_font
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.52), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.0)])
	_glow_tex = GradientTexture2D.new()
	_glow_tex.gradient = g
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(1.0, 0.5)
	_glow_tex.width = 64
	_glow_tex.height = 64
	for i in MOTE_COUNT:
		_motes.append({"pos": Vector2.ZERO, "vel": Vector2.ZERO, "size": _rng.randf_range(1.2, 3.4), "phase": _rng.randf() * TAU, "init": false})

func reset_motes(center: Vector2, span: Vector2) -> void:
	for m in _motes:
		m.pos = center + Vector2(_rng.randf_range(-span.x, span.x), _rng.randf_range(-span.y, span.y))
		m.vel = Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-8.0, 12.0))
		m.init = true

func tick(dt: float, cam_pos: Vector2, view_half: Vector2, vents: Array, glow_lights: Array = []) -> void:
	_time += dt
	var span := view_half * 1.35 + Vector2(180.0, 180.0)
	_visible_glows.clear()
	for gl in glow_lights:
		var gp: Vector2 = gl.pos
		if absf(gp.x - cam_pos.x) < span.x + 250.0 and absf(gp.y - cam_pos.y) < span.y + 250.0:
			_visible_glows.append(gl)
	# --- Фоновые частицы (морской снег / пыльца / ледяные кристаллы)
	for m in _motes:
		if not m.init or abs(m.pos.x - cam_pos.x) > span.x or abs(m.pos.y - cam_pos.y) > span.y:
			m.pos = cam_pos + Vector2(_rng.randf_range(-span.x, span.x), _rng.randf_range(-span.y, span.y))
			m.vel = Vector2(_rng.randf_range(-9.0, 9.0), _rng.randf_range(-4.0, 14.0))
			m.init = true
		m.phase += dt * 1.4
		m.pos += (m.vel + Vector2(sin(m.phase) * 7.0, cos(m.phase * 0.7) * 4.0)) * dt
		if m.pos.y < 8.0:
			m.pos.y = max(12.0, cam_pos.y + _rng.randf_range(0.0, span.y))

	# --- Гидротермальные источники в зоне видимости
	_vent_timer += dt
	if _vent_timer >= 0.085:
		_vent_timer = 0.0
		for v in vents:
			var vp: Vector2 = v.pos
			if abs(vp.x - cam_pos.x) < span.x + 250.0 and abs(vp.y - cam_pos.y) < span.y + 400.0:
				_parts.append({
					"pos": vp + Vector2(_rng.randf_range(-10.0, 10.0), 0.0),
					"vel": Vector2(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-150.0, -95.0) * v.power),
					"r": _rng.randf_range(10.0, 18.0),
					"r_end": _rng.randf_range(38.0, 62.0),
					"col": Color(0.08, 0.08, 0.10, 0.62),
					"age": 0.0, "life": _rng.randf_range(2.2, 3.6), "kind": "smoke"
				})
				if _rng.randf() < 0.55:
					_parts.append({
						"pos": vp + Vector2(_rng.randf_range(-8.0, 8.0), -2.0),
						"vel": Vector2(_rng.randf_range(-24.0, 24.0), _rng.randf_range(-130.0, -70.0)),
						"r": _rng.randf_range(2.0, 4.2), "r_end": 0.5,
						"col": Color(1.0, 0.62, 0.18, 0.95),
						"age": 0.0, "life": _rng.randf_range(0.7, 1.5), "kind": "spark"
					})

	# --- Активные частицы
	var i := _parts.size() - 1
	while i >= 0:
		var p: Dictionary = _parts[i]
		p.age += dt
		if p.age >= p.life:
			_parts.remove_at(i)
			i -= 1
			continue
		match p.kind:
			"bubble":
				p.vel.y -= 65.0 * dt
				p.vel *= (1.0 - min(dt * 1.4, 0.5))
				p.pos += (p.vel + Vector2(sin(p.age * 7.0 + p.r) * 14.0, 0.0)) * dt
				if p.pos.y <= 0.0:
					_parts.remove_at(i)
			"splash":
				p.vel.y += 520.0 * dt
				p.pos += p.vel * dt
			"ink":
				p.vel *= (1.0 - min(dt * 2.2, 0.7))
				p.pos += p.vel * dt
			"smoke":
				p.vel.x += sin(p.age * 2.4 + p.r) * 20.0 * dt
				p.pos += p.vel * dt
			_:
				p.vel *= (1.0 - min(dt * 2.8, 0.7))
				p.pos += p.vel * dt
		i -= 1

	i = _rings.size() - 1
	while i >= 0:
		_rings[i].age += dt
		if _rings[i].age >= _rings[i].life:
			_rings.remove_at(i)
		i -= 1

	i = _bolts.size() - 1
	while i >= 0:
		_bolts[i].age += dt
		if _bolts[i].age >= _bolts[i].life:
			_bolts.remove_at(i)
		i -= 1

	i = _texts.size() - 1
	while i >= 0:
		var t: Dictionary = _texts[i]
		t.age += dt
		t.pos += t.vel * dt
		t.vel *= (1.0 - min(dt * 1.8, 0.5))
		if t.age >= t.life:
			_texts.remove_at(i)
		i -= 1

	queue_redraw()

# ============================================================ СПАВНЕРЫ ЭФФЕКТОВ

func spawn_bubbles(pos: Vector2, count: int, spread: float = 12.0, r_scale: float = 1.0) -> void:
	if _parts.size() > 600:
		return
	for i in count:
		_parts.append({
			"pos": pos + Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-spread, spread)),
			"vel": Vector2(_rng.randf_range(-25.0, 25.0), _rng.randf_range(-50.0, -10.0)),
			"r": _rng.randf_range(2.0, 5.2) * r_scale,
			"r_end": _rng.randf_range(2.6, 6.2) * r_scale,
			"col": Color(0.82, 0.96, 1.0, 0.55),
			"age": 0.0, "life": _rng.randf_range(0.9, 2.1), "kind": "bubble"
		})

func spawn_splash(x: float, strength: float = 1.0) -> void:
	var cnt: int = clampi(int(14.0 * strength), 8, 36)
	for i in cnt:
		var ang := _rng.randf_range(-PI + 0.35, -0.35)
		var spd: float = _rng.randf_range(90.0, 290.0) * clampf(strength, 0.6, 2.2)
		_parts.append({
			"pos": Vector2(x + _rng.randf_range(-16.0, 16.0) * strength, 0.0),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
			"r": _rng.randf_range(2.5, 6.5) * clampf(strength, 0.6, 1.8),
			"r_end": 1.2,
			"col": Color(0.88, 0.97, 1.0, 0.85),
			"age": 0.0, "life": _rng.randf_range(0.45, 0.95), "kind": "splash"
		})
	spawn_bubbles(Vector2(x, 12.0), clampi(int(8 * strength), 4, 18), 22.0 * strength, clampf(strength * 0.8, 0.6, 1.6))

func spawn_bite(pos: Vector2, col: Color, strength: float = 1.0) -> void:
	var cnt: int = clampi(int(10 * strength), 6, 22)
	for i in cnt:
		var ang := _rng.randf() * TAU
		var spd: float = _rng.randf_range(40.0, 160.0) * clampf(strength, 0.5, 1.8)
		_parts.append({
			"pos": pos + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
			"r": _rng.randf_range(2.0, 5.5) * clampf(strength, 0.5, 1.8),
			"r_end": 0.5,
			"col": col,
			"age": 0.0, "life": _rng.randf_range(0.35, 0.75), "kind": "bit"
		})

func spawn_ink(pos: Vector2, radius: float = 95.0) -> void:
	for i in 16:
		var ang := _rng.randf() * TAU
		var spd := _rng.randf_range(20.0, 95.0)
		_parts.append({
			"pos": pos + Vector2(_rng.randf_range(-15, 15), _rng.randf_range(-15, 15)),
			"vel": Vector2(cos(ang) * spd, sin(ang) * spd),
			"r": radius * _rng.randf_range(0.25, 0.45),
			"r_end": radius * _rng.randf_range(0.85, 1.25),
			"col": Color(0.05, 0.03, 0.10, 0.88),
			"age": 0.0, "life": _rng.randf_range(4.2, 6.0), "kind": "ink"
		})

func spawn_ring(pos: Vector2, r0: float, r1: float, col: Color, width: float = 4.0, life: float = 0.9) -> void:
	_rings.append({"pos": pos, "r0": r0, "r1": r1, "col": col, "w": width, "age": 0.0, "life": life})

func spawn_lightning(from_pos: Vector2, to_pos: Vector2, col: Color = Color(0.55, 0.92, 1.0, 0.95)) -> void:
	var pts := PackedVector2Array()
	var steps := 7
	var perp := (to_pos - from_pos).orthogonal().normalized()
	for i in steps + 1:
		var t := float(i) / steps
		var p := from_pos.lerp(to_pos, t)
		if i > 0 and i < steps:
			p += perp * _rng.randf_range(-18.0, 18.0)
		pts.append(p)
	_bolts.append({"pts": pts, "col": col, "age": 0.0, "life": 0.28})

func spawn_text(pos: Vector2, text: String, col: Color = Color(1.0, 0.95, 0.6), size: int = 16) -> void:
	if _texts.size() > 30:
		_texts.pop_front()
	_texts.append({"pos": pos, "vel": Vector2(_rng.randf_range(-10.0, 10.0), -42.0), "text": text, "col": col, "size": size, "age": 0.0, "life": 1.35})

func _draw() -> void:
	# 0. Мягкие ореолы биолюминесценции и гидротермальной магмы
	if _glow_tex != null:
		for gl in _visible_glows:
			var gp: Vector2 = gl.pos
			var gc: Color = gl.col
			var gr: float = float(gl.r) * 0.52 * (0.93 + 0.07 * sin(_time * 3.1 + gp.x * 0.03))
			draw_texture_rect(_glow_tex, Rect2(gp - Vector2(gr, gr), Vector2(gr * 2.0, gr * 2.0)), false, Color(gc.r, gc.g, gc.b, 0.78))

	# 1. Морской снег / планктонные пылинки
	for m in _motes:
		if not m.init:
			continue
		var p: Vector2 = m.pos
		if p.y <= 4.0:
			continue
		var b := Biomes.biome_at(p.x)
		var col := Color(0.85, 0.95, 1.0, 0.22)
		if b == Biomes.SWAMP:
			col = Color(0.65, 0.72, 0.35, 0.26)
		elif b == Biomes.ARCTIC:
			col = Color(0.88, 0.96, 1.0, 0.34)
		elif p.y > 1400.0:
			# В глубинах: морской снег + биолюминесцентные искры
			if fposmod(m.phase, 3.0) < 0.7:
				col = Color(0.32, 0.92, 1.0, 0.42 + 0.25 * sin(m.phase * 3.0))
			else:
				col = Color(0.75, 0.82, 0.90, 0.18)
		draw_circle(p, m.size, col)

	# 2. Частицы
	for p in _parts:
		var t: float = clamp(p.age / p.life, 0.0, 1.0)
		var r: float = lerp(p.r, p.r_end, t)
		var c: Color = p.col
		c.a *= (1.0 - pow(t, 1.6))
		if p.kind == "bubble":
			draw_arc(p.pos, r, 0.0, TAU, 10, Color(c.r, c.g, c.b, c.a * 1.3), 1.2)
			draw_circle(p.pos, r, Color(c.r, c.g, c.b, c.a * 0.35))
			draw_circle(p.pos + Vector2(-r * 0.3, -r * 0.3), max(0.8, r * 0.25), Color(1, 1, 1, c.a * 1.4))
		else:
			draw_circle(p.pos, r, c)

	# 3. Кольца волн (сонар, рёв, электроразряд, эволюция)
	for rg in _rings:
		var t: float = clamp(rg.age / rg.life, 0.0, 1.0)
		var r: float = lerp(rg.r0, rg.r1, 1.0 - pow(1.0 - t, 2.2))
		var c: Color = rg.col
		c.a *= (1.0 - t)
		draw_arc(rg.pos, r, 0.0, TAU, 48, c, rg.w * (1.0 - t * 0.5), true)

	# 4. Молнии
	for bl in _bolts:
		var c: Color = bl.col
		c.a *= (1.0 - bl.age / bl.life)
		draw_polyline(bl.pts, c, 3.2, true)
		draw_polyline(bl.pts, Color(1, 1, 1, c.a), 1.2, true)

	# 5. Всплывающий текст
	if _font != null:
		for tx in _texts:
			var t: float = clamp(tx.age / tx.life, 0.0, 1.0)
			var a := 1.0 - pow(t, 2.2)
			var sc := Color(0, 0, 0, a * 0.75)
			var cc: Color = tx.col
			cc.a = a
			draw_string(_font, tx.pos + Vector2(1.5, 1.5), tx.text, HORIZONTAL_ALIGNMENT_CENTER, -1, tx.size, sc)
			draw_string(_font, tx.pos, tx.text, HORIZONTAL_ALIGNMENT_CENTER, -1, tx.size, cc)
