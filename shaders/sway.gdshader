shader_type canvas_item;
// Покачивание растений. UV.x = фаза (по позиции растения), UV.y = высота над основанием * гибкость.

uniform float strength = 1.0;

void vertex() {
	float h = UV.y;
	float ph = UV.x;
	float s = sin(TIME * 0.9 + ph + h * 0.006) * 0.05 + sin(TIME * 2.1 + ph * 1.7 + h * 0.02) * 0.012;
	VERTEX.x += s * pow(max(h, 0.0), 1.08) * strength;
	VERTEX.y += abs(s) * h * 0.04 * strength;
}

void fragment() {
	COLOR = COLOR;
}
