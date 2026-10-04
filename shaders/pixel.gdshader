shader_type canvas_item;
// Menü ve final sahneleri için piksel sanat görünümü: altındaki her şeyi büyük piksellerle çizer.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 pix_res = vec2(640.0, 360.0);
uniform float posterize = 28.0;

void fragment() {
	vec2 ss = vec2(textureSize(screen_tex, 0));
	vec2 cell = (floor(SCREEN_UV * pix_res) + 0.5) / pix_res;
	vec3 c = textureLod(screen_tex, (floor(cell * ss) + 0.5) / ss, 0.0).rgb;
	c = floor(clamp(c, 0.0, 1.0) * posterize + 0.5) / posterize;
	COLOR = vec4(c, 1.0);
}
