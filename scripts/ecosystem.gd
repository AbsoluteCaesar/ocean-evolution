class_name Ecosystem
extends Node2D
## Умная реалистичная экосистема: плотные косяки и оборонительные шары (bait-ball), засады,
## стайная охота с упреждением и флангами, запах крови, всплытие китов за воздухом и обход судов/сетей.

enum {WANDER, AMBUSH, CHASE, FLEE, SURFACE, STUN}

class Agent:
	var uid: int
	var sp: Dictionary
	var node: Node2D
	var mesh_inst: MeshInstance2D
	var pos: Vector2
	var vel: Vector2
	var angle: float = 0.0
	var facing: float = 1.0
	var size: float
	var hp: float
	var max_hp: float
	var stamina: float = 100.0
	var air: float = 100.0
	var state: int = WANDER
	var school_id: int = 0
	var home_pos: Vector2 = Vector2.ZERO
	var wander_dir: Vector2 = Vector2.RIGHT
	var wander_timer: float = 0.0
	var bite_cd: float = 0.0
	var lunge_timer: float = 0.0
	var lunge_cd: float = 0.0
	var stun_timer: float = 0.0
	var fear_timer: float = 0.0
	var blind_timer: float = 0.0
	var lure_timer: float = 0.0
	var lure_target: Vector2 = Vector2.ZERO
	var bleed_timer: float = 0.0
	var flash_timer: float = 0.0
	var spout_cd: float = 0.0
	var mouth_local: Vector2 = Vector2(48, 0)
	var glow_local: Array = []

const CELL := 340.0
const TARGET_COUNT := 135
const MAX_COUNT := 185

var agents: Array[Agent] = []
var blood_scents: Array = [] # [{pos: Vector2, r: float, life: float}]
var _grid := {} # Vector2i -> Array[Agent]
var _next_uid := 1
var _next_school := 1
var _rng := RandomNumberGenerator.new()
var _spawn_timer := 0.0
var _time_s := 0.0
var _biome_table := {}

var vfx: VFX
var food: FoodSystem
var flora: Flora
var maritime: Node

func _ready() -> void:
	z_index = 1
	_rng.seed = 7777
	for b in 8:
		_biome_table[b] = []
	for id in DB.S:
		var sp: Dictionary = DB.S[id]
		if not sp.npc:
			continue
		for b in sp.biomes:
			_biome_table[int(b)].append(sp)

func clear_all() -> void:
	for a in agents:
		if is_instance_valid(a.node):
			a.node.queue_free()
	agents.clear()
	blood_scents.clear()
	_grid.clear()

func add_blood_scent(pos: Vector2, radius: float = 1350.0, duration: float = 14.0) -> void:
	if blood_scents.size() >= 24:
		blood_scents.pop_front()
	blood_scents.append({"pos": pos, "r": radius, "life": duration})

func populate_around(center: Vector2, view_half: Vector2, player_size: float) -> void:
	var tries := 0
	while agents.size() < 95 and tries < 180:
		tries += 1
		_try_spawn(center, view_half, player_size, true)

