extends Control
## Tela de abertura: a laje de longe, com a festa já rolando.

const LOGO := preload("res://art/logo.png")
const BACK := preload("res://art/cenario/titulo.png")
const GLOW := preload("res://art/cenario/brilho.png")
const EMBERS := preload("res://art/cenario/luz.png")
## Lâmpadas pintadas no fundo, para piscarem no ritmo.
const BULBS: Array[Vector2] = [
	Vector2(585, 69), Vector2(621, 77), Vector2(660, 89), Vector2(679, 74), Vector2(700, 95), Vector2(741, 96),
	Vector2(751, 57), Vector2(782, 92), Vector2(812, 30), Vector2(866, 95), Vector2(901, 98), Vector2(929, 88), Vector2(954, 75),
]
## Em unidades da festa, porque é assim que as partículas contam.
const COALS := Vector2(570, 196)

var _menu: Menu
var _players: Button
var _endless: Button
var _fx := Fx.new()
var _glow := Node2D.new()
var _time := 0.0
var _start := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	add_child(_fx)
	Audio.music("pagode", 2.0)
	_build()


func _build() -> void:
	_menu = Menu.new()
	_menu.position = Vector2(54, 206)
	_menu.add("PLAY", func() -> void: Game.go("phases"))
	_players = _menu.add("PLAYERS_%d" % Game.players, _toggle_players)
	_endless = _menu.add("ENDLESS", func() -> void: Game.start_endless(), Save.endless_unlocked())
	if not Save.endless_unlocked():
		_show_lock(_endless)
	_menu.add("OPTIONS", _options)
	_menu.add("CREDITS", func() -> void: Game.go("credits"))
	if not OS.has_feature("web"):
		_menu.add("QUIT_GAME", func() -> void: get_tree().quit())
	add_child(_menu)
	_menu.ready_up(_start)


## Trancado não aperta, mas aceita o foco: é parando em cima que se lê como abrir.
func _show_lock(button: Button) -> void:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Ui.GOLD
	ring.set_border_width_all(2)
	ring.anti_aliasing = false
	button.add_theme_stylebox_override("focus", ring)
	button.focus_mode = Control.FOCUS_ALL


func _toggle_players() -> void:
	Game.players = 3 - Game.players
	_players.text = "PLAYERS_%d" % Game.players


func _options() -> void:
	_start = 3
	_menu.queue_free()
	var panel := OptionsPanel.new()
	panel.closed.connect(_build)
	add_child(panel)


func _process(delta: float) -> void:
	_time += delta
	if randf() < delta * 7.0:
		_fx.ember(COALS)
	if randf() < delta * 3.5:
		_fx.smoke(COALS + Vector2(randf_range(-26, 20), -10), 0.1)
	queue_redraw()
	_glow.queue_redraw()


## Uma linha de ajuda para o botão em foco.
func _hint() -> String:
	if not is_instance_valid(_menu):
		return ""
	if _players.has_focus():
		Controls.assign(Game.players)
		return _describe(0) if Game.players == 1 else "%s   |   %s" % [_describe(0), _describe(1)]
	if _endless.has_focus():
		if not Save.endless_unlocked():
			return tr("ENDLESS_LOCKED")
		var best: Dictionary = Save.data.endless[str(Game.players)]
		return tr("ENDLESS_BEST") % [best.round, best.score] if int(best.round) > 0 else ""
	return ""


func _describe(player: int) -> String:
	var source := Controls.sources[player]
	var who := "%d: " % (player + 1) if Game.players == 2 else ""
	if source >= 0 and source < 8:
		return who + "%s, A, B, X" % tr("STICK")
	var side := "right" if source == Controls.KEYS_RIGHT else "left"
	var moves := tr("ARROWS") if side == "right" else "WASD"
	return who + "%s, %s, %s, %s" % [moves, Controls.label(player, "act"), Controls.label(player, "dash"), Controls.label(player, "throw")]


func _draw() -> void:
	draw_texture(BACK, Vector2.ZERO)
	# Escurece a esquerda para o menu respirar.
	for i in 12:
		draw_rect(Rect2(i * 32, 0, 32, 540), Color(Ui.INK, 0.42 - i * 0.035))
	draw_texture(LOGO, Vector2(36, 34 + roundf(sin(_time * 1.6) * 2.5)))
	var hint := _hint()
	if not hint.is_empty():
		Ui.small(self, Vector2(54, 512), hint, Ui.MINT, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_glow() -> void:
	var beat := int(Audio.beat())
	for i in BULBS.size():
		var bright := 0.36 + 0.16 * sin(_time * 1.3 + i * 1.7) + 0.2 * float((i + beat) % 2 == 0) * Audio.pulse(2.0)
		_glow.draw_texture(GLOW, BULBS[i] - Vector2(24, 24), Color(1.0, 0.7, 0.34, bright))
	var flick := 0.5 + 0.12 * sin(_time * 11.0) + 0.08 * sin(_time * 23.0)
	_glow.draw_texture(EMBERS, COALS * Ui.UNIT - Vector2(96, 48), Color(1.0, 0.42, 0.16, flick * 0.7))
