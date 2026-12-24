class_name Dog
extends Npc
## Caramelo, dono da laje. Quer carne. Aceita carinho.
##
## Quadros de 72 x 60: 0 em pé, 1 a 3 correndo, 4 sentado, 5 dormindo, 6 barriga, 7 latindo.

enum Doing { SLEEP, STROLL, SNEAK, FLEE, EAT, HAPPY, BEG }

const NOSE := 210.0
## Onde fica a boca em cada quadro, em unidades, olhando para a direita.
const MOUTH: Array[Vector2] = [
	Vector2(9, -18), Vector2(13, -16), Vector2(14, -15), Vector2(10, -17), Vector2(0, -20), Vector2(0, -8), Vector2(-8, -10), Vector2(9, -19),
]

var doing := Doing.SLEEP
var timer := 12.0
var mouth: Item
var touch: Touch
## Enquanto está satisfeito, a carne fica em paz.
var full := 0.0

var _goal: Dictionary = {}
var _rethink := 0.0
var _woof := 0.0


func setup() -> void:
	dress("caramelo")
	sprite.offset = Vector2(-36, -54)
	voice = ""
	grooves = false
	speed = 50.0
	touch = Touch.make(self, 26.0, _check, _use, 0.7)
	touch.glow = sprite
	# Perto da cesta ou da grelha, o serviço vem antes do carinho.
	touch.priority = -3.0
	party.touches.append(touch)
	party.dogs.append(self)


func _exit_tree() -> void:
	super()
	if Party.now != null:
		party.touches.erase(touch)
		party.dogs.erase(self)


func head_height() -> float:
	return -32.0


func think(delta: float) -> void:
	timer -= delta
	full = maxf(0.0, full - delta)
	_woof = maxf(0.0, _woof - delta)
	match doing:
		Doing.SLEEP:
			if fposmod(party.clock, 2.2) < delta:
				party.fx.word(position + Vector2(10, -24), "z", Ui.MUTED, false, 1.4)
			if timer <= 0.0:
				doing = Doing.STROLL
				_say_woof()
		Doing.STROLL:
			speed = 46.0
			if arrived():
				_rethink -= delta
				if _rethink <= 0.0:
					_rethink = party.rng.randf_range(1.4, 4.0)
					go_to(party.grid.random_free(party.rng))
			if full <= 0.0:
				_goal = _smell()
				if not _goal.is_empty():
					doing = Doing.SNEAK
					_rethink = 0.0
		Doing.SNEAK:
			_sneak(delta)
		Doing.FLEE:
			speed = 158.0
			if arrived():
				doing = Doing.EAT
				timer = 2.6
		Doing.EAT:
			if timer <= 0.0:
				_eaten()
		Doing.HAPPY:
			if timer <= 0.0:
				doing = Doing.STROLL
		Doing.BEG:
			if timer <= 0.0:
				doing = Doing.STROLL


## Procura carne: no chão, na grelha sem ninguém por perto, na mão de alguém.
func _smell() -> Dictionary:
	for floor_item in party.floor_items:
		if floor_item.item.is_food() and not floor_item.is_queued_for_deletion() and position.distance_to(floor_item.position) < NOSE * 1.6:
			return {"what": "floor", "node": floor_item}
	for grill in party.grills:
		if grill.ready_slot() >= 0 and position.distance_to(grill.work_place()) < NOSE and not party.guarded(grill.work_place(), 40.0):
			return {"what": "grill", "node": grill}
	for player in party.players:
		if player.find(Item.Kind.MEAT) >= 0 and position.distance_to(player.position) < NOSE * 0.6:
			return {"what": "player", "node": player}
	return {}


