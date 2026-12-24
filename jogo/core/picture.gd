extends Node
## Leva o desenho do jogo, de 960 x 540, para o tamanho da janela.
##
## Em 1080p e 4K a conta é exata. Nos outros monitores, ampliar repetindo pontos deixaria
## uns mais gordos que outros, e tudo tremeria ao andar. Por isso a janela não mostra o jogo
## direto: ele vira a textura de uma segunda tela, ampliada por `picture.gdshader`.

const BASE := Vector2(960, 540)
const SHADER := preload("res://core/picture.gdshader")

var _view: RID
var _canvas: RID
var _picture: RID
var _material := ShaderMaterial.new()
var _shown := Vector2i.ZERO
var _exact := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_material.shader = SHADER
	_view = RenderingServer.viewport_create()
	RenderingServer.viewport_set_active(_view, true)
	RenderingServer.viewport_set_disable_3d(_view, true)
	RenderingServer.viewport_set_update_mode(_view, RenderingServer.VIEWPORT_UPDATE_ALWAYS)
	RenderingServer.viewport_set_clear_mode(_view, RenderingServer.VIEWPORT_CLEAR_ALWAYS)
	_canvas = RenderingServer.canvas_create()
	RenderingServer.viewport_attach_canvas(_view, _canvas)
	_picture = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_picture, _canvas)
	RenderingServer.canvas_item_set_material(_picture, _material.get_rid())
	RenderingServer.canvas_item_set_default_texture_filter(_picture, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR)
	# Filho é desenhado antes do pai: a tela ampliada sempre mostra o quadro atual.
	var game := get_window().get_viewport_rid()
	RenderingServer.viewport_set_parent_viewport(game, _view)
	RenderingServer.viewport_set_update_mode(game, RenderingServer.VIEWPORT_UPDATE_ALWAYS)


func _exit_tree() -> void:
	for part: RID in [_picture, _canvas, _view]:
		if part.is_valid():
			RenderingServer.free_rid(part)


func _process(_delta: float) -> void:
	var window := get_window()
	# A janela se religa sozinha ao monitor quando muda de tamanho.
	RenderingServer.viewport_attach_to_screen(window.get_viewport_rid(), Rect2(), DisplayServer.INVALID_WINDOW_ID)
	var exact: bool = Save.setting("exact")
	if (window.size == _shown and exact == _exact) or window.size.x < 2:
		return
	_shown = window.size
	_exact = exact
	var room := Vector2(_shown)
	var times := minf(room.x / BASE.x, room.y / BASE.y)
	if exact and times >= 1.0:
		times = floorf(times)
	var size := (BASE * times).floor()
	_material.set_shader_parameter("times", size / BASE)
	RenderingServer.viewport_set_size(_view, _shown.x, _shown.y)
	RenderingServer.canvas_item_clear(_picture)
	RenderingServer.canvas_item_add_texture_rect(_picture, Rect2(((room - size) / 2.0).floor(), size), window.get_texture().get_rid())
	RenderingServer.viewport_attach_to_screen(_view, Rect2(Vector2.ZERO, room), DisplayServer.MAIN_WINDOW_ID)
	# O mouse usa a conta da própria janela: tem que ser a mesma daqui.
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if exact else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
