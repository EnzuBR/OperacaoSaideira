shader_type canvas_item;
render_mode unshaded, blend_mul;
// Escurece a laje inteira e devolve a cor onde bate lâmpada, brasa ou sol.
// A luz anda em degraus, com pontos alternados na emenda, para parecer pintada.

// Cor de onde não chega luz nenhuma.
uniform vec3 shade = vec3(1.0);
// Meio, largura e força de cada luz. No quarto número da cor vai o achatamento.
uniform vec4 places[20];
uniform vec4 tones[20];
uniform int count = 0;
// De onde vem o sol, até onde vai a sombra de cada pixel de altura, e a força.
uniform vec3 sun = vec3(0.0);
uniform vec3 sunlight = vec3(1.0, 0.9, 0.72);
// Quanto os cantos da tela escurecem.
uniform float corners = 0.0;

const float STEPS = 9.0;
// Vão entre as duas casas, por onde se vê o céu.
const float LEFT = 168.0;
const float RIGHT = 699.0;
const float LEDGE = 105.0;
const float GROUND = 150.0;
// A parede é mais escura de nascença: a sombra pesa menos nela.
const float WALL_EASE = 0.24;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

float checker(vec2 at) {
	return fract(at.x * 0.5 + at.y * at.y * 0.75);
}

// Ordem em que os pontos de cada quadradinho de 4 por 4 acendem.
float order(vec2 at) {
	return checker(floor(at * 0.5)) * 0.25 + checker(at) + 0.03;
}

float stepped(float value, float turn) {
	return floor(clamp(value, 0.0, 1.0) * STEPS + turn) / STEPS;
}

// Faixa do chão que o sol alcança por cima da mureta, sem a sombra dos postes.
float sunny(vec2 at, float turn) {
	float down = at.y - GROUND;
	if (down < 0.0) {
		return step(LEFT, at.x) * step(at.x, RIGHT) * step(LEDGE, at.y) * step(at.y, LEDGE + 8.0) * 0.8;
	}
	// Refaz o caminho da luz até o pé da mureta.
	float spread = down / (620.0 * sun.y);
	float from = (at.x + sun.x * spread) / (1.0 + spread);
	float lit = clamp((down - 45.0 * sun.y) / 9.0, 0.0, 1.0);
	lit *= clamp((from - LEFT) / 7.0, 0.0, 1.0) * clamp((RIGHT - from) / 7.0, 0.0, 1.0);
	lit = stepped(lit, turn);
	lit *= 1.0 - step(abs(from - 438.5), 4.0) * step(down, 142.0 * sun.y);
	lit *= 1.0 - step(abs(from - 611.5), 2.5) * step(down, 110.0 * sun.y);
	return lit;
}

void fragment() {
	vec2 at = floor(place);
	float turn = order(at);
	float dark = 1.0;
	float total = 0.0;
	vec3 blend = vec3(0.0);
	for (int i = 0; i < count; i++) {
		vec2 away = (at - places[i].xy) / vec2(places[i].z, places[i].z * tones[i].a);
		float near = clamp(1.0 - length(away), 0.0, 1.0);
		near = near * near * (3.0 - 2.0 * near) * places[i].w;
		dark *= 1.0 - min(near, 1.0);
		total += near;
		blend += tones[i].rgb * near;
	}
	float foot = at.x < LEFT || at.x >= RIGHT ? 168.0 : 161.0;
	vec3 light = at.y < foot ? mix(shade, vec3(1.0), WALL_EASE) : shade;
	if (sun.z > 0.0) {
		light = mix(light, sunlight, sunny(at, turn) * sun.z);
	}
	if (total > 0.0) {
		light = mix(light, max(light, blend / total), stepped(1.0 - dark, turn));
	}
	float rim = length((at - vec2(480.0, 292.0)) / vec2(640.0, 420.0));
	light *= 1.0 - corners * stepped(smoothstep(0.55, 1.05, rim), turn);
	if (at.x >= LEFT && at.x < RIGHT && at.y < LEDGE) {
		light = vec3(1.0);
	}
	COLOR = vec4(light, 1.0);
}
