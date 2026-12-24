extends Control
## Créditos e licenças do que veio de fora.

const LOGO := preload("res://art/logo.png")
const AUTHOR := "Enzo Ristori"

var _menu: Menu
var _licenses: RichTextLabel

@onready var _sky: Skyline = $Skyline


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Audio.music("pagode", 2.0)
	_sky.hour = 29.6 if Save.best_stars(5) > 0 else 21.0
	_front()


func _front() -> void:
	_menu = Menu.new()
	_menu.position = Vector2(354, 430)
	_menu.back.connect(func() -> void: Game.go("title"))
	_menu.add("CREDITS_LICENSES", _show_licenses)
	_menu.add("BACK", func() -> void: Game.go("title"))
	add_child(_menu)
	_menu.ready_up(1)
	queue_redraw()


func _show_licenses() -> void:
	_menu.queue_free()
	_licenses = RichTextLabel.new()
	_licenses.position = Vector2(90, 40)
	_licenses.size = Vector2(780, 420)
	_licenses.focus_mode = Control.FOCUS_NONE
	_licenses.add_theme_font_override("normal_font", Ui.SMALL)
	_licenses.add_theme_font_size_override("normal_font_size", Ui.SMALL_SIZE)
	_licenses.text = "Godot Engine\n\n%s\n\nJersey 20, Jersey 25\n\n%s" % [Engine.get_license_text(), FileAccess.get_file_as_string("res://fonts/Jersey-OFL.txt")]
	add_child(_licenses)
	_menu = Menu.new()
	_menu.position = Vector2(354, 478)
	var leave := func() -> void:
		_licenses.queue_free()
		_menu.queue_free()
		_front()
	_menu.back.connect(leave)
	_menu.add("BACK", leave)
	add_child(_menu)
	_menu.ready_up()
	queue_redraw()


func _process(delta: float) -> void:
	if is_instance_valid(_licenses):
		var way := Input.get_axis("ui_up", "ui_down")
		_licenses.get_v_scroll_bar().value += way * delta * 330.0


func _draw() -> void:
	draw_rect(Ui.SCREEN, Color(Ui.INK, 0.5 if not is_instance_valid(_licenses) else 0.9))
	if is_instance_valid(_licenses) and not _licenses.is_queued_for_deletion():
		return
	draw_texture(LOGO, Vector2(roundf(Ui.MIDDLE - LOGO.get_width() / 2.0), 52))
	Ui.small(self, Vector2(Ui.MIDDLE, 226), tr("CREDITS_BY"), Ui.MUTED)
	Ui.huge(self, Vector2(Ui.MIDDLE, 264), AUTHOR, Ui.CREAM)
	Ui.small(self, Vector2(Ui.MIDDLE, 314), tr("CREDITS_MADE"), Ui.MUTED)
	Ui.small(self, Vector2(Ui.MIDDLE, 338), tr("CREDITS_FONT"), Ui.MUTED)
	Ui.small(self, Vector2(Ui.MIDDLE, 386), tr("CREDITS_THANKS"), Ui.MINT)