func tick(dt: float, focus_pos: Vector2, view_half: Vector2, player: Node) -> void:
	_time_s += dt
	var cull_rx: float = maxf(view_half.x * 2.45, 2400.0)
	var cull_ry: float = maxf(view_half.y * 2.45, 1600.0)

	# 0. Обновление запахов крови
	var bi := blood_scents.size() - 1
	while bi >= 0:
		blood_scents[bi].life -= dt
		if blood_scents[bi].life <= 0.0:
			blood_scents.remove_at(bi)
		bi -= 1

	# 1. Удаление далёких/мёртвых NPC и перестроение сетки
	_grid.clear()
	var i := agents.size() - 1
	while i >= 0:
		var a: Agent = agents[i]
		if absf(a.pos.x - focus_pos.x) > cull_rx or absf(a.pos.y - focus_pos.y) > cull_ry or a.hp <= 0.0:
			if is_instance_valid(a.node):
				a.node.queue_free()
			agents.remove_at(i)
		else:
			var ck := _cell_of(a.pos)
			if not _grid.has(ck):
				_grid[ck] = []
			_grid[ck].append(a)
		i -= 1

	# 2. Доспавн косяков и хищников вокруг экрана
	_spawn_timer -= dt
	if _spawn_timer <= 0.0 and agents.size() < TARGET_COUNT:
		_spawn_timer = 0.12
		var p_sz: float = player.current_size() if player != null else 18.0
		for _k in 4:
			if agents.size() >= TARGET_COUNT:
				break
			_try_spawn(focus_pos, view_half, p_sz, false)

	# 3. Параметры игрока и морских опасностей
	var has_player: bool = player != null and bool(player.alive)
	var p_pos: Vector2 = player.global_position if has_player else Vector2(-99999, -99999)
	var p_vel: Vector2 = player.vel if has_player else Vector2.ZERO
	var p_size: float = player.current_size() if has_player else 10.0
	var p_hidden: bool = player.is_stealthed() if has_player else false
	var p_inflated: bool = player.is_inflated() if has_player else false
	var p_bleeding: bool = has_player and float(player.bleed_timer) > 0.0
	var dangers: Array = maritime.danger_zones if maritime != null else []

	# 4. Умный ИИ каждого существа
	for a in agents:
		if a.hp <= 0.0:
			continue
		a.bite_cd = maxf(0.0, a.bite_cd - dt)
		a.lunge_timer = maxf(0.0, a.lunge_timer - dt)
		a.lunge_cd = maxf(0.0, a.lunge_cd - dt)
		a.stun_timer = maxf(0.0, a.stun_timer - dt)
		a.fear_timer = maxf(0.0, a.fear_timer - dt)
		a.blind_timer = maxf(0.0, a.blind_timer - dt)
		a.lure_timer = maxf(0.0, a.lure_timer - dt)
		a.spout_cd = maxf(0.0, a.spout_cd - dt)

		if a.bleed_timer > 0.0:
			a.bleed_timer = maxf(0.0, a.bleed_timer - dt)
			a.hp -= maxf(1.5, a.max_hp * 0.025) * dt
			if vfx != null and _rng.randf() < dt * 4.5 and a.pos.distance_squared_to(focus_pos) < cull_rx * cull_rx * 0.35:
				vfx.spawn_bite(a.pos, Color(0.72, 0.05, 0.06, 0.72), 0.35)
			if a.hp <= 0.0:
				if food != null:
					food.spawn_meat(a.pos, clampi(int(a.size / 30.0), 1, 6), maxf(8.0, a.size * 0.5), maxf(12.0, a.size * 0.45), clampf(a.size / 42.0, 0.5, 2.5))
				continue

		if a.flash_timer > 0.0:
			a.flash_timer = maxf(0.0, a.flash_timer - dt)
			a.mesh_inst.modulate = Color.WHITE if a.flash_timer <= 0.0 else Color(1.7, 0.55, 0.55)

		var spd: float = float(a.sp.speed)
		var beh: String = String(a.sp.behavior)

		if a.stun_timer > 0.0:
			a.vel *= (1.0 - minf(dt * 4.5, 0.8))
			_move_agent(a, dt)
			continue

		# --- Медузы
		if a.sp.jelly:
			a.wander_timer -= dt
			if a.wander_timer <= 0.0:
				a.wander_timer = _rng.randf_range(1.6, 3.2)
				a.wander_dir = Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-1.0, -0.2)).normalized()
			var pulse: float = maxf(0.15, sin(_time_s * 2.2 + a.uid) * 0.5 + 0.5)
			var target_v: Vector2 = a.wander_dir * spd * (0.4 + 0.9 * pulse) + Vector2(0.0, 12.0)
			if a.pos.y < 55.0:
				target_v.y = absf(target_v.y) + 12.0
			a.vel = a.vel.lerp(target_v, dt * 1.8)
			_move_agent(a, dt)
			continue

		# --- Донные крабы
		if a.sp.bottom:
			a.wander_timer -= dt
			if a.wander_timer <= 0.0:
				a.wander_timer = _rng.randf_range(1.5, 4.0)
				a.wander_dir = Vector2(-1.0 if _rng.randf() < 0.5 else 1.0, 0.0)
			var flee_x := 0.0
			if has_player and not p_hidden and p_size > a.size * 1.15 and a.pos.distance_to(p_pos) < 200.0:
				flee_x = signf(a.pos.x - p_pos.x) * spd * 1.85
			a.vel.x = lerpf(a.vel.x, flee_x if flee_x != 0.0 else a.wander_dir.x * spd, dt * 4.5)
			var nx: float = clampf(a.pos.x + a.vel.x * dt, 80.0, Biomes.WORLD_W - 80.0)
			if World.floor_at(nx) > 16.0:
				a.pos.x = nx
			a.pos.y = World.floor_at(a.pos.x) - a.size * 0.14
			a.node.position = a.pos
			continue

		# --- Дыхание воздухом у NPC-китов, дельфинов, черепах, тюленей, пингвинов, крокодилов
		var max_a: float = float(a.sp.air)
		if max_a > 0.0:
			var has_ice := World.has_ice(a.pos.x)
			if a.pos.y <= maxf(34.0, a.size * 0.30) and not has_ice:
				if a.air < max_a * 0.72 and a.spout_cd <= 0.0 and vfx != null and a.pos.distance_to(focus_pos) < view_half.x * 1.4:
					a.spout_cd = 6.0
					# Фонтан воды / пузыри при вдохе кита!
					var str_sp: float = clampf(a.size / 140.0, 0.5, 2.4)
					vfx.spawn_splash(a.pos.x, str_sp * 0.75)
					vfx.spawn_bubbles(Vector2(a.pos.x, 18.0), clampi(int(6 * str_sp), 4, 16), 18.0 * str_sp, str_sp * 0.7)
				a.air = minf(max_a, a.air + max_a * 0.55 * dt)
			else:
				a.air = maxf(0.0, a.air - dt * 2.2)

		# --- Сенсоры: угроза, добыча, стая, винты/сети, запах крови
		var threat_pos := Vector2.ZERO
		var threat_vel := Vector2.ZERO
		var threat_dist := 1e9
		var prey_pos := Vector2.ZERO
		var prey_vel := Vector2.ZERO
		var prey_dist := 1e9
		var prey_agent: Agent = null
		var prey_is_player := false

		var school_center := Vector2.ZERO
		var school_vel := Vector2.ZERO
		var school_sep := Vector2.ZERO
		var school_n := 0
		var school_alert := false

		var detect_r: float = clampf(210.0 + a.size * 2.4, 210.0, 920.0)
		var near := query_radius(a.pos, detect_r)
		for o in near:
			if o == a or o.hp <= 0.0:
				continue
			var d := a.pos.distance_to(o.pos)
			if o.school_id != 0 and o.school_id == a.school_id and d < maxf(260.0, a.size * 6.0):
				school_center += o.pos
				school_vel += o.vel
				school_n += 1
				if o.state == FLEE:
					school_alert = true
				var min_d: float = (a.size + o.size) * 0.92
				if d < min_d and d > 0.01:
					school_sep += (a.pos - o.pos) / d * (min_d - d) * 2.2
			if a.blind_timer <= 0.0:
				# Угроза: крупный хищник
				if o.size > a.size * 1.25 and float(o.sp.aggr) > 0.15 and d < threat_dist:
					threat_dist = d
					threat_pos = o.pos
					threat_vel = o.vel
				# Добыча: меньше нас (или стая пираний/касаток атакует даже равного/чуть большего!)
				var pack_bonus := 1.28 if (beh == "pack" and school_n >= 2) else 1.0
				var size_ok: bool = o.size < a.size * 0.65 * pack_bonus
				if float(a.sp.aggr) > 0.25 and a.sp.diet in ["carn", "omni"] and size_ok and not o.sp.jelly:
					var eff_d := d * (0.55 if o.bleed_timer > 0.0 else 1.0)
					if eff_d < prey_dist:
						prey_dist = eff_d
						prey_pos = o.pos
						prey_vel = o.vel
						prey_agent = o
				# Фильтратор (киты/манты) тяготеет к косякам криля и сардин
				elif beh == "filter" and o.size <= 16.0 and d < prey_dist:
					prey_dist = d
					prey_pos = o.pos
					prey_vel = o.vel
					prey_agent = o

		# Проверяем игрока
		if has_player and a.blind_timer <= 0.0:
			var dp := a.pos.distance_to(p_pos)
			var vis_r: float = detect_r * (0.24 if p_hidden else (1.55 if p_bleeding and float(a.sp.aggr) > 0.45 else 1.0))
			if dp < vis_r:
				var eff_p_size := p_size * (1.85 if p_inflated else 1.0)
				if eff_p_size > a.size * 1.22 and (player.sp.diet != "herb" and player.sp.diet != "filter"):
					if dp < threat_dist:
						threat_dist = dp
						threat_pos = p_pos
						threat_vel = p_vel
				else:
					var pack_mult := 1.25 if (beh == "pack" and school_n >= 2) else 1.0
					if float(a.sp.aggr) > 0.25 and a.sp.diet in ["carn", "omni"] and a.size * pack_mult > eff_p_size * 1.16 and not p_inflated:
						var eff_dp := dp * (0.55 if p_bleeding else 1.0)
						if eff_dp < prey_dist:
							prey_dist = eff_dp
							prey_pos = p_pos
							prey_vel = p_vel
							prey_agent = null
							prey_is_player = true

		# Морские опасности (винты танкеров и траловые сети) — умные рыбы избегают их!
		for dz in dangers:
			var dzp: Vector2 = dz.pos
			var dzr: float = float(dz.r) + a.size * 1.2 + 95.0
			var dd := a.pos.distance_to(dzp)
			if dd < dzr and dd < threat_dist:
				threat_dist = dd
				threat_pos = dzp
				threat_vel = Vector2.ZERO

		# Запах крови привлекает хищников издалека
		var scent_pos := Vector2.ZERO
		var has_scent := false
		if prey_dist > detect_r and float(a.sp.aggr) >= 0.48 and a.sp.diet == "carn":
			var best_sd := 1e9
			for sc in blood_scents:
				var sp_v: Vector2 = sc.pos
				var sd := a.pos.distance_to(sp_v)
				if sd < float(sc.r) and sd < best_sd:
					best_sd = sd
					scent_pos = sp_v
					has_scent = true

		# --- Принятие решений (реалистичное поведение по архетипам)
		var desired_vel := Vector2.ZERO
		var sprint_drain := false

		if max_a > 0.0 and a.air < max_a * 0.20 and threat_dist > detect_r * 0.45:
			# Срочное всплытие за воздухом (в полынью, если подо льдом)
			a.state = SURFACE
			var surf_x := a.pos.x
			if World.has_ice(a.pos.x):
				# Ищем ближайшую открытую полынью слева или справа
				for step_i in range(1, 14):
					if not World.has_ice(a.pos.x + step_i * 180.0):
						surf_x = a.pos.x + step_i * 180.0
						break
					if not World.has_ice(a.pos.x - step_i * 180.0):
						surf_x = a.pos.x - step_i * 180.0
						break
			desired_vel = (Vector2(surf_x, 14.0) - a.pos).normalized() * spd * 1.15
		elif a.fear_timer > 0.0 and has_player:
			a.state = FLEE
			desired_vel = (a.pos - p_pos).normalized() * spd * 1.50
		elif a.lure_timer > 0.0:
			a.state = WANDER
			desired_vel = (a.lure_target - a.pos).normalized() * spd * 1.05
		elif threat_dist < detect_r * 0.88:
			# --- УМНОЕ БЕГСТВО + ОБОРОНИТЕЛЬНЫЙ ШАР (BAIT BALL)
			a.state = FLEE
			sprint_drain = true
			var away := (a.pos - threat_pos).normalized()
			# Перпендикулярный рывок (уворот от траектории броска хищника!)
			if threat_vel.length_squared() > 400.0:
				var perp := threat_vel.normalized().orthogonal()
				if perp.dot(away) < 0.0:
					perp = -perp
				away = (away * 0.65 + perp * 0.55).normalized()

			if beh == "school" and school_n >= 3:
				# Плотный вихревой оборонительный шар (bait-ball!) вокруг центра стаи
				var ctr := school_center / float(school_n)
				var to_c := ctr - a.pos
				var swirl := to_c.orthogonal().normalized() * (1.0 if a.school_id % 2 == 0 else -1.0)
				if threat_dist < maxf(95.0, a.size * 4.5):
					# Вспышка разлёта (flash-expansion), когда хищник врезается в косяк!
					desired_vel = (away * 1.25 + swirl * 0.35).normalized() * spd * 1.62
				else:
					desired_vel = (away * 0.52 + to_c.normalized() * 0.42 + swirl * 0.65).normalized() * spd * 1.42 + school_sep * 2.0
			elif beh == "reef" and a.pos.distance_to(a.home_pos) < 500.0:
				# Рифовая рыба ныряет обратно к родному кораллу/укрытию!
				var to_home := (a.home_pos - a.pos).normalized()
				desired_vel = (away * 0.55 + to_home * 0.75).normalized() * spd * 1.45
			else:
				desired_vel = away * spd * (1.48 if a.stamina > 15.0 else 1.05)
		elif prey_dist < detect_r * 0.95:
			# --- УМНАЯ ОХОТА (ЗАСАДА / СТАЙНЫЙ ПЕРЕХВАТ С УПРЕЖДЕНИЕМ / ФИЛЬТРАЦИЯ)
			var real_dist := a.pos.distance_to(prey_pos)
			if beh == "ambush" and a.lunge_timer <= 0.0 and real_dist > maxf(135.0, a.size * 2.4):
				# Засадчик крадётся или замирает, поджидая жертву на дистанции броска!
				a.state = AMBUSH
				desired_vel = (prey_pos - a.pos).normalized() * spd * 0.24
			else:
				a.state = CHASE
				if beh == "ambush" and a.lunge_cd <= 0.0 and real_dist <= maxf(145.0, a.size * 2.6):
					# Взрывной засадный рывок!
					a.lunge_timer = 0.85
					a.lunge_cd = 4.5
					if vfx != null and a.pos.distance_to(focus_pos) < view_half.x * 1.2:
						vfx.spawn_bubbles(a.pos, 6, a.size * 0.2, 0.8)
				# Расчёт точки упреждения (lead interception!)
				var lead_t: float = clampf(real_dist / maxf(80.0, spd * 1.35), 0.0, 0.75)
				var aim_pos := prey_pos + prey_vel * lead_t
				# Стайное окружение с флангов
				if beh == "pack" and school_n >= 1 and real_dist > a.size * 1.4:
					var flank_s: float = float((a.uid % 3) - 1) * 0.55
					var perp := (aim_pos - a.pos).normalized().orthogonal()
					aim_pos += perp * real_dist * 0.32 * flank_s
				var mult := 1.95 if a.lunge_timer > 0.0 else (1.32 if (a.stamina > 12.0 and beh != "filter") else 0.95)
				if beh == "filter":
					mult = 1.05
				else:
					sprint_drain = true
				desired_vel = (aim_pos - a.pos).normalized() * spd * mult

			# Попытка укусить / проглотить NPC-добычу
			if not prey_is_player and prey_agent != null and a.bite_cd <= 0.0:
				var reach: float = (a.size + prey_agent.size) * 0.40 + 4.0
				if a.pos.distance_to(prey_agent.pos) <= reach:
					a.bite_cd = 0.75 if beh != "filter" else 0.22
					var dmg: float = maxf(4.0, float(a.sp.bite)) * (1.5 if a.lunge_timer > 0.0 else 1.0)
					if prey_agent.size <= a.size * 0.48 or beh == "filter":
						prey_agent.hp = 0.0
					else:
						prey_agent.hp -= dmg
						prey_agent.flash_timer = 0.16
						if float(a.sp.bleed) > 0.0 and _rng.randf() < float(a.sp.bleed):
							prey_agent.bleed_timer = 5.5
							add_blood_scent(prey_agent.pos, 1100.0, 10.0)
					if vfx != null and a.pos.distance_to(focus_pos) < view_half.x * 1.25:
						vfx.spawn_bite(prey_agent.pos, Color(0.85, 0.14, 0.16, 0.88), clampf(prey_agent.size / 36.0, 0.4, 1.6))
					if prey_agent.hp <= 0.0:
						add_blood_scent(prey_agent.pos, 1300.0, 12.0)
						if food != null and beh != "filter":
							food.spawn_meat(prey_agent.pos, clampi(int(prey_agent.size / 26.0), 1, 5), maxf(6.0, prey_agent.size * 0.48), maxf(10.0, prey_agent.size * 0.42), clampf(prey_agent.size / 42.0, 0.5, 2.2))
		elif has_scent:
			# Хищник идёт на запах крови!
			a.state = CHASE
			desired_vel = (scent_pos - a.pos).normalized() * spd * 1.22
		elif beh == "ambush" and a.pos.distance_to(a.home_pos) < 350.0 and a.wander_timer > 0.0:
			# Засадчик терпеливо замирает у дна/травы
			a.state = AMBUSH
			a.wander_timer -= dt
			desired_vel = a.wander_dir * spd * 0.08
		else:
			a.state = WANDER
			a.wander_timer -= dt
			if a.wander_timer <= 0.0:
				a.wander_timer = _rng.randf_range(2.2, 5.2)
				var ang := _rng.randf_range(-0.48, 0.48) + (0.0 if _rng.randf() < 0.5 else PI)
				a.wander_dir = Vector2(cos(ang), sin(ang) * 0.40).normalized()
			desired_vel = a.wander_dir * spd * (0.68 if not school_alert else 1.2)
			# Стайные правила (Boids) для красивых плотных косяков
			if school_n > 0:
				var ctr := school_center / float(school_n)
				var to_c := ctr - a.pos
				var coh := to_c.normalized() * spd * clampf(to_c.length() / 140.0, 0.15, 0.72)
				var ali := (school_vel / float(school_n)).normalized() * spd * 0.62
				desired_vel = desired_vel * 0.25 + coh + ali + school_sep * 2.6
				var cap := spd * (1.28 if school_alert else 0.92)
				if desired_vel.length() > cap:
					desired_vel = desired_vel.normalized() * cap
			elif beh == "reef" and a.pos.distance_to(a.home_pos) > 360.0:
				desired_vel = desired_vel.lerp((a.home_pos - a.pos).normalized() * spd * 0.6, 0.45)

		# Выносливость NPC
		if sprint_drain:
			a.stamina = maxf(0.0, a.stamina - 16.0 * dt)
		else:
			a.stamina = minf(100.0, a.stamina + 14.0 * dt)

		# Удержание в родной глубине и типе воды + обход островов и пляжей
		var fy := World.floor_at(a.pos.x)
		var cy := World.ceil_at(a.pos.x)
		var min_y: float = maxf(maxf(22.0 + a.size * 0.26, cy + a.size * 0.35), float(a.sp.depth[0]))
		var max_y: float = minf(fy - a.size * 0.38 - 14.0, float(a.sp.depth[1]))
		if max_y < min_y:
			max_y = min_y + 10.0
		if a.state != SURFACE:
			if a.pos.y < min_y:
				desired_vel.y += (min_y - a.pos.y) * 2.4
			elif a.pos.y > max_y:
				desired_vel.y -= (a.pos.y - max_y) * 2.4

		# Не выбрасываемся на сушу (острова/пляжи) — уходим в сторону глубины
		var ahead_x: float = clampf(a.pos.x + signf(desired_vel.x if absf(desired_vel.x) > 1.0 else a.wander_dir.x) * (120.0 + a.size * 0.8), 60.0, Biomes.WORLD_W - 60.0)
		if World.floor_at(ahead_x) < a.size * 0.55 + 24.0:
			desired_vel.x = -desired_vel.x
			a.wander_dir.x = -a.wander_dir.x

		var sal := Biomes.salinity(a.pos.x)
		if not a.sp.salt and sal > 0.28:
			desired_vel.x = -absf(spd)
		elif not a.sp.fresh and sal < 0.65:
			desired_vel.x = absf(spd)
		if not a.sp.cold and a.pos.x > 98200.0:
			desired_vel.x = -absf(spd)

		# Лёгкий снос океанским течением
		var cur := Biomes.current_at(a.pos.x, a.pos.y, _time_s) * clampf(1.0 - a.size / 650.0, 0.2, 0.85)
		var turn_rate: float = clampf(5.6 - a.size * 0.0042, 1.35, 5.6)
		a.vel = a.vel.lerp(desired_vel + cur, minf(1.0, dt * turn_rate))
		_move_agent(a, dt)

