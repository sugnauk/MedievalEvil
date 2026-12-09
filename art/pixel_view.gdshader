shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float pixel_size : hint_range(1.0, 4.0) = 2.0;

void fragment() {
	vec2 block = SCREEN_PIXEL_SIZE * pixel_size;
	vec2 uv = (floor(SCREEN_UV / block) + 0.5) * block;
	vec3 col = texture(scene_texture, clamp(uv, SCREEN_PIXEL_SIZE, vec2(1.0) - SCREEN_PIXEL_SIZE)).rgb;
	COLOR = vec4(col, 1.0);
}