func _sneak(delta: float) -> void:
	var node: Node2D = _goal.node if is_instance_valid(_goal.get("node")) else null
	if node == null or node.is_queued_for_deletion():
		doing = Doing.STROLL
		return
	var place: Vector2 = node.work_place() if _goal.what == "grill" else node.global_position
	var near := position.distance_to(place)
	speed = 74.0 if near < 70.0 and _goal.what != "floor" else 128.0
	_rethink -= delta
	if _rethink <= 0.0:
		_rethink = 0.2
		go_to(place)
	match _goal.what:
		"grill":
			if node.ready_slot() < 0:
				doing = Doing.STROLL
			elif party.guarded(place, 26.0) and near < 60.0:
				# Flagrado: senta e faz cara de coitado.
				doing = Doing.BEG
				timer = 2.2
				stop()
			elif near < 14.0:
				mouth = node.take_ready()
				_run_away()
		"player":
			if node.find(Item.Kind.MEAT) < 0:
				doing = Doing.STROLL
			elif near < 17.0:
				mouth = node.give(node.find(Item.Kind.MEAT))
				_run_away()
		"floor":
			if near < 12.0:
				mouth = node.item
				node.queue_free()
				doing = Doing.EAT
				timer = 1.6
				stop()


func _run_away() -> void:
	party.stats.dog += 1
	Audio.play("roubo", 0.0, 1.25)
	_say_woof()
	doing = Doing.FLEE
	var far := position
	for i in 8:
		var point := party.grid.random_free(party.rng)
		if point.distance_to(position) > far.distance_to(position):
			far = point
	speed = 158.0
	go_to(far)


func _eaten() -> void:
	mouth = null
	full = 22.0
	doing = Doing.HAPPY
	timer = 2.5
	party.fx.hearts(position + Vector2(0, -24), 2)


func _say_woof() -> void:
	if _woof <= 0.0:
		_woof = 1.6
		say(tr("WOOF"), 0.9)
		Audio.play("latido", -3.0)


func can_catch(item: Item) -> bool:
	return item.is_food() and item.kind != Item.Kind.RAW and mouth == null and doing != Doing.SLEEP


func catch_point() -> Vector2:
	return position


func do_catch(item: Item, _thrower: Player) -> void:
	stop()
	mouth = item
	doing = Doing.EAT
	timer = 1.8
	_say_woof()


func _check(_player: Player) -> String:
	return "" if doing == Doing.HAPPY or doing == Doing.EAT else "PET"


func _use(_player: Player) -> void:
	if mouth != null:
		party.land(mouth, position)
		mouth = null
	stop()
	doing = Doing.HAPPY
	timer = 3.0
	full = 20.0
	party.stats.pets += 1
	party.add_score(3, position + Vector2(0, -30))
	party.fx.hearts(position + Vector2(0, -26), 5)
	Audio.play("carinho")
	party.achieve("carinho")


func on_nudge(_player: Player) -> void:
	if doing == Doing.SLEEP:
		doing = Doing.STROLL
		_say_woof()


func on_shove(_player: Player, _way: Vector2) -> void:
	Audio.play("ganido", -4.0)
	if mouth != null:
		party.land(mouth, position)
		mouth = null
	doing = Doing.BEG
	timer = 2.0
	stop()


func animate(delta: float) -> void:
	var frame := 0
	if walking and stagger <= 0.0:
		_phase += speed * delta / 9.0
		frame = 1 + int(_phase) % 3 if speed > 60.0 else [0, 3][int(_phase * 0.6) % 2]
	else:
		match doing:
			Doing.SLEEP: frame = 5
			Doing.HAPPY: frame = 6
			Doing.BEG, Doing.EAT: frame = 4
			_: frame = 7 if _woof > 1.0 else (4 if fposmod(party.clock, 7.0) > 4.0 else 0)
	sprite.frame = frame
	sprite.flip_h = flip
	sprite.scale = _squash * Ui.PX
	sprite.rotation = 0.0
	sprite.position.y = -2.0 * Ui.PX if doing == Doing.HAPPY and int(party.clock * 8.0) % 2 == 0 else 0.0
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(SHADOW, Rect2(-14, -5, 28, 9), false)
	if mouth != null:
		# O espeto fica atravessado: metade para cada lado da boca.
		var at := MOUTH[sprite.frame]
		mouth.draw(self, Vector2((-at.x if flip else at.x) - 10.0, at.y), PI / 2.0)
