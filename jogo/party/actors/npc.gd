class_name Npc
extends Node2D
## Base de todo mundo que não é jogador: anda desviando dos móveis, leva
## empurrão, fala e dança no ritmo.
##
## As folhas têm 8 quadros de 72 x 96, com os pés em (36, 90): 0 parado, 1 e 2 andando, 3 pose da pessoa,
## 4 a 6 o mesmo de costas, 7 a segunda pose.

const SHADOW := preload("res://art/cenario/sombra.png")

var party: Party
var sprite := Sprite2D.new()
var speed := 45.0
var walking := false
## Quadro fixo, ou -1 para parado e andando.
var pose := -1
var looking_up := false
var flip := false
## Quem está sentado não é empurrado e aparece mais baixo.
var seated := false
var sink := 0.0
var stagger := 0.0
var push := Vector2.ZERO
var voice := ""
## Balança no ritmo quando está parado.
var grooves := true
## Pulo de quem quer ser visto, em pixels.
var leap := 0.0

var _path := PackedVector2Array()
var _step := 0
var _phase := 0.0
var _offbeat := 0.0
var _speech: Speech
var _squash := Vector2.ONE
var _bumped_at: Dictionary = {}


func _ready() -> void:
	party = Party.now
	sprite.centered = false
	sprite.offset = Vector2(-36, -90)
	sprite.hframes = 8
	add_child(sprite)
	_offbeat = float(party.rng.randi_range(0, 1))
	party.crowd.append(self)
	setup()


func _exit_tree() -> void:
	if Party.now != null:
		party.crowd.erase(self)


func dress(look: String) -> void:
	sprite.texture = load("res://art/atores/%s.png" % look)


## Para cada tipo preparar o seu.
func setup() -> void:
	pass


func think(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 12.0))
	if party.state == Party.State.PLAYING:
		if stagger > 0.0:
			stagger = maxf(0.0, stagger - delta)
		think(delta)
		if walking and stagger <= 0.0:
			_advance(delta)
		_apply_push(delta)
	animate(delta)


# --- andar -------------------------------------------------------------------

func go_to(point: Vector2) -> void:
	_path = party.grid.path(position, point)
	_step = 0
	walking = not _path.is_empty()


func stop() -> void:
	walking = false


func arrived() -> bool:
	return not walking


func _advance(delta: float) -> void:
	var left := speed * delta
	while left > 0.0 and _step < _path.size():
		var way := _path[_step] - position
		var distance := way.length()
		if distance > 0.5:
			face(way)
		if distance <= left:
			position = _path[_step]
			left -= distance
			_step += 1
		else:
			position += way / distance * left
			left = 0.0
	if _step >= _path.size():
		walking = false


func face(way: Vector2) -> void:
	if absf(way.y) > absf(way.x) * 0.6:
		looking_up = way.y < 0.0
	else:
		looking_up = false
	if absf(way.x) > 0.3:
		flip = way.x < 0.0


func look_at_point(point: Vector2) -> void:
	face(point - position)


func _apply_push(delta: float) -> void:
	if push.length() < 4.0:
		push = Vector2.ZERO
		return
	var next := position + push * delta
	if party.grid.is_free(next) or not party.grid.is_free(position):
		position = next.clamp(Party.FLOOR.position, Party.FLOOR.end)
	push = push.move_toward(Vector2.ZERO, delta * 620.0)


# --- esbarrões ---------------------------------------------------------------

## Alguém encostou andando. Devolve verdadeiro se conta como esbarrão de verdade.
func nudge(player: Player) -> bool:
	var now := party.clock
	if now - float(_bumped_at.get(player.index, -10.0)) < 0.9:
		return false
	_bumped_at[player.index] = now
	_squash = Vector2(1.1, 0.92)
	on_nudge(player)
	return true


## Alguém bateu de arrancada.
func shove(player: Player, way: Vector2) -> void:
	_bumped_at[player.index] = party.clock
	stagger = 0.7
	push = way * 190.0
	_squash = Vector2(1.25, 0.78)
	on_shove(player, way)


func on_nudge(_player: Player) -> void:
	pass


func on_shove(_player: Player, _way: Vector2) -> void:
	pass


# --- falar e se mexer ----------------------------------------------------------

func say(text: String, seconds: float = 2.0, color: Color = Ui.INK) -> void:
	if is_instance_valid(_speech):
		_speech.queue_free()
	_speech = Speech.new()
	_speech.text = text
	_speech.seconds = seconds
	_speech.color = color
	_speech.position = Vector2(0, head_height())
	add_child(_speech)
	if not voice.is_empty():
		Audio.voice(voice)


## Sorteia uma das falas numeradas: `BARK_TIO_1`, `BARK_TIO_2`...
func bark(id: String, seconds: float = 2.0) -> void:
	var options: Array[String] = []
	for i in range(1, 9):
		var key := "%s_%d" % [id, i]
		if tr(key) == key:
			break
		options.append(key)
	if not options.is_empty():
		say(tr(options.pick_random()), seconds)


func talking() -> bool:
	return is_instance_valid(_speech) and not _speech.is_queued_for_deletion()


func head_height() -> float:
	return -52.0 + sink


func animate(delta: float) -> void:
	var frame := pose
	var lift := 0.0
	if frame < 0:
		if walking and stagger <= 0.0:
			_phase += speed * delta / 13.0
			var step := int(_phase) % 4
			frame = [0, 1, 0, 2][step] + (4 if looking_up else 0)
			lift = 2.0 if step % 2 == 1 else 0.0
		else:
			frame = 4 if looking_up else 0
	if not walking and grooves and party.music_on():
		lift = roundf(maxf(pow(1.0 - fposmod(Audio.beat() + _offbeat * 0.5, 1.0), 2.0) * 2.6, leap))
	sprite.frame = frame
	sprite.flip_h = flip
	sprite.position = Vector2(0, sink - lift * Ui.PX)
	sprite.rotation = sin(stagger * 22.0) * 0.16 if stagger > 0.0 else 0.0
	sprite.scale = _squash * Ui.PX
	queue_redraw()


func _draw() -> void:
	if not seated:
		draw_texture_rect(SHADOW, Rect2(-11, -4, 22, 8), false)
