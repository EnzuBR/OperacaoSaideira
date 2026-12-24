class_name PausePanel
extends Control
## Pausa. A música continua, abafada, como se fosse atrás da porta.

var _menu: Menu


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Audio.muffle(true)
	Audio.play("pausa")
	_build()


func _build() -> void:
	_menu = Menu.new()
	_menu.position = Vector2(236, 118)
	_menu.back.connect(_resume)
	_menu.add("RESUME", _resume)
	_menu.add("RETRY", func() -> void: Game.retry())
	_menu.add("OPTIONS", _options)
	_menu.add("LEAVE_PARTY", func() -> void: Game.go("title" if Game.run != null else "phases"))
	add_child(_menu)
	_menu.ready_up()
	queue_redraw()


func _options() -> void:
	_menu.queue_free()
	var panel := OptionsPanel.new()
	panel.closed.connect(_build)
	add_child(panel)
	queue_redraw()


func _resume() -> void:
	get_tree().paused = false
	Controls.flush()
	var party := Party.now
	Audio.muffle(party != null and not party.music_on())
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and is_instance_valid(_menu) and _menu.is_inside_tree():
		get_viewport().set_input_as_handled()
		_resume()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(Ui.INK, 0.72))
	if is_instance_valid(_menu) and not _menu.is_queued_for_deletion():
		Ui.big(self, Vector2(320, 100), tr("PAUSED"), Ui.GOLD)
