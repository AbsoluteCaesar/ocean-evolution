class_name SonarOverlay
extends Node2D
## Отрисовка эхолокации поверх темноты глубин (показывает существ и еду в темноте).

var eco: Ecosystem
var player: Player
var _font: Font

func _ready() -> void:
	z_index = 20
	visible = false
	_font = ThemeDB.fallback_font

func _process(_dt: float) -> void:
	visible = player != null and player.alive and not player.sp.is_empty() and player.sonar_timer > 0.0
	if visible:
		queue_redraw()

func _draw() -> void:
	if player == null or player.sp.is_empty() or eco == null:
		return
	var alpha: float = clampf(player.sonar_timer / 2.5, 0.0, 1.0)
	var p_sz := player.current_size()
	var near := eco.query_radius(player.global_position, 2200.0)
	for a in near:
		if a.hp <= 0.0:
			continue
		var col := Color(0.32, 0.96, 1.0, alpha * 0.85)
		if a.size > p_sz * 1.25 and a.sp.aggr > 0.25:
			col = Color(1.0, 0.34, 0.30, alpha * 0.9)
		elif a.size <= p_sz * 0.6:
			col = Color(0.45, 1.0, 0.55, alpha * 0.9)
		var r: float = clampf(a.size * 0.55, 14.0, 140.0)
		draw_arc(a.pos, r, 0.0, TAU, 24, col, 2.2, true)
		if _font != null:
			draw_string(_font, a.pos + Vector2(-40.0, -r - 6.0), a.sp.name, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 13, col)
