class_name Player
extends CharacterBody2D
## Quem dá a festa: anda, carrega, dá arrancada, arremessa e conserta.

enum Mode { FREE, DASH, DIZZY, SLIP, HUGGED }

const SPEED := 128.0
const ACCEL := 1500.0
const BRAKE := 1900.0
## Quanto do atrito sobra no molhado.
const WET_GRIP := 0.17
const DASH_SPEED := 330.0
const DASH_TIME := 0.16
const CATCH_RADIUS := 20.0
## Segurar o botão repete a ação: a primeira vez demora mais, para não ser sem querer.
const FIRST_REPEAT := 0.28
const REPEAT := 0.12
const THROW_RANGE := 200.0
const THROW_BLIND := 92.0
const LOOKS: Array[String] = ["anfitriao", "moca"]

var index := 0
var mode := Mode.FREE
var stack: Array[Item] = []
var facing := Vector2.DOWN
## 0 é firme. Em 1, a garrafa de cima cai.
var balance := 0.0
var target: Touch
var working := false
## Mira do arremesso: item, destino e quem recebe. Vazia quando não está mirando.
var aim: Dictionary = {}
## Quanto falta para se soltar da conversa da tia.
var escape := 0.0
var hugger: Aunt
var immune := 0.0

var sprite := Sprite2D.new()
var pile := Pile.new()

var _party: Party
var _timer := 0.0
var _dash_way := Vector2.DOWN
var _dash_wait := 0.0
var _verb := ""
var _repeat := 0.0
var _spent := false
var _aiming := 0.0
var _phase := 0.0
var _cheer := 0.0
var _squash := Vector2.ONE
var _last_wiggle := Vector2.ZERO
var _up := false


static func make(number: int, at: Vector2) -> Player:
	var player := Player.new()
	player.index = number
	player.position = at
	return player


func _ready() -> void:
	_party = Party.now
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	shape.shape.radius = 5.0
	shape.position = Vector2(0, -3)
	add_child(shape)
	sprite.texture = load("res://art/atores/%s.png" % LOOKS[index])
	sprite.centered = false
	sprite.offset = Vector2(-36, -90)
	sprite.hframes = 8
	sprite.vframes = 2
	add_child(sprite)
	pile.player = self
	add_child(pile)


# --- o que carrega ---------------------------------------------------------

func has_room() -> bool:
	return stack.size() < _party.mods.capacity


func take(item: Item, from: Vector2 = Vector2.INF) -> void:
	stack.append(item)
	pile.pop(from)
	_squash = Vector2(1.12, 0.9)


## Posição na pilha do melhor item daquele tipo, ou -1. Cerveja: a mais gelada.
func find(kind: Item.Kind) -> int:
	var best := -1
	for i in stack.size():
		if stack[i].kind == kind and (best < 0 or stack[i].chill > stack[best].chill):
			best = i
	return best


func give(at: int) -> Item:
	return stack.pop_at(at)


## A garrafa mais no alto da pilha, cheia ou vazia, ou -1.
func top_bottle() -> int:
	for i in range(stack.size() - 1, -1, -1):
		if stack[i].is_bottle():
			return i
	return -1


func cold_beer() -> int:
	var at := find(Item.Kind.BEER)
	return at if at >= 0 and stack[at].is_cold() else -1


func hands() -> Vector2:
	return position + Vector2(0, -50)


func catch_point() -> Vector2:
	return position


func can_catch(_item: Item) -> bool:
	return has_room() and (mode == Mode.FREE or mode == Mode.DASH)


func do_catch(item: Item, _thrower: Player) -> void:
	take(item)
	Audio.play("pega_ar")
	_party.fx.ring(hands(), Ui.PLAYER[index], 16.0)


## A garrafa de cima voa. Ainda dá para salvar.
func drop_top(way: Vector2) -> void:
	if stack.is_empty():
		return
	var item: Item = stack.pop_back()
	var to := position + way * 22.0 + Vector2(_party.rng.randf_range(-12, 12), _party.rng.randf_range(-7, 7))
	_party.toss(item, position, to, null, null, true)
	Audio.play("oops", -2.0)