func _move_agent(a: Agent, dt: float) -> void:
	a.pos += a.vel * dt
	a.pos.x = clampf(a.pos.x, 60.0, Biomes.WORLD_W - 60.0)
	var fy := World.floor_at(a.pos.x) - a.size * 0.25 - 6.0
	var top_lim := World.top_limit(a.pos.x)
	if a.pos.y > fy:
		a.pos.y = fy
		if a.vel.y > 0.0:
			a.vel.y *= -0.35
	if top_lim > 0.0 and a.pos.y < top_lim + a.size * 0.28 + 6.0:
		a.pos.y = top_lim + a.size * 0.28 + 6.0
		if a.vel.y < 0.0:
			a.vel.y *= -0.3
	else:
		var surf_pad: float = maxf(18.0, a.size * 0.26)
		if a.pos.y < surf_pad:
			a.pos.y = surf_pad
			if a.vel.y < 0.0:
				a.vel.y *= -0.25

	a.node.position = a.pos
	if not a.sp.upright and a.vel.length_squared() > 14.0:
		var ang := a.vel.angle()
		if absf(a.vel.x) > 6.0:
			a.facing = 1.0 if a.vel.x >= 0.0 else -1.0
		a.angle = lerp_angle(a.angle, ang, minf(1.0, dt * 8.5))
		a.node.rotation = a.angle
		var sc: float = a.size / 100.0
		a.mesh_inst.scale = Vector2(sc, sc * (-1.0 if cos(a.angle) < 0.0 else 1.0))

