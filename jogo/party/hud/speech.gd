class_name Speech
extends Node2D
## Balão de fala curto, preso na cabeça de quem fala.
##
## Quando cairia em cima da fala ou do pedido de um vizinho, sobe até caber, com o rabicho
## esticado até quem falou.

const MAX_WIDTH := 168.0
const LINE := 17.0
## O mais alto que ele sobe, em pixels. Se nem assim couber, fica no lugar de sempre.
const CLIMB := 90.0
## Não entra no placar nem sai pela lateral.
const SAFE := Rect2(6, 48, 948, 492)

## As falas no ar, na ordem em que começaram: quem falou primeiro não sai do lugar.
static var _aloud: Array[Speech] = []

var text := ""
var seconds := 2.0
var color := Ui.INK
## É uma dica: perde a graça assim que a pessoa faz o que ela diz.
var hint := false

var _age := 0.0
var _lines: PackedStringArray
var _size := Vector2.ZERO
## Quanto já subiu. Negativo: ainda não escolheu lugar.
var _lift := -1.0
## Onde está na tela, em pixels.
var _box := Rect2()


static func cut_hints() -> void:
	for speech in _aloud:
		if speech.hint:
			speech.seconds = minf(speech.seconds, speech._age + 0.12)


func _enter_tree() -> void:
	_aloud.append(self)


func _exit_tree() -> void:
	_aloud.erase(self)


func _ready() -> void:
	z_index = 70
	scale = Vector2.ONE * Ui.PX
	_lines = Ui.balance(text, MAX_WIDTH)
	for line in _lines:
		_size.x = maxf(_size.x, Ui.small_width(line))
	_size = Vector2(ceilf(_size.x) + 16.0, _lines.size() * LINE + 9.0)


func _process(delta: float) -> void:
	_age += delta
	if _age > seconds:
		queue_free()
	_find_room(delta)
	queue_redraw()


func _find_room(delta: float) -> void:
	var home := Rect2(global_position * Ui.UNIT + Vector2(-_size.x / 2.0, -_size.y - 8.0), _size)
	home.position = home.position.clamp(SAFE.position, SAFE.end - _size)
	var climb := 0.0
	for turn in 8:
		var other := _in_the_way(Rect2(home.position - Vector2(0, climb), _size))
		if not other.has_area():
			break
		climb = home.end.y - other.position.y + 5.0
	if climb > CLIMB or home.position.y - climb < SAFE.position.y:
		climb = 0.0
	_lift = climb if _lift < 0.0 else move_toward(_lift, climb, delta * 420.0)
	_box = Rect2((home.position - Vector2(0, _lift)).round(), _size)


## O primeiro balão de outra pessoa que encosta nesse retângulo, ou um vazio.
func _in_the_way(box: Rect2) -> Rect2:
	for other in _aloud:
		if other == self:
			break
		if other._box.grow(3.0).intersects(box):
			return other._box
	if Party.now != null:
		for guest in Party.now.guests:
			if guest.bubble.shown and guest != get_parent():
				var order := Rect2(guest.bubble.global_position * Ui.UNIT + Bubble.HEART - Vector2(22, 22), Vector2(44, 44))
				if order.intersects(box):
					return order
	return Rect2()


func _draw() -> void:
	var open := minf(1.0, _age * 9.0)
	var shut := clampf((seconds - _age) * 8.0, 0.0, 1.0)
	if open * shut < 0.3:
		return
	var box := Rect2((_box.position - global_position * Ui.UNIT).round(), _size)
	var foot := box.end.y
	var reach := foot + 9.0 + maxf(_lift, 0.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, foot), Vector2(8, foot), Vector2(0, reach)]), Ui.INK)
	Ui.slab(self, box.grow(2.0), Ui.INK)
	Ui.slab(self, box, Ui.CREAM)
	draw_rect(Rect2(box.position.x + 3.0, box.end.y - 3.0, box.size.x - 6.0, 2), Color("e6d2a4"))
	draw_colored_polygon(PackedVector2Array([Vector2(-5, foot - 1), Vector2(5, foot - 1), Vector2(0, reach - 5.0)]), Color("e6d2a4"))
	for i in _lines.size():
		Ui.small(self, Vector2(box.get_center().x, box.position.y + 17.0 + i * LINE), _lines[i], color, HORIZONTAL_ALIGNMENT_CENTER, false)
