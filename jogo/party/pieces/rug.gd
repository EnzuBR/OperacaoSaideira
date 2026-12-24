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
	draw_rect(Rect2(Vector2(-3, -3), size + Vector2(6, 6)), Color("3a2a34"))
	draw_rect(Rect2(Vector2(-2, -2), size + Vector2(4, 4)), Color("a89a94"))
	var y := 0.0
	while y < size.y:
		var x := 0.0
		while x < size.x:
			var part := Vector2(minf(TILE.get_width(), size.x - x), minf(TILE.get_height(), size.y - y))
			draw_texture_rect_region(TILE, Rect2(Vector2(x, y), part), Rect2(Vector2.ZERO, part))
			x += TILE.get_width()
		y += TILE.get_height()
