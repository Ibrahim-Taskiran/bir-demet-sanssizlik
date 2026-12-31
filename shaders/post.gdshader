shader_type canvas_item;
// Ekran sonrası: piksel ızgarası, parlak zemin yansıması, ışık tamponu, parlama, güneş huzmeleri,
// saate göre renk tonu, doygunluk, kenar kararması, ölümde renk kayması.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D light_tex : filter_linear, hint_default_black;
uniform float sat = 1.0;
uniform float vignette = 0.28;
uniform float aberration = 0.0;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float bloom = 0.55;
uniform float contrast = 1.05;
uniform float vibrance = 1.08;
// sanal çözünürlük: dünya bu kadar büyük piksellerle çizilir (0 = kapalı)
uniform vec2 pix_res = vec2(640.0, 360.0);
uniform float posterize = 32.0;
// düz geçişlerde halka (bantlama) oluşmasın diye posterize öncesi sıralı titreşim; 0 = kapalı
uniform float dither = 1.0;
// bu parlaklığın üstü parlar
uniform float bloom_threshold = 0.82;

// ortam ışığı (sahne CanvasModulate ile zaten bununla çarpılmış gelir)
uniform vec4 ambient : source_color = vec4(1.0);
uniform vec4 shadow_tint : source_color = vec4(0.04, 0.09, 0.19, 1.0);
uniform vec4 sun_col : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform vec2 sun_uv = vec2(0.7, 0.2);
uniform float ray = 0.0;
// ışığın havada görünen payı (lamba halesi, huzme); karanlık mekânda yüksek
uniform float haze = 0.06;

// zemin yansıması: ground_uv = zemin çizgisinin ekrandaki y'si, gloss = güç, puddle = 1 ise birikinti halinde
uniform float ground_uv = 0.8333;
uniform float gloss = 0.0;
uniform float puddle = 0.0;
uniform float cam_x = 0.0;
// (sol, sağ, yansıma gücü) ekran uv; çukurların içi
uniform vec3 pits[6];
uniform int pit_n = 0;

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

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

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// parlak uç yumuşak sıkışır: ışıklı beyaz duvar patlamaz, renk ve desen kalır
vec3 knee(vec3 c) {
	return mix(c, 1.0 - 0.28 * exp(-(c - 0.72) / 0.28), step(0.72, c));
}

vec3 lit(vec2 uv) {
	// mip seviyesi sabit: hücre sınırlarında türev sıçrar, otomatik mip piksel kenarlarına ızgara çizer
	vec3 l = textureLod(light_tex, uv, 0.0).rgb;
	vec3 s = textureLod(screen_tex, uv, 0.0).rgb;
	return knee(s * (1.0 + l * 0.85 / max(ambient.rgb, vec3(0.35))) + l * haze * (1.0 - s * 0.7));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 ss = vec2(textureSize(screen_tex, 0));
	vec2 grid = pix_res.x > 0.0 ? floor(uv * pix_res) : floor(FRAGCOORD.xy);
	if (pix_res.x > 0.0) {
		// her sanal pikselin ortasındaki ekran pikselini al: keskin, bulanıksız
		vec2 cell = (grid + 0.5) / pix_res;
		uv = (floor(cell * ss) + 0.5) / ss;
	}
	vec2 d = uv - 0.5;
	vec3 c = lit(uv);
	if (aberration > 0.0) {
		vec2 o = d * aberration * 0.012;
		c.r = lit(uv + o).r;
		c.b = lit(uv - o).b;
	}

	// parlak zemin / su birikintisi / çukurdaki su: üstteki dünya ters düşer
	float depth = uv.y - ground_uv;
	if (depth > 0.0 && ground_uv > 0.2) {
		float wx = uv.x * 1280.0 + cam_x;
		float k = gloss;
		if (puddle > 0.0) {
			float n = noise(vec2(wx * 0.0085, depth * 34.0)) * 0.7 + noise(vec2(wx * 0.03, depth * 70.0)) * 0.3;
			k *= mix(0.1, 1.0, smoothstep(0.5, 0.62, n));
		}
		for (int i = 0; i < pit_n; i++) {
			if (uv.x > pits[i].x && uv.x < pits[i].y) {
				k = depth > 0.012 ? pits[i].z : 0.0;
			}
		}
		if (k > 0.0) {
			float rip = sin(depth * 260.0 - TIME * 2.4 + wx * 0.02) * 0.0016 * (0.4 + depth * 14.0);
			vec2 r = vec2(uv.x + rip, ground_uv - depth * 1.06 - 0.003);
			vec3 m = lit((floor(r * ss) + 0.5) / ss) * 0.92;
			c = mix(c, m, k * smoothstep(0.17, 0.0, depth));
			// dalga sırtında ince parlama
			c += sun_col.rgb * step(0.985, sin(depth * 420.0 + wx * 0.045 - TIME * 1.3)) * k * 0.16 * (puddle + 0.15);
		}
	}

	// parlama: parlak bölgelerin üç kademede bulanık kopyası
	if (bloom > 0.0) {
		vec3 b = vec3(0.0);
		for (int i = 0; i < 6; i++) {
			float a = float(i) * 1.047198 + 0.4;
			vec2 o = vec2(cos(a), sin(a) * 1.777) * 0.0085;
			b += max(textureLod(screen_tex, uv + o, 2.5).rgb - bloom_threshold, 0.0);
			b += max(textureLod(screen_tex, uv + o * 3.0, 4.0).rgb - bloom_threshold, 0.0) * 0.8;
		}
		c += b / 6.0 * bloom * 1.6;
	}

	// güneş huzmeleri: parlak gökyüzünden pikselin üstüne doğru toplanan ışık
	if (ray > 0.0) {
		vec2 st = (sun_uv - uv) / 14.0;
		vec2 q = uv + st * (bayer4(grid) * 0.9);
		float acc = 0.0;
		float w = 1.0;
		for (int i = 0; i < 13; i++) {
			q += st;
			acc += smoothstep(0.7, 0.98, luma(textureLod(screen_tex, q, 3.0).rgb)) * w * step(q.y, ground_uv);
			w *= 0.94;
		}
		float reach = smoothstep(1.05, 0.05, length((sun_uv - uv) * vec2(1.0, 0.7)));
		c += sun_col.rgb * acc / 9.0 * ray * reach * 0.42;
	}

	// saatin tonu: gölgeler soğuk/mor, ışıklar güneş rengi
	float g = luma(c);
	c += shadow_tint.rgb * smoothstep(0.55, 0.0, g) * 0.32;
	c = mix(c, c * mix(vec3(1.0), sun_col.rgb * 1.12, 0.35), smoothstep(0.45, 1.0, g) * 0.6);

	g = luma(c);
	// canlılık: az doygun renkleri daha çok doyur
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	c = mix(vec3(g), c, sat * mix(vibrance, 1.0, clamp(mx - mn, 0.0, 1.0)));
	c = (c - 0.5) * contrast + 0.5;
	c = mix(c, knee(c), 0.5);
	float v = smoothstep(0.95, 0.3, length(d * vec2(1.0, 0.8)));
	c = mix(c * mix(vec3(1.0), shadow_tint.rgb + 0.25, vignette), c, v);
	c = mix(c, flash.rgb, flash.a);
	if (posterize > 0.0) {
		if (dither > 0.0) {
			// sanal piksel ızgarasında desen: her büyük piksel tek renk kalır
			c += (bayer4(grid) - 0.5) * dither / posterize;
		}
		c = floor(clamp(c, 0.0, 1.0) * posterize + 0.5) / posterize;
	}
	COLOR = vec4(c, 1.0);
}
