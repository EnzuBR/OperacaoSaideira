class_name PhaseCard
extends Button
## Cartão de uma fase: a hora, o nome, as estrelas e o recorde.

const SIZE := Vector2(96, 118)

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
	var top := Vector2(0, -roundf(_lift * 6.0))
	draw_rect(Rect2(Vector2(3, 5), SIZE), Color(Ui.INK, 0.5))
	Ui.panel(self, Rect2(top, SIZE), Color("22345c") if on else (Ui.PANEL if open else Ui.NAVY), Ui.GOLD if on else Ui.LINE)
	var middle := top + Vector2(SIZE.x / 2.0, 0)
	Ui.small(self, middle + Vector2(0, 17), clock, Ui.MINT if open else Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER, false)
	draw_rect(Rect2(top + Vector2(12, 24), Vector2(SIZE.x - 24, 1)), Ui.LINE)
	if not open:
		_draw_lock(middle + Vector2(0, 58))
		Ui.star(self, middle + Vector2(-17, 91), 6.0, true)
		Ui.small(self, middle + Vector2(-7, 95), "%d/%d" % [mini(Save.total_stars(), Save.GATES[index]), Save.GATES[index]], Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT, false)
		return
	var lines := Ui.wrap(tr("PHASE_%d" % (index + 1)), SIZE.x - 12.0)
	for i in lines.size():
		Ui.small(self, middle + Vector2(0, 46 + i * 13 - (lines.size() - 1) * 6), lines[i], Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)
	var stars := Save.stars(index, Game.players)
	for i in 3:
		Ui.star(self, middle + Vector2((i - 1) * 24, 82), 9.0, i < stars)
	var best := Save.best(index, Game.players)
	if best > 0:
		Ui.small(self, middle + Vector2(0, 108), tr("PHASE_BEST") % best, Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_lock(at: Vector2) -> void:
	draw_arc(at + Vector2(0, -8), 7.0, PI, TAU, 12, Ui.LINE.lightened(0.25), 3.0)
	draw_rect(Rect2(at + Vector2(-10, -8), Vector2(20, 16)), Ui.LINE.lightened(0.12))
	draw_rect(Rect2(at + Vector2(-1, -3), Vector2(3, 6)), Ui.INK)
