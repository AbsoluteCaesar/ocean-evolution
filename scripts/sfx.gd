extends Node
## Процедурный генератор звуков и подводного эмбиента (без внешних аудиофайлов).

const RATE := 22050

var _sounds := {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx := 0
var _amb_player: AudioStreamPlayer
var _deep_player: AudioStreamPlayer
var _surf_player: AudioStreamPlayer
var _muted := false
var _volume := 0.75

func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_pool.append(p)
	_build_sounds()
	_build_ambient()

func set_muted(m: bool) -> void:
	_muted = m
	AudioServer.set_bus_mute(0, _muted)

func is_muted() -> bool:
	return _muted

func set_volume(v: float) -> void:
	_volume = clamp(v, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(max(_volume, 0.0001)))

func play(snd_name: String, pitch: float = 1.0, vol_db: float = -4.0) -> void:
	if _muted or not _sounds.has(snd_name):
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _sounds[snd_name]
	p.pitch_scale = clamp(pitch, 0.35, 2.5)
	p.volume_db = vol_db
	p.play()

func update_ambient(depth: float, biome: int, underwater: bool, speed_ratio: float) -> void:
	if _muted or _amb_player == null:
		return
	var deep_k: float = clamp((depth - 900.0) / 3000.0, 0.0, 1.0)
	var uw := 1.0 if underwater else 0.15
	_amb_player.volume_db = linear_to_db(max(0.001, (0.14 + speed_ratio * 0.08) * uw * (1.0 - deep_k * 0.55)))
	_amb_player.pitch_scale = 0.85 + speed_ratio * 0.25 + (0.12 if biome == Biomes.SWAMP else 0.0)
	_deep_player.volume_db = linear_to_db(max(0.001, (0.04 + deep_k * 0.26) * uw))
	_deep_player.pitch_scale = 0.75 + (0.2 if biome == Biomes.ARCTIC else 0.0)
	_surf_player.volume_db = linear_to_db(max(0.001, (0.02 if underwater else 0.14) * clamp(1.0 - depth / 250.0, 0.0, 1.0)))

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n := samples.size()
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s: int = clamp(int(samples[i] * 32767.0), -32768, 32767)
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

func _build_ambient() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	# Мягкий подводный шум (фильтрованный розовый шум + пульсация течения)
	var dur := 3.0
	var n := int(RATE * dur)
	var amb := PackedFloat32Array()
	amb.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerp(lp, w, 0.045)
		lp2 = lerp(lp2, lp, 0.08)
		var mod := 0.78 + 0.22 * sin(TAU * t / dur)
		amb[i] = clamp(lp2 * 4.5 * mod, -0.9, 0.9)
	# Плавная сшивка цикла
	var fade := 1200
	for i in fade:
		var k := float(i) / fade
		amb[i] = lerp(amb[n - fade + i], amb[i], k)

	# Глубокий абиссальный гул
	var deep := PackedFloat32Array()
	deep.resize(n)
	lp = 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerp(lp, w, 0.015)
		var drone := sin(TAU * 42.0 * t) * 0.35 + sin(TAU * 63.0 * t) * 0.22 + sin(TAU * 28.0 * t) * 0.25
		var swell := 0.65 + 0.35 * sin(TAU * t / dur)
		deep[i] = clamp((drone * 0.55 + lp * 3.5) * swell, -0.9, 0.9)
	for i in fade:
		var k := float(i) / fade
		deep[i] = lerp(deep[n - fade + i], deep[i], k)

	# Шум поверхности/ветра
	var surf := PackedFloat32Array()
	surf.resize(n)
	lp = 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		lp = lerp(lp, w, 0.14)
		surf[i] = clamp(lp * 2.2 * (0.7 + 0.3 * sin(TAU * t / dur)), -0.9, 0.9)
	for i in fade:
		var k := float(i) / fade
		surf[i] = lerp(surf[n - fade + i], surf[i], k)

	_amb_player = AudioStreamPlayer.new()
	_amb_player.stream = _make_wav(amb, true)
	_amb_player.volume_db = -24.0
	add_child(_amb_player)
	_amb_player.play()

	_deep_player = AudioStreamPlayer.new()
	_deep_player.stream = _make_wav(deep, true)
	_deep_player.volume_db = -40.0
	add_child(_deep_player)
	_deep_player.play()

	_surf_player = AudioStreamPlayer.new()
	_surf_player.stream = _make_wav(surf, true)
	_surf_player.volume_db = -40.0
	add_child(_surf_player)
	_surf_player.play()

func _build_sounds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	# 1. Пузырь / поедание планктона (pop вверх по частоте)
	_sounds["pop"] = _gen(0.11, func(t: float, _i: int) -> float:
		var f := 340.0 + t * 2400.0
		var env := sin(min(t / 0.015, 1.0) * PI * 0.5) * exp(-t * 28.0)
		return sin(TAU * f * t * 0.5) * env * 0.75)

	# 2. Укус / хруст
	_sounds["bite"] = _gen(0.16, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := exp(-t * 26.0)
		var thud := sin(TAU * (150.0 - t * 480.0) * t) * exp(-t * 20.0)
		return clamp((n * 0.55 + thud * 0.85) * env, -1.0, 1.0) * 0.85)

	# 3. Проглатывание целиком (глубокий «бульк»)
	_sounds["gulp"] = _gen(0.22, func(t: float, _i: int) -> float:
		var f := 180.0 + sin(t * 26.0) * 90.0 + t * 420.0
		var env := sin(min(t / 0.03, 1.0) * PI * 0.5) * exp(-t * 14.0)
		return (sin(TAU * f * t * 0.5) * 0.7 + sin(TAU * f * 0.25 * t) * 0.35) * env * 0.9)

	# 4. Удар / урон игроку
	_sounds["hurt"] = _gen(0.24, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := exp(-t * 14.0)
		var low := sin(TAU * (110.0 - t * 260.0) * t)
		return clamp((low * 0.8 + n * 0.45) * env, -1.0, 1.0) * 0.9)

	# 5. Рывок (водный свист)
	_sounds["dash"] = _gen(0.26, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := sin(min(t / 0.04, 1.0) * PI * 0.5) * exp(-t * 10.0)
		var sw := sin(TAU * (240.0 - t * 420.0) * t) * 0.4
		return clamp((n * 0.55 + sw) * env, -1.0, 1.0) * 0.75)

	# 6. Всплеск (выпрыгивание / вход в воду)
	_sounds["splash"] = _gen(0.45, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := sin(min(t / 0.03, 1.0) * PI * 0.5) * exp(-t * 6.5)
		var bub := sin(TAU * (260.0 + sin(t * 45.0) * 120.0) * t) * 0.3
		return clamp((n * 0.75 + bub) * env, -1.0, 1.0) * 0.8)

	# 7. Эволюция (водный аккорд с переливом)
	_sounds["evolve"] = _gen(1.15, func(t: float, _i: int) -> float:
		var notes := [261.63, 329.63, 392.0, 523.25, 659.25]
		var sum := 0.0
		for k in notes.size():
			var dt := t - k * 0.09
			if dt > 0.0:
				var e := sin(min(dt / 0.025, 1.0) * PI * 0.5) * exp(-dt * 2.8)
				sum += (sin(TAU * notes[k] * dt) * 0.7 + sin(TAU * notes[k] * 2.0 * dt) * 0.2) * e
		return clamp(sum * 0.38, -0.95, 0.95))

	# 8. Сонар / эхолокация
	_sounds["sonar"] = _gen(0.65, func(t: float, _i: int) -> float:
		var env := sin(min(t / 0.01, 1.0) * PI * 0.5) * exp(-t * 5.2)
		var echo := exp(-max(t - 0.18, 0.0) * 7.0) * (1.0 if t > 0.18 else 0.0) * 0.45
		var s := sin(TAU * 1380.0 * t) * env + sin(TAU * 1380.0 * t) * echo
		return clamp(s * 0.65, -0.95, 0.95))

	# 9. Электроразряд
	_sounds["shock"] = _gen(0.42, func(t: float, _i: int) -> float:
		var buzz: float = signf(sin(TAU * (180.0 + sin(t * 95.0) * 90.0) * t))
		var crack := rng.randf_range(-1.0, 1.0)
		var env := exp(-t * 7.5)
		return clampf((buzz * 0.45 + crack * 0.65) * env, -1.0, 1.0) * 0.75)

	# 10. Чернила / маскировка
	_sounds["ink"] = _gen(0.35, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := sin(min(t / 0.05, 1.0) * PI * 0.5) * exp(-t * 8.0)
		var low := sin(TAU * (140.0 + t * 180.0) * t) * 0.35
		return clamp((n * 0.5 + low) * env, -1.0, 1.0) * 0.75)

	# 11. Рёв / устрашение / песнь кита
	_sounds["roar"] = _gen(0.85, func(t: float, _i: int) -> float:
		var f := 110.0 - t * 48.0 + sin(t * 18.0) * 14.0
		var env := sin(min(t / 0.08, 1.0) * PI * 0.5) * exp(-t * 2.6)
		var n := rng.randf_range(-1.0, 1.0) * 0.25
		var s := sin(TAU * f * t) * 0.6 + sin(TAU * f * 1.5 * t) * 0.3 + n
		return clamp(s * env * 0.95, -0.95, 0.95))

	# 12. Вдох воздуха на поверхности
	_sounds["breath"] = _gen(0.35, func(t: float, _i: int) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		var env := sin(clamp(t / 0.35, 0.0, 1.0) * PI)
		var tone := sin(TAU * (320.0 + t * 500.0) * t) * 0.25
		return clamp((n * 0.4 + tone) * env, -1.0, 1.0) * 0.6)

	# 13. UI клик
	_sounds["ui"] = _gen(0.06, func(t: float, _i: int) -> float:
		var env := exp(-t * 60.0)
		return sin(TAU * (680.0 + t * 1200.0) * t) * env * 0.55)

	# 14. Тревога / сердцебиение
	_sounds["warn"] = _gen(0.28, func(t: float, _i: int) -> float:
		var env := exp(-t * 14.0)
		return sin(TAU * 72.0 * t) * env * 0.7)

func _gen(dur: float, fn: Callable) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var arr := PackedFloat32Array()
	arr.resize(n)
	for i in n:
		arr[i] = fn.call(float(i) / RATE, i)
	return _make_wav(arr, false)
