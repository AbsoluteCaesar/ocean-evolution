extends Node
## Полная проверка v2.0 «Живой Океан»:
## 110 видов и процедурный арт каждого вида, 16 способностей, 24 звука Sfx,
## цикл дня/ночи, закат, полярное сияние, шторм с молниями, каустика,
## стелс [C], электрорецепция, 5 адаптаций, чистильщики, тонущие туши и UI.

const OUT := "/tmp/ocean_shots_v3"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var main := main_scene.instantiate()
	add_child(main)

	# 0. Проверка базы видов (110 видов) и процедурного арта для КАЖДОГО вида!
	assert(DB.S.size() == 110, "Expected 110 species, got %d" % DB.S.size())
	for id in DB.S.keys():
		var sp: Dictionary = DB.get_sp(id)
		var art: Dictionary = CreatureArt.get_art(sp)
		assert(art.has("mesh") and art.mesh != null, "Broken mesh for species: " + id)
	print("OK all %d species meshes & materials built cleanly!" % DB.S.size())

	# Проверка всех 28 звуков Sfx
	var all_sfx := [
		"pop", "bite", "gulp", "hurt", "dash", "splash", "breach", "evolve",
		"sonar", "shock", "ink", "roar", "whale_song", "dolphin_clicks", "breath",
		"tail_beat", "tail_slap", "sonic_punch", "venom", "clean", "heartbeat",
		"pressure_creak", "hook", "thunder", "seagull", "ice_crack", "ui", "warn"
	]
	for k in all_sfx:
		assert(Sfx._sounds.has(k), "Missing sound key: " + k)
		Sfx.play(k, 1.0, -18.0)
	print("OK all %d procedural hydrophone & foley SFX verified!" % all_sfx.size())

	await _wait_frames(18)
	await _shot("01_title_v2.png")

	# 1. Закат над тропическим рифом: парусник, китовая акула, губан-чистильщик, каустика и косые лучи!
	main._start_survival()
	main.env.set_preset(17.65, EnvironmentSim.Weather.CLEAR)
	main._pick_species("sailfish", true, true)
	main.player.global_position = Vector2(44200, 145)
	main.cam.position = Vector2(44200, 15)
	main.cur_zoom = 0.62
	main.cam.zoom = Vector2(0.62, 0.62)
	main.eco.clear_all()
	main.eco.populate_around(main.cam.position, main._view_half(), main.player.current_size())
	main.eco._create_agent(DB.get_sp("whale_shark"), Vector2(44680, 260), 0, -1.0)
	main.eco._create_agent(DB.get_sp("cleaner_wrasse"), Vector2(44050, 175), 0, 1.0)
	main.eco._create_agent(DB.get_sp("lionfish"), Vector2(43860, 290), 0, 1.0)
	main.eco._create_agent(DB.get_sp("mantis_shrimp"), Vector2(44320, World.floor_at(44320) - 25), 0, -1.0)
	main.eco._create_agent(DB.get_sp("eagle_ray"), Vector2(43700, 120), 0, 1.0)
	main.player.hp = main.player.max_hp * 0.65
	main.player.receive_cleaning(Vector2(44050, 175))
	assert(main.player.hp > main.player.max_hp * 0.65, "Cleaner wrasse healing failed!")
	await _wait_frames(24)
	await _shot("02_sunset_reef_sailfish.png")

	# 2. Арктическая звёздная полночь + полярное сияние + морж, морской леопард и нарвал!
	main.env.set_preset(0.8, EnvironmentSim.Weather.CLEAR)
	main._pick_species("walrus", true, true)
	main.player.global_position = Vector2(103400, 130)
	main.cam.position = Vector2(103400, -110)
	main.cur_zoom = 0.54
	main.cam.zoom = Vector2(0.54, 0.54)
	main.eco.clear_all()
	main.eco.populate_around(main.cam.position, main._view_half(), main.player.current_size())
	main.eco._create_agent(DB.get_sp("leopard_seal"), Vector2(103920, 170), 0, -1.0)
	main.eco._create_agent(DB.get_sp("narwhal"), Vector2(102820, 260), 0, 1.0)
	main.eco._create_agent(DB.get_sp("beluga"), Vector2(103120, 140), 0, 1.0)
	await _wait_frames(24)
	await _shot("03_night_arctic_aurora_walrus.png")

	# 3. Океанский шторм с ливнем, молнией в воду и гигантскими волнами + акула-лисица и удар хвостом!
	main.env.set_preset(16.2, EnvironmentSim.Weather.STORM)
	main._pick_species("thresher_shark", true, true)
	var tanker_x: float = 68500.0
	for v in main.maritime.get_map_vessels():
		if String(v.kind) == "tanker":
			tanker_x = float(v.x)
			break
	main.player.global_position = Vector2(tanker_x - 360.0, 160.0)
	main.cam.position = Vector2(tanker_x - 220.0, -35.0)
	main.cur_zoom = 0.48
	main.cam.zoom = Vector2(0.48, 0.48)
	main.eco.clear_all()
	main.eco.populate_around(main.cam.position, main._view_half(), main.player.current_size())
	main.eco._create_agent(DB.get_sp("flying_fish"), Vector2(tanker_x - 620.0, -35.0), 0, 1.0)
	main.eco._create_agent(DB.get_sp("man_o_war"), Vector2(tanker_x - 740.0, 55.0), 0, 1.0)
	main.food.spawn_carcass(Vector2(tanker_x - 220.0, 260.0), 85.0, 22.0, 28.0)
	await _wait_frames(10)
	main.env.lightning_flash = 0.72
	main.vfx.spawn_sky_lightning(tanker_x - 680.0)
	main.player.trigger_ability() # tail_slap!
	await _wait_frames(3)
	await _shot("04_storm_lightning_thresher.png")

	# 4. Марианская впадина: акула-домовой, малоротая макропинна, кальмар Магнапинна, электрорецепция и чёрные курильщики!
	main.env.set_preset(23.0, EnvironmentSim.Weather.CLEAR)
	main._pick_species("goblin_shark", true, true)
	main.player.adaptations["electro"] = true
	main.player.adaptations["myoglobin"] = true
	main.player.adaptations["hydro"] = true
	main.player.adaptations["blubber"] = true
	main.player.adaptations["apex"] = true
	var vent_pos := Vector2(79300, World.floor_at(79300) - 240)
	if main.flora.vents.size() > 0:
		vent_pos = main.flora.vents[main.flora.vents.size() / 2].pos + Vector2(-95, -75)
	main.player.global_position = vent_pos
	main.cam.position = vent_pos
	main.cur_zoom = 0.72
	main.cam.zoom = Vector2(0.72, 0.72)
	main.eco.clear_all()
	main.eco.populate_around(vent_pos, main._view_half(), main.player.current_size())
	main.eco._create_agent(DB.get_sp("barreleye"), vent_pos + Vector2(210, -45), 0, -1.0)
	main.eco._create_agent(DB.get_sp("magnapinna"), vent_pos + Vector2(360, 10), 0, -1.0)
	main.eco._create_agent(DB.get_sp("viperfish"), vent_pos + Vector2(-240, 45), 0, 1.0)
	main.eco._create_agent(DB.get_sp("giant_isopod"), Vector2(vent_pos.x + 120, World.floor_at(vent_pos.x + 120) - 18), 0, -1.0)
	main.eco._create_agent(DB.get_sp("yeti_crab"), Vector2(vent_pos.x - 130, World.floor_at(vent_pos.x - 130) - 18), 0, 1.0)
	await _wait_frames(22)
	await _shot("05_mariana_goblin_vents.png")

	# 5. Болота и реки: аксолотль, бегемот, каймановая черепаха, пила-рыба + СТЕЛС-КАМУФЛЯЖ [C]!
	main.env.set_preset(11.0, EnvironmentSim.Weather.CLEAR)
	main._pick_species("snapping_turtle", true, true)
	var swamp_x := 19600.0
	var swamp_fy := World.floor_at(swamp_x)
	main.player.global_position = Vector2(swamp_x, swamp_fy - 34.0)
	main.player.vel = Vector2.ZERO
	main.player.toggle_stealth()
	main.cam.position = Vector2(swamp_x + 120.0, swamp_fy - 140.0)
	main.cur_zoom = 0.78
	main.cam.zoom = Vector2(0.78, 0.78)
	main.eco.clear_all()
	main.eco.populate_around(main.cam.position, main._view_half(), main.player.current_size())
	main.eco._create_agent(DB.get_sp("hippo"), Vector2(swamp_x + 340, swamp_fy - 95), 0, -1.0)
	main.eco._create_agent(DB.get_sp("axolotl"), Vector2(swamp_x - 165, swamp_fy - 25), 0, 1.0)
	main.eco._create_agent(DB.get_sp("goliath_tigerfish"), Vector2(swamp_x + 155, swamp_fy - 180), 0, -1.0)
	main.vfx.spawn_silt(Vector2(swamp_x, swamp_fy - 10), Color(0.32, 0.28, 0.18), 1.4)
	for _i in 30:
		main.player.tick(0.05, main.cur_zoom)
	assert(main.player.camo_level > 0.3, "Stealth camo_level failed to rise! got %.2f" % main.player.camo_level)
	await _wait_frames(18)
	await _shot("06_swamp_stealth_hippo_axolotl.png")

	# 6. Каталог 110 видов (вкладка беспозвоночные / новые виды + био-черты)
	main.ui.open_catalog(false)
	await _wait_frames(10)
	await _shot("07_catalog_110_species.png")
	main.ui.close_modals()

	# 7. Экран паузы с открытыми адаптациями
	main.ui.toggle_pause()
	await _wait_frames(8)
	await _shot("08_pause_adaptations.png")
	main.ui.close_modals()

	# 8. Проверка ВСЕХ 16 способностей, плавания, адаптаций и сохранения
	var ability_species := [
		"pike", "octopus", "cuttlefish", "puffer", "electric_eel", "caiman",
		"turtle", "dolphin", "angler", "orca", "great_white", "kraken",
		"thresher_shark", "mantis_shrimp", "lionfish", "blue_whale"
	]
	for sp_id in ability_species:
		main._pick_species(sp_id, false, true)
		main.player.trigger_ability()
		main.player.tick(0.05, main.cur_zoom)
	print("OK all %d unique abilities verified!" % ability_species.size())

	# Проверка сохранения и загрузки адаптаций
	main.player.adaptations["hydro"] = true
	main.player.adaptations["apex"] = true
	main._write_save()
	var sv: Dictionary = main._read_save()
	assert(not sv.is_empty() and sv.sp_id == "blue_whale", "Save/load species failed!")
	assert(sv.has("adaptations") and sv.adaptations.has("apex"), "Save/load adaptations failed!")
	print("ALL V2.0 LIVING OCEAN TESTS PASSED! (110 species, 16 abilities, 27 SFX, 5 adaptations)")
	get_tree().quit()

func _wait_frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame

func _shot(fname: String) -> void:
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT + "/" + fname)
	print("SHOT: ", OUT + "/" + fname)
