extends Node
## Lê teclado e controles e entrega o estado de cada jogador já resolvido.
##
## Cada jogador tem uma origem: o teclado inteiro (solo), metade do teclado
## (dupla) ou um controle. O resto do jogo só pergunta "o jogador 1 apertou
## ação?", sem saber de onde veio.

enum Btn { ACT, DASH, THROW }

const NONE := -1
const KEYS_ALL := 100
const KEYS_LEFT := 101
const KEYS_RIGHT := 102

## Shift da direita é uma tecla diferente do Shift da esquerda.
const RIGHT := 1 << 28
const RIGHT_SHIFT := KEY_SHIFT | RIGHT

const DEADZONE := 0.28

const DEFAULT_KEYS := {
	"left": {
		"up": [KEY_W], "down": [KEY_S], "left": [KEY_A], "right": [KEY_D],
		"act": [KEY_SPACE, KEY_E], "dash": [KEY_SHIFT], "throw": [KEY_Q, KEY_F],
	},
	"right": {
		"up": [KEY_UP], "down": [KEY_DOWN], "left": [KEY_LEFT], "right": [KEY_RIGHT],
		"act": [KEY_ENTER, KEY_KP_0], "dash": [RIGHT_SHIFT, KEY_KP_PERIOD],
		"throw": [KEY_PERIOD, KEY_KP_ENTER],
	},
	# Só no solo: quem joga com as setas usa Z, X e C; com WASD, a outra mão pode ficar em J, K e L.
	"solo": {"act": [KEY_Z, KEY_J], "dash": [KEY_X, KEY_K], "throw": [KEY_C, KEY_L]},
}

const PAD := {
	"act": [JOY_BUTTON_A],
	"dash": [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER],
	"throw": [JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER],
}
const ACTIONS: Array[String] = ["act", "dash", "throw"]

var sources: Array[int] = [KEYS_ALL, NONE]
## Nos testes, um robô ocupa o lugar do jogador: objeto com `move`, `act`, `dash` e `throw`.
var bots: Array = [null, null]
## O último aparelho usado decide se as dicas mostram tecla ou botão.
var using_pad := false
## O cursor some quando se joga com teclas ou controle e volta quando o mouse anda.
var using_mouse := true

var _keys: Dictionary = {}
var _move: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _now: Array = [[false, false, false], [false, false, false]]
var _before: Array = [[false, false, false], [false, false, false]]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -1000
	_setup_ui_actions()
	Input.joy_connection_changed.connect(_on_joy_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_keys.clear()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.echo:
			return
		if event.pressed and (event.physical_keycode == KEY_F11 or (event.alt_pressed and event.physical_keycode == KEY_ENTER)):
			get_viewport().set_input_as_handled()
			if not OS.has_feature("web"):
				Save.set_setting("fullscreen", not Save.setting("fullscreen"))
			return
		var code := key_code(event)
		if event.pressed:
			_keys[code] = true
			using_pad = false
			_show_mouse(false)
		else:
			_keys.erase(code)
			if event.physical_keycode == KEY_SHIFT and event.location == KEY_LOCATION_UNSPECIFIED:
				# Alguns navegadores não dizem de que lado foi: solta os dois.
				_keys.erase(RIGHT_SHIFT)
	elif event is InputEventJoypadButton and event.pressed:
		using_pad = true
		_show_mouse(false)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.6:
		using_pad = true
		_show_mouse(false)
	elif event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative != Vector2.ZERO):
		_show_mouse(true)


func _physics_process(_delta: float) -> void:
	for p in 2:
		_before[p] = _now[p].duplicate()
		if bots[p] != null:
			_move[p] = bots[p].move
			_now[p] = [bots[p].act, bots[p].dash, bots[p].throw]
			continue
		var read := _read(sources[p])
		_move[p] = read.move
		_now[p] = read.buttons


