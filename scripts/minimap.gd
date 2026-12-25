class_name WorldMapView
extends Control
## Хардкорная тактическая карта мира (120 км x 11 км): 8 биомов, 5 островов, Марианская впадина, суда, танкеры и батискаф.

signal clicked_world(world_pos: Vector2)
signal minimap_clicked

var full_mode: bool = false
var player_pos: Vector2 = Vector2(4800, 220)
var discovered_biomes: Dictionary = {}
var sonar_points: Array = []
var vessels: Array = [] # [{x, y, kind}]
var allow_teleport: bool = false

var _floor_pts := PackedVector2Array()
var _ice_segs: Array = []
var _font: Font
var _time: float = 0.0

func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_rebuild_cache)

func _process(dt: float) -> void:
	_time += dt
	if visible:
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not full_mode:
			minimap_clicked.emit()
		elif allow_teleport:
			clicked_world.emit(_screen_to_world(event.position))

func _world_to_screen(p: Vector2) -> Vector2:
	var pad_top: float = 28.0 if full_mode else 9.0
	var pad_bot: float = 22.0 if full_mode else 4.0
	var w: float = maxf(1.0, size.x)
	var h: float = maxf(1.0, size.y - pad_top - pad_bot)
	var u: float = clampf(p.x / Biomes.WORLD_W, 0.0, 1.0)
	if p.y < 0.0:
		# Острова и скалы над уровнем воды!
		var above: float = clampf(-p.y / 280.0, 0.0, 1.0) * (16.0 if full_mode else 5.0)
		return Vector2(u * w, pad_top - above)
	var v: float = clampf(pow(maxf(0.0, p.y) / 16000.0, 0.46), 0.0, 1.0)
	return Vector2(u * w, pad_top + v * h)

func _screen_to_world(sp: Vector2) -> Vector2:
	var pad_top: float = 28.0 if full_mode else 9.0
	var pad_bot: float = 22.0 if full_mode else 4.0
	var w: float = maxf(1.0, size.x)
	var h: float = maxf(1.0, size.y - pad_top - pad_bot)
	var u: float = clampf(sp.x / w, 0.01, 0.99)
	var v: float = clampf((sp.y - pad_top) / h, 0.01, 0.96)
	var wx: float = u * Biomes.WORLD_W
	var wy: float = pow(v, 1.0 / 0.46) * 16000.0
	var fy := World.floor_at(wx)
	if fy < 35.0:
		wx += 1600.0
		fy = World.floor_at(wx)
	var cy := World.ceil_at(wx)
	wy = clampf(wy, maxf(35.0, cy + 45.0), maxf(50.0, fy - 45.0))
	return Vector2(wx, wy)

func _rebuild_cache() -> void:
	if World.n <= 0 or size.x < 10.0:
		return
	_floor_pts.clear()
	_ice_segs.clear()
	var steps := 260 if full_mode else 120
	for i in steps + 1:
		var x: float = Biomes.WORLD_W * float(i) / steps
		var fy := World.floor_at(x)
		_floor_pts.append(_world_to_screen(Vector2(x, fy)))
	_floor_pts.append(Vector2(size.x, size.y))
	_floor_pts.append(Vector2(0.0, size.y))

	var cur := PackedVector2Array()
	for i in steps + 1:
		var x: float = Biomes.WORLD_W * float(i) / steps
		var cy := World.ceil_at(x)
		if cy > 2.0:
			cur.append(_world_to_screen(Vector2(x, cy)))
		else:
			if cur.size() >= 2:
				_ice_segs.append(cur)
			cur = PackedVector2Array()
	if cur.size() >= 2:
		_ice_segs.append(cur)

