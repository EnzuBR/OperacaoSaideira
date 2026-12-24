class_name OptionsPanel
extends Control
## Opções, com uma segunda página para trocar as teclas.

signal closed

const ACTIONS: Array[String] = ["up", "down", "left", "right", "act", "dash", "throw"]

var _list: Menu
var _title := "OPTIONS"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_main_page()


func _draw() -> void:
	draw_rect(Ui.SCREEN, Color(Ui.INK, 0.86))
	Ui.huge(self, Vector2(Ui.MIDDLE, _list.position.y - 20), tr(_title), Ui.GOLD)


func _page(title: String) -> Menu:
	if is_instance_valid(_list):
		_list.queue_free()
	_title = title
	queue_redraw()
	_list = Menu.new()
	_list.add_theme_constant_override("separation", 6)
	_list.position = Vector2(252, 90)
	_list.custom_minimum_size.x = OptionRow.SIZE.x
	add_child(_list)
	return _list


## Centraliza a página na tela depois que todas as linhas entraram.
func _settle(list: Menu) -> void:
	list.position.y = roundf((570.0 - list.get_combined_minimum_size().y) / 2.0)
	list.ready_up()
	queue_redraw()


func _main_page() -> void:
	var list := _page("OPTIONS")
	list.back.connect(_leave)
	_row(list, OptionRow.Kind.BAR, "OPT_VOLUME", "volume")
	_row(list, OptionRow.Kind.BAR, "OPT_MUSIC", "music")
	_row(list, OptionRow.Kind.BAR, "OPT_EFFECTS", "effects")
	_row(list, OptionRow.Kind.BAR, "OPT_SHAKE", "shake")
	_row(list, OptionRow.Kind.TOGGLE, "OPT_RUMBLE", "rumble")
	if not OS.has_feature("web"):
		var full := _row(list, OptionRow.Kind.TOGGLE, "OPT_FULLSCREEN", "fullscreen")
		Save.changed.connect(full.follow.bind("fullscreen"))
	_row(list, OptionRow.Kind.TOGGLE, "OPT_SHARP", "exact")
	_row(list, OptionRow.Kind.TOGGLE, "OPT_CALM", "calm")
	var lang := _row(list, OptionRow.Kind.CHOICE, "OPT_LANG", "lang")
	lang.choices = ["pt_BR", "en"]
	lang.names = ["Português", "English"]
	lang.value = TranslationServer.get_locale() if TranslationServer.get_locale() in lang.choices else "en"
	list.add("OPT_KEYS", _keys_page.bind("left"))
	list.add("BACK", _leave)
	_settle(list)


func _row(list: Menu, kind: OptionRow.Kind, text: String, key: String) -> OptionRow:
	var row := OptionRow.make(kind, text, Save.setting(key), func(value: Variant) -> void:
		Save.set_setting(key, value)
		queue_redraw()
		for child in list.get_children():
			child.queue_redraw())
	list.add_child(row)
	return row


func _keys_page(side: String) -> void:
	var list := _page("KEYS_LEFT_TITLE" if side == "left" else "KEYS_RIGHT_TITLE")
	list.back.connect(_main_page)
	for action in ACTIONS:
		var row := OptionRow.make(OptionRow.Kind.KEY, "KEY_" + action.to_upper(), Controls.keys(side, action)[0], func(code: Variant) -> void:
			var custom: Dictionary = Save.setting("keys").duplicate()
			custom[side + "." + action] = code
			Save.set_setting("keys", custom))
		list.add_child(row)
	list.add("KEYS_OTHER_SIDE", _keys_page.bind("right" if side == "left" else "left"))
	list.add("KEYS_RESET", func() -> void:
		Save.set_setting("keys", {})
		_keys_page(side))
	list.add("BACK", _main_page)
	_settle(list)


func _leave() -> void:
	closed.emit()
	queue_free()
