shader_type canvas_item;
// Реалистичная анимация существ: волнообразное движение тела, взмахи плавников,
// солнечная каустика на спине у поверхности, биологический камуфляж и водное тонирование.

uniform float freq = 8.0;
uniform float amp = 3.0;
uniform float wave_k = 0.08;
uniform float head_x = 25.0;
uniform float tail_x = -50.0;
uniform float flap_amp = 5.0;
uniform float flap_freq = 5.0;
uniform int mode = 0;          // 0 - рыба/кит, 1 - медуза
uniform bool use_custom_time = false;
uniform float custom_time = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float caustic_amount = 0.0;
uniform float camo_blend = 0.0;
uniform vec4 camo_tint : source_color = vec4(0.36, 0.42, 0.34, 1.0);
varying vec2 wpos;
varying vec2 lpos;

void vertex() {
	float ph = MODEL_MATRIX[3].x * 0.013 + MODEL_MATRIX[3].y * 0.007;
	float t = use_custom_time ? custom_time : TIME;
	if (mode == 1) {
		float p = sin(t * freq + ph);
		float bell = 1.0 - clamp(VERTEX.y / 6.0, 0.0, 1.0);
		VERTEX.x *= 1.0 + 0.14 * p * bell;
		VERTEX.y -= 0.06 * p * bell * VERTEX.y;
		float tent = clamp(VERTEX.y / 70.0, 0.0, 1.0);
		VERTEX.x += sin(t * freq * 0.7 + ph + VERTEX.y * 0.09) * amp * tent;
	} else {
		float w = clamp((head_x - VERTEX.x) / (head_x - tail_x), 0.0, 1.0);
		VERTEX.y += sin(t * freq + ph - VERTEX.x * wave_k) * amp * w * w * UV.y;
		VERTEX.y += sin(t * flap_freq + ph) * flap_amp * UV.x;
	}
	lpos = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec3 col = COLOR.rgb;
	// Тонкие танцующие блики каустики на мелководье
	if (caustic_amount > 0.01 && wpos.y > 0.0 && wpos.y < 420.0) {
		float top_mask = smoothstep(8.0, -14.0, lpos.y);
		float c1 = sin(wpos.x * 0.085 + TIME * 2.6 + sin(wpos.y * 0.05));
		float c2 = sin(wpos.x * 0.13 - TIME * 1.9 + wpos.y * 0.07);
		float ca = pow(clamp((c1 * c2) * 0.5 + 0.5, 0.0, 1.0), 3.0);
		float df = exp(-wpos.y / 320.0);
		col += vec3(0.32, 0.52, 0.62) * ca * top_mask * df * caustic_amount;
	}
	// Биологический камуфляж (слияние с грунтом / рифом)
	if (camo_blend > 0.01) {
		float grain = sin(wpos.x * 0.25) * cos(wpos.y * 0.25) * 0.08;
		col = mix(col, camo_tint.rgb + vec3(grain), camo_blend * 0.68);
	}
	col = mix(col, flash_color.rgb, flash_color.a);
	COLOR = vec4(col, COLOR.a);
}
