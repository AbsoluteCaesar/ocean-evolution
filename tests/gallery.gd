extends Node2D
## Тестовая сцена: галерея всех существ -> PNG.

var out_path := "/tmp/gallery.png"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.35, 0.5)
	bg.size = Vector2(4000, 4000)
	add_child(bg)
	var ids: Array = DB.S.keys()
	var cols := 9
	var cw := 1280.0 / cols
	var i := 0
	for id in ids:
		var sp: Dictionary = DB.S[id]
		var info := CreatureArt.get_art(sp)
		var mi := MeshInstance2D.new()
		mi.mesh = info.mesh
		mi.material = CreatureArt.get_material(sp)
		var cx := (i % cols) * cw + cw * 0.5
		var cy := (i / cols) * 80.0 + 40.0
		mi.position = Vector2(cx, cy)
		var sc := 0.85
		if sp.art.plan in ["jelly", "crab", "seahorse"]:
			sc = 0.55
			mi.position.y += 8
		mi.scale = Vector2(sc, sc)
		add_child(mi)
		var l := Label.new()
		l.text = sp.name
		l.position = Vector2(cx - cw * 0.5 + 4, cy + 22)
		l.add_theme_font_size_override("font_size", 10)
		add_child(l)
		i += 1
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_path)
	print("saved ", out_path)
	get_tree().quit()
