class_name EnvironmentSim
extends RefCounted
## Реалистичная симуляция среды: цикл дня и ночи, положение солнца и луны,
## динамическая погода (ясно, облачно, дождь, шторм с молниями, арктический снегопад) и волнение моря.

enum Weather {CLEAR, OVERCAST, RAIN, STORM}

const WEATHER_NAMES := ["Ясно", "Облачно", "Дождь", "Шторм"]

var time_of_day: float = 10.5 # 0..24 часа (старт — яркое утро ~10:30)
var day_speed: float = 24.0 / 420.0 # Полные сутки за 7 минут реального времени
var weather: int = Weather.CLEAR
var target_weather: int = Weather.CLEAR
var weather_timer: float = 95.0
var weather_blend: float = 0.0

var daylight: float = 1.0          # 0.08 (полночь) .. 1.0 (полдень)
var twilight: float = 0.0          # 0..1 рассвет / закат (тёплое оранжевое небо)
var sun_dir_x: float = -0.3        # -1..1 направление солнца для наклона подводных лучей
var sun_elev: float = 0.8          # -1..1 высота солнца над горизонтом
var storm_k: float = 0.0           # 0..1 интенсивность шторма / облачности
var rain_k: float = 0.0            # 0..1 интенсивность осадков (дождь / снег в Арктике)
var wind_strength: float = 0.2     # 0..1 сила ветра
var wave_amp: float = 5.5          # амплитуда волн на поверхности (px)
var lightning_flash: float = 0.0   # 0..1 вспышка штормовой молнии
var lightning_x: float = 0.0
var _lightning_cd: float = 8.0
var _thunder_delay: float = -1.0
var _rng := RandomNumberGenerator.new()

signal lightning_struck(world_x: float)
signal thunder_rumbled(intensity: float)

func _init() -> void:
	_rng.seed = 202612
	_recompute_sky()

func set_preset(hour: float, w: int) -> void:
	time_of_day = fposmod(hour, 24.0)
	weather = clampi(w, 0, Weather.STORM)
	target_weather = weather
	weather_blend = 1.0
	_apply_weather_targets(1.0)
	_recompute_sky()

func cycle_preset() -> String:
	# Быстрая смена атмосферы для тестирования / песочницы [T]
	if time_of_day >= 7.0 and time_of_day < 16.5 and weather == Weather.CLEAR:
		set_preset(17.65, Weather.CLEAR)
		return "Закат • Ясно"
	elif time_of_day >= 16.5 and time_of_day < 20.5:
		set_preset(23.5, Weather.CLEAR)
		return "Полночь • Звёзды и сияние"
	elif weather != Weather.STORM:
		set_preset(21.5, Weather.STORM)
		return "Ночной шторм с молниями"
	else:
		set_preset(10.5, Weather.CLEAR)
		return "Утро • Ясно"

func tick(dt: float, focus_x: float) -> void:
	time_of_day = fposmod(time_of_day + day_speed * dt, 24.0)
	_recompute_sky()

	weather_timer -= dt
	if weather_timer <= 0.0:
		weather_timer = _rng.randf_range(65.0, 140.0)
		var b := Biomes.biome_at(focus_x)
		var r := _rng.randf()
		if b == Biomes.OPEN or b == Biomes.TRENCH:
			if r < 0.34: target_weather = Weather.CLEAR
			elif r < 0.62: target_weather = Weather.OVERCAST
			elif r < 0.84: target_weather = Weather.RAIN
			else: target_weather = Weather.STORM
		elif b == Biomes.ARCTIC:
			if r < 0.38: target_weather = Weather.CLEAR
			elif r < 0.68: target_weather = Weather.OVERCAST
			else: target_weather = Weather.RAIN # В Арктике RAIN отображается как снегопад/метель
		else:
			if r < 0.52: target_weather = Weather.CLEAR
			elif r < 0.78: target_weather = Weather.OVERCAST
			elif r < 0.92: target_weather = Weather.RAIN
			else: target_weather = Weather.STORM
		weather = target_weather

	_apply_weather_targets(minf(1.0, dt * 0.25))

	# Молнии и гром в шторм
	lightning_flash = maxf(0.0, lightning_flash - dt * 3.8)
	if storm_k > 0.68:
		_lightning_cd -= dt
		if _lightning_cd <= 0.0:
			_lightning_cd = _rng.randf_range(5.5, 14.0)
			lightning_flash = _rng.randf_range(0.75, 1.0)
			lightning_x = focus_x + _rng.randf_range(-950.0, 950.0)
			_thunder_delay = _rng.randf_range(0.45, 1.55)
			lightning_struck.emit(lightning_x)
	if _thunder_delay >= 0.0:
		_thunder_delay -= dt
		if _thunder_delay < 0.0:
			thunder_rumbled.emit(clampf(storm_k, 0.5, 1.0))

func _recompute_sky() -> void:
	# 6:00 восход, 12:00 полдень, 18:00 закат, 0:00 полночь
	var phase := (time_of_day - 6.0) / 24.0 * TAU
	sun_elev = sin(phase)
	sun_dir_x = -cos(phase)
	daylight = clampf(smoothstep(-0.22, 0.34, sun_elev), 0.09, 1.0)
	var tw := 1.0 - clampf(absf(sun_elev - 0.05) / 0.36, 0.0, 1.0)
	twilight = pow(tw, 1.35)

func _apply_weather_targets(k: float) -> void:
	var t_storm := 0.0
	var t_rain := 0.0
	var t_wind := 0.18
	var t_wave := 5.2
	match target_weather:
		Weather.CLEAR:
			t_storm = 0.0; t_rain = 0.0; t_wind = 0.16; t_wave = 5.0
		Weather.OVERCAST:
			t_storm = 0.38; t_rain = 0.0; t_wind = 0.40; t_wave = 8.0
		Weather.RAIN:
			t_storm = 0.62; t_rain = 0.72; t_wind = 0.65; t_wave = 11.5
		Weather.STORM:
			t_storm = 0.96; t_rain = 1.0; t_wind = 1.0; t_wave = 17.5
	storm_k = lerpf(storm_k, t_storm, k)
	rain_k = lerpf(rain_k, t_rain, k)
	wind_strength = lerpf(wind_strength, t_wind, k)
	wave_amp = lerpf(wave_amp, t_wave, k)

func is_night() -> bool:
	return daylight < 0.38

func wave_height_at(x: float, time_s: float) -> float:
	var w1 := sin(x * 0.008 + time_s * (1.35 + wind_strength * 0.85)) * wave_amp
	var w2 := sin(x * 0.021 - time_s * (1.05 + wind_strength * 0.65)) * (wave_amp * 0.48)
	var w3 := sin(x * 0.047 + time_s * 2.1) * (wave_amp * 0.18 * storm_k)
	return w1 + w2 + w3

func time_label() -> String:
	var hh := int(floor(time_of_day)) % 24
	var mm := int(floor((time_of_day - floor(time_of_day)) * 60.0))
	return "%02d:%02d" % [hh, mm]

func weather_label(x: float) -> String:
	if Biomes.is_arctic_cold(x):
		if rain_k > 0.35:
			return "Метель" if storm_k > 0.75 else "Снегопад"
	return WEATHER_NAMES[weather]

func period_label() -> String:
	if time_of_day >= 5.0 and time_of_day < 7.5:
		return "Рассвет"
	if time_of_day >= 7.5 and time_of_day < 17.0:
		return "День"
	if time_of_day >= 17.0 and time_of_day < 20.0:
		return "Закат"
	return "Ночь"
