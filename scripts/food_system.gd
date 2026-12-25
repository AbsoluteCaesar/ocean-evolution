class_name FoodSystem
extends Node2D
## Еда и органика в мире: планктон, криль, побеги водорослей, куски мяса и тонущие туши для падальщиков.

const MAX_AMBIENT := 185
const MAX_MEAT := 95

# kind: 0 = планктон, 1 = криль, 2 = побег водоросли, 3 = кусок мяса, 4 = тонущая туша (несколько укусов!)
var items: Array = [] # [{pos, vel, kind, xp, food, r, col, phase, life, bites}]
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _spawn_cd := 0.0

func _ready() -> void:
	z_index = 0
	_rng.seed = 2026

func spawn_meat(pos: Vector2, amount: int, xp_each: float, food_each: float, scale_r: float = 1.0) -> void:
	for i in amount:
		if items.size() >= MAX_AMBIENT + MAX_MEAT:
			break
		items.append({
			"pos": pos + Vector2(_rng.randf_range(-16.0, 16.0) * scale_r, _rng.randf_range(-16.0, 16.0) * scale_r),
			"vel": Vector2(_rng.randf_range(-45.0, 45.0), _rng.randf_range(-30.0, 20.0)),
			"kind": 3,
			"xp": xp_each,
			"food": food_each,
			"r": clampf(4.0 + scale_r * 2.6, 3.8, 18.0),
			"col": Color(0.92, 0.30, 0.34),
			"phase": _rng.randf() * TAU,
			"life": 38.0,
			"bites": 1
		})

## Спавнит крупную тонущую тушу убитого хищника/кита — она медленно опускается на дно и собирает падальщиков!
func spawn_carcass(pos: Vector2, creature_size: float, xp_per_bite: float, food_per_bite: float) -> void:
	if items.size() >= MAX_AMBIENT + MAX_MEAT:
		return
	var bites: int = clampi(int(creature_size / 55.0) + 2, 3, 8)
	items.append({
		"pos": pos,
		"vel": Vector2(_rng.randf_range(-18.0, 18.0), 14.0),
		"kind": 4,
		"xp": xp_per_bite,
		"food": food_per_bite,
		"r": clampf(creature_size * 0.16, 12.0, 38.0),
		"col": Color(0.76, 0.24, 0.26),
		"phase": _rng.randf() * TAU,
		"life": 75.0,
		"bites": bites
	})

func nearest_carcass(pos: Vector2, radius: float) -> Dictionary:
	var best_d2 := radius * radius
	var best: Dictionary = {}
	for it in items:
		if int(it.kind) < 3:
			continue
		var d2: float = Vector2(it.pos).distance_squared_to(pos)
		if d2 < best_d2:
			best_d2 = d2
			best = it
	return best

func npc_scavenge_near(pos: Vector2, radius: float) -> bool:
	var i := items.size() - 1
	while i >= 0:
		var it: Dictionary = items[i]
		if int(it.kind) >= 3:
			var reach: float = radius + float(it.r)
			if Vector2(it.pos).distance_squared_to(pos) <= reach * reach:
				var b: int = int(it.get("bites", 1)) - 1
				if b <= 0:
					items.remove_at(i)
				else:
					it.bites = b
					it.r = maxf(6.0, float(it.r) * 0.88)
				return true
		i -= 1
	return false

