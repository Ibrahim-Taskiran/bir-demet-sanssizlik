shader_type canvas_item;
// Gökyüzü: saate göre degrade, güneş ve hale, güneşten ışık alan piksel bulutlar, gece yıldızlar ve ay.

uniform vec4 top : source_color = vec4(0.3, 0.6, 0.9, 1.0);
uniform vec4 mid : source_color = vec4(0.6, 0.8, 0.95, 1.0);
uniform vec4 bot : source_color = vec4(0.9, 0.95, 1.0, 1.0);
uniform vec4 sun_col : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform vec2 sun = vec2(900.0, 200.0);
uniform float night = 0.0;
uniform float cover = 0.5;
uniform float scroll = 0.0;
uniform float tt = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return s;
}

float cloud(vec2 p, float layer) {
	// yatay uzun, altı düz kümeler
	vec2 q = vec2(p.x * 0.0042 + layer * 31.0, p.y * 0.0125 + layer * 7.0);
	float d = fbm(q);
	float band = smoothstep(430.0, 180.0, p.y) * smoothstep(-60.0, 40.0, p.y);
	return (d - (0.62 - cover * 0.2)) * band;
}

void fragment() {
	// 640x360 sanal piksel ızgarası
	vec2 p = floor(UV * vec2(640.0, 360.0)) * 2.0 + 1.0;
	float y = p.y / 480.0;
	vec3 c = y < 0.55 ? mix(top.rgb, mid.rgb, y / 0.55) : mix(mid.rgb, bot.rgb, clamp((y - 0.55) / 0.45, 0.0, 1.0));

	// yıldızlar ve ay
	if (night > 0.01) {
		vec2 g = floor(p / 10.0);
		float h = hash(g);
		vec2 o = floor(vec2(hash(g + 3.1), hash(g + 7.7)) * 4.0) * 2.0 + 1.0;
		vec2 in_cell = mod(p, 10.0);
		if (h > 0.93 && all(lessThan(abs(in_cell - o), vec2(1.0)))) {
			float tw = 0.55 + 0.45 * sin(tt * (1.0 + h * 3.0) + h * 90.0);
			c += vec3(0.9, 0.95, 1.0) * tw * night * smoothstep(420.0, 120.0, p.y);
		}
		vec2 mp = p - vec2(250.0, 130.0);
		float moon = step(length(mp), 34.0) * step(30.0, length(mp - vec2(14.0, -8.0)));
		c = mix(c, vec3(1.0, 0.97, 0.86), moon * night);
		c += vec3(0.35, 0.4, 0.6) * night * 0.35 * smoothstep(170.0, 0.0, length(mp));
	}

	// güneş: geniş hale, dönen ışınlar, basamaklı disk
	vec2 sd = p - sun;
	float r = length(sd);
	float day = 1.0 - night;
	c += sun_col.rgb * day * (0.34 * exp(-r / 210.0) + 0.3 * exp(-r / 70.0));
	float ang = atan(sd.y, sd.x);
	float ray = smoothstep(0.55, 1.0, sin(ang * 11.0 + tt * 0.12) * 0.5 + 0.5) * smoothstep(0.3, 1.0, sin(ang * 5.0 - tt * 0.07) * 0.5 + 0.5);
	c += sun_col.rgb * ray * day * 0.13 * smoothstep(430.0, 60.0, r);
	c = mix(c, mix(sun_col.rgb, vec3(1.0), 0.55), step(r, 46.0) * day);
	c = mix(c, vec3(1.0, 0.99, 0.94), step(r, 37.0) * day);

	// bulutlar: iki katman, güneşe bakan kenar aydınlık, altı gölgeli
	vec2 to_sun = normalize(sun - p + vec2(0.01));
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 q = p + vec2(tt * (5.0 + fi * 6.0) + scroll * (0.05 + fi * 0.07), fi * 46.0);
		float d = cloud(q, fi);
		if (d > 0.0) {
			float lit = clamp((d - cloud(q + to_sun * 16.0, fi)) * 9.0 + 0.5, 0.0, 1.0);
			lit = floor(lit * 4.0 + 0.5) / 4.0;
			vec3 shade = mix(mid.rgb, top.rgb, 0.45) * mix(1.0, 0.8, night);
			vec3 bright = mix(mix(vec3(1.0), sun_col.rgb, 0.45), mid.rgb, 0.12) * mix(1.0, 0.45, night);
			vec3 cc = mix(shade, bright, lit);
			// ince kenar güneşi geçirir
			cc += sun_col.rgb * day * 0.35 * exp(-r / 160.0) * smoothstep(0.1, 0.0, d);
			c = mix(c, cc, step(0.012, d) * smoothstep(0.0, 0.05, d) * 0.92);
		}
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
