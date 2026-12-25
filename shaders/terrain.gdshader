shader_type canvas_item;
// Дно: текстура шума + каустика (блики света от волн) на мелководье.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float caustic(vec2 p, float t) {
	vec2 i = p;
	float c = 1.0;
	float inten = 0.005;
	for (int n = 0; n < 4; n++) {
		float tt = t * (1.0 - (3.5 / float(n + 1)));
		i = p + vec2(cos(tt - i.x) + sin(tt + i.y), sin(tt - i.y) + cos(tt + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + tt) / inten), p.y / (cos(i.y + tt) / inten)));
	}
	c /= 4.0;
	c = 1.17 - pow(c, 1.4);
	return clamp(pow(abs(c), 8.0), 0.0, 2.0);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float n1 = texture(noise_tex, wpos * 0.0025).r;
	float n2 = texture(noise_tex, wpos * 0.018).r;
	float n3 = texture(noise_tex, wpos * 0.07).r;
	c *= 0.78 + 0.35 * n1 + 0.22 * (n2 - 0.5) + 0.12 * (n3 - 0.5);
	// мелкие камешки
	float peb = smoothstep(0.72, 0.78, n3);
	c = mix(c, c * 1.25, peb * 0.5);
	float depthf = exp(-max(wpos.y, 0.0) / 420.0) * step(0.0, wpos.y);
	float ca = caustic(mod(wpos * 0.011, 6.2831) , TIME * 0.6);
	c += vec3(0.55, 0.75, 0.85) * ca * depthf * 0.28;
	COLOR = vec4(c, COLOR.a);
}
