shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Amplia o desenho sem deixar um ponto mais gordo que o outro: cada pixel do jogo fica
// chapado, e só a emenda entre dois vizinhos é misturada, em um pixel do monitor.

uniform vec2 times = vec2(2.0);

void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	vec2 seam = floor(at + 0.5);
	vec2 soft = seam + clamp((at - seam) * times, -0.5, 0.5);
	COLOR = vec4(texture(TEXTURE, soft * TEXTURE_PIXEL_SIZE).rgb, 1.0);
}
