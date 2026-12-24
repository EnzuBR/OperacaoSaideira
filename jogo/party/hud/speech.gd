class_name Speech
extends Node2D
## Balão de fala curto, preso na cabeça de quem fala.

const MAX_WIDTH := 104.0
const LINE := 11.0

var text := ""
var seconds := 2.0
var color := Ui.INK

var _age := 0.0
var _lines: PackedStringArray
var _size := Vector2.ZERO


func _ready() -> void:
	z_index = 70
	_lines = Ui.wrap(text, MAX_WIDTH)
	for line in _lines:
		_size.x = maxf(_size.x, Ui.small_width(line))
	_size = Vector2(_size.x + 9.0, _lines.size() * LINE + 6.0)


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
	var box := Rect2(Vector2(-_size.x / 2.0, -_size.y - 5.0), _size)
	# Não deixa o balão sair pela lateral nem entrar no placar.
	var place := global_position + box.position
	box.position.x += clampf(place.x, 4.0, 636.0 - _size.x) - place.x
	box.position.y += maxf(place.y, 28.0) - place.y
	box = Rect2(box.position.round(), box.size.round())
	draw_rect(Rect2(box.position + Vector2(1, -1), box.size + Vector2(-2, 2)), Ui.INK)
	draw_rect(Rect2(box.position + Vector2(-1, 1), box.size + Vector2(2, -2)), Ui.INK)
	draw_rect(Rect2(box.position, box.size), Ui.INK)
	draw_rect(box.grow(-1), Ui.CREAM)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, box.end.y), Vector2(4, box.end.y), Vector2(0, box.end.y + 5)]), Ui.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-2, box.end.y - 1), Vector2(2, box.end.y - 1), Vector2(0, box.end.y + 2)]), Ui.CREAM)
	for i in _lines.size():
		Ui.small(self, Vector2(box.get_center().x, box.position.y + 11.0 + i * LINE), _lines[i], color, HORIZONTAL_ALIGNMENT_CENTER, false)
