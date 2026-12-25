shader_type canvas_item;
// Лёд: лёгкое мерцание и прожилки.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float n1 = texture(noise_tex, wpos * vec2(0.004, 0.012)).r;
	float n2 = texture(noise_tex, wpos * 0.03 + vec2(TIME * 0.01, 0.0)).r;
	c *= 0.88 + 0.22 * n1;
	float crack = smoothstep(0.48, 0.5, n2) * (1.0 - smoothstep(0.5, 0.52, n2));
	c = mix(c, vec3(0.75, 0.9, 1.0), crack * 0.5);
	float glint = pow(max(0.0, sin(wpos.x * 0.05 + TIME * 1.3 + n1 * 12.0)), 30.0) * step(wpos.y, 0.0);
	c += vec3(glint) * 0.4;
	COLOR = vec4(c, COLOR.a);
}
