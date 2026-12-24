class_name Lamplight
extends Node2D
## A luz da laje: uma folha por cima do chão e das paredes.
##
## Ela escurece tudo e devolve a cor onde bate lâmpada, brasa ou sol. A lista de luzes é
## refeita a cada quadro por quem usa. `on()` refaz a conta em um ponto, para pintar as pessoas.

## O mesmo tamanho das listas do shader.
const MOST := 20
const AREA := Rect2(-24, -12, 1008, 564)

## Cor de onde não chega luz nenhuma.
var shade := Color.WHITE
## De onde vem o sol, até onde vai a sombra de cada pixel de altura, e a força.
var sun := Vector3.ZERO
var sunlight := Color(1.0, 0.87, 0.66)
var corners := 0.0

var _places := PackedVector4Array()
var _tones := PackedVector4Array()
var _paint := ShaderMaterial.new()


func _ready() -> void:
	_paint.shader = preload("res://party/lamplight.gdshader")
	material = _paint


func _draw() -> void:
	draw_rect(AREA, Color.WHITE)


func clear() -> void:
	_places.clear()
	_tones.clear()


## `flat` achata a mancha: no chão ela é uma elipse, na parede é quase redonda.
func add(at: Vector2, width: float, tone: Color, force: float, flat: float = 0.52) -> void:
	if force > 0.01 and _places.size() < MOST:
		_places.append(Vector4(at.x, at.y, width, force))
		_tones.append(Vector4(tone.r, tone.g, tone.b, flat))


func apply() -> void:
	var count := _places.size()
	_paint.set_shader_parameter("count", count)
	_paint.set_shader_parameter("shade", Vector3(shade.r, shade.g, shade.b))
	_paint.set_shader_parameter("sun", sun)
	_paint.set_shader_parameter("sunlight", Vector3(sunlight.r, sunlight.g, sunlight.b))
	_paint.set_shader_parameter("corners", corners)
	var places := _places.duplicate()
	var tones := _tones.duplicate()
	places.resize(MOST)
	tones.resize(MOST)
	_paint.set_shader_parameter("places", places)
	_paint.set_shader_parameter("tones", tones)


## A cor de alguém nesse ponto: `dark` longe das luzes, mais claro e mais quente perto delas.
func on(at: Vector2, dark: Color) -> Color:
	var gloom := 1.0
	var total := 0.0
	var blend := Vector3.ZERO
	for i in _places.size():
		var place := _places[i]
		var tone := _tones[i]
		var away := Vector2((at.x - place.x) / place.z, (at.y - place.y) / (place.z * tone.w))
		var near := 1.0 - away.length()
		if near <= 0.0:
			continue
		near = near * near * (3.0 - 2.0 * near) * place.w
		gloom *= 1.0 - minf(near, 1.0)
		total += near
		blend += Vector3(tone.x, tone.y, tone.z) * near
	if total <= 0.0:
		return dark
	blend /= total
	# As pessoas pegam só metade da cor da luz, para a pele e a roupa continuarem delas.
	var warm := Color(0.55 + blend.x * 0.53, 0.55 + blend.y * 0.53, 0.55 + blend.z * 0.53)
	return dark.lerp(warm, 1.0 - gloom)
