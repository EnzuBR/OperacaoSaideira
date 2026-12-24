class_name Menu
extends VBoxContainer
## Lista de botões que anda com teclado, controle e mouse.

signal back


func _init() -> void:
	add_theme_constant_override("separation", 5)
	alignment = BoxContainer.ALIGNMENT_CENTER


## Cria um botão. O texto é uma chave de tradução.
func add(text: String, action: Callable, enabled: bool = true) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(168, 26)
	button.pressed.connect(func() -> void:
		Audio.play("clique")
		action.call())
	button.focus_entered.connect(func() -> void: Audio.play("foco", -10.0))
	button.mouse_entered.connect(func() -> void:
		if enabled:
			button.grab_focus())
	add_child(button)
	return button


## Liga o último ao primeiro e escolhe onde começa.
func ready_up(start: int = 0) -> void:
	var usable: Array[Control] = []
	for child in get_children():
		if child is Control and child.focus_mode == Control.FOCUS_ALL and child.visible:
			usable.append(child)
	for i in usable.size():
		var above := usable[i - 1]
		var below := usable[(i + 1) % usable.size()]
		usable[i].focus_neighbor_top = usable[i].get_path_to(above)
		usable[i].focus_neighbor_bottom = usable[i].get_path_to(below)
		usable[i].focus_previous = usable[i].focus_neighbor_top
		usable[i].focus_next = usable[i].focus_neighbor_bottom
	if not usable.is_empty():
		usable[clampi(start, 0, usable.size() - 1)].grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_visible_in_tree():
		back.emit()
