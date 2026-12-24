@tool
class_name Rug
extends Node2D
## Pedaço de piso de caquinho com moldura. A origem é o canto de cima, à esquerda.

const TILE := preload("res://art/cenario/caquinho.png")

@export var size := Vector2(192, 96):
	set(value):
		size = value
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
	var whole := size * Ui.UNIT
	draw_rect(Rect2(Vector2(-5, -5), whole + Vector2(10, 10)), Color("3a2a34"))
	draw_rect(Rect2(Vector2(-4, -4), whole + Vector2(8, 8)), Color("a89a94"))
	draw_rect(Rect2(Vector2(-4, -4), Vector2(whole.x + 8, 1)), Color("d2c6bc"))
	draw_rect(Rect2(Vector2(-1, -1), whole + Vector2(2, 2)), Color("5a3a3c"))
	var y := 0.0
	while y < whole.y:
		var x := 0.0
		while x < whole.x:
			var part := Vector2(minf(TILE.get_width(), whole.x - x), minf(TILE.get_height(), whole.y - y))
			draw_texture_rect_region(TILE, Rect2(Vector2(x, y), part), Rect2(Vector2.ZERO, part))
			x += TILE.get_width()
		y += TILE.get_height()
	draw_set_transform(Vector2.ZERO)