# --- pancadas ---------------------------------------------------------------

## Esbarrão andando: a pilha balança. O segundo seguido derruba.
func stumble(amount: float, way: Vector2) -> void:
	if stack.is_empty() or mode == Mode.HUGGED:
		return
	balance += amount * _party.mods.bump
	pile.kick(way.x * 5.0)
	Audio.play("esbarra", -5.0)
	Controls.rumble(index, 0.3, 0.1, 0.1)
	if balance >= 1.0:
		balance = 0.3
		drop_top(way)
	else:
		_party.fx.word(position + Vector2(0, -74), tr("WHOA"), Ui.GOLD, false, 0.6)


## Bateu correndo em alguém ou em algum móvel.
func crash(way: Vector2, hard: bool) -> void:
	mode = Mode.DIZZY
	_timer = 0.34 if hard else 0.2
	velocity = -way * 90.0
	_squash = Vector2(1.25, 0.75)
	Audio.play("bonk" if hard else "esbarra")
	_party.shake(3.0 if hard else 2.0)
	Controls.rumble(index, 0.5, 0.4, 0.16)
	_party.fx.burst(position + Vector2(0, -30) + way * 8.0, [Ui.CREAM, Ui.GOLD], 6, 60.0, 120.0, 0.3)
	if not stack.is_empty():
		balance += 0.6 * _party.mods.bump
		if not hard or balance >= 1.0:
			balance = 0.2
			drop_top(way)


func slip() -> void:
	if mode == Mode.SLIP or _party.mods.no_slip:
		return
	mode = Mode.SLIP
	_timer = 0.72
	velocity = velocity.limit_length(230.0)
	Audio.play("escorrega")
	_party.shake(2.5)
	_party.stats.slips += 1
	Controls.rumble(index, 0.6, 0.5, 0.25)
	drop_top(velocity.normalized())


func hug(aunt: Aunt) -> void:
	mode = Mode.HUGGED
	hugger = aunt
	escape = 0.0
	velocity = Vector2.ZERO
	aim = {}


func release() -> void:
	if mode == Mode.HUGGED:
		mode = Mode.FREE
	hugger = null
	immune = 4.0


func cheer(seconds: float = 0.5) -> void:
	_cheer = seconds


# --- quadro a quadro ----------------------------------------------------------

func _physics_process(delta: float) -> void:
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 14.0))
	_cheer = maxf(0.0, _cheer - delta)
	if _party.state != Party.State.PLAYING:
		velocity = Vector2.ZERO
		target = null
		aim = {}
		_animate(delta)
		return
	_dash_wait = maxf(0.0, _dash_wait - delta)
	immune = maxf(0.0, immune - delta)
	balance = maxf(0.0, balance - delta * 0.42)
	for item in stack:
		item.tick(delta, _party.mods.warming)
	working = false
	match mode:
		Mode.FREE:
			_walk(delta)
			_use_hands(delta)
			_throw(delta)
			if Controls.pressed(index, Controls.Btn.DASH):
				_start_dash()
		Mode.DASH:
			_timer -= delta
			velocity = _dash_way * DASH_SPEED * _party.mods.walk
			if _party.is_wet(position):
				slip()
			elif _timer <= 0.0:
				mode = Mode.FREE
				velocity = _dash_way * SPEED * _party.mods.walk
		Mode.DIZZY, Mode.SLIP:
			_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, (260.0 if mode == Mode.SLIP else 700.0) * delta)
			if _timer <= 0.0:
				mode = Mode.FREE
		Mode.HUGGED:
			_wiggle(delta)
	if mode != Mode.FREE:
		target = null
		aim = {}
	var way := velocity.normalized()
	var was_dashing := mode == Mode.DASH
	move_and_slide()
	position = position.clamp(Party.FLOOR.position, Party.FLOOR.end)
	if was_dashing and get_slide_collision_count() > 0:
		if way.dot(get_slide_collision(0).get_normal()) < -0.6:
			crash(way, true)
	_animate(delta)


