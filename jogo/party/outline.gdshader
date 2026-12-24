shader_type canvas_item;
// Pinta de uma cor viva os pixels vazios encostados no desenho.

uniform vec4 line : source_color = vec4(1.0);

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	if (COLOR.a < 0.5) {
		float near = texture(TEXTURE, UV + vec2(px.x, 0.0)).a
				+ texture(TEXTURE, UV - vec2(px.x, 0.0)).a
				+ texture(TEXTURE, UV + vec2(0.0, px.y)).a
				+ texture(TEXTURE, UV - vec2(0.0, px.y)).a;
		if (near > 0.5) {
			COLOR = line;
		}
	}
}
