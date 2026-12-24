class_name PhaseCard
extends Button
## Cartão de uma fase: um retrato da festa, a hora, o nome, as estrelas e o recorde.

const SIZE := Vector2(147, 208)
const PHOTOS := preload("res://art/fases.png")
const PHOTO := Vector2(135, 84)

var index := 0
var clock := ""
var _lift := 0.0


static func make(number: int, hour: float) -> PhaseCard:
	var card := PhaseCard.new()
	card.index = number
	card.clock = "%dh%02d" % [int(fposmod(hour, 24.0)), int(fposmod(hour, 1.0) * 60.0)]
	return card


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	flat = true
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _process(delta: float) -> void:
	var before := _lift
	_lift = move_toward(_lift, 1.0 if has_focus() else 0.0, delta * 8.0)
	if _lift != before:
		queue_redraw()


func _draw() -> void:
	var open := Save.unlocked(index)
	var on := has_focus()
	var top := Vector2(0, -roundf(_lift * 9.0))
	draw_rect(Rect2(Vector2(4, 8), SIZE), Color(Ui.INK, 0.5))
	Ui.panel(self, Rect2(top, SIZE), Color("22345c") if on else (Ui.PANEL if open else Ui.NAVY), Ui.GOLD if on else Ui.LINE)
	var middle := top + Vector2(floorf(SIZE.x / 2.0), 0)
	# Retrato da festa, com a hora na plaquinha.
	var photo := Rect2(top + Vector2(6, 6), PHOTO)
	draw_rect(photo.grow(1.0), Ui.INK)
	draw_texture_rect_region(PHOTOS, photo, Rect2(Vector2(index * PHOTO.x, 0), PHOTO), Color.WHITE if open else Color(0.2, 0.24, 0.38))
	var width := ceilf(Ui.small_width(clock)) + 14.0
	draw_rect(Rect2(photo.position + Vector2(0, PHOTO.y - 22), Vector2(width, 22)), Color(Ui.INK, 0.86))
	Ui.small(self, photo.position + Vector2(7, PHOTO.y - 6), clock, Ui.MINT if open else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT, false)
	if not open:
		_draw_lock(photo.get_center() + Vector2(0, 2))
		Ui.star(self, middle + Vector2(-25, 145), 11.0, true)
		Ui.big(self, middle + Vector2(-8, 153), "%d/%d" % [mini(Save.total_stars(), Save.GATES[index]), Save.GATES[index]], Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT, false)
		return
	var lines := Ui.wrap(tr("PHASE_%d" % (index + 1)), SIZE.x - 14.0)
	for i in lines.size():
		Ui.small(self, middle + Vector2(0, 120 + i * 18 - (lines.size() - 1) * 9), lines[i], Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)
	var stars := Save.stars(index, Game.players)
	for i in 3:
		Ui.star(self, middle + Vector2((i - 1) * 36, 161), 14.0, i < stars)
	var best := Save.best(index, Game.players)
	if best > 0:
		Ui.small(self, middle + Vector2(0, 197), tr("PHASE_BEST") % best, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_lock(at: Vector2) -> void:
	draw_arc(at + Vector2(0, -10), 12.0, PI, TAU, 18, Ui.INK, 9.0)
	draw_arc(at + Vector2(0, -10), 12.0, PI, TAU, 18, Color("a9b3c4"), 5.0)
	Ui.slab(self, Rect2(at + Vector2(-19, -11), Vector2(38, 30)), Ui.INK)
	Ui.slab(self, Rect2(at + Vector2(-17, -9), Vector2(34, 26)), Color("e0a848"))
	draw_rect(Rect2(at + Vector2(-14, -9), Vector2(28, 2)), Color("ffdc92"))
	draw_rect(Rect2(at + Vector2(-17, 12), Vector2(34, 3)), Color("a8702c"))
	draw_rect(Rect2(at + Vector2(-3, -2), Vector2(6, 6)), Ui.INK)
	draw_rect(Rect2(at + Vector2(-1, 4), Vector2(2, 5)), Ui.INK)
