@tool
class_name Litter
extends Node2D
## Miudeza espalhada no chão: confete, tampinha, pétala ou folha seca. Só enfeite.

enum Kind { CONFETE, TAMPINHA, PETALA, FOLHA }

const PAPER: Array[Color] = [Color("86e6c4"), Color("ffca73"), Color("f47a74"), Color("fff1d0"), Color("6fa8ff")]
const CAPS: Array[Color] = [Color("e8b64c"), Color("d84a48"), Color("c8d0dc"), Color("e8b64c")]
const PETALS: Array[Color] = [Color("f0706c"), Color("f79a8c"), Color("d8545c")]
const LEAVES: Array[Color] = [Color("c08a4a"), Color("9a6a3c"), Color("8a9a50")]

@export var kind := Kind.CONFETE:
	set(value):
		kind = value
		queue_redraw()
@export var size := Vector2(120, 60):
	set(value):
		size = value
		queue_redraw()
@export var count := 40:
	set(value):
		count = value
		queue_redraw()
@export var luck := 1:
	set(value):
		luck = value
		queue_redraw()


func _draw() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = luck
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
	var room := size * Ui.UNIT
	for i in count:
		# Mais coisa no meio que na beirada, como tudo que se varre com o pé.
		var at := (room * Vector2((dice.randf() + dice.randf()) / 2.0, (dice.randf() + dice.randf()) / 2.0)).round()
		match kind:
			Kind.CONFETE: _paper(at, dice)
			Kind.TAMPINHA: _cap(at, CAPS[dice.randi() % CAPS.size()])
			Kind.PETALA: _bit(at, PETALS[dice.randi() % PETALS.size()], dice)
			Kind.FOLHA: _bit(at, LEAVES[dice.randi() % LEAVES.size()], dice)
	draw_set_transform(Vector2.ZERO)


func _paper(at: Vector2, dice: RandomNumberGenerator) -> void:
	var tone := Color(PAPER[dice.randi() % PAPER.size()], 0.9)
	if dice.randf() > 0.07:
		draw_rect(Rect2(at, Vector2(dice.randi_range(2, 4), dice.randi_range(1, 2))), tone)
		return
	# Serpentina: uma fita enrolada.
	var line := PackedVector2Array()
	var turn := dice.randf() * TAU
	for k in 15:
		line.append(at + Vector2(k * 2.0, sin(turn + k * 1.05) * 3.0).rotated(turn * 0.12))
	draw_polyline(line, tone, 1.0)


func _cap(at: Vector2, tone: Color) -> void:
	draw_rect(Rect2(at + Vector2(0, 1), Vector2(6, 3)), Color(0.08, 0.07, 0.14, 0.7))
	draw_rect(Rect2(at + Vector2(1, 0), Vector2(4, 3)), tone)
	draw_rect(Rect2(at + Vector2(0, 1), Vector2(6, 1)), tone)
	draw_rect(Rect2(at + Vector2(2, 0), Vector2(2, 1)), tone.lightened(0.5))


func _bit(at: Vector2, tone: Color, dice: RandomNumberGenerator) -> void:
	draw_rect(Rect2(at + Vector2(0, 1), Vector2(3, 1)), Color(0.08, 0.07, 0.14, 0.35))
	draw_rect(Rect2(at, Vector2(dice.randi_range(2, 4), 1)), tone)
	draw_rect(Rect2(at + Vector2(1, -1), Vector2(2, 1)), tone.lightened(0.2))