func _draw() -> void:
	if _floor_pts.is_empty() and World.n > 0:
		_rebuild_cache()
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.02, 0.03, 0.05, 0.95))

	var pad_top: float = 28.0 if full_mode else 9.0
	var biome_ranges := [
		[0.0, 16000.0, Color(0.12, 0.36, 0.34, 0.45), "Озеро"],
		[16000.0, 30000.0, Color(0.22, 0.26, 0.10, 0.48), "Болото"],
		[30000.0, 36000.0, Color(0.12, 0.32, 0.32, 0.45), "Эстуарий"],
		[36000.0, 52000.0, Color(0.05, 0.42, 0.56, 0.45), "Риф / Пляж"],
		[52000.0, 64000.0, Color(0.06, 0.30, 0.32, 0.45), "Ламинария"],
		[64000.0, 73000.0, Color(0.03, 0.20, 0.42, 0.48), "Океан"],
		[73000.0, 85000.0, Color(0.02, 0.07, 0.22, 0.65), "Впадина"],
		[85000.0, 98000.0, Color(0.03, 0.20, 0.42, 0.48), "Тихий ок."],
		[98000.0, 120000.0, Color(0.26, 0.44, 0.56, 0.48), "Ледяной ок."]]
	for br in biome_ranges:
		var x0: float = (float(br[0]) / Biomes.WORLD_W) * size.x
		var x1: float = (float(br[1]) / Biomes.WORLD_W) * size.x
		draw_rect(Rect2(x0, pad_top, x1 - x0, size.y - pad_top), br[2])
		if full_mode:
			draw_line(Vector2(x0, pad_top), Vector2(x0, size.y - 20.0), Color(0.65, 0.72, 0.78, 0.16), 1.0)
			var cx: float = (x0 + x1) * 0.5
			draw_string(_font, Vector2(cx - 34.0, 15.0), br[3], HORIZONTAL_ALIGNMENT_CENTER, 76.0, 11, Color(0.84, 0.88, 0.92, 0.92))

	draw_rect(Rect2(0.0, size.y * 0.50, size.x, size.y * 0.50), Color(0.0, 0.01, 0.03, 0.48))

	# Силуэт дна и островов
	if _floor_pts.size() >= 4:
		draw_colored_polygon(_floor_pts, Color(0.11, 0.12, 0.14, 0.96))
		var top_line := _floor_pts.slice(0, _floor_pts.size() - 2)
		draw_polyline(top_line, Color(0.60, 0.68, 0.74, 0.80), 1.5, true)

	# Арктический лёд
	for seg: PackedVector2Array in _ice_segs:
		var poly := PackedVector2Array()
		poly.append(Vector2(seg[0].x, pad_top))
		poly.append_array(seg)
		poly.append(Vector2(seg[seg.size() - 1].x, pad_top))
		draw_colored_polygon(poly, Color(0.72, 0.86, 0.95, 0.88))

	draw_line(Vector2(0.0, pad_top), Vector2(size.x, pad_top), Color(0.75, 0.88, 0.95, 0.65), 1.2)

	# Суда, танкеры, траулеры и батискаф на карте!
	for v in vessels:
		var vp := _world_to_screen(Vector2(float(v.x), float(v.y)))
		var k: String = String(v.kind)
		if k == "tanker":
			var w_t := 10.0 if full_mode else 5.0
			draw_rect(Rect2(vp - Vector2(w_t * 0.5, 2.5), Vector2(w_t, 3.5)), Color(0.92, 0.30, 0.22))
		elif k == "trawler":
			draw_circle(vp, 2.8 if full_mode else 1.8, Color(0.95, 0.66, 0.20))
		elif k == "icebreaker":
			draw_rect(Rect2(vp - Vector2(3.5, 2.5), Vector2(7.0, 3.5)), Color(0.96, 0.46, 0.14))
		elif k == "bathyscaphe":
			draw_circle(vp, 3.4 if full_mode else 2.2, Color(1.0, 0.90, 0.24))

	if full_mode:
		for dm in [200.0, 1000.0, 4000.0, 10000.0]:
			var py := _world_to_screen(Vector2(0, dm / Biomes.DEPTH_TO_M)).y
			draw_line(Vector2(0.0, py), Vector2(size.x, py), Color(0.7, 0.78, 0.85, 0.14), 1.0)
			draw_string(_font, Vector2(6.0, py - 3.0), "%d м" % int(dm), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.68, 0.76, 0.82, 0.72))
		# Ориентиры и острова (под ватерлинией, чтобы не перекрывать верхние заголовки биомов)
		for isl in Biomes.ISLANDS:
			var sp := _world_to_screen(Vector2(float(isl[0]), -float(isl[2])))
			draw_circle(sp + Vector2(0, 4), 2.5, Color(0.92, 0.82, 0.48))
		var marks := [
			[Vector2(42800.0, 210.0), "Пляж / Дайверы", Color(0.96, 0.84, 0.48)],
			[Vector2(58400.0, 210.0), "Маяк", Color(1.0, 0.58, 0.44)],
			[Vector2(66200.0, World.floor_at(66200.0) - 80.0), "Сухогруз", Color(0.82, 0.66, 0.42)],
			[Vector2(79300.0, World.floor_at(79300.0) - 100.0), "Курильщики (11 км)", Color(1.0, 0.40, 0.18)],
			[Vector2(87500.0, World.floor_at(87500.0) - 80.0), "Скелет кита", Color(0.72, 0.88, 0.86)],
			[Vector2(112100.0, 220.0), "Полярная ст.", Color(0.96, 0.54, 0.28)]]
		for mk in marks:
			var sp := _world_to_screen(mk[0])
			draw_circle(sp, 3.5, mk[2])
			draw_string(_font, sp + Vector2(5, 4), mk[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, mk[2])

	# Сонар-отметки
	for sp_pt: Vector2 in sonar_points:
		var spt := _world_to_screen(sp_pt)
		draw_circle(spt, 2.2 if full_mode else 1.4, Color(0.32, 0.96, 0.88, 0.85))

	# Маркер игрока
	var pp := _world_to_screen(player_pos)
	var pulse := 0.5 + 0.5 * sin(_time * 6.5)
	draw_arc(pp, (6.0 if full_mode else 4.0) + pulse * 4.5, 0.0, TAU, 16, Color(1.0, 0.38, 0.22, 0.9 - pulse * 0.5), 1.8)
	draw_circle(pp, 4.0 if full_mode else 2.8, Color(1.0, 0.82, 0.28))
	draw_circle(pp, 1.8 if full_mode else 1.2, Color(1, 1, 1))

	draw_rect(rect, Color(0.68, 0.48, 0.22, 0.55), false, 1.5)
