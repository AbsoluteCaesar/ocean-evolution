shader_type canvas_item;
// Анимация существ: волнообразное движение тела + взмахи плавников.
// UV.x = вес взмаха (плавники/ласты), UV.y = вес волны тела (0 = жёсткая часть).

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
}

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash_color.a);
}
