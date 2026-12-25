shader_type canvas_item;
// Хардкорный реалистичный оверлей: тьма глубин и ночи, динамические огни (батискаф, дайверы,
// курильщики, биолюминесценция), штормовые волны с пеной, муть, камуфляж, давление, холод, кровь и гипоксия.

uniform vec2 cam_pos = vec2(0.0);
uniform float cam_zoom = 1.0;
uniform vec2 screen_size = vec2(1280.0, 720.0);
uniform vec2 player_pos = vec2(0.0);
uniform float light_radius = 280.0;
uniform vec4 lights[32];
uniform int light_count = 0;
uniform vec4 murk_color : source_color = vec4(0.18, 0.21, 0.09, 1.0);
uniform float murk = 0.0;
uniform float murk_radius = 480.0;
uniform sampler2D ice_tex : repeat_disable, filter_linear;
uniform float x0 = -2400.0;
uniform float x1 = 122400.0;
uniform float damage_flash = 0.0;
uniform float bleed_level = 0.0;
uniform float cold_level = 0.0;
uniform float suffocate_level = 0.0;
uniform float camo_level = 0.0;
uniform float pressure_level = 0.0;

// Динамическая среда
uniform float daylight = 1.0;
uniform float storm_k = 0.0;
uniform float wind_strength = 0.2;
uniform float wave_amp = 5.2;
uniform float lightning_flash = 0.0;

void fragment() {
	vec2 off = (UV - 0.5) * screen_size / cam_zoom;
	vec2 w = cam_pos + off;
	float y = max(w.y, 0.0);
	float ice = texture(ice_tex, vec2(clamp((w.x - x0) / (x1 - x0), 0.0, 1.0), 0.5)).r * 2000.0;

	// --- Темнота глубин + естественное ночное затемнение мелководья
	float depth_dark = smoothstep(180.0, 4400.0, y) * 0.98;
	float night_dark = (1.0 - daylight) * 0.54 * (1.0 - smoothstep(1800.0, 4200.0, y));
	float storm_dark = storm_k * 0.16 * (1.0 - smoothstep(800.0, 2400.0, y));
	float dark = clamp(max(depth_dark, night_dark + storm_dark) - lightning_flash * 0.32 * exp(-y / 480.0), 0.0, 0.98);
	dark = max(dark, (ice > 1.0 && w.y > ice) ? 0.24 * (1.0 - smoothstep(ice, ice + 360.0, w.y)) : 0.0);

	float lit = 0.0;
	float dp = length(w - player_pos);
	lit = max(lit, 1.0 - smoothstep(light_radius * 0.22, light_radius, dp));
	for (int i = 0; i < 32; i++) {
		if (i >= light_count) break;
		float d = length(w - lights[i].xy);
		lit = max(lit, lights[i].w * (1.0 - smoothstep(lights[i].z * 0.08, lights[i].z, d)));
	}
	float da = dark * (1.0 - lit * 0.90) * step(0.0, w.y);
	vec3 dark_col = vec3(0.0, 0.006, 0.016);

	// --- Муть (болота, эстуарий)
	float fa = murk * smoothstep(murk_radius * 0.22, murk_radius * 1.45, dp) * step(0.0, w.y);
	fa = clamp(fa, 0.0, 0.88);

	float a = 1.0 - (1.0 - fa) * (1.0 - da);
	vec3 rgb = (murk_color.rgb * (0.28 + 0.72 * daylight) * fa * (1.0 - da) + dark_col * da) / max(a, 0.0001);

	// --- Реалистичная волна на поверхности, пенный гребень и блик преломления
	float wave = sin(w.x * 0.008 + TIME * (1.35 + wind_strength * 0.85)) * wave_amp
		+ sin(w.x * 0.021 - TIME * (1.05 + wind_strength * 0.65)) * (wave_amp * 0.48)
		+ sin(w.x * 0.047 + TIME * 2.1) * (wave_amp * 0.18 * storm_k);
	float px = 1.0 / max(cam_zoom, 0.12);
	float foam_w = (2.8 + storm_k * 4.5) * px;
	float surf = (ice > 1.0) ? 0.0 : (1.0 - smoothstep(0.0, foam_w, abs(w.y - wave)));
	float film = (ice > 1.0) ? 0.0 : (step(wave, w.y) * (1.0 - smoothstep(0.0, 18.0 * px + 7.0, w.y - wave)));
	float crest = smoothstep(wave_amp * 0.35, wave_amp * 1.1, -wave) * storm_k;
	vec3 sc = mix(vec3(0.42, 0.56, 0.70), vec3(0.88, 0.95, 0.99), daylight) + vec3(0.25) * lightning_flash;
	float sa = max(surf * (0.80 + crest * 0.18), film * (0.18 + storm_k * 0.12));
	rgb = mix(rgb, sc, sa / max(a + sa - a * sa, 0.0001));
	a = a + sa - a * sa;

	// --- Хардкорная виньетка + потемнение от удушья и давления
	vec2 c = UV - 0.5;
	float rad = length(c * vec2(1.0, 0.85));
	float vig = smoothstep(0.32, 0.82, rad);
	float va = clamp(vig * (0.40 + suffocate_level * 0.55 + pressure_level * 0.38), 0.0, 0.94);
	rgb = mix(rgb, vec3(0.0, 0.010, 0.026), va / max(a + va - a * va, 0.0001));
	a = a + va - a * va;

	// --- Тактический оттенок скрытности / засадного камуфляжа
	if (camo_level > 0.01) {
		float cm = camo_level * smoothstep(0.30, 0.78, rad) * 0.42;
		rgb = mix(rgb, vec3(0.10, 0.34, 0.28), cm / max(a + cm - a * cm, 0.0001));
		a = a + cm - a * cm;
	}

	// --- Иней по краям при переохлаждении
	if (cold_level > 0.01) {
		float fr = cold_level * smoothstep(0.28, 0.72, rad) * 0.65;
		rgb = mix(rgb, vec3(0.62, 0.86, 1.0), fr / max(a + fr - a * fr, 0.0001));
		a = a + fr - a * fr;
	}

	// --- Вспышка урона + пульсирующая кровь при кровотечении
	float pulse = 0.65 + 0.35 * sin(TIME * 6.5);
	float fl = max(damage_flash, bleed_level * 0.58 * pulse) * smoothstep(0.22, 0.72, rad);
	if (fl > 0.001) {
		rgb = mix(rgb, vec3(0.72, 0.02, 0.03), fl / max(a + fl - a * fl, 0.0001));
		a = a + fl - a * fl;
	}
	COLOR = vec4(rgb, a);
}
