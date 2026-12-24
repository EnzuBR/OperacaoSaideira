@tool
class_name Balloons
extends Node2D
## Penca de balões amarrada na mureta. A origem é o nó do barbante.

const COLORS: Array[Color] = [Color("f0605e"), Color("ffc85e"), Color("5fc8a4"), Color("5c9cf0"), Color("f490b8")]

@export_range(1, 7) var count := 4:
	set(value):
		count = value
		queue_redraw()
## Pula cores, para duas pencas não saírem iguais.
@export var first := 0:
	set(value):
		first = value
		queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var time := Time.get_ticks_msec() * 0.001 + first * 1.7
	var wind := Party.now.storm if not Engine.is_editor_hint() and Party.now != null else 0.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
	var places: Array[Vector2] = []
	for i in count:
		var side := i - (count - 1) / 2.0
		var sway := sin(time * (0.9 + wind * 3.0) + i * 0.8) * (2.0 + wind * 6.0) + wind * 14.0
		places.append(Vector2(side * 13.0 + sway, -38.0 - (i % 2) * 15.0 + absf(side) * 3.0).round())
	for at in places:
		draw_polyline(PackedVector2Array([Vector2.ZERO, at * Vector2(0.3, 0.45), at + Vector2(0, 11)]), Color(0.92, 0.88, 0.84, 0.6), 1.0)
	for i in count:
		_balloon(places[i], COLORS[(i + first) % COLORS.size()])
	draw_set_transform(Vector2.ZERO)


## Bola de 15 por 18, com contorno, sombra embaixo e um brilho em cima.
func _balloon(at: Vector2, tone: Color) -> void:
	var rows := [5, 9, 11, 13, 13, 15, 15, 15, 15, 15, 13, 13, 11, 9, 7, 3]
	for k in rows.size():
		var wide: int = rows[k]
		var y := at.y - 9.0 + k
		draw_rect(Rect2(at.x - wide / 2 - 1, y, wide + 2, 1), Ui.INK)
	draw_rect(Rect2(at.x - 2, at.y - 10, 5, 1), Ui.INK)
	draw_rect(Rect2(at.x - 1, at.y + 7, 3, 3), Ui.INK)
	for k in rows.size():
		var wide: int = rows[k]
		var y := at.y - 9.0 + k
		draw_rect(Rect2(at.x - wide / 2, y, wide, 1), tone.darkened(0.22) if k > 11 else tone)
		draw_rect(Rect2(at.x + wide / 2 - 1, y, 2, 1), tone.darkened(0.22))
	draw_rect(Rect2(at.x, at.y + 7, 1, 2), tone.darkened(0.22))
	draw_rect(Rect2(at.x - 4, at.y - 6, 3, 2), Color(1, 1, 1, 0.75))
	draw_rect(Rect2(at.x - 5, at.y - 4, 2, 3), Color(1, 1, 1, 0.55))
