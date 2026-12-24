@tool
class_name Gap
extends Node2D
## Vão entre duas lajes, com pranchas para atravessar. Só o desenho: quem impede
## a queda são os corpos do grupo "vao", um para cada trecho sem prancha.

@export var size := Vector2(44, 252):
	set(value):
		size = value
		queue_redraw()
## Altura de cada prancha, contada a partir do topo do vão.
@export var planks: PackedFloat32Array = [60.0, 190.0]:
	set(value):
		planks = value
		queue_redraw()
@export var plank_height := 38.0


func _draw() -> void:
	# O beco lá embaixo: escuro, com janela acesa e poste.
	draw_rect(Rect2(Vector2.ZERO, size), Color("0a0d1c"))
	draw_rect(Rect2(0, 0, size.x, 20), Color("1c2036"))
	for row in int(size.y / 26.0):
		var y := 28.0 + row * 26.0
		draw_rect(Rect2(6, y, size.x - 12, 1), Color("141a30"))
		if row % 3 == 1:
			draw_rect(Rect2(10 + (row * 7) % 14, y + 6, 6, 8), Color("d99a4a", 0.6))
		if row % 4 == 2:
			draw_rect(Rect2(size.x - 18, y + 5, 5, 8), Color("7a5a3a", 0.6))
	# Paredes dos dois prédios descendo.
	for i in 5:
		draw_rect(Rect2(i, 0, 1, size.y), Color("6b4a4c").darkened(i * 0.16))
		draw_rect(Rect2(size.x - 1 - i, 0, 1, size.y), Color("5a4048").darkened(i * 0.16))
	for y in range(0, int(size.y), 9):
		draw_rect(Rect2(0, y, 5, 1), Color("2a1c28"))
		draw_rect(Rect2(size.x - 5, y + 4, 5, 1), Color("2a1c28"))
	# Beirada de cimento.
	draw_rect(Rect2(-3, 0, 3, size.y), Color("b8aca8"))
	draw_rect(Rect2(size.x, 0, 3, size.y), Color("b8aca8"))
	draw_rect(Rect2(-1, 0, 1, size.y), Color("6e5a68"))
	draw_rect(Rect2(size.x, 0, 1, size.y), Color("6e5a68"))
	for top in planks:
		_plank(top)


func _plank(top: float) -> void:
	var width := size.x + 20.0
	draw_rect(Rect2(-8, top + plank_height - 2, width - 4, 7), Color("05070f", 0.6))
	draw_rect(Rect2(-10, top - 1, width, plank_height + 2), Color("2a1a18"))
	var boards := 4
	var thick := plank_height / boards
	for i in boards:
		var tone: Color = [Color("a8703e"), Color("b87c46"), Color("9c6638"), Color("ae7642")][i]
		var shift: float = [0, 3, 1, 2][i]
		draw_rect(Rect2(-9 + shift, top + i * thick, width - 4, thick - 1), tone)
		draw_rect(Rect2(-9 + shift, top + i * thick, width - 4, 1), tone.lightened(0.25))
		draw_rect(Rect2(-5 + shift, top + i * thick + 3, 1, 1), Color("3a2420"))
		draw_rect(Rect2(size.x + 1 + shift, top + i * thick + 3, 1, 1), Color("3a2420"))
