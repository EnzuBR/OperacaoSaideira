extends Control
## Escolha da fase. O céu do fundo mostra a hora da festa escolhida.

const HOURS: Array[float] = [17.5, 19.0, 20.5, 21.75, 22.5, 24.0]

var _cards: Array[PhaseCard] = []
var _back: Button
var _players: Button
var _shown := 0
var _hour := 17.5

@onready var _sky: Backdrop = $Backdrop


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Audio.music("pagode", 2.0)
	for i in HOURS.size():
		var card := PhaseCard.make(i, HOURS[i])
		card.position = Vector2(17 + i * 102, 128)
		card.disabled = not Save.unlocked(i)
		card.pressed.connect(func() -> void:
			Audio.play("clique")
			Game.start_level(i))
		card.focus_entered.connect(func() -> void:
			_shown = i
			Audio.play("foco", -10.0)
			queue_redraw())
		card.mouse_entered.connect(card.grab_focus)
		add_child(card)
		_cards.append(card)
	_back = _button("BACK", Vector2(17, 322), func() -> void: Game.go("title"))
	_players = _button("PLAYERS_%d" % Game.players, Vector2(495, 322), _toggle_players)
	for i in _cards.size():
		_cards[i].focus_neighbor_left = _cards[i].get_path_to(_cards[i - 1])
		_cards[i].focus_neighbor_right = _cards[i].get_path_to(_cards[(i + 1) % _cards.size()])
		_cards[i].focus_neighbor_bottom = _cards[i].get_path_to(_back if i < 3 else _players)
	_back.focus_neighbor_right = _back.get_path_to(_players)
	_players.focus_neighbor_left = _players.get_path_to(_back)
	_back.focus_neighbor_top = _back.get_path_to(_cards[0])
	_players.focus_neighbor_top = _players.get_path_to(_cards[5])
	_cards[_first()].grab_focus.call_deferred()
	_hour = HOURS[_first()]


## Começa na fase mais adiante que está aberta, ou na que se acabou de jogar.
func _first() -> int:
	if Save.unlocked(Game.level) and Game.level > 0:
		return Game.level
	var last := 0
	for i in _cards.size():
		if Save.unlocked(i):
			last = i
	return last


func _button(text: String, at: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = Vector2(128, 26)
	button.pressed.connect(func() -> void:
		Audio.play("clique")
		action.call())
	button.focus_entered.connect(func() -> void: Audio.play("foco", -10.0))
	button.mouse_entered.connect(button.grab_focus)
	add_child(button)
	return button


func _toggle_players() -> void:
	Game.players = 3 - Game.players
	_players.text = "PLAYERS_%d" % Game.players
	for card in _cards:
		card.queue_redraw()


func _process(delta: float) -> void:
	_hour = lerpf(_hour, HOURS[_shown] + (4.6 if _shown == 5 else 0.3), minf(1.0, delta * 3.0))
	_sky.hour = _hour


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Game.go("title")


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(Ui.INK, 0.34))
	Ui.big(self, Vector2(320, 96), tr("PHASES_TITLE"), Ui.GOLD)
	var open := Save.unlocked(_shown)
	var text := tr("PHASE_%d_INFO" % (_shown + 1))
	if not open:
		text = tr("PHASE_LOCKED")
		if Save.best_stars(_shown - 1) > 0:
			text = tr("PHASE_GATE") % Save.missing_stars(_shown)
	var lines := Ui.balance(text, 420.0)
	var box := Rect2(100, 266, 440, 44)
	Ui.panel(self, box, Color(Ui.NAVY, 0.94), Ui.LINE)
	for i in lines.size():
		Ui.small(self, Vector2(320, box.position.y + 26 - (lines.size() - 1) * 7 + i * 14), lines[i], Ui.CREAM if open else Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER, false)
