shader_type canvas_item;
// Ekran sonrası efekt: piksel sanat görünümü, renk doygunluğu, kenar kararması, ölümde hafif renk kayması.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float sat = 1.0;
uniform float vignette = 0.28;
uniform float warmth = 0.0;
uniform float aberration = 0.0;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float bloom = 0.2;
uniform float contrast = 1.04;
uniform float vibrance = 1.04;
uniform float grain = 0.025;
// sanal çözünürlük: dünya bu kadar büyük piksellerle çizilir (0 = kapalı)
uniform vec2 pix_res = vec2(640.0, 360.0);
uniform float posterize = 28.0;
// düz geçişlerde halka (bantlama) oluşmasın diye posterize öncesi sıralı titreşim; 0 = kapalı
uniform float dither = 1.0;
// bu parlaklığın üstü parlar; düşük olunca beyaz duvarlar (mağaza, metro) patlıyordu
uniform float bloom_threshold = 0.9;

// 4x4 Bayer matrisi, 0..1 aralığında (piksel merkezli)
float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 ss = vec2(textureSize(screen_tex, 0));
	if (pix_res.x > 0.0) {
		// her sanal pikselin ortasındaki ekran pikselini al: keskin, bulanıksız
		vec2 cell = (floor(uv * pix_res) + 0.5) / pix_res;
		uv = (floor(cell * ss) + 0.5) / ss;
	}
	vec2 d = uv - 0.5;
	vec3 c;
	if (aberration > 0.0) {
		vec2 o = d * aberration * 0.012;
		c.r = textureLod(screen_tex, uv + o, 0.0).r;
		c.g = textureLod(screen_tex, uv, 0.0).g;
		c.b = textureLod(screen_tex, uv - o, 0.0).b;
	} else {
		// mip seviyesi sabit: hücre sınırlarında türev sıçrar, otomatik mip piksel kenarlarına ızgara çizer
		c = textureLod(screen_tex, uv, 0.0).rgb;
	}
	// yumuşak parlama: parlak bölgelerin bulanık kopyası
	if (bloom > 0.0) {
		vec3 b = vec3(0.0);
		vec2 px = 1.0 / vec2(textureSize(screen_tex, 0));
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			vec2 o = vec2(cos(a), sin(a)) * px * 9.0;
			vec3 s1 = textureLod(screen_tex, uv + o, 2.0).rgb;
			vec3 s2 = textureLod(screen_tex, uv + o * 2.2, 2.0).rgb;
			b += max(s1 - bloom_threshold, 0.0) + max(s2 - bloom_threshold, 0.0) * 0.6;
		}
		// eşik yükseldi: gerçek parlak noktalar (lamba, güneş) eskisi kadar parlasın diye kazanç biraz arttı
		c += b / 8.0 * bloom * 2.2;
	}
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	// canlılık: az doygun renkleri daha çok doyur
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	c = mix(vec3(g), c, sat * mix(vibrance, 1.0, mx - mn));
	c = (c - 0.5) * contrast + 0.5;
	c += vec3(0.06, 0.02, -0.04) * warmth;
	float v = smoothstep(0.95, 0.3, length(d * vec2(1.0, 0.8)));
	c *= mix(1.0 - vignette, 1.0, v);
	c = mix(c, flash.rgb, flash.a);
	if (posterize > 0.0) {
		if (dither > 0.0) {
			// sanal piksel ızgarasında (pix_res) desen: her büyük piksel tek renk kalır
			vec2 grid = pix_res.x > 0.0 ? floor(SCREEN_UV * pix_res) : floor(FRAGCOORD.xy);
			c += (bayer4(grid) - 0.5) * dither / posterize;
		}
		c = floor(clamp(c, 0.0, 1.0) * posterize + 0.5) / posterize;
	}
	float n = fract(sin(dot(uv * 1000.0 + TIME, vec2(12.9898, 78.233))) * 43758.5453);
	c += (n - 0.5) * grain * (pix_res.x > 0.0 ? 0.0 : 1.0);
	COLOR = vec4(c, 1.0);
}
