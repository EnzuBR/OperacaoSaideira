class_name Puddle
extends Node2D
## Chão molhado: cerveja com caco ou água de chuva. Correr em cima dá tombo.

const WATER := preload("res://art/cenario/pocas.png")

var glass := false
var radius := Vector2(17, 8)
var seconds := 14.0

var _age := 0.0
var _kind := 0


static func make(at: Vector2, with_glass: bool, lasts: float) -> Puddle:
	var node := Puddle.new()
	node.position = at
	node.glass = with_glass
	node.seconds = lasts
	return node


func _ready() -> void:
	_kind = randi() % 3
	Party.now.puddles.append(self)


func _exit_tree() -> void:
	if Party.now != null:
		Party.now.puddles.erase(self)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > seconds:
		queue_free()
	queue_redraw()


func touches(point: Vector2) -> bool:
	var d := (point - position) / (radius * _size())
	return d.length_squared() < 1.0


func _size() -> float:
	return clampf(_age * 5.0, 0.2, 1.0) * clampf((seconds - _age) / 2.0, 0.0, 1.0)


func _draw() -> void:
	var size := _size()
	var tint := Color(1.0, 0.72, 0.34, 0.8) if glass else Color(1, 1, 1, 0.78)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size * Ui.PX)
	draw_texture_rect_region(WATER, Rect2(-36, -18, 72, 36), Rect2(_kind * 72, 0, 72, 36), tint)
	if glass and size > 0.5:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
		draw_texture_rect_region(Item.ATLAS, Rect2(-19, -25, 24, 36), Rect2(168, 0, 24, 36))
		draw_texture_rect_region(Item.ATLAS, Rect2(0, -19, 24, 36), Rect2(168, 0, 24, 36))
	draw_set_transform(Vector2.ZERO)