## Direção desejada, com tamanho de 0 a 1.
func move(player: int) -> Vector2:
	return _move[player]


func held(player: int, button: Btn) -> bool:
	return _now[player][button]


func pressed(player: int, button: Btn) -> bool:
	return _now[player][button] and not _before[player][button]


## Limpa o estado para um botão apertado no menu não virar ação na fase.
func flush() -> void:
	for p in 2:
		_now[p] = [true, true, true]
		_before[p] = [true, true, true]


func rumble(player: int, weak: float, strong: float, seconds: float) -> void:
	var source := sources[player]
	if source >= 0 and source < 8 and Save.setting("rumble"):
		Input.start_joy_vibration(source, weak, strong, seconds)


## Texto curto do botão, para as dicas na tela.
func label(player: int, action: String) -> String:
	var source := sources[player]
	if source >= 0 and source < 8:
		return {"act": "A", "dash": "B", "throw": "X"}[action]
	var side := "right" if source == KEYS_RIGHT else "left"
	return key_name(keys(side, action)[0])


func keys(side: String, action: String) -> Array:
	var custom: Dictionary = Save.setting("keys")
	var id := side + "." + action
	if custom.has(id):
		return [int(custom[id])]
	return DEFAULT_KEYS[side][action]


func key_code(event: InputEventKey) -> int:
	var code := event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if code == KEY_SHIFT and event.location == KEY_LOCATION_RIGHT:
		return code | RIGHT
	return code


func key_name(code: int) -> String:
	match code:
		KEY_SPACE: return tr("KEY_SPACE")
		KEY_SHIFT: return "Shift"
		RIGHT_SHIFT: return tr("KEY_RSHIFT")
		KEY_ENTER: return "Enter"
		KEY_PERIOD: return tr("KEY_DOT")
		KEY_KP_0: return "Num 0"
	# O navegador não sabe dizer qual letra está em cada posição do teclado.
	var knows := not DisplayServer.get_name() in ["headless", "web"]
	var shown := DisplayServer.keyboard_get_keycode_from_physical(code) if knows else code
	return OS.get_keycode_string(shown if shown != KEY_NONE else code)


## Passar o mouse por cima escolhe o botão, mas só se for a pessoa mexendo o mouse: um
## menu que abre embaixo do cursor parado não rouba a escolha de quem usa teclas.
func follow_mouse(control: Control) -> void:
	control.mouse_entered.connect(func() -> void:
		if using_mouse and control.focus_mode != Control.FOCUS_NONE:
			control.grab_focus())


## Distribui os aparelhos conforme o número de jogadores e os controles ligados.
func assign(players: int) -> void:
	var pads := Input.get_connected_joypads().filter(func(id: int) -> bool: return id < 8)
	if players == 1:
		sources = [KEYS_ALL, NONE]
		if using_pad and not pads.is_empty():
			sources[0] = pads[0]
	elif pads.size() >= 2:
		sources = [pads[0], pads[1]]
	elif pads.size() == 1:
		sources = [KEYS_ALL, pads[0]]
	else:
		sources = [KEYS_LEFT, KEYS_RIGHT]


