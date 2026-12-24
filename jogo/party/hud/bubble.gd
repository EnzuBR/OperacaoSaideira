class_name Bubble
extends Node2D
## Balão do pedido: o que a pessoa quer e quanto ainda espera.

const ICONS := {Item.Kind.BEER: 2, Item.Kind.MEAT: 5}

var kind := Item.Kind.BEER
var patience := 1.0
var shown := false
## Vira outra coisa quando a pessoa já desistiu e está indo embora.
var angry := false

var _open := 0.0
var _time := 0.0


func _ready() -> void:
	z_index = 60


func _process(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, 1.0 if shown else 0.0, delta * 7.0)
	queue_redraw()


func _draw() -> void:
	if _open <= 0.05:
		return
	var urgent := patience < 0.3 or angry
	var shake := Vector2(roundf(sin(_time * 46.0)), 0) if urgent and fposmod(_time, 0.6) < 0.3 else Vector2.ZERO
	var bob := roundf(sin(_time * 3.0) * 1.0)
	var size := 1.0 + 0.18 * sin(minf(_open, 1.0) * PI)
	draw_set_transform(shake + Vector2(0, bob), 0.0, Vector2.ONE * (_open * size))
	var tone := Ui.MINT if patience > 0.6 else (Ui.GOLD if patience > 0.3 else Ui.CORAL)
	if angry:
		tone = Ui.CORAL
	draw_circle(Vector2(0, -13), 14.0, Ui.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-5, -2), Vector2(5, -2), Vector2(0, 5)]), Ui.INK)
	draw_circle(Vector2(0, -13), 12.5, Color("2a3657"))
	# Anel que esvazia no sentido do relógio.
	if not angry:
		draw_arc(Vector2(0, -13), 11.5, -PI / 2.0, -PI / 2.0 + TAU * patience, 24, tone, 2.5)
	else:
		draw_arc(Vector2(0, -13), 11.5, 0, TAU, 24, tone, 2.5)
	draw_circle(Vector2(0, -13), 9.5, Ui.CREAM)
	if angry:
		Ui.small(self, Vector2(0, -9), "!", Ui.CORAL, HORIZONTAL_ALIGNMENT_CENTER, false)
	else:
		var cell := Rect2(ICONS[kind] * 16, 4, 16, 20)
		draw_texture_rect_region(Item.ATLAS, Rect2(-8, -23, 16, 20), cell)
	draw_set_transform(Vector2.ZERO)
