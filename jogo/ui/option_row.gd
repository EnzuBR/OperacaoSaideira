class_name OptionRow
extends Control
## Uma linha de opção: volume, liga e desliga, escolha ou tecla.

signal changed(value: Variant)

enum Kind { BAR, TOGGLE, CHOICE, KEY }

const SIZE := Vector2(456, 27)
## Onde começam os dez tracinhos do volume, e o passo entre eles.
const BAR_X := 284.0
const BAR_STEP := 16.0

var kind := Kind.TOGGLE
var label := ""
var value: Variant
## Só para CHOICE: valores possíveis e o texto de cada um.
var choices: Array = []
var names: Array[String] = []
## Só para KEY: esperando a pessoa apertar uma tecla.
var listening := false


static func make(what: Kind, text: String, start: Variant, on_change: Callable) -> OptionRow:
	var row := OptionRow.new()
	row.kind = what
	row.label = text
	row.value = start
	row.changed.connect(on_change)
	return row


func _init() -> void:
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_ALL


func _ready() -> void:
	focus_entered.connect(func() -> void:
		Audio.play("foco", -10.0)
		queue_redraw())
	focus_exited.connect(func() -> void:
		listening = false
		queue_redraw())
	Controls.follow_mouse(self)


## Para a opção que também muda por fora, como a tela cheia pelo F11.
func follow(key: String) -> void:
	value = Save.setting(key)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if listening:
		if event is InputEventKey and event.pressed and not event.echo:
			accept_event()
			listening = false
			if event.physical_keycode != KEY_ESCAPE:
				_change(Controls.key_code(event))
			queue_redraw()
		return
	if event.is_action_pressed("ui_left", true):
		_step(-1)
		accept_event()
	elif event.is_action_pressed("ui_right", true):
		_step(1)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		_press()
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if kind == Kind.BAR and event.position.x > BAR_X - 16.0:
			_change(clampf(roundf((event.position.x - BAR_X) / BAR_STEP) / 10.0, 0.0, 1.0))
		else:
			_press()
		accept_event()


func _press() -> void:
	match kind:
		Kind.KEY:
			listening = true
			queue_redraw()
		Kind.BAR: pass
		_: _step(1)


func _step(way: int) -> void:
	match kind:
		Kind.BAR: _change(clampf(snappedf(float(value) + way * 0.1, 0.1), 0.0, 1.0))
		Kind.TOGGLE: _change(not value)
		Kind.CHOICE: _change(choices[posmod(choices.find(value) + way, choices.size())])


func _change(new_value: Variant) -> void:
	value = new_value
	Audio.play("clique", -4.0)
	changed.emit(value)
	queue_redraw()


func _draw() -> void:
	var on := has_focus()
	Ui.panel(self, Rect2(Vector2.ZERO, size), Color("22345c") if on else Ui.PANEL, Ui.GOLD if on else Ui.LINE)
	Ui.small(self, Vector2(12, 19), tr(label), Ui.CREAM if on else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT, false)
	var right := size.x - 12.0
	match kind:
		Kind.BAR:
			for i in 10:
				var lit := float(value) * 10.0 > i + 0.05
				draw_rect(Rect2(BAR_X + i * BAR_STEP, 8, 13, 11), Ui.GOLD if lit else Ui.LINE)
				if lit:
					draw_rect(Rect2(BAR_X + i * BAR_STEP, 8, 13, 2), Color("ffe6b0"))
		Kind.TOGGLE:
			Ui.small(self, Vector2(right, 19), tr("ON") if value else tr("OFF"), Ui.MINT if value else Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, false)
		Kind.CHOICE:
			Ui.small(self, Vector2(right, 19), "← %s →" % tr(names[maxi(0, choices.find(value))]), Ui.MINT, HORIZONTAL_ALIGNMENT_RIGHT, false)
		Kind.KEY:
			Ui.small(self, Vector2(right, 19), tr("PRESS_KEY") if listening else Controls.key_name(int(value)), Ui.GOLD if listening else Ui.MINT, HORIZONTAL_ALIGNMENT_RIGHT, false)
