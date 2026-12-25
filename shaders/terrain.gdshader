shader_type canvas_item;
// Реалистичное дно: многослойный песок/скалы, мокрая кромка прибоя и динамическая каустика от волн и солнца/луны.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float daylight = 1.0;
uniform float twilight = 0.0;
uniform float storm_k = 0.0;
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
	// Мелкие камешки и рябь песка на мелководье
	float peb = smoothstep(0.72, 0.78, n3);
	c = mix(c, c * 1.25, peb * 0.5);
	float ripple = sin(wpos.x * 0.14 + n2 * 4.5) * 0.5 + 0.5;
	c *= 1.0 - 0.08 * ripple * exp(-max(wpos.y, 0.0) / 360.0) * step(0.0, wpos.y);

	// Мокрая полоса прибоя у уреза воды на островах и пляжах
	float wet = exp(-abs(wpos.y) / 14.0);
	c *= (1.0 - wet * 0.18);

	// Освещение суши и дна в зависимости от времени суток
	float amb = mix(0.28, 1.0, daylight) * (1.0 - storm_k * 0.22);
	c *= mix(amb, 1.0, smoothstep(600.0, 2400.0, max(wpos.y, 0.0)) * 0.5);

	// Динамическая солнечная / лунная каустика на дне
	float depthf = exp(-max(wpos.y, 0.0) / 460.0) * step(0.0, wpos.y);
	float ca = caustic(mod(wpos * 0.011, 6.2831), TIME * 0.65);
	vec3 c_col = mix(vec3(0.32, 0.48, 0.72), vec3(0.54, 0.76, 0.86), daylight);
	c_col = mix(c_col, vec3(0.96, 0.64, 0.36), twilight * 0.62);
	float ca_str = mix(0.07, 0.24, daylight) * (1.0 - storm_k * 0.65);
	c += c_col * min(ca, 1.35) * depthf * ca_str;
	// Мягкий ролл-офф светлых участков, чтобы белый пляжный песок не пересвечивался
	c = c / (vec3(1.0) + max(c - vec3(0.72), vec3(0.0)) * 0.55);
	COLOR = vec4(c, COLOR.a);
}