func tick(dt: float, focus_pos: Vector2, view_half: Vector2, player_diet: String, player_size: float) -> void:
	_time += dt
	var cull_r: float = maxf(view_half.x, view_half.y) * 2.25 + 750.0
	var cull_r2 := cull_r * cull_r

	var ambient_cnt := 0
	var i := items.size() - 1
	while i >= 0:
		var it: Dictionary = items[i]
		if Vector2(it.pos).distance_squared_to(focus_pos) > cull_r2:
			items.remove_at(i)
			i -= 1
			continue
		var k: int = int(it.kind)
		if k == 3 or k == 4:
			it.life -= dt
			if it.life <= 0.0:
				items.remove_at(i)
				i -= 1
				continue
			# Мясо и туши плавно тонут к дну под влиянием течения
			var sink_spd := 18.0 if k == 4 else 24.0
			var cur := Biomes.current_at(float(it.pos.x), float(it.pos.y), _time) * 0.32
			it.vel.y = lerpf(float(it.vel.y), sink_spd, dt * 1.4)
			it.vel.x = lerpf(float(it.vel.x), cur.x, dt * 1.2)
			it.pos += Vector2(it.vel) * dt
			var fy: float = World.floor_at(float(it.pos.x)) - float(it.r) * 0.85
			if float(it.pos.y) > fy:
				it.pos.y = fy
				it.vel *= 0.15
		else:
			it.phase += dt * 1.6
			it.pos += (Vector2(it.vel) + Vector2(sin(float(it.phase)) * 8.0, cos(float(it.phase) * 0.8) * 5.0)) * dt
			var cy := World.ceil_at(float(it.pos.x))
			var fy := World.floor_at(float(it.pos.x)) - 14.0
			if float(it.pos.y) < maxf(16.0, cy + 16.0):
				it.pos.y = maxf(16.0, cy + 16.0)
				it.vel.y = absf(float(it.vel.y))
			elif float(it.pos.y) > fy:
				it.pos.y = fy
				it.vel.y = -absf(float(it.vel.y))
			ambient_cnt += 1
		i -= 1

	# Поддерживаем богатую плотность планктона и криля вокруг камеры
	_spawn_cd -= dt
	if _spawn_cd <= 0.0 and ambient_cnt < MAX_AMBIENT:
		_spawn_cd = 0.06
		var need: int = mini(12, MAX_AMBIENT - ambient_cnt)
		for k in need:
			_spawn_ambient(focus_pos, view_half, player_diet, player_size)

	queue_redraw()

func _spawn_ambient(focus: Vector2, view_half: Vector2, player_diet: String, player_size: float) -> void:
	var rx: float = maxf(view_half.x * 1.55, 650.0)
	var ry: float = maxf(view_half.y * 1.55, 450.0)
	var x: float = clampf(focus.x + _rng.randf_range(-rx, rx), 120.0, Biomes.WORLD_W - 120.0)
	var fy := World.floor_at(x)
	if fy < 36.0:
		return
	var cy := World.ceil_at(x)
	var top_y: float = maxf(24.0, cy + 20.0)
	var bot_y: float = fy - 18.0
	if bot_y <= top_y + 20.0:
		return
	var y: float = clampf(focus.y + _rng.randf_range(-ry, ry), top_y, bot_y)
	var b := Biomes.biome_at(x)
	var is_filter := player_diet == "filter"
	var kind := 0
	var col := Color(0.55, 0.94, 0.62, 0.88)
	var xp := 3.5
	var food := 6.5
	var r := _rng.randf_range(2.6, 4.4)

	if (b == Biomes.OPEN or b == Biomes.ARCTIC) and (is_filter or _rng.randf() < 0.42):
		kind = 1
		col = Color(1.0, 0.48, 0.36, 0.92)
		r = _rng.randf_range(3.5, 5.5) * (1.5 if is_filter else 1.0)
		xp = 18.0 if is_filter else 6.0
		food = 12.0 if is_filter else 8.0
		var cluster := 4 if is_filter else 2
		for c_i in cluster:
			if items.size() >= MAX_AMBIENT + MAX_MEAT:
				break
			var p := Vector2(x + _rng.randf_range(-42, 42), clampf(y + _rng.randf_range(-28, 28), top_y, bot_y))
			items.append({"pos": p, "vel": Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-6, 6)),
				"kind": kind, "xp": xp, "food": food, "r": r, "col": col, "phase": _rng.randf() * TAU, "life": 999.0, "bites": 1})
		return
	elif fy - y < 140.0 and b in [Biomes.FRESH, Biomes.SWAMP, Biomes.ESTUARY, Biomes.REEF, Biomes.KELP]:
		kind = 2
		col = Color(0.45, 0.92, 0.38, 0.92) if b != Biomes.REEF else Color(1.0, 0.68, 0.44, 0.92)
		r = _rng.randf_range(4.0, 6.2)
		xp = 5.5
		food = 10.0
	elif b == Biomes.TRENCH or y > 1600.0:
		kind = 0
		col = Color(0.32, 0.95, 1.0, 0.9) if _rng.randf() < 0.65 else Color(0.95, 0.45, 0.92, 0.9)
		r = _rng.randf_range(3.2, 5.2)
		xp = 7.5
		food = 8.0
	else:
		col = Color(0.62, 0.95, 0.55, 0.85) if b in [Biomes.FRESH, Biomes.SWAMP] else Color(0.55, 0.95, 0.92, 0.85)
		if player_size < 25.0:
			xp = 4.5

	items.append({"pos": Vector2(x, y), "vel": Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-4, 4)),
		"kind": kind, "xp": xp, "food": food, "r": r, "col": col, "phase": _rng.randf() * TAU, "life": 999.0, "bites": 1})

