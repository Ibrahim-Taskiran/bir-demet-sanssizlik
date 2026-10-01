shader_type canvas_item;
// Ekran sonrası efekt: renk doygunluğu, kenar kararması, ölümde hafif renk kayması.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float sat = 1.0;
uniform float vignette = 0.28;
uniform float warmth = 0.0;
uniform float aberration = 0.0;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	vec3 c;
	if (aberration > 0.0) {
		vec2 o = d * aberration * 0.012;
		c.r = texture(screen_tex, uv + o).r;
		c.g = texture(screen_tex, uv).g;
		c.b = texture(screen_tex, uv - o).b;
	} else {
		c = texture(screen_tex, uv).rgb;
	}
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(g), c, sat);
	c += vec3(0.06, 0.02, -0.04) * warmth;
	float v = smoothstep(0.85, 0.3, length(d * vec2(1.0, 0.8)));
	c *= mix(1.0 - vignette, 1.0, v);
	c = mix(c, flash.rgb, flash.a);
	COLOR = vec4(c, 1.0);
}
