shader_type canvas_item;
// Ультра-реалистичный фон: динамический цикл дня/ночи, солнце, луна, звёзды, северное сияние,
// штормовые тучи и молнии, физическое затухание спектра в толще воды, наклонные лучи и 3 слоя параллакса.

uniform vec2 cam_pos = vec2(0.0);
uniform float cam_zoom = 1.0;
uniform vec2 screen_size = vec2(1280.0, 720.0);
uniform sampler2D shallow_tex : repeat_disable, filter_linear;
uniform sampler2D deep_tex : repeat_disable, filter_linear;
uniform sampler2D ground_tex : repeat_disable, filter_linear;
uniform sampler2D floor_tex : repeat_disable, filter_linear;
uniform sampler2D ice_tex : repeat_disable, filter_linear;
uniform float x0 = -2400.0;
uniform float x1 = 122400.0;

// Динамическая среда (EnvironmentSim)
uniform float daylight = 1.0;
uniform float twilight = 0.0;
uniform float sun_dir_x = -0.3;
uniform float sun_elev = 0.8;
uniform float storm_k = 0.0;
uniform float wind_strength = 0.2;
uniform float wave_amp = 5.2;
uniform float lightning_flash = 0.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }
float noise1(float x) {
	float i = floor(x); float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}
float fbm1(float x) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise1(x); x *= 2.03; a *= 0.5; }
	return v;
}
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm2(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise2(p); p *= 2.02; a *= 0.5; }
	return v;
}

float wx(float x) { return clamp((x - x0) / (x1 - x0), 0.0, 1.0); }
float floor_y(float x) { return texture(floor_tex, vec2(wx(x), 0.5)).r * 20000.0; }
float ice_y(float x) { return texture(ice_tex, vec2(wx(x), 0.5)).r * 2000.0; }

