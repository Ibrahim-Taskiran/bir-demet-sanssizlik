shader_type canvas_item;
// Ekran geçişi: ortadan açılan kalp biçimli delik. open = 0 kapalı, 1 tamamen açık.

uniform float open = 1.0;
uniform vec4 col : source_color = vec4(0.09, 0.05, 0.13, 1.0);
uniform vec4 edge : source_color = vec4(0.89, 0.27, 0.36, 1.0);

float heart(vec2 p) {
	p.x = abs(p.x);
	p.y += 0.5;
	if (p.y + p.x > 1.0) {
		return length(p - vec2(0.25, 0.75)) - 0.3535534;
	}
	vec2 a = p - vec2(0.0, 1.0);
	vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
	return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

void fragment() {
	vec2 p = (floor(UV * vec2(640.0, 360.0)) + 0.5) / vec2(640.0, 360.0) - 0.5;
	p *= vec2(1.777, -1.0);
	float s = max(open * 3.6, 0.0001);
	float d = heart(p / s) * s;
	float a = step(0.0, d);
	COLOR = vec4(mix(edge.rgb, col.rgb, step(0.028, d)), open >= 1.0 ? 0.0 : a);
}
