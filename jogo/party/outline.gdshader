shader_type canvas_item;
// Pinta de uma cor viva os pixels vazios encostados no desenho, com dois de largura.

uniform vec4 line : source_color = vec4(1.0);

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	if (COLOR.a < 0.5) {
		float near = 0.0;
		for (int i = 1; i <= 2; i++) {
			float far = float(i);
			near += texture(TEXTURE, UV + vec2(px.x * far, 0.0)).a;
			near += texture(TEXTURE, UV - vec2(px.x * far, 0.0)).a;
			near += texture(TEXTURE, UV + vec2(0.0, px.y * far)).a;
			near += texture(TEXTURE, UV - vec2(0.0, px.y * far)).a;
		}
		near += texture(TEXTURE, UV + px).a + texture(TEXTURE, UV - px).a;
		near += texture(TEXTURE, UV + vec2(px.x, -px.y)).a + texture(TEXTURE, UV + vec2(-px.x, px.y)).a;
		if (near > 0.5) {
			COLOR = line;
		}
	}
}