func _try_spawn(focus: Vector2, view_half: Vector2, player_size: float, allow_inside: bool) -> void:
	var rx: float = maxf(view_half.x * 1.85, 1300.0)
	var ry: float = maxf(view_half.y * 1.65, 860.0)
	var x := 0.0
	var y := 0.0
	if allow_inside:
		x = clampf(focus.x + _rng.randf_range(-rx, rx), 220.0, Biomes.WORLD_W - 220.0)
		y = focus.y + _rng.randf_range(-ry, ry)
	else:
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		if _rng.randf() < 0.72:
			x = clampf(focus.x + side * _rng.randf_range(view_half.x + 140.0, rx), 220.0, Biomes.WORLD_W - 220.0)
			y = focus.y + _rng.randf_range(-ry, ry)
		else:
			x = clampf(focus.x + _rng.randf_range(-rx, rx), 220.0, Biomes.WORLD_W - 220.0)
			var vs := -1.0 if _rng.randf() < 0.5 else 1.0
			y = focus.y + vs * _rng.randf_range(view_half.y + 140.0, ry)

	var fy := World.floor_at(x)
	var cy := World.ceil_at(x)
	var top_y: float = maxf(24.0, cy + 24.0)
	if fy - top_y < 48.0:
		return
	y = clampf(y, top_y, fy - 24.0)

	var b := Biomes.biome_at(x)
	var candidates: Array = _biome_table.get(b, [])
	if candidates.is_empty():
		return

	var total_w := 0.0
	var valid := []
	var weights := []
	for sp in candidates:
		var d0: float = float(sp.depth[0])
		var d1: float = float(sp.depth[1])
		if y < d0 - 260.0 or y > d1 + 320.0:
			continue
		var w := float(sp.biomes.get(b, 1.0))
		if player_size < 22.0 and float(sp.size) <= player_size * 1.4:
			w *= 2.0
		elif player_size > 200.0 and float(sp.size) > 45.0:
			w *= 1.6
		valid.append(sp)
		weights.append(w)
		total_w += w

	if valid.is_empty() or total_w <= 0.0:
		return
	var pick := _rng.randf() * total_w
	var chosen: Dictionary = valid[0]
	for idx in valid.size():
		pick -= weights[idx]
		if pick <= 0.0:
			chosen = valid[idx]
			break

	if allow_inside and float(chosen.size) > player_size * 2.5 and float(chosen.aggr) > 0.25:
		if Vector2(x, y).distance_to(focus) < maxf(360.0, player_size * 8.0):
			return

	if float(chosen.size) >= 350.0:
		var big_cnt := 0
		for a in agents:
			if a.sp.id == chosen.id:
				big_cnt += 1
		if big_cnt >= 2:
			return

	var count := 1
	var sid := 0
	var sc_base := int(chosen.school)
	if sc_base > 1:
		var room: int = maxi(1, MAX_COUNT - agents.size())
		count = clampi(sc_base + _rng.randi_range(-3, 4), 2, mini(28, room))
		sid = _next_school
		_next_school += 1

	var dir_x := -1.0 if _rng.randf() < 0.5 else 1.0
	for k in count:
		if agents.size() >= MAX_COUNT:
			break
		var spread_x: float = maxf(32.0, float(chosen.size) * 2.2)
		var spread_y: float = maxf(24.0, float(chosen.size) * 1.4)
		var ox := _rng.randf_range(-spread_x, spread_x) if k > 0 else 0.0
		var oy := _rng.randf_range(-spread_y, spread_y) if k > 0 else 0.0
		var px: float = clampf(x + ox, 100.0, Biomes.WORLD_W - 100.0)
		var pfy := World.floor_at(px)
		if pfy < 36.0:
			continue
		var pcy := World.ceil_at(px)
		var py: float = pfy - float(chosen.size) * 0.16 if chosen.bottom else clampf(y + oy, maxf(24.0 + float(chosen.size) * 0.28, pcy + float(chosen.size) * 0.32), pfy - float(chosen.size) * 0.32 - 10.0)
		_create_agent(chosen, Vector2(px, py), sid, dir_x)

