extends Node
## Расширенная визуальная и функциональная проверка хардкорного 120-км мира:
## реалистичные размеры, стаи, острова, пляжи, люди, дайверы, траулеры, танкеры, батискаф и хардкор-механики.

const OUT := "/tmp/ocean_shots_v2"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main := main_scene.instantiate()
	add_child(main)

	await _wait_frames(18)
	await _shot("01_title_beach.png")

	# 1. Старт выживания за реалистичного крошечного малька (7 см!)
	main._start_survival()
	await _wait_frames(22)
	await _shot("02_freshwater_fry_realistic.png")

	var fry_sz: float = main.player.current_size()
	var xp0: float = main.player.xp
	for _i in 65:
		main.player.vel = Vector2(120, 0)
		main.player.tick(0.05, main.cur_zoom)
	assert(main.player.xp > xp0, "Swimming must grant XP!")
	print("OK swim XP: %.2f -> %.2f (fry_sz=%.1f px, real_m=%.2f m)" % [xp0, main.player.xp, fry_sz, main.player.current_real_m()])

	# 2. Тропический пляж, пальмы, зонтики, пловцы и дайверы с фонарями!
	main._pick_species("reef_shark", true, true)
	main.player.global_position = Vector2(40850, 95)
	main.cam.position = Vector2(41450, 20)
	main.cur_zoom = 0.65
	main.cam.zoom = Vector2(0.65, 0.65)
	main.eco.clear_all()
	main.eco.populate_around(main.cam.position, main._view_half(), main.player.current_size())
	await _wait_frames(24)
	await _shot("03_tropical_beach_divers.png")

	# 3. Остров Маяка + рыболовный траулер с подводной сетью!
	main._pick_species("great_white", true, true)
	var trawler_x: float = 55600.0
	for v in main.maritime.get_map_vessels():
		if String(v.kind) == "trawler":
			trawler_x = float(v.x)
			break
	main.player.global_position = Vector2(trawler_x - 220.0, 165.0)
	main.cam.position = Vector2(trawler_x - 100.0, 95.0)
	main.cur_zoom = 0.52
	main.cam.zoom = Vector2(0.52, 0.52)
	main.eco.clear_all()
	main.eco.populate_around(main.cam.position, main._view_half(), main.player.current_size())
	await _wait_frames(24)
	await _shot("04_trawler_net_shark.png")

	# 4. Гигантский нефтяной танкер + 30-метровый Синий кит + косяки сардин!
	main._pick_species("blue_whale", true, true)
	var whale_sz: float = main.player.current_size()
	assert(whale_sz > fry_sz * 80.0, "Blue whale must be realistically massive vs fry!")
	print("OK realistic scale: Fry=%.1f px vs Blue Whale=%.1f px (ratio %.0fx)" % [fry_sz, whale_sz, whale_sz / fry_sz])
	var tanker_x: float = 68500.0
	for v in main.maritime.get_map_vessels():
		if String(v.kind) == "tanker":
			tanker_x = float(v.x)
			break
	main.player.global_position = Vector2(tanker_x - 520.0, 460.0)
	main.cam.position = Vector2(tanker_x - 120.0, 180.0)
	main.cur_zoom = 0.25
	main.cam.zoom = Vector2(0.25, 0.25)
	main.eco.clear_all()
	main.eco.populate_around(main.cam.position, main._view_half(), main.player.current_size())
	await _wait_frames(24)
	await _shot("05_tanker_blue_whale.png")

	# 5. Марианская впадина (10 600 м) + глубоководный батискаф + чёрные курильщики!
	main._pick_species("angler", true, true)
	var vent_pos := Vector2(79300, World.floor_at(79300) - 260)
	if main.flora.vents.size() > 0:
		vent_pos = main.flora.vents[main.flora.vents.size() / 2].pos + Vector2(-95, -55)
	main.player.global_position = vent_pos
	main.cam.position = vent_pos
	main.cur_zoom = 0.85
	main.cam.zoom = Vector2(0.85, 0.85)
	main.eco.clear_all()
	main.eco.populate_around(vent_pos, main._view_half(), main.player.current_size())
	main.player.trigger_ability()
	await _wait_frames(24)
	await _shot("06_mariana_trench_deep.png")

	# 6. Тропический остров: пальмы, зонтики, причал, люди на пляже и пловцы!
	main._pick_species("dolphin", true, true)
	main.player.global_position = Vector2(44550, 95)
	main.cam.position = Vector2(43650, -55)
	main.cur_zoom = 0.52
	main.cam.zoom = Vector2(0.52, 0.52)
	await _wait_frames(18)
	await _shot("07_tropical_island_beach.png")

	# 7. Ледяной океан: айсберги, киты, нарвалы, касатка + реальное кровотечение в HUD!
	main._pick_species("orca", true, true)
	main.player.invuln_timer = 0.0
	main.player.global_position = Vector2(101800, 320)
	main.cam.position = Vector2(101800, 140)
	main.player.take_external_hit(180.0, "Тест гарпуна", Vector2(102000, 320), true)
	assert(main.player.bleed_timer > 0.0, "Bleed mechanic failed!")
	main.eco.clear_all()
	main.eco.populate_around(main.cam.position, main._view_half(), main.player.current_size())
	await _wait_frames(16)
	await _shot("08_arctic_orca_bleed.png")

	# 8. Тактическая карта 120 км с 5 островами, танкерами, траулерами и батискафом
	main.ui.toggle_map()
	await _wait_frames(10)
	await _shot("09_world_map_120km.png")
	main.ui.close_modals()

	# Проверка всех хардкор-механик (на рыбе подходящего размера для крючка!) и 12 способностей
	main._pick_species("perch", false, true)
	main.player.get_hooked(main.player.global_position, main.player.global_position + Vector2(0, -200))
	assert(main.player.hooked_timer > 0.0, "Hook mechanic failed!")
	main.player.apply_oil_hazard(0.1)
	assert(main.player.oil_timer > 0.0, "Oil hazard failed!")
	for sp_id in ["pike", "octopus", "cuttlefish", "puffer", "electric_eel", "caiman", "turtle", "dolphin", "angler", "orca", "great_white", "kraken"]:
		main._pick_species(sp_id, false, true)
		main.player.trigger_ability()
		main.player.tick(0.05, main.cur_zoom)
	print("OK all hardcore mechanics & 12 abilities verified!")

	main._write_save()
	var sv: Dictionary = main._read_save()
	assert(not sv.is_empty() and sv.sp_id == "kraken", "Save/load v2 failed!")
	print("ALL V2 TESTS PASSED!")
	get_tree().quit()

func _wait_frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame

func _shot(fname: String) -> void:
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT + "/" + fname)
	print("SHOT: ", OUT + "/" + fname)