void fragment() {
	vec2 off = (UV - 0.5) * screen_size / cam_zoom;
	vec2 w = cam_pos + off;
	float wave = sin(w.x * 0.008 + TIME * (1.35 + wind_strength * 0.85)) * wave_amp
		+ sin(w.x * 0.021 - TIME * (1.05 + wind_strength * 0.65)) * (wave_amp * 0.48)
		+ sin(w.x * 0.047 + TIME * 2.1) * (wave_amp * 0.18 * storm_k);
	vec3 col;
	float night_k = 1.0 - daylight;

	if (w.y < wave) {
		// ----- Динамическое небо (рассвет / день / закат / звёздная ночь / шторм)
		float h = clamp(-w.y / 2050.0, 0.0, 1.0);
		vec3 horizon = vec3(0.70, 0.80, 0.88);
		vec3 top = vec3(0.16, 0.34, 0.60);
		float swamp = smoothstep(15500.0, 18000.0, w.x) * (1.0 - smoothstep(28500.0, 31000.0, w.x));
		float reef = smoothstep(35500.0, 38500.0, w.x) * (1.0 - smoothstep(50500.0, 53500.0, w.x));
		float open_sea = smoothstep(63000.0, 68000.0, w.x) * (1.0 - smoothstep(95000.0, 99000.0, w.x));
		float arctic = smoothstep(96500.0, 101000.0, w.x);

		horizon = mix(horizon, vec3(0.58, 0.63, 0.50), swamp);
		top = mix(top, vec3(0.28, 0.36, 0.32), swamp);
		horizon = mix(horizon, vec3(0.84, 0.91, 0.96), reef);
		top = mix(top, vec3(0.20, 0.48, 0.80), reef);
		horizon = mix(horizon, vec3(0.54, 0.63, 0.72), open_sea);
		top = mix(top, vec3(0.14, 0.25, 0.40), open_sea);
		horizon = mix(horizon, vec3(0.56, 0.66, 0.78), arctic);
		top = mix(top, vec3(0.08, 0.14, 0.28), arctic);

		// Закат / рассвет (насыщенный золотой и коралловый горизонт)
		vec3 tw_hor = vec3(1.0, 0.48, 0.18);
		vec3 tw_top = vec3(0.24, 0.16, 0.38);
		horizon = mix(horizon, tw_hor, twilight * 0.90 * (1.0 - storm_k * 0.52));
		top = mix(top, tw_top, twilight * 0.72);

		// Ночное небо (закат сохраняет тёплое свечение даже при низком солнце)
		float sky_lit = max(daylight, twilight * 0.72);
		horizon = mix(vec3(0.03, 0.06, 0.13), horizon, sky_lit);
		top = mix(vec3(0.01, 0.02, 0.06), top, sky_lit);

		// Штормовое затягивание неба
		horizon = mix(horizon, vec3(0.20, 0.24, 0.28) * (0.28 + 0.72 * daylight), storm_k * 0.72);
		top = mix(top, vec3(0.08, 0.10, 0.14) * (0.22 + 0.78 * daylight), storm_k * 0.78);

		col = mix(horizon, top, pow(h, 0.58));

		// Мерцающие звёзды ночью
		if (night_k > 0.25 && storm_k < 0.75) {
			vec2 scell = floor(vec2(UV.x * 190.0 + cam_pos.x * 0.0004, UV.y * 110.0));
			float st = hash2(scell);
			if (st > 0.989) {
				float twk = 0.55 + 0.45 * sin(TIME * (2.5 + st * 9.0) + st * 40.0);
				col += vec3(0.85, 0.92, 1.0) * twk * smoothstep(0.25, 0.75, night_k) * (1.0 - storm_k) * smoothstep(0.02, 0.22, h);
			}
		}

		// Солнце и Луна на небе (видны даже у самой поверхности моря)
		float sh_uv = clamp(-w.y / 950.0, 0.0, 1.0);
		vec2 sky_uv = vec2(UV.x, sh_uv);
		if (sun_elev > -0.14) {
			vec2 sun_p = vec2(0.5 + sun_dir_x * 0.32, clamp(sun_elev * 0.75 + 0.12, 0.05, 0.85));
			float sd = length((sky_uv - sun_p) * vec2(1.75, 1.0));
			float disk = smoothstep(0.062, 0.036, sd);
			float halo = exp(-sd * 4.8) * 0.68;
			vec3 s_col = mix(vec3(1.0, 0.96, 0.86), vec3(1.0, 0.52, 0.18), twilight);
			col += s_col * (disk * 1.25 + halo) * (1.0 - storm_k * 0.82) * smoothstep(-0.14, 0.05, sun_elev);
		}
		if (night_k > 0.35) {
			vec2 moon_p = vec2(0.5 - sun_dir_x * 0.30, clamp(-sun_elev * 0.48 + 0.22, 0.15, 0.78));
			float md = length((sky_uv - moon_p) * vec2(1.75, 1.0));
			float mdisk = smoothstep(0.042, 0.026, md);
			float mhalo = exp(-md * 7.5) * 0.42;
			col += vec3(0.82, 0.90, 1.0) * (mdisk * 0.98 + mhalo) * smoothstep(0.35, 0.75, night_k) * (1.0 - storm_k * 0.75);
		}

		// Северное сияние в Ледяном океане (танцующие изумрудно-фиолетовые завесы!)
		if (arctic > 0.0) {
			float ax = (cam_pos.x * 0.08 + off.x) * 0.0022;
			float a = fbm1(ax + TIME * 0.065);
			float a2 = fbm1(ax * 1.85 - TIME * 0.042 + 4.2);
			float rib = sin(ax * 5.2 + a * 4.5 + TIME * 0.35) * 0.5 + 0.5;
			float band = exp(-pow((sh_uv - 0.26 - a * 0.24) * 4.6, 2.0));
			float band2 = exp(-pow((sh_uv - 0.46 - a2 * 0.22) * 5.2, 2.0)) * 0.65;
			vec3 aur = mix(vec3(0.08, 0.98, 0.62), vec3(0.48, 0.34, 1.0), smoothstep(0.22, 0.62, sh_uv));
			col += aur * (band + band2) * (0.45 + 0.55 * rib) * arctic * (0.38 + 0.92 * night_k) * (1.0 - storm_k * 0.45) * smoothstep(0.03, 0.20, sh_uv);
		}

		// Объёмные облака / штормовой фронт (параллакс)
		vec2 cp = vec2(cam_pos.x * 0.12 + off.x, w.y) * 0.0014 + vec2(TIME * (0.008 + wind_strength * 0.035), 0.0);
		float cl = fbm2(cp * vec2(1.0, 2.5));
		float cl_thresh = mix(0.47, 0.26, storm_k);
		float cl_mask = smoothstep(cl_thresh, cl_thresh + 0.32, cl) * smoothstep(0.0, 0.20, h);
		vec3 cl_day = mix(vec3(0.90, 0.93, 0.96), vec3(0.40, 0.45, 0.52), open_sea * 0.55 + swamp * 0.35 + storm_k * 0.65);
		cl_day = mix(cl_day, vec3(0.96, 0.60, 0.38), twilight * 0.65 * (1.0 - storm_k * 0.6));
		vec3 cl_col = mix(vec3(0.07, 0.10, 0.16), cl_day, daylight);
		col = mix(col, cl_col, cl_mask * (0.82 + storm_k * 0.16));

		// Вспышка молнии в тучах
		col += vec3(0.75, 0.86, 1.0) * lightning_flash * (0.35 + cl_mask * 0.55);

		// Далёкая горная гряда на горизонте
		float hill = (fbm1((cam_pos.x * 0.22 + off.x) * 0.0022) - 0.36) * 115.0;
		if (-w.y < hill) {
			vec3 hc = mix(vec3(0.24, 0.34, 0.32), vec3(0.68, 0.76, 0.84), arctic);
			hc = mix(hc, vec3(0.26, 0.32, 0.38), open_sea);
			hc *= (0.20 + 0.80 * daylight);
			col = mix(col, hc, 0.58 * (1.0 - open_sea * 0.7));
		}
	} else {
		// ----- Водная толща с физическим поглощением спектра и циклом дня/ночи
		float y = max(w.y - wave, 0.0);
		vec3 sh = texture(shallow_tex, vec2(wx(w.x), 0.5)).rgb;
		vec3 dp = texture(deep_tex, vec2(wx(w.x), 0.5)).rgb;

		// Ночной и штормовой свет воды
		float surf_light = mix(0.22, 1.0, daylight) * (1.0 - storm_k * 0.26) + lightning_flash * 0.35;
		sh *= surf_light;
		dp *= mix(0.45, 1.0, daylight);
		sh = mix(sh, sh * vec3(1.18, 0.88, 0.72), twilight * 0.42);

		col = mix(sh, dp, smoothstep(0.0, 1380.0, y));
		// Физическое ослабление по Беру-Ламберту (красный гаснет первым, синий проникает глубже)
		col *= vec3(exp(-y / 950.0) * 0.62 + 0.38, exp(-y / 2150.0) * 0.55 + 0.45, 1.0);
		col = mix(col, vec3(0.0, 0.006, 0.018), smoothstep(1550.0, 5400.0, y));

		float ice = ice_y(w.x);
		float ice_block = (ice > 1.0) ? 0.18 : 1.0;

		// Объёмные наклонные лучи солнца / луны с поверхности
		float slant = sun_dir_x * 0.0014;
		float r1 = fbm1(w.x * 0.0024 + y * (0.0010 + slant) + TIME * (0.032 + wind_strength * 0.02));
		float r2 = fbm1(w.x * 0.0052 + y * (0.0018 + slant * 1.2) - TIME * 0.025);
		float ray = pow(smoothstep(0.44, 0.92, r1 * 0.65 + r2 * 0.35), 2.1) * exp(-y / 560.0) * ice_block;
		vec3 ray_col = mix(vec3(0.42, 0.58, 0.82), vec3(0.68, 0.88, 0.96), daylight);
		ray_col = mix(ray_col, vec3(1.0, 0.72, 0.44), twilight * 0.65);
		float ray_str = mix(0.08, 0.28, daylight) * (1.0 - storm_k * 0.68);
		col += ray_col * ray * ray_str;

		// Мягкое подповерхностное рассеивание и рябь преломления
		float refr = fbm2(vec2(w.x * 0.012 + TIME * 0.45, y * 0.018 - TIME * 0.25));
		col += ray_col * exp(-y / 92.0) * (0.09 + 0.07 * refr) * ice_block * surf_light;

		// Далёкие силуэты рельефа (3 слоя параллакса)
		float fy = floor_y(w.x);
		float bx0 = cam_pos.x * 0.28 + off.x * 1.65;
		float bx1 = cam_pos.x * 0.48 + off.x * 1.38;
		float bx2 = cam_pos.x * 0.72 + off.x * 1.14;
		float top0 = fy - 480.0 - fbm1(bx0 * 0.0022 + 5.0) * 520.0;
		float top1 = fy - 290.0 - fbm1(bx1 * 0.0031) * 440.0;
		float top2 = fy - 110.0 - fbm1(bx2 * 0.0046 + 17.0) * 250.0;
		vec3 gc = texture(ground_tex, vec2(wx(w.x), 0.5)).rgb * surf_light;
		float fog = exp(-y / 2500.0);
		if (w.y > max(top0, 35.0)) {
			col = mix(col, mix(col, gc * 0.36 * fog + col * 0.54, 0.42), 0.34);
		}
		if (w.y > max(top1, 25.0)) {
			col = mix(col, mix(col, gc * 0.48 * fog + col * 0.42, 0.52), 0.48);
		}
		// Далёкий лес ламинарии (52k..64k)
		float kelp = smoothstep(51500.0, 53000.0, w.x) * (1.0 - smoothstep(63000.0, 64800.0, w.x));
		if (kelp > 0.0) {
			float kx = bx1 * 0.025 + sin(y * 0.005 + TIME * 0.45 + floor(bx1 * 0.025)) * 0.25;
			float stalk = smoothstep(0.86, 0.90, fract(kx)) * (1.0 - smoothstep(0.94, 0.98, fract(kx)));
			stalk *= step(hash(floor(kx)), 0.62);
			col = mix(col, col * 0.52 + vec3(0.02, 0.04, 0.0) * surf_light, stalk * kelp * 0.85);
		}
		if (w.y > max(top2, 25.0)) {
			col = mix(col, mix(col, gc * 0.54 * fog + col * 0.34, 0.58), 0.58);
		}
	}
	COLOR = vec4(col, 1.0);
}