## Съесть всё подходящее в радиусе рта. Возвращает {xp, food, count, ate_meat}
func consume_near(mouth_pos: Vector2, radius: float, diet: String, player_size: float) -> Dictionary:
	var res := {"xp": 0.0, "food": 0.0, "count": 0, "ate_meat": false}
	var i := items.size() - 1
	while i >= 0:
		var it: Dictionary = items[i]
		var reach: float = radius + float(it.r)
		if Vector2(it.pos).distance_squared_to(mouth_pos) <= reach * reach:
			var k: int = int(it.kind)
			var can := false
			match diet:
				"herb": can = (k < 3)
				"filter": can = (k == 0 or k == 1)
				"omni": can = true
				"carn":
					can = (k >= 3) or (k == 1 and player_size < 220.0) or (k == 0 and player_size < 45.0)
			if can:
				var mult := 1.0
				if diet == "filter" and k == 1:
					mult = 1.6
				elif diet == "carn" and k == 0:
					mult = 0.55
				res.xp += float(it.xp) * mult
				res.food += float(it.food) * mult
				res.count += 1
				if k >= 3:
					res.ate_meat = true
				var b: int = int(it.get("bites", 1)) - 1
				if b <= 0:
					items.remove_at(i)
				else:
					it.bites = b
					it.r = maxf(7.0, float(it.r) * 0.86)
					# Откусываем только 1 кусок от туши за тик
					break
		i -= 1
	return res

func _draw() -> void:
	for it in items:
		var p: Vector2 = it.pos
		var r: float = float(it.r)
		var c: Color = it.col
		var pulse := 0.85 + 0.15 * sin(_time * 4.0 + float(it.phase))
		match int(it.kind):
			0: # Планктон
				draw_circle(p, r * 1.65 * pulse, Color(c.r, c.g, c.b, c.a * 0.22))
				draw_circle(p, r * pulse, c)
				draw_circle(p + Vector2(-r * 0.25, -r * 0.25), r * 0.35, Color(1, 1, 1, 0.7))
			1: # Криль
				draw_circle(p, r * 1.5, Color(c.r, c.g, c.b, 0.18))
				draw_line(p + Vector2(-r, r * 0.35), p + Vector2(r * 0.9, -r * 0.3), c, maxf(2.2, r * 0.65), true)
				draw_circle(p + Vector2(r * 0.8, -r * 0.3), r * 0.32, Color(0.1, 0.05, 0.05))
			2: # Съедобный побег / плод
				draw_circle(p, r * 1.4, Color(c.r, c.g, c.b, 0.24))
				draw_circle(p, r, c)
				draw_circle(p + Vector2(-r * 0.2, -r * 0.3), r * 0.4, c.lightened(0.45))
			3: # Кусок мяса
				draw_circle(p, r, c.darkened(0.2))
				draw_circle(p + Vector2(-r * 0.12, -r * 0.12), r * 0.78, c)
				draw_circle(p + Vector2(r * 0.15, -r * 0.15), r * 0.32, Color(1.0, 0.86, 0.82, 0.85))
			4: # Тонущая туша с рёбрами и плотью (для падальщиков и хищников)
				draw_circle(p, r * 1.35, Color(0.48, 0.04, 0.06, 0.22))
				draw_circle(p, r, c.darkened(0.28))
				draw_circle(p + Vector2(-r * 0.18, -r * 0.08), r * 0.76, c)
				for ri in 3:
					var rx := p.x - r * 0.45 + float(ri) * r * 0.42
					draw_line(Vector2(rx, p.y - r * 0.45), Vector2(rx - r * 0.1, p.y + r * 0.42), Color(0.92, 0.88, 0.80, 0.82), maxf(1.8, r * 0.13), true)