func _create_agent(sp: Dictionary, pos: Vector2, school_id: int, dir_x: float) -> Agent:
	var a := Agent.new()
	a.uid = _next_uid
	_next_uid += 1
	a.sp = sp
	a.pos = pos
	a.home_pos = pos
	a.size = float(sp.size) * _rng.randf_range(0.88, 1.12)
	a.max_hp = float(sp.hp) * (a.size / maxf(1.0, float(sp.size)))
	a.hp = a.max_hp
	a.air = float(sp.air) * _rng.randf_range(0.45, 1.0) if float(sp.air) > 0.0 else 100.0
	a.school_id = school_id
	a.wander_dir = Vector2(dir_x, _rng.randf_range(-0.18, 0.18)).normalized()
	a.vel = a.wander_dir * float(sp.speed) * 0.50
	a.wander_timer = _rng.randf_range(1.4, 4.2)
	var art := CreatureArt.get_art(sp)
	a.mouth_local = art.mouth
	a.glow_local = art.glow

	var n := Node2D.new()
	n.position = pos
	var mi := MeshInstance2D.new()
	mi.mesh = art.mesh
	mi.material = CreatureArt.get_material(sp, false)
	var sc: float = a.size / 100.0
	mi.scale = Vector2(sc, sc)
	n.add_child(mi)
	add_child(n)
	a.node = n
	a.mesh_inst = mi
	agents.append(a)
	return a

