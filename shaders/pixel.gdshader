shader_type canvas_item;
// Menü ve final sahneleri için piksel sanat görünümü: altındaki her şeyi büyük piksellerle çizer.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 pix_res = vec2(640.0, 360.0);
uniform float posterize = 28.0;
// düz geçişlerde halka oluşmasın diye posterize öncesi 4x4 Bayer titreşimi; 0 = kapalı
uniform float dither = 1.0;

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

void fragment() {
	vec2 ss = vec2(textureSize(screen_tex, 0));
	vec2 cell = (floor(SCREEN_UV * pix_res) + 0.5) / pix_res;
	vec3 c = textureLod(screen_tex, (floor(cell * ss) + 0.5) / ss, 0.0).rgb;
	c += (bayer4(floor(SCREEN_UV * pix_res)) - 0.5) * dither / posterize;
	c = floor(clamp(c, 0.0, 1.0) * posterize + 0.5) / posterize;
	COLOR = vec4(c, 1.0);
}
