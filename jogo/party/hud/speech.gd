class_name Speech
extends Node2D
## Balão de fala curto, preso na cabeça de quem fala.

const MAX_WIDTH := 168.0
const LINE := 17.0

var text := ""
var seconds := 2.0
var color := Ui.INK

var _age := 0.0
var _lines: PackedStringArray
var _size := Vector2.ZERO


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
	queue_redraw()


func _draw() -> void:
	var open := minf(1.0, _age * 9.0)
	var shut := clampf((seconds - _age) * 8.0, 0.0, 1.0)
	if open * shut < 0.3:
		return
	var box := Rect2(Vector2(-_size.x / 2.0, -_size.y - 8.0), _size)
	# Não deixa o balão sair pela lateral nem entrar no placar.
	var place := global_position * Ui.UNIT + box.position
	box.position.x += clampf(place.x, 6.0, 954.0 - _size.x) - place.x
	box.position.y += maxf(place.y, 48.0) - place.y
	box = Rect2(box.position.round(), box.size.round())
	Ui.slab(self, box.grow(2.0), Ui.INK)
	Ui.slab(self, box, Ui.CREAM)
	draw_rect(Rect2(box.position.x + 3.0, box.end.y - 3.0, box.size.x - 6.0, 2), Color("e6d2a4"))
	var foot := box.end.y
	draw_colored_polygon(PackedVector2Array([Vector2(-8, foot), Vector2(8, foot), Vector2(0, foot + 9)]), Ui.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, foot - 1), Vector2(5, foot - 1), Vector2(0, foot + 5)]), Color("e6d2a4"))
	for i in _lines.size():
		Ui.small(self, Vector2(box.get_center().x, box.position.y + 17.0 + i * LINE), _lines[i], color, HORIZONTAL_ALIGNMENT_CENTER, false)
