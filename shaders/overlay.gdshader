shader_type canvas_item;
// Хардкорный оверлей: кромешная тьма глубин, источники света (батискаф, дайверы, курильщики),
// муть, ледяная кромка холода, кровавая пульсация кровотечения, потемнение от нехватки кислорода.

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

void fragment() {
	vec2 off = (UV - 0.5) * screen_size / cam_zoom;
	vec2 w = cam_pos + off;
	float y = max(w.y, 0.0);
	float ice = texture(ice_tex, vec2(clamp((w.x - x0) / (x1 - x0), 0.0, 1.0), 0.5)).r * 2000.0;

	// --- Темнота глубин (быстрее и суровее для хардкора)
	float dark = smoothstep(180.0, 4400.0, y) * 0.98;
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
	vec3 dark_col = vec3(0.0, 0.005, 0.014);

	// --- Муть (болота, эстуарий)
	float fa = murk * smoothstep(murk_radius * 0.22, murk_radius * 1.45, dp) * step(0.0, w.y);
	fa = clamp(fa, 0.0, 0.88);

	float a = 1.0 - (1.0 - fa) * (1.0 - da);
	vec3 rgb = (murk_color.rgb * fa * (1.0 - da) + dark_col * da) / max(a, 0.0001);

	// --- Плёнка поверхности и пена волн
	float wave = sin(w.x * 0.008 + TIME * 1.35) * 4.5 + sin(w.x * 0.021 - TIME * 1.05) * 2.5;
	float px = 1.0 / max(cam_zoom, 0.12);
	float surf = (ice > 1.0) ? 0.0 : (1.0 - smoothstep(0.0, 2.8 * px, abs(w.y - wave)));
	float film = (ice > 1.0) ? 0.0 : (step(wave, w.y) * (1.0 - smoothstep(0.0, 16.0 * px + 6.0, w.y - wave)));
	vec3 sc = vec3(0.84, 0.93, 0.98);
	float sa = max(surf * 0.82, film * 0.20);
	rgb = mix(rgb, sc, sa / max(a + sa - a * sa, 0.0001));
	a = a + sa - a * sa;

	// --- Хардкорная виньетка + потемнение от удушья
	vec2 c = UV - 0.5;
	float rad = length(c * vec2(1.0, 0.85));
	float vig = smoothstep(0.32, 0.82, rad);
	float va = clamp(vig * (0.42 + suffocate_level * 0.55), 0.0, 0.92);
	rgb = mix(rgb, vec3(0.0, 0.012, 0.028), va / max(a + va - a * va, 0.0001));
	a = a + va - a * va;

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
