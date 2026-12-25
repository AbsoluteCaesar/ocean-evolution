class_name SonarOverlay
extends Node2D
## Реалистичные морские сенсоры поверх темноты и мути:
## 1) Активная эхолокация (сонар) с дальностью и именами видов;
## 2) Пассивная электрорецепция (Ампулы Лоренцини — акулы, скаты, угревидные, адаптация): пульс сердцебиения жертв;
## 3) Пассивная боковая линия: рябь вибраций от быстрых хищников и раненых существ.

var eco: Ecosystem
var player: Player
var _font: Font
var _t: float = 0.0

func _ready() -> void:
	z_index = 20
	visible = false
	_font = ThemeDB.fallback_font

func _process(dt: float) -> void:
	_t += dt
	var active: bool = player != null and player.alive and not player.sp.is_empty()
	visible = active
	if visible:
		queue_redraw()

func _draw() -> void:
	if player == null or player.sp.is_empty() or eco == null:
		return
	var p_pos := player.global_position
	var p_sz := player.current_size()

	# 1. Активный сонар / эхолокация (максимальный радиус)
	if player.sonar_timer > 0.0:
		var alpha: float = clampf(player.sonar_timer / 2.5, 0.0, 1.0)
		var near := eco.query_radius(p_pos, 2300.0)
		for a in near:
			if a.hp <= 0.0:
				continue
			var col := Color(0.32, 0.96, 1.0, alpha * 0.85)
			if a.size > p_sz * 1.25 and float(a.sp.aggr) > 0.25:
				col = Color(1.0, 0.34, 0.30, alpha * 0.92)
			elif a.size <= p_sz * 0.6:
				col = Color(0.45, 1.0, 0.55, alpha * 0.90)
			var r: float = clampf(a.size * 0.55, 14.0, 140.0)
			draw_arc(a.pos, r, 0.0, TAU, 24, col, 2.2, true)
			if _font != null:
				var dist_m := int(round(p_pos.distance_to(a.pos) / Biomes.PX_PER_M))
				draw_string(_font, a.pos + Vector2(-52.0, -r - 6.0), "%s (%d м)" % [String(a.sp.name), dist_m], HORIZONTAL_ALIGNMENT_CENTER, 104.0, 12, col)
		return

	# 2. Пассивная электрорецепция (Ампулы Лоренцини — биоэлектрический пульс во тьме и мути!)
	var has_electro: bool = player.has_electroreception()
	var sense_r: float = clampf(540.0 + p_sz * 1.4, 540.0, 1050.0) if has_electro else clampf(380.0 + p_sz * 0.9, 380.0, 720.0)
	var near_s := eco.query_radius(p_pos, sense_r)
	for a in near_s:
		if a.hp <= 0.0:
			continue
		var d := p_pos.distance_to(a.pos)
		if has_electro and d < sense_r:
			# Золотистый пульс сердцебиения скрытой или глубоководной добычи
			var fade := clampf(1.0 - d / sense_r, 0.0, 1.0)
			var beat := pow(sin(_t * 5.2 + float(a.uid) * 0.7) * 0.5 + 0.5, 3.0)
			var ec := Color(1.0, 0.80, 0.28, (0.14 + 0.36 * beat) * fade)
			if a.bleed_timer > 0.0:
				ec = Color(1.0, 0.22, 0.24, (0.24 + 0.44 * beat) * fade)
			var er: float = clampf(a.size * 0.42 + beat * 9.0, 9.0, 62.0)
			draw_arc(a.pos, er, 0.0, TAU, 16, ec, 1.6, true)
		else:
			# 3. Боковая линия (вибрации воды от быстрых хищников или раненых жертв)
			var spd := a.vel.length()
			var noisy := (spd > float(a.sp.speed) * 1.05 and a.size > p_sz * 1.15) or a.bleed_timer > 0.0
			if noisy and d < sense_r:
				var fade := clampf(1.0 - d / sense_r, 0.0, 1.0)
				var wave_p := fposmod(_t * 1.8 + float(a.uid) * 0.37, 1.0)
				var rr: float = clampf(a.size * 0.3 + wave_p * 42.0, 10.0, 85.0)
				var vc := Color(1.0, 0.32, 0.28, (1.0 - wave_p) * 0.48 * fade) if a.size > p_sz * 1.15 else Color(0.55, 0.88, 1.0, (1.0 - wave_p) * 0.36 * fade)
				draw_arc(a.pos, rr, 0.0, TAU, 18, vc, 1.4, true)
