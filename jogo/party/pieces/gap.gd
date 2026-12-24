@tool
class_name Gap
extends Node2D
## Vão entre duas lajes, com pranchas para atravessar. Só o desenho: quem impede
## a queda são os corpos do grupo "vao", um para cada trecho sem prancha.

const ALLEY := preload("res://art/cenario/beco.png")
const BOARDS: Array[Color] = [Color("a8703e"), Color("bc804a"), Color("9c6638"), Color("b27844"), Color("a46c3c")]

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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
	var whole := (size * Ui.UNIT).round()
	draw_texture_rect_region(ALLEY, Rect2(Vector2.ZERO, whole), Rect2(Vector2.ZERO, whole))
	# Beirada de cimento dos dois lados.
	for side in 2:
		var x := -6.0 if side == 0 else whole.x
		draw_rect(Rect2(x, 0, 6, whole.y), Color("c4b8b2"))
		draw_rect(Rect2(x, 0, 1, whole.y), Color("e2d8ce") if side == 0 else Color("6e5a68"))
		draw_rect(Rect2(x + 5, 0, 1, whole.y), Color("6e5a68") if side == 0 else Color("8c7c80"))
		for y in range(24, int(whole.y), 62):
			draw_rect(Rect2(x, y + side * 17, 6, 1), Color("8c7c80"))
	for top in planks:
		_plank(roundf(top * Ui.UNIT), roundf(plank_height * Ui.UNIT), whole.x)
	draw_set_transform(Vector2.ZERO)


func _plank(top: float, high: float, gap: float) -> void:
	var width := gap + 30.0
	# Sombra que cai no beco, e só nele.
	draw_rect(Rect2(0, top + high, gap, 12), Color(0.02, 0.02, 0.06, 0.55))
	draw_rect(Rect2(-16, top - 1, width + 2, high + 3), Color("24161a"))
	var thick := roundf(high / BOARDS.size())
	for i in BOARDS.size():
		var tone := BOARDS[i]
		var shift: float = [0, 4, 1, 3, 2][i]
		var y := top + i * thick
		var long := width - 6.0
		draw_rect(Rect2(-14 + shift, y, long, thick - 1), tone)
		draw_rect(Rect2(-14 + shift, y, long, 2), tone.lightened(0.24))
		draw_rect(Rect2(-14 + shift, y + thick - 3, long, 2), tone.darkened(0.2))
		# Veios e pregos.
		for k in 3:
			draw_rect(Rect2(2 + shift + k * 23, y + 4 + (i + k) % 3, 9 + (i * 5 + k * 3) % 7, 1), tone.darkened(0.16))
		for x: float in [-10.0, gap + 7.0]:
			draw_rect(Rect2(x + shift, y + 4, 2, 2), Color("3a2420"))
			draw_rect(Rect2(x + shift, y + 4, 1, 1), Color("d0c4bc"))
