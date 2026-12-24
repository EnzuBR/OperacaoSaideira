class_name Bubble
extends Node2D
## Balão do pedido: o que a pessoa quer e quanto ainda espera.

const ICONS := {Item.Kind.BEER: 2, Item.Kind.MEAT: 5}
const HEART := Vector2(0, -21)

var kind := Item.Kind.BEER
var patience := 1.0
var shown := false
## Vira outra coisa quando a pessoa já desistiu e está indo embora.
var angry := false
## Pulo de quem está vendo a cerveja chegar, de 0 a 1.
var hop := 0.0

var _open := 0.0
var _time := 0.0


func _ready() -> void:
	z_index = 60
	scale = Vector2.ONE * Ui.PX


func _process(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, 1.0 if shown else 0.0, delta * 7.0)
	queue_redraw()


func _draw() -> void:
	if _open <= 0.05:
		return
	var urgent := patience < 0.3 or angry
	var shake := Vector2(roundf(sin(_time * 46.0) * 1.6), 0) if urgent and fposmod(_time, 0.6) < 0.3 else Vector2.ZERO
	var bob := roundf(sin(_time * 3.0) * 1.6 - hop * 7.0)
	var size := 1.0 + 0.18 * sin(minf(_open, 1.0) * PI) + 0.1 * hop
	draw_set_transform(shake + Vector2(0, bob), 0.0, Vector2.ONE * (_open * size))
	var tone := Ui.MINT if patience > 0.6 else (Ui.GOLD if patience > 0.3 else Ui.CORAL)
	if angry:
		tone = Ui.CORAL
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -4), Vector2(8, -4), Vector2(0, 7)]), Ui.INK)
	draw_circle(HEART, 21.0, Ui.INK)
	draw_circle(HEART, 18.5, Color("2a3657"))
	# Anel que esvazia no sentido do relógio.
	draw_arc(HEART, 16.8, -PI / 2.0, -PI / 2.0 + TAU * (1.0 if angry else patience), 36, tone, 3.6)
	draw_circle(HEART, 14.0, Ui.INK)
	draw_circle(HEART, 13.0, Ui.CREAM)
	draw_arc(HEART, 11.5, PI * 0.15, PI * 0.85, 14, Color("e6d2a4"), 2.0)
	if angry:
		Ui.big(self, HEART + Vector2(1, 8), "!", Ui.CORAL, HORIZONTAL_ALIGNMENT_CENTER, false)
	else:
		draw_texture_rect_region(Item.ATLAS, Rect2(HEART - Vector2(12, 18), Item.CELL), Rect2(ICONS[kind] * Item.CELL.x, 0, Item.CELL.x, Item.CELL.y))
	draw_set_transform(Vector2.ZERO)
