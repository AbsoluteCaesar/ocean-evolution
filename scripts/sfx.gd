extends Node
## Студийный процедурный подводный звуковой движок (v2.0):
## - Реальная подводная акустика: шина «Underwater» с динамическим Low-Pass фильтром и реверберацией глубины!
## - 6 бесшовных слоёв эмбиента: толща воды, абиссальный гул, треск креветок-щелкунов кораллового рифа,
##   треск арктических льдов, кавитация винтов судов / гидротермальные курильщики, ветер/дождь/прибой на поверхности.
## - 24 реалистичных фоли-эффекта и голосов дикой природы: песни китов, щелчки дельфинов, гром, чайки,
##   двойное сердцебиение, кавитационный удар, всплеск прыжка гиганта, взмахи хвоста и скрип давления.

const RATE := 22050
const UW_BUS := &"Underwater"
const SURF_BUS := &"Surface"

var _sounds := {}
var _surf_sounds := {"ui": true, "thunder": true, "seagull": true, "splash": true, "breach": true, "breath": true}
var _uw_pool: Array[AudioStreamPlayer] = []
var _surf_pool: Array[AudioStreamPlayer] = []
var _uw_idx := 0
var _surf_idx := 0

var _amb_player: AudioStreamPlayer
var _deep_player: AudioStreamPlayer
var _reef_player: AudioStreamPlayer
var _arctic_player: AudioStreamPlayer
var _prop_player: AudioStreamPlayer
var _surf_player: AudioStreamPlayer

var _lp_fx: AudioEffectLowPassFilter
var _rev_fx: AudioEffectReverb
var _cur_cutoff := 2400.0
var _cur_wet := 0.14
var _wildlife_cd := 4.5
var _muted := false
var _volume := 0.78

func _ready() -> void:
	_setup_buses()
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = UW_BUS
		add_child(p)
		_uw_pool.append(p)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = SURF_BUS
		add_child(p)
		_surf_pool.append(p)
	_build_sounds()
	_build_ambient()

func _setup_buses() -> void:
	# Создаём шину подводной акустики с динамическим фильтром низких частот и реверберацией
	if AudioServer.get_bus_index(UW_BUS) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, UW_BUS)
		AudioServer.set_bus_send(idx, &"Master")
		_lp_fx = AudioEffectLowPassFilter.new()
		_lp_fx.cutoff_hz = 2400.0
		_lp_fx.resonance = 0.55
		AudioServer.add_bus_effect(idx, _lp_fx)
		_rev_fx = AudioEffectReverb.new()
		_rev_fx.room_size = 0.42
		_rev_fx.damping = 0.72
		_rev_fx.wet = 0.14
		_rev_fx.dry = 0.92
		AudioServer.add_bus_effect(idx, _rev_fx)
	if AudioServer.get_bus_index(SURF_BUS) == -1:
		var idx2 := AudioServer.bus_count
		AudioServer.add_bus(idx2)
		AudioServer.set_bus_name(idx2, SURF_BUS)
		AudioServer.set_bus_send(idx2, &"Master")

func set_muted(m: bool) -> void:
	_muted = m
	AudioServer.set_bus_mute(0, _muted)

func is_muted() -> bool:
	return _muted

func set_volume(v: float) -> void:
	_volume = clampf(v, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(_volume, 0.0001)))

