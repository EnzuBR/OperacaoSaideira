extends Node2D
## Amanheceu. Cena curta depois da última fase.

const SHEET := "res://art/atores/%s.png"
## Segundo em que cada frase aparece.
const LINES := [[1.5, "ENDING_1"], [5.0, "ENDING_2"], [8.5, "ENDING_3"], [12.0, "ENDING_4"], [16.0, "ENDING_5"], [21.0, "ENDING_6"]]
## Os convidados já dormiram quando a cena começa.
const SLEEPERS: Array[Vector2] = [Vector2(462, 116), Vector2(97, 170), Vector2(222, 256)]
const LEFTOVERS: Array[Vector2] = [
	Vector2(66, 268), Vector2(158, 256), Vector2(360, 286), Vector2(388, 176), Vector2(128, 292),
	Vector2(508, 214), Vector2(290, 160), Vector2(590, 176), Vector2(414, 242), Vector2(30, 206),
]
const DOOR := Vector2(604, 112)
const UNCLE_STOP := Vector2(392, 240)
const FAINT := 24.0
const END := 28.5

var _time := 0.0
var _line := -1
var _shown := 0.0
var _host: Sprite2D
var _girl: Sprite2D
var _uncle: Sprite2D
var _text := Node2D.new()
var _bottles: Array[Item] = []
var _startled := false
var _fainted := false
var _leaving := false

@onready var _sky: Backdrop = $Backdrop
@onready var _mess: Node2D = $Mess
@onready var _cast: Node2D = $Cast
@onready var _fx: Fx = $Fx


func _ready() -> void:
	Audio.music("sofrencia")
	_sky.hour = 28.6
	for i in LEFTOVERS.size():
		_bottles.append(Item.make(Item.Kind.EMPTY))
	_host = _actor("anfitriao", Vector2(294, 234), 15, 2)
	if Game.players == 2:
		_girl = _actor("moca", Vector2(350, 228), 14, 2)
	# Os dois que não acharam a porta.
	_actor("conv_3", Vector2(462, 157), 4, 1, 6.0)
	_actor("conv_5", Vector2(97, 210), 0, 1, 16.0)
	_actor("caramelo", Vector2(208, 272), 5, 1, 0.0, 54.0)
	_uncle = _actor("tio", DOOR, 0, 1)
	_uncle.visible = false
	_sky.shine_on(_cast)
	_mess.draw.connect(_draw_mess)
	var front := CanvasLayer.new()
	front.add_child(_text)
	add_child(front)
	_text.draw.connect(_draw_text)


## `sink` e `foot` em pixels: quanto o corpo desce, e onde ficam os pés na célula.
func _actor(look: String, at: Vector2, frame: int, rows: int, sink: float = 0.0, foot: float = 90.0) -> Sprite2D:
	var actor := Sprite2D.new()
	actor.texture = load(SHEET % look)
	actor.centered = false
	actor.offset = Vector2(-36, -foot + sink)
	actor.scale = Vector2.ONE * Ui.PX
	actor.hframes = 8
	actor.vframes = rows
	actor.frame = frame
	actor.position = at
	_cast.add_child(actor)
	return actor


func _process(delta: float) -> void:
	_time += delta
	_shown += delta
	_sky.hour = minf(30.0, 28.6 + _time * 0.085)
	for i in LINES.size():
		if _time >= LINES[i][0] and i > _line:
			_line = i
			_shown = 0.0
			if i == 5:
				Audio.voice("tio")
	# Cada um ronca no seu tempo.
	for i in SLEEPERS.size():
		if fposmod(_time + i * 0.8, 2.4) < delta:
			_fx.word(SLEEPERS[i], "z", Ui.MUTED, false, 1.7)
	if _time > 2.0 and randf() < delta * 0.45:
		Audio.play("passaro", -13.0, randf_range(0.9, 1.12))
	_walk_uncle()
	if _time > FAINT and not _fainted:
		_faint()
	if _time > END:
		_leave()
	_text.queue_redraw()


## O tio volta pela porta quando a frase dele está chegando.
func _walk_uncle() -> void:
	var way := clampf((_time - 16.5) / 4.2, 0.0, 1.0)
	if way <= 0.0:
		return
	if not _uncle.visible:
		_uncle.visible = true
		_sky.open_door()
		Audio.play("tique")
	_uncle.position = DOOR.lerp(UNCLE_STOP, way)
	_uncle.flip_h = true
	_uncle.frame = [0, 1, 0, 2][int(_time * 7.0) % 4] if way < 1.0 else 3
	if _time > 21.0 and not _startled:
		_startled = true
		_host.frame = 0
		if _girl != null:
			_girl.frame = 0
		_fx.word(_host.position + Vector2(0, -62), "!", Ui.CORAL, true, 1.4)


func _faint() -> void:
	_fainted = true
	for one: Sprite2D in [_host, _girl]:
		if one == null:
			continue
		# Cai duro, de costas.
		one.frame = 7
		one.rotation = -PI / 2.0
		one.offset = Vector2(-36, -54)
		one.position += Vector2(-16, 6)
		_fx.dust(one.position)
		_fx.dust(one.position + Vector2(-20, 0))
	Audio.play("bonk")
	Audio.play("eee", -4.0)


func _unhandled_input(event: InputEvent) -> void:
	if _time > 1.0 and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed)):
		_leave()


func _leave() -> void:
	if not _leaving:
		_leaving = true
		Game.go("credits")


## O que ficou no chão: papel picado e casco.
func _draw_mess() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 24
	_mess.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
	for i in 190:
		var at := Vector2(luck.randf_range(6, 954), luck.randf_range(168, 450)).round()
		var tone: Color = [Ui.MINT, Ui.GOLD, Ui.CORAL, Ui.CREAM, Color("6fa8ff")][luck.randi() % 5]
		_mess.draw_rect(Rect2(at, Vector2(luck.randi_range(2, 5), luck.randi_range(2, 3))), Color(tone, 0.75))
	_mess.draw_set_transform(Vector2.ZERO)
	for i in LEFTOVERS.size():
		var tilt := PI / 2.0 if i % 2 == 0 else -PI / 2.0
		_mess.draw_texture_rect(Npc.SHADOW, Rect2(LEFTOVERS[i] + Vector2(-11, -3), Vector2(22, 6)), false)
		_bottles[i].draw(_mess, LEFTOVERS[i] + Vector2(-10.0 * signf(tilt), -3), tilt)


func _draw_text() -> void:
	_text.draw_rect(Rect2(0, 0, 960, 21), Ui.INK)
	_text.draw_rect(Rect2(0, 456, 960, 84), Ui.INK)
	if _line < 0:
		return
	var alpha := clampf(_shown * 3.0, 0.0, 1.0)
	Ui.big(_text, Vector2(Ui.MIDDLE, 507), tr(LINES[_line][1]), Color(Ui.GOLD if _line == 5 else Ui.CREAM, alpha), HORIZONTAL_ALIGNMENT_CENTER, false)
