extends Control
## Entre uma rodada e outra do infinito: escolher uma de três ajudas, sabendo o que vem.

const ICONS := preload("res://art/ajudas.png")
const CARD := Vector2(172, 150)

var _cards: Array[Button] = []
var _taken := false

@onready var _sky: Backdrop = $Backdrop


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Audio.music("pagode", 2.0)
	_sky.hour = 20.0 + fposmod(float(Game.run.round_number), 7.0)
	for i in Game.run.choices.size():
		var id := Game.run.choices[i]
		var card := Button.new()
		card.size = CARD
		card.position = Vector2(48 + i * 186, 92)
		card.flat = true
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		card.draw.connect(_draw_card.bind(card, id))
		card.pressed.connect(_choose.bind(id))
		card.focus_entered.connect(func() -> void:
			Audio.play("foco", -10.0)
			card.queue_redraw())
		card.focus_exited.connect(card.queue_redraw)
		card.mouse_entered.connect(card.grab_focus)
		add_child(card)
		_cards.append(card)
	for i in _cards.size():
		_cards[i].focus_neighbor_left = _cards[i].get_path_to(_cards[i - 1])
		_cards[i].focus_neighbor_right = _cards[i].get_path_to(_cards[(i + 1) % _cards.size()])
	_cards[mini(1, _cards.size() - 1)].grab_focus.call_deferred()


func _choose(id: String) -> void:
	if _taken:
		return
	_taken = true
	Audio.play("estrela")
	Game.run.choose(id)
	Game.go("party")


func _draw_card(card: Button, id: String) -> void:
	var on := card.has_focus()
	var top := Vector2(0, -5 if on else 0)
	card.draw_rect(Rect2(Vector2(3, 5), CARD), Color(Ui.INK, 0.5))
	Ui.panel(card, Rect2(top, CARD), Color("22345c") if on else Ui.PANEL, Ui.GOLD if on else Ui.LINE)
	var middle := top + Vector2(CARD.x / 2.0, 0)
	card.draw_circle(middle + Vector2(0, 42), 33.0, Color("2c4270") if on else Ui.NAVY)
	var cell := Mods.PERKS.find(id) * 48
	card.draw_texture_rect_region(ICONS, Rect2(middle + Vector2(-24, 18), Vector2(48, 48)), Rect2(cell, 0, 48, 48))
	Ui.big(card, middle + Vector2(0, 98), tr("PERK_" + id.to_upper()), Ui.GOLD if on else Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)
	var lines := Ui.balance(tr("PERK_%s_INFO" % id.to_upper()), CARD.x - 20.0)
	for i in lines.size():
		Ui.small(card, middle + Vector2(0, 116 + i * 13), lines[i], Ui.CREAM if on else Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(Ui.INK, 0.45))
	Ui.big(self, Vector2(320, 74), tr("PERKS_TITLE"), Ui.GOLD)
	var trouble := Game.run.next_trouble.to_upper()
	var box := Rect2(150, 258, 340, 56)
	Ui.panel(self, box, Color(Ui.NAVY, 0.95), Ui.CORAL)
	Ui.small(self, Vector2(320, box.position.y + 17), "%s %s" % [tr("PERKS_NEXT"), tr("TROUBLE_" + trouble)], Ui.CORAL, HORIZONTAL_ALIGNMENT_CENTER, false)
	Ui.small(self, Vector2(320, box.position.y + 32), tr("TROUBLE_%s_INFO" % trouble), Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)
	Ui.small(self, Vector2(320, box.position.y + 47), tr("QUOTA_ROUND") % Game.run.goal(Game.players, 1), Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)
	# O que já foi escolhido, em miniatura de nome.
	if not Game.run.perks.is_empty():
		var names: Array[String] = []
		for id in Game.run.perks:
			names.append(tr("PERK_" + id.to_upper()))
		var lines := Ui.wrap(tr("PERKS_OWNED") + " " + ", ".join(names), 560.0)
		for i in mini(lines.size(), 2):
			Ui.small(self, Vector2(320, 332 + i * 13), lines[i], Ui.MUTED)