func play(snd_name: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if _muted or not _sounds.has(snd_name):
		return
	var p: AudioStreamPlayer
	if _surf_sounds.has(snd_name):
		p = _surf_pool[_surf_idx]
		_surf_idx = (_surf_idx + 1) % _surf_pool.size()
	else:
		p = _uw_pool[_uw_idx]
		_uw_idx = (_uw_idx + 1) % _uw_pool.size()
	p.stream = _sounds[snd_name]
	p.pitch_scale = clampf(pitch, 0.35, 2.5)
	p.volume_db = vol_db
	p.play()

func update_ambient(depth: float, biome: int, underwater: bool, speed_ratio: float, ship_prox: float = 0.0, vent_prox: float = 0.0, storm_k: float = 0.0, rain_k: float = 0.0, near_island: bool = false, dt: float = 0.016) -> void:
	if _muted or _amb_player == null:
		return
	var deep_k: float = clampf((depth - 850.0) / 3600.0, 0.0, 1.0)
	var shallow_k: float = clampf(1.0 - depth / 520.0, 0.0, 1.0)
	var uw := 1.0 if underwater else 0.14

	# 1. Реальная динамическая акустика: при выпрыгивании в воздух фильтр мгновенно открывается,
	#    при погружении в Марианскую впадину звук уходит в глубокий приглушённый гул с эхом!
	var target_cut: float = 16500.0 if not underwater else lerpf(2450.0, 480.0, deep_k)
	var target_wet: float = 0.05 if not underwater else lerpf(0.12, 0.38, deep_k)
	_cur_cutoff = lerpf(_cur_cutoff, target_cut, minf(1.0, dt * 6.0))
	_cur_wet = lerpf(_cur_wet, target_wet, minf(1.0, dt * 4.0))
	if _lp_fx != null:
		_lp_fx.cutoff_hz = _cur_cutoff
	if _rev_fx != null:
		_rev_fx.wet = _cur_wet
		_rev_fx.room_size = lerpf(0.30, 0.86, deep_k)

	# 2. Толща воды + поток от движения
	_amb_player.volume_db = linear_to_db(maxf(0.001, (0.13 + speed_ratio * 0.09) * uw * (1.0 - deep_k * 0.50)))
	_amb_player.pitch_scale = 0.84 + speed_ratio * 0.24 + (0.10 if biome == Biomes.SWAMP else 0.0)

	# 3. Абиссальный гул глубин
	_deep_player.volume_db = linear_to_db(maxf(0.001, (0.03 + deep_k * 0.28) * uw))
	_deep_player.pitch_scale = 0.72 + (0.16 if biome == Biomes.ARCTIC else 0.0)

	# 4. Биологический треск кораллового рифа (креветки-щелкуны — настоящий звук рифов!)
	var reef_k := (1.0 if biome == Biomes.REEF else (0.35 if biome == Biomes.KELP else 0.0)) * shallow_k * uw
	_reef_player.volume_db = linear_to_db(maxf(0.0005, reef_k * 0.14))

	# 5. Скрип и треск арктических айсбергов под водой
	var arc_k := (1.0 if biome == Biomes.ARCTIC else 0.0) * uw
	_arctic_player.volume_db = linear_to_db(maxf(0.0005, arc_k * 0.18))

	# 6. Кавитация винтов танкеров / траулеров и кипение гидротермальных курильщиков!
	var mech_k: float = maxf(ship_prox * 0.26, vent_prox * 0.24) * uw
	_prop_player.volume_db = linear_to_db(maxf(0.0005, mech_k))
	_prop_player.pitch_scale = 1.18 if vent_prox > ship_prox else 0.86

	# 7. Поверхность: прибой, ветер и шум дождя / шторма
	var surf_vis := clampf(1.0 - depth / 240.0, 0.0, 1.0)
	var surf_vol: float = (0.035 if underwater else 0.20) * surf_vis * (1.0 + storm_k * 0.9 + rain_k * 0.6)
	_surf_player.volume_db = linear_to_db(maxf(0.0005, surf_vol))
	_surf_player.pitch_scale = 0.90 + storm_k * 0.35

	# 8. Редкие живые природные звуки (чайки у островов, треск льда в Арктике)
	_wildlife_cd -= dt
	if _wildlife_cd <= 0.0:
		_wildlife_cd = randf_range(7.0, 15.0)
		if near_island and depth < 90.0:
			play("seagull", randf_range(0.9, 1.16), -12.0 if underwater else -6.0)
		elif biome == Biomes.ARCTIC and underwater and randf() < 0.65:
			play("ice_crack", randf_range(0.75, 1.15), -11.0)

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n := samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav

func _crossfade_loop(buf: PackedFloat32Array, fade: int) -> void:
	var n := buf.size()
	for i in fade:
		var k := float(i) / float(fade)
		buf[i] = lerpf(buf[n - fade + i], buf[i], k)

func _make_loop_player(buf: PackedFloat32Array, bus_name: StringName, start_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	p.stream = _make_wav(buf, true)
	p.volume_db = start_db
	add_child(p)
	p.play()
	return p

func _build_ambient() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var dur := 2.2
	var n := int(RATE * dur)
	var fade := 1100

	# 1. Толща воды (фильтрованный розовый шум + пульсация течения)
	var amb := PackedFloat32Array(); amb.resize(n)
	var lp := 0.0; var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, w, 0.045)
		lp2 = lerpf(lp2, lp, 0.08)
		amb[i] = clampf(lp2 * 4.4 * (0.80 + 0.20 * sin(TAU * t / dur)), -0.9, 0.9)
	_crossfade_loop(amb, fade)

	# 2. Абиссальный глубокий тектонический гул
	var deep := PackedFloat32Array(); deep.resize(n)
	lp = 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.014)
		var drone := sin(TAU * 36.0 * t) * 0.36 + sin(TAU * 54.0 * t) * 0.24 + sin(TAU * 27.0 * t) * 0.26
		deep[i] = clampf((drone * 0.58 + lp * 3.4) * (0.68 + 0.32 * sin(TAU * t / dur)), -0.9, 0.9)
	_crossfade_loop(deep, fade)

	# 3. Коралловый риф: треск креветок-щелкунов (биологический гидрофон!)
	var reef := PackedFloat32Array(); reef.resize(n)
	var pop_env := 0.0
	for i in n:
		if rng.randf() < 0.0022:
			pop_env = rng.randf_range(0.4, 1.0)
		pop_env *= 0.94
		var snap := rng.randf_range(-1.0, 1.0) * pop_env
		reef[i] = clampf(snap * 0.85, -0.9, 0.9)
	_crossfade_loop(reef, fade)

	# 4. Арктика: глухой скрип и стон дрейфующего пакового льда
	var arctic := PackedFloat32Array(); arctic.resize(n)
	lp = 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.03)
		var groan := sin(TAU * (85.0 + sin(t * 2.8) * 18.0) * t) * pow(maxf(0.0, sin(TAU * t / dur)), 2.0) * 0.42
		arctic[i] = clampf(groan + lp * 1.8, -0.9, 0.9)
	_crossfade_loop(arctic, fade)

	# 5. Кавитация винтов танкеров / траулеров (низкочастотный ритмичный «тум-тум-тум»)
	var prop := PackedFloat32Array(); prop.resize(n)
	lp = 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.08)
		var blade := 0.42 + 0.58 * pow(maxf(0.0, sin(TAU * 3.2 * t)), 2.0)
		var hum := sin(TAU * 58.0 * t) * 0.45 + sin(TAU * 116.0 * t) * 0.22
		prop[i] = clampf((hum + lp * 2.6) * blade, -0.9, 0.9)
	_crossfade_loop(prop, fade)

	# 6. Поверхность: прибой, ветер и мелкий дождь
	var surf := PackedFloat32Array(); surf.resize(n)
	lp = 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, w, 0.16)
		var swell := 0.65 + 0.35 * sin(TAU * t / dur)
		surf[i] = clampf((lp * 1.9 + w * 0.16) * swell, -0.9, 0.9)
	_crossfade_loop(surf, fade)

	_amb_player = _make_loop_player(amb, UW_BUS, -24.0)
	_deep_player = _make_loop_player(deep, UW_BUS, -46.0)
	_reef_player = _make_loop_player(reef, UW_BUS, -50.0)
	_arctic_player = _make_loop_player(arctic, UW_BUS, -50.0)
	_prop_player = _make_loop_player(prop, UW_BUS, -54.0)
	_surf_player = _make_loop_player(surf, SURF_BUS, -40.0)