func _walk(delta: float) -> void:
	var wish := Controls.move(index)
	if wish.length() > 0.2:
		facing = wish.normalized()
	var slow := 0.55 if _aiming > 0.14 else 1.0
	var grip := 1.0
	if _party.is_wet(position) and not _party.mods.no_slip:
		grip = WET_GRIP
		slow *= 0.85
	velocity = velocity.move_toward(wish * SPEED * slow * _party.mods.walk, (ACCEL if wish != Vector2.ZERO else BRAKE) * grip * delta)


func _start_dash() -> void:
	if _dash_wait > 0.0:
		return
	var wish := Controls.move(index)
	_dash_way = wish.normalized() if wish.length() > 0.2 else facing
	facing = _dash_way
	mode = Mode.DASH
	_timer = DASH_TIME
	_dash_wait = _party.mods.dash_wait + DASH_TIME
	_aiming = 0.0
	aim = {}
	_squash = Vector2(0.82, 1.16)
	pile.kick(-_dash_way.x * 4.0)
	Audio.play("arrancada", -4.0)
	_party.fx.dust(position, _dash_way * 2.0)
	_party.used("DASH")


## Balançar o direcional solta da tia. Qualquer botão ajuda um pouco.
func _wiggle(delta: float) -> void:
	velocity = Vector2.ZERO
	var wish := Controls.move(index)
	if wish.length() > 0.4 and (_last_wiggle == Vector2.ZERO or wish.dot(_last_wiggle) < 0.35):
		_last_wiggle = wish.normalized()
		escape += 0.15 / maxf(0.2, _party.mods.aunt_grip)
		_squash = Vector2(1.1, 0.92)
		Audio.play("passo", -4.0, 1.3)
	for button in 3:
		if Controls.pressed(index, button as Controls.Btn):
			escape += 0.09
	escape += delta * 0.04


func _use_hands(delta: float) -> void:
	var holding := Controls.held(index, Controls.Btn.ACT)
	if Controls.pressed(index, Controls.Btn.ACT):
		_verb = ""
		_repeat = 0.0
		_spent = false
	if not holding:
		_verb = ""
		_spent = false
	target = _best_touch(_verb)
	if not holding or _spent or target == null:
		return
	var verb: String = target.verb(self)
	if target.seconds > 0.0:
		_verb = verb
		working = true
		facing = (target.place() - position).normalized()
		if target.work(self, delta):
			_party.used(verb)
			_spent = true
		return
	_repeat -= delta
	if _repeat > 0.0:
		return
	_repeat = REPEAT if _verb == verb else FIRST_REPEAT
	_verb = verb
	target.use.call(self)
	_party.used(verb)


## O ponto que faz mais sentido agora: perto, na direção do olhar e com algo a fazer.
func _best_touch(verb: String) -> Touch:
	var best: Touch = null
	var best_score := INF
	var from := position + facing * 7.0
	for touch in _party.touches:
		var way := touch.place() - from
		way.y *= 1.15
		var distance := way.length()
		if distance > touch.radius:
			continue
		var possible: String = touch.verb(self)
		if possible.is_empty() or (not verb.is_empty() and possible != verb):
			continue
		var score := distance - touch.priority * 4.0 - 7.0 * facing.dot(way.normalized())
		if touch == target:
			score -= 5.0
		# Oferecer o que vai ser recusado fica para quando não há nada melhor por perto.
		if possible == "SERVE" and not touch.node.can_catch(stack[find(touch.node.want)]):
			score += 60.0
		if score < best_score:
			best_score = score
			best = touch
	return best


