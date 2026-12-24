shader_type canvas_item;
render_mode unshaded;
// Só o recorte do desenho, chapado na cor pedida: é a sombra dele.

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	COLOR = vec4(tone.rgb, step(0.5, texture(TEXTURE, UV).a) * tone.a);
}