func _build_sounds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337

	# 1. Пузырь / поедание планктона
	_sounds["pop"] = _gen(0.11, func(t: float, _i: int) -> float:
		var f := 340.0 + t * 2400.0
		var env := sin(minf(t / 0.014, 1.0) * PI * 0.5) * exp(-t * 28.0)
		return sin(TAU * f * t * 0.5) * env * 0.72)

	# 2. Сочный укус / хруст челюстей под водой
	_sounds["bite"] = _gen(0.18, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var snap := exp(-t * 48.0) * n * 0.8
		var tear := exp(-maxf(t - 0.03, 0.0) * 18.0) * n * 0.45 * (1.0 if t > 0.025 else 0.0)
		var thud := sin(TAU * (145.0 - t * 420.0) * t) * exp(-t * 20.0) * 0.85
		return clampf(snap + tear + thud, -0.95, 0.95) * 0.88)

	# 3. Проглатывание целиком (объёмный глубокий «бульк»)
	_sounds["gulp"] = _gen(0.24, func(t: float, _i: int) -> float:
		var f := 175.0 + sin(t * 26.0) * 85.0 + t * 440.0
		var env := sin(minf(t / 0.028, 1.0) * PI * 0.5) * exp(-t * 13.0)
		return (sin(TAU * f * t * 0.5) * 0.68 + sin(TAU * f * 0.25 * t) * 0.36) * env * 0.92)

	# 4. Удар / урон игроку
	_sounds["hurt"] = _gen(0.26, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := exp(-t * 13.0)
		var low := sin(TAU * (108.0 - t * 240.0) * t)
		return clampf((low * 0.82 + n * 0.46) * env, -1.0, 1.0) * 0.92)

	# 5. Рывок (водный вихрь)
	_sounds["dash"] = _gen(0.28, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := sin(minf(t / 0.038, 1.0) * PI * 0.5) * exp(-t * 9.5)
		var sw := sin(TAU * (230.0 - t * 410.0) * t) * 0.42
		return clampf((n * 0.52 + sw) * env, -1.0, 1.0) * 0.78)

	# 6. Всплеск (вход/выход из воды)
	_sounds["splash"] = _gen(0.48, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := sin(minf(t / 0.028, 1.0) * PI * 0.5) * exp(-t * 6.0)
		var bub := sin(TAU * (250.0 + sin(t * 48.0) * 130.0) * t) * 0.32
		return clampf((n * 0.76 + bub) * env, -1.0, 1.0) * 0.82)

	# 7. Огромный плюх прыгающего кита / акулы (Breach!)
	_sounds["breach"] = _gen(0.85, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var boom := sin(TAU * (78.0 - t * 42.0) * t) * exp(-t * 5.2) * 0.9
		var foam := n * sin(minf(t / 0.04, 1.0) * PI * 0.5) * exp(-t * 3.4) * 0.68
		var bub := sin(TAU * (180.0 + sin(t * 36.0) * 90.0) * t) * exp(-maxf(t - 0.12, 0.0) * 4.5) * 0.25
		return clampf(boom + foam + bub, -0.96, 0.96))

	# 8. Эволюция / адаптация (чистый гармонический аккорд)
	_sounds["evolve"] = _gen(1.10, func(t: float, _i: int) -> float:
		var notes := [261.63, 329.63, 392.0, 523.25, 659.25]
		var sum := 0.0
		for k in notes.size():
			var dt := t - float(k) * 0.085
			if dt > 0.0:
				var e := sin(minf(dt / 0.025, 1.0) * PI * 0.5) * exp(-dt * 2.8)
				sum += (sin(TAU * float(notes[k]) * dt) * 0.7 + sin(TAU * float(notes[k]) * 2.0 * dt) * 0.2) * e
		return clampf(sum * 0.38, -0.95, 0.95))

	# 9. Сонар / эхолокация с двойным отражением
	_sounds["sonar"] = _gen(0.72, func(t: float, _i: int) -> float:
		var env := sin(minf(t / 0.01, 1.0) * PI * 0.5) * exp(-t * 5.2)
		var echo1 := exp(-maxf(t - 0.19, 0.0) * 6.8) * (1.0 if t > 0.19 else 0.0) * 0.45
		var echo2 := exp(-maxf(t - 0.40, 0.0) * 8.0) * (1.0 if t > 0.40 else 0.0) * 0.22
		return clampf(sin(TAU * 1380.0 * t) * (env + echo1 + echo2) * 0.65, -0.95, 0.95))

	# 10. Электроразряд
	_sounds["shock"] = _gen(0.42, func(t: float, _i: int) -> float:
		var buzz: float = signf(sin(TAU * (180.0 + sin(t * 95.0) * 90.0) * t))
		var crack := rng.randf_range(-1.0, 1.0)
		return clampf((buzz * 0.45 + crack * 0.65) * exp(-t * 7.5), -1.0, 1.0) * 0.75)

	# 11. Чернила / маскировка
	_sounds["ink"] = _gen(0.35, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := sin(minf(t / 0.05, 1.0) * PI * 0.5) * exp(-t * 8.0)
		var low := sin(TAU * (140.0 + t * 180.0) * t) * 0.35
		return clampf((n * 0.5 + low) * env, -1.0, 1.0) * 0.75)

	# 12. Рёв хищника / запугивание
	_sounds["roar"] = _gen(0.82, func(t: float, _i: int) -> float:
		var f := 108.0 - t * 44.0 + sin(t * 18.0) * 14.0
		var env := sin(minf(t / 0.08, 1.0) * PI * 0.5) * exp(-t * 2.6)
		var s := sin(TAU * f * t) * 0.6 + sin(TAU * f * 1.5 * t) * 0.3 + rng.randf_range(-0.24, 0.24)
		return clampf(s * env * 0.92, -0.95, 0.95))

	# 13. Настоящая протяжная ПЕСНЬ КИТА (многогармонический FM-зов с глубоким эхом!)
	_sounds["whale_song"] = _gen(1.55, func(t: float, _i: int) -> float:
		var ph := t / 1.55
		var f := 142.0 + sin(ph * PI * 1.6) * 42.0 - ph * 58.0 + sin(t * 9.5) * 4.0
		var env := sin(minf(t / 0.22, 1.0) * PI * 0.5) * pow(maxf(0.0, 1.0 - ph), 1.35)
		var s := sin(TAU * f * t) * 0.55 + sin(TAU * f * 2.01 * t) * 0.26 + sin(TAU * f * 3.0 * t) * 0.12
		var echo := sin(TAU * (f * 0.96) * maxf(0.0, t - 0.32)) * (0.28 if t > 0.32 else 0.0) * env
		return clampf((s + echo) * env * 0.85, -0.95, 0.95))

	# 14. Щелчки эхолокации и мелодичный свист дельфинов / касаток
	_sounds["dolphin_clicks"] = _gen(0.68, func(t: float, _i: int) -> float:
		var clicks := 0.0
		if t < 0.34:
			var mod_t := fposmod(t, 0.028)
			clicks = sin(TAU * 2200.0 * mod_t) * exp(-mod_t * 220.0) * 0.72
		var whistle := 0.0
		if t > 0.22:
			var wt := t - 0.22
			var wf := 1250.0 + sin(wt * 11.0) * 380.0 + wt * 620.0
			whistle = sin(TAU * wf * wt) * sin(clampf(wt / 0.44, 0.0, 1.0) * PI) * 0.42
		return clampf(clicks + whistle, -0.92, 0.92))

	# 15. Вдох воздуха / фонтан на поверхности
	_sounds["breath"] = _gen(0.38, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := sin(clampf(t / 0.38, 0.0, 1.0) * PI)
		var tone := sin(TAU * (310.0 + t * 520.0) * t) * 0.24
		return clampf((n * 0.45 + tone) * env, -1.0, 1.0) * 0.65)

	# 16. Мягкий гидродинамический взмах хвоста в воде
	_sounds["tail_beat"] = _gen(0.22, func(t: float, _i: int) -> float:
		var env := sin(clampf(t / 0.22, 0.0, 1.0) * PI)
		var low := sin(TAU * (68.0 - t * 120.0) * t) * 0.75
		var w := rng.randf_range(-0.22, 0.22)
		return clampf((low + w) * env * 0.68, -0.9, 0.9))

	# 17. Хлыстовой удар хвостом (лисья акула / рыба-пила)
	_sounds["tail_slap"] = _gen(0.32, func(t: float, _i: int) -> float:
		var crack := rng.randf_range(-1.0, 1.0) * exp(-t * 36.0) * 0.85
		var wave := sin(TAU * (120.0 - t * 210.0) * t) * exp(-t * 11.0) * 0.78
		return clampf(crack + wave, -0.96, 0.96))

	# 18. Кавитационный щелчок рака-богомола (сверхзвуковой хлопок!)
	_sounds["sonic_punch"] = _gen(0.24, func(t: float, _i: int) -> float:
		var imp := rng.randf_range(-1.0, 1.0) * exp(-t * 95.0) * 1.0
		var ring := sin(TAU * 1850.0 * t) * exp(-t * 24.0) * 0.55
		var sub := sin(TAU * 95.0 * t) * exp(-t * 18.0) * 0.72
		return clampf(imp + ring + sub, -0.98, 0.98))

	# 19. Облако яда (шипение токсина)
	_sounds["venom"] = _gen(0.42, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := sin(minf(t / 0.06, 1.0) * PI * 0.5) * exp(-t * 5.8)
		var bub := sin(TAU * (420.0 + sin(t * 65.0) * 180.0) * t) * 0.28
		return clampf((n * 0.58 + bub) * env, -0.9, 0.9))

	# 20. Нежный звон пузырьков при очистке губаном-чистильщиком
	_sounds["clean"] = _gen(0.36, func(t: float, _i: int) -> float:
		var e1 := exp(-t * 12.0) * sin(TAU * 660.0 * t) * 0.45
		var e2 := (exp(-maxf(t - 0.08, 0.0) * 11.0) * sin(TAU * 880.0 * maxf(0.0, t - 0.08)) * 0.45) if t > 0.08 else 0.0
		return clampf(e1 + e2, -0.9, 0.9))

	# 21. Двойное реалистичное сердцебиение «тук-тук»
	_sounds["heartbeat"] = _gen(0.42, func(t: float, _i: int) -> float:
		var b1 := sin(TAU * 56.0 * t) * exp(-t * 24.0) * 0.85
		var b2 := (sin(TAU * 48.0 * (t - 0.16)) * exp(-(t - 0.16) * 26.0) * 0.65) if t > 0.16 else 0.0
		return clampf(b1 + b2, -0.95, 0.95))

	# 22. Глубокий скрип давления бездны
	_sounds["pressure_creak"] = _gen(0.75, func(t: float, _i: int) -> float:
		var f := 64.0 + sin(t * 7.0) * 14.0 - t * 18.0
		var env := sin(clampf(t / 0.75, 0.0, 1.0) * PI)
		return clampf((sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.45 * t) * 0.25) * env * 0.85, -0.92, 0.92))

	# 23. Рыболовный крючок / треск катушки
	_sounds["hook"] = _gen(0.20, func(t: float, _i: int) -> float:
		var tick_v := signf(sin(TAU * 42.0 * t)) * 0.35
		var twang := sin(TAU * (620.0 + t * 500.0) * t) * exp(-t * 16.0) * 0.65
		return clampf((tick_v + twang) * exp(-t * 12.0), -0.9, 0.9))

	# 24. Гром, чайка, треск льда, UI клик, тревога
	_sounds["thunder"] = _gen(1.45, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var crack := n * exp(-t * 9.0) * 0.65
		var roll := (sin(TAU * (44.0 + sin(t * 5.0) * 12.0) * t) * 0.45 + n * 0.45) * exp(-t * 1.9) * (0.65 + 0.35 * sin(t * 11.0))
		return clampf(crack + roll, -0.96, 0.96))

	_sounds["seagull"] = _gen(0.55, func(t: float, _i: int) -> float:
		var f := 1680.0 - t * 720.0 + sin(t * 28.0) * 65.0
		var env := sin(clampf(t / 0.55, 0.0, 1.0) * PI) * exp(-t * 2.1)
		return clampf((sin(TAU * f * t) * 0.6 + sin(TAU * f * 1.98 * t) * 0.22) * env * 0.52, -0.9, 0.9))

	_sounds["ice_crack"] = _gen(0.50, func(t: float, _i: int) -> float:
		var snap := rng.randf_range(-1.0, 1.0) * exp(-t * 28.0) * 0.72
		var ring := sin(TAU * (380.0 - t * 220.0) * t) * exp(-t * 7.5) * 0.48
		return clampf(snap + ring, -0.95, 0.95))

	_sounds["ui"] = _gen(0.06, func(t: float, _i: int) -> float:
		return sin(TAU * (680.0 + t * 1200.0) * t) * exp(-t * 60.0) * 0.55)

	_sounds["warn"] = _gen(0.28, func(t: float, _i: int) -> float:
		return sin(TAU * 72.0 * t) * exp(-t * 14.0) * 0.7)

func _gen(dur: float, fn: Callable) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var arr := PackedFloat32Array()
	arr.resize(n)
	for i in n:
		arr[i] = fn.call(float(i) / RATE, i)
	return _make_wav(arr, false)
