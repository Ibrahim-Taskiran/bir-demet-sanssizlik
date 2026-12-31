shader_type canvas_item;
// Ana menü görselini canlandırır: su dalgalanır ve parlar, bulutlar süzülür, güneş ışınları döner, lamba titrer.

uniform float tt = 0.0;
uniform vec2 look = vec2(0.0);
uniform float motion = 1.0;

const vec2 PX = vec2(640.0, 360.0);
const vec2 SUN = vec2(0.503, 0.465);
const vec2 LAMP = vec2(0.901, 0.485);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 g = floor(UV * PX);
	vec2 uv = (g + 0.5) / PX;
	// hafif büyütme + imleç yönünde kayma
	uv = (uv - 0.5) * 0.975 + 0.5 + look * 0.006;

	// çift, lamba ve saksılar suyla birlikte dalgalanmasın
	float couple = smoothstep(0.584, 0.592, uv.x) * smoothstep(0.716, 0.708, uv.x);
	float post = smoothstep(0.882, 0.888, uv.x) * smoothstep(0.924, 0.918, uv.x);
	float water = step(0.53, uv.y) * step(uv.y, 0.648) * (1.0 - couple) * (1.0 - post);
	float dep = (uv.y - 0.53) / 0.19;
	vec2 o = vec2(0.0);
	o.x += water * sin(uv.y * 210.0 - tt * 1.7) * (0.0008 + 0.0026 * dep);
	// bulutlar: minarelerin üstünde kalan gökyüzü ağır ağır gider gelir
	o.x += smoothstep(0.24, 0.12, uv.y) * sin(tt * 0.07 + uv.y * 9.0) * 0.012;
	o = floor(o * motion * PX * 2.0 + 0.5) / (PX * 2.0);
	vec3 c = texture(TEXTURE, uv + o).rgb;

	// su parıltısı: güneşin altındaki yolda daha sık
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float path = exp(-abs(uv.x - SUN.x) * 7.0);
	float tw = hash(floor(vec2(g.x / 3.0, g.y)) + floor(tt * 2.5));
	c += water * step(0.955 - path * 0.08, tw) * vec3(1.0, 0.72, 0.4) * (0.18 + 0.5 * path) * smoothstep(0.12, 0.4, l);

	// güneş ışınları ve nefes alan hale
	vec2 d = (uv - SUN) * vec2(1.777, 1.0);
	float a = atan(d.y, d.x);
	float r = length(d);
	float ray = smoothstep(0.2, 1.0, sin(a * 14.0 + tt * 0.16) * 0.6 + sin(a * 9.0 - tt * 0.11) * 0.4);
	float sky = step(uv.y, 0.53);
	c += sky * vec3(1.0, 0.55, 0.25) * ray * 0.2 * smoothstep(0.75, 0.08, r) * smoothstep(0.03, 0.12, r);
	c += vec3(1.0, 0.6, 0.3) * exp(-r * 7.0) * (0.12 + 0.05 * sin(tt * 0.9));

	// lamba: hafif titreyen sıcak ışık
	float fl = 0.8 + 0.12 * sin(tt * 7.0) * sin(tt * 3.1) + 0.08 * sin(tt * 1.3);
	c += vec3(1.0, 0.66, 0.28) * exp(-length((uv - LAMP) * vec2(1.777, 1.0)) * 6.5) * 0.42 * fl;
	COLOR = vec4(c, 1.0);
}
