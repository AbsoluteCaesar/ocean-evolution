shader_type canvas_item;
// Реалистичный атмосферный фон: драматичное небо, туман болот, северное сияние, глубина 15.5 км, реальное поглощение света.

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
	float wave = sin(w.x * 0.008 + TIME * 1.35) * 4.5 + sin(w.x * 0.021 - TIME * 1.05) * 2.5;
	vec3 col;
	if (w.y < wave) {
		// ----- Суровое реалистичное небо
		float h = clamp(-w.y / 2100.0, 0.0, 1.0);
		vec3 horizon = vec3(0.68, 0.78, 0.86);
		vec3 top = vec3(0.18, 0.34, 0.58);
		float swamp = smoothstep(15500.0, 18000.0, w.x) * (1.0 - smoothstep(28500.0, 31000.0, w.x));
		float reef = smoothstep(35500.0, 38500.0, w.x) * (1.0 - smoothstep(50500.0, 53500.0, w.x));
		float open_sea = smoothstep(63000.0, 68000.0, w.x) * (1.0 - smoothstep(95000.0, 99000.0, w.x));
		float arctic = smoothstep(96500.0, 101000.0, w.x);

		// Тропики чуть теплее и ярче, океан — штормовой стальной, болото — душный туман, Арктика — сумерки с сиянием
		horizon = mix(horizon, vec3(0.58, 0.62, 0.50), swamp);
		top = mix(top, vec3(0.28, 0.36, 0.32), swamp);
		horizon = mix(horizon, vec3(0.84, 0.90, 0.94), reef);
		top = mix(top, vec3(0.22, 0.48, 0.78), reef);
		horizon = mix(horizon, vec3(0.54, 0.62, 0.70), open_sea);
		top = mix(top, vec3(0.14, 0.24, 0.38), open_sea);
		horizon = mix(horizon, vec3(0.56, 0.66, 0.76), arctic);
		top = mix(top, vec3(0.08, 0.14, 0.26), arctic);

		col = mix(horizon, top, pow(h, 0.68));

		// Плотные реалистичные облака (параллакс)
		vec2 cp = vec2(cam_pos.x * 0.12 + off.x, w.y) * 0.0014 + vec2(TIME * 0.008, 0.0);
		float cl = fbm2(cp * vec2(1.0, 2.6));
		float cl_mask = smoothstep(0.46, 0.80, cl) * smoothstep(0.0, 0.22, h);
		vec3 cl_col = mix(vec3(0.86, 0.90, 0.94), vec3(0.45, 0.50, 0.56), open_sea * 0.65 + swamp * 0.4);
		col = mix(col, cl_col, cl_mask * 0.85);

		// Северное сияние в Ледяном океане
		if (arctic > 0.0) {
			float a = fbm1((cam_pos.x * 0.08 + off.x) * 0.0018 + TIME * 0.045);
			float band = exp(-pow((h - 0.50 - a * 0.24) * 6.5, 2.0));
			vec3 aur = mix(vec3(0.08, 0.88, 0.56), vec3(0.35, 0.45, 0.95), sin(a * 6.0) * 0.5 + 0.5);
			col += aur * band * arctic * 0.42 * smoothstep(0.22, 0.65, h);
		}
		// Далёкая горная гряда на горизонте
		float hill = (fbm1((cam_pos.x * 0.22 + off.x) * 0.0022) - 0.36) * 115.0;
		if (-w.y < hill) {
			vec3 hc = mix(vec3(0.24, 0.34, 0.32), vec3(0.68, 0.76, 0.84), arctic);
			hc = mix(hc, vec3(0.26, 0.32, 0.38), open_sea);
			col = mix(col, hc, 0.55 * (1.0 - open_sea * 0.7));
		}
	} else {
		// ----- Водная толща с физическим поглощением света
		float y = max(w.y, 0.0);
		vec3 sh = texture(shallow_tex, vec2(wx(w.x), 0.5)).rgb;
		vec3 dp = texture(deep_tex, vec2(wx(w.x), 0.5)).rgb;
		col = mix(sh, dp, smoothstep(0.0, 1400.0, y));
		// Реалистичное затухание спектра с глубиной (красный гаснет быстрее всех)
		col *= vec3(exp(-y / 1200.0) * 0.55 + 0.45, exp(-y / 2400.0) * 0.5 + 0.5, 1.0);
		col = mix(col, vec3(0.0, 0.007, 0.020), smoothstep(1600.0, 5600.0, y));

		float ice = ice_y(w.x);
		// Лучи солнца с поверхности
		float r = fbm1(w.x * 0.0024 + y * 0.0010 + TIME * 0.032);
		float ray = pow(smoothstep(0.46, 0.94, r), 2.2) * exp(-y / 540.0);
		ray *= (ice > 1.0) ? 0.20 : 1.0;
		col += vec3(0.65, 0.84, 0.94) * ray * 0.24;
		col += vec3(0.50, 0.78, 0.92) * exp(-y / 85.0) * 0.11 * ((ice > 1.0) ? 0.25 : 1.0);

		// Далёкие силуэты рельефа (2 слоя параллакса)
		float fy = floor_y(w.x);
		float bx1 = cam_pos.x * 0.45 + off.x * 1.4;
		float bx2 = cam_pos.x * 0.70 + off.x * 1.15;
		float top1 = fy - 300.0 - fbm1(bx1 * 0.003) * 460.0;
		float top2 = fy - 110.0 - fbm1(bx2 * 0.0045 + 17.0) * 260.0;
		vec3 gc = texture(ground_tex, vec2(wx(w.x), 0.5)).rgb;
		float fog = exp(-y / 2600.0);
		if (w.y > max(top1, 25.0)) {
			col = mix(col, mix(col, gc * 0.48 * fog + col * 0.42, 0.52), 0.48);
		}
		// Далёкий лес ламинарии (52k..64k)
		float kelp = smoothstep(51500.0, 53000.0, w.x) * (1.0 - smoothstep(63000.0, 64800.0, w.x));
		if (kelp > 0.0) {
			float kx = bx1 * 0.025 + sin(y * 0.005 + TIME * 0.45 + floor(bx1 * 0.025)) * 0.25;
			float stalk = smoothstep(0.86, 0.90, fract(kx)) * (1.0 - smoothstep(0.94, 0.98, fract(kx)));
			stalk *= step(hash(floor(kx)), 0.62);
			col = mix(col, col * 0.55 + vec3(0.02, 0.04, 0.0), stalk * kelp * 0.85);
		}
		if (w.y > max(top2, 25.0)) {
			col = mix(col, mix(col, gc * 0.54 * fog + col * 0.34, 0.58), 0.58);
		}
	}
	COLOR = vec4(col, 1.0);
}