# ============================================================ ЗАПРОСЫ И УРОН

func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL)))

func query_radius(pos: Vector2, radius: float) -> Array[Agent]:
	var out: Array[Agent] = []
	var r2 := radius * radius
	var cr := int(ceil(radius / CELL))
	var base := _cell_of(pos)
	for dx in range(-cr, cr + 1):
		for dy in range(-cr, cr + 1):
			var k := Vector2i(base.x + dx, base.y + dy)
			if _grid.has(k):
				for a: Agent in _grid[k]:
					if a.hp > 0.0 and a.pos.distance_squared_to(pos) <= r2:
						out.append(a)
	return out

func damage_agent(a: Agent, dmg: float, knock_dir: Vector2, cause_bleed: bool = false) -> bool:
	if a.hp <= 0.0:
		return false
	a.hp -= dmg
	a.flash_timer = 0.16
	if cause_bleed:
		a.bleed_timer = maxf(a.bleed_timer, 6.0)
		add_blood_scent(a.pos, 1300.0, 12.0)
	a.vel += knock_dir * clampf(140.0 / maxf(1.0, a.size / 40.0), 30.0, 220.0)
	if a.hp <= 0.0:
		add_blood_scent(a.pos, 1450.0, 14.0)
		if vfx != null:
			vfx.spawn_bite(a.pos, Color(0.88, 0.16, 0.18, 0.92), clampf(a.size / 35.0, 0.5, 2.2))
		if food != null:
			var pieces: int = clampi(int(a.size / 32.0), 1, 6)
			food.spawn_meat(a.pos, pieces, maxf(8.0, a.size * 0.55), maxf(12.0, a.size * 0.45), clampf(a.size / 45.0, 0.5, 2.5))
		return true
	return false

func get_biolum_lights(cam_pos: Vector2, max_r: float) -> Array:
	var out := []
	var r2 := max_r * max_r
	for a in agents:
		if a.hp <= 0.0 or a.sp.glow.a <= 0.01:
			continue
		if a.pos.distance_squared_to(cam_pos) <= r2:
			out.append({"pos": a.pos, "r": clampf(95.0 + a.size * 1.8, 100.0, 340.0), "s": clampf(a.sp.glow.a * 0.95, 0.4, 0.95)})
	return out