func _throw(delta: float) -> void:
	if stack.is_empty():
		_aiming = 0.0
		aim = {}
		return
	if Controls.pressed(index, Controls.Btn.THROW):
		_aiming = 0.001
	if _aiming <= 0.0:
		return
	aim = find_aim()
	if Controls.held(index, Controls.Btn.THROW):
		_aiming += delta
		return
	var item := give(aim.item)
	_party.toss(item, position, aim.to, self, aim.node)
	_party.used("THROW")
	facing = ((aim.to as Vector2) - position).normalized() if position.distance_to(aim.to) > 4.0 else facing
	_squash = Vector2(0.86, 1.14)
	Audio.play("lanca", -3.0)
	_aiming = 0.0
	aim = {}


## Escolhe o que jogar e para quem: primeiro o item de cima que alguém à frente aceita.
func find_aim() -> Dictionary:
	for i in range(stack.size() - 1, -1, -1):
		var best: Node2D = null
		var best_score := INF
		for node in _party.catchers():
			if node == self or not node.can_catch(stack[i]):
				continue
			var way: Vector2 = node.catch_point() - position
			var distance := way.length()
			if distance > THROW_RANGE or distance < 12.0:
				continue
			var angle := absf(facing.angle_to(way))
			if angle > deg_to_rad(36.0):
				continue
			var score := distance * 0.35 + rad_to_deg(angle) * 3.0
			if score < best_score:
				best_score = score
				best = node
		if best != null:
			return {"item": i, "node": best, "to": best.catch_point()}
	var to := (position + facing * THROW_BLIND).clamp(Party.FLOOR.position, Party.FLOOR.end)
	return {"item": stack.size() - 1, "node": null, "to": to}


func _animate(delta: float) -> void:
	var moving := velocity.length() > 14.0 and mode != Mode.SLIP
	if absf(facing.y) > 0.35 or absf(facing.x) < 0.3:
		_up = facing.y < -0.35
	if facing.x < -0.2:
		sprite.flip_h = true
	elif facing.x > 0.2:
		sprite.flip_h = false
	# Os pés ficam no meio da célula, então espelhar não desloca.
	var before := int(_phase)
	if moving:
		_phase += velocity.length() * delta / 15.0
		if int(_phase) != before and int(_phase) % 2 == 1:
			Audio.play("passo", -16.0, 1.0, 0.12)
			if velocity.length() > 90.0 and randf() < 0.35:
				_party.fx.dust(position, velocity.normalized() * 0.4)
	else:
		_phase = 0.0
	var step := int(_phase) % 4
	var walk_frame: int = [0, 1, 0, 2][step] if moving else 0
	var frame := walk_frame + (4 if _up else 0)
	if not stack.is_empty():
		frame = (11 if _up else 8) + walk_frame
	var lift := 2.0 if moving and step % 2 == 1 else 0.0
	match mode:
		Mode.SLIP: frame = 7
		Mode.DIZZY: frame = 15
		Mode.HUGGED: frame = 8 if not stack.is_empty() else 0
		_:
			if working:
				frame = 14 if stack.is_empty() else frame
				lift = roundf(absf(sin(Time.get_ticks_msec() * 0.02)) * 3.0)
			elif _cheer > 0.0 and stack.is_empty() and not moving:
				frame = 3
	sprite.frame = frame
	sprite.position.y = -lift * Ui.PX
	sprite.scale = _squash * Ui.PX
	pile.position.y = -lift * Ui.PX
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(Npc.SHADOW, Rect2(-11, -4, 22, 8), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
	if _party.players.size() > 1 or _party.clock < 6.0:
		var color := Ui.PLAYER[index]
		for i in 28:
			var at := Vector2.from_angle(TAU * i / 28.0) * Vector2(19, 9) + Vector2(0, -1)
			draw_rect(Rect2(at.round() - Vector2.ONE, Vector2(3, 2)), Color(color, 0.85))
	if mode == Mode.DASH:
		for i in 4:
			var trail := (-_dash_way * (15.0 + i * 11.0) + Vector2(-6 + i, -36 - i * 7)).round()
			draw_rect(Rect2(trail, Vector2(12 - i * 2, 2)), Color(1, 1, 1, 0.5 - i * 0.12))
	draw_set_transform(Vector2.ZERO)
