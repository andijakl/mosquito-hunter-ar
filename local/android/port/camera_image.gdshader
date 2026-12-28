shader_type canvas_item;
// Converts the brightness and color planes of the camera to RGB and turns the image upright.

uniform sampler2D y_texture : filter_linear, repeat_disable;
uniform sampler2D cbcr_texture : filter_linear, repeat_disable;
uniform int quarter_turns = 0; // Clockwise

vec2 to_sensor(vec2 uv) {
	if (quarter_turns == 1) {
		return vec2(uv.y, 1.0 - uv.x);
	} else if (quarter_turns == 2) {
		return vec2(1.0) - uv;
	} else if (quarter_turns == 3) {
		return vec2(1.0 - uv.y, uv.x);
	}
	return uv;
}

void fragment() {
	vec2 uv = to_sensor(UV);
	float y = texture(y_texture, uv).r;
	vec2 c = texture(cbcr_texture, uv).rg - vec2(0.5);
	COLOR = vec4(y + 1.402 * c.y, y - 0.344136 * c.x - 0.714136 * c.y, y + 1.772 * c.x, 1.0);
}