func _read(source: int) -> Dictionary:
	var dir := Vector2.ZERO
	var buttons := [false, false, false]
	if source == NONE:
		return {"move": dir, "buttons": buttons}
	if source < 8:
		dir = Vector2(Input.get_joy_axis(source, JOY_AXIS_LEFT_X), Input.get_joy_axis(source, JOY_AXIS_LEFT_Y))
		dir = Vector2.ZERO if dir.length() < DEADZONE else dir
		var pad := Vector2(
			int(Input.is_joy_button_pressed(source, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(source, JOY_BUTTON_DPAD_LEFT)),
			int(Input.is_joy_button_pressed(source, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(source, JOY_BUTTON_DPAD_UP)))
		if pad != Vector2.ZERO:
			dir = pad
		for i in 3:
			for button: int in PAD[ACTIONS[i]]:
				buttons[i] = buttons[i] or Input.is_joy_button_pressed(source, button)
		buttons[Btn.DASH] = buttons[Btn.DASH] or Input.get_joy_axis(source, JOY_AXIS_TRIGGER_RIGHT) > 0.5
		buttons[Btn.THROW] = buttons[Btn.THROW] or Input.get_joy_axis(source, JOY_AXIS_TRIGGER_LEFT) > 0.5
		# No solo, o teclado continua valendo mesmo com controle ligado.
		if sources[1] == NONE:
			var extra := _read(KEYS_ALL)
			if dir == Vector2.ZERO:
				dir = extra.move
			for i in 3:
				buttons[i] = buttons[i] or extra.buttons[i]
		return {"move": dir.limit_length(1.0), "buttons": buttons}
	var sides: Array = ["left", "right"] if source == KEYS_ALL else (["left"] if source == KEYS_LEFT else ["right"])
	for side: String in sides:
		dir.x += int(_any(keys(side, "right"))) - int(_any(keys(side, "left")))
		dir.y += int(_any(keys(side, "down"))) - int(_any(keys(side, "up")))
		for i in 3:
			buttons[i] = buttons[i] or _any(keys(side, ACTIONS[i]))
	if source == KEYS_ALL:
		for i in 3:
			buttons[i] = buttons[i] or _any(DEFAULT_KEYS.solo[ACTIONS[i]])
		# Sozinho no teclado, um controle ligado também comanda.
		for id in Input.get_connected_joypads():
			if id >= 8 or id in sources:
				continue
			var pad_state := _read_pad_plain(id)
			if dir == Vector2.ZERO:
				dir = pad_state.move
			for i in 3:
				buttons[i] = buttons[i] or pad_state.buttons[i]
	return {"move": dir.limit_length(1.0), "buttons": buttons}


func _read_pad_plain(id: int) -> Dictionary:
	var dir := Vector2(Input.get_joy_axis(id, JOY_AXIS_LEFT_X), Input.get_joy_axis(id, JOY_AXIS_LEFT_Y))
	if dir.length() < DEADZONE:
		dir = Vector2.ZERO
	var pad := Vector2(
		int(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_LEFT)),
		int(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_UP)))
	var buttons := [false, false, false]
	for i in 3:
		for button: int in PAD[ACTIONS[i]]:
			buttons[i] = buttons[i] or Input.is_joy_button_pressed(id, button)
	buttons[Btn.DASH] = buttons[Btn.DASH] or Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	buttons[Btn.THROW] = buttons[Btn.THROW] or Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT) > 0.5
	return {"move": pad if pad != Vector2.ZERO else dir, "buttons": buttons}


func _show_mouse(on: bool) -> void:
	if using_mouse != on:
		using_mouse = on
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_HIDDEN


func _any(codes: Array) -> bool:
	for code: int in codes:
		if _keys.has(code):
			return true
	return false


## WASD também navega nos menus, além das setas. No controle, o Godot só liga o
## direcional: confirmar com A, voltar com B e pausar com Start ficam por nossa conta.
func _setup_ui_actions() -> void:
	var extra := {
		"ui_up": KEY_W, "ui_down": KEY_S, "ui_left": KEY_A, "ui_right": KEY_D,
	}
	for action: String in extra:
		var event := InputEventKey.new()
		event.physical_keycode = extra[action]
		InputMap.action_add_event(action, event)
	InputMap.add_action("pause")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("pause", esc)
	var buttons := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B, "pause": JOY_BUTTON_START}
	for action: String in buttons:
		var button := InputEventJoypadButton.new()
		button.button_index = buttons[action]
		button.device = -1
		InputMap.action_add_event(action, button)


func _on_joy_changed(device: int, connected: bool) -> void:
	if not connected and device in sources and Game.has_method("on_pad_lost"):
		Game.on_pad_lost()
