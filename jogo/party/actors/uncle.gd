class_name Uncle
extends Npc
## O tio do "só mais uma". Fareja cerveja gelada na mão dos outros e vem buscar.

enum Doing { STROLL, CHASE, PANT, DRINK, CALM }

const CHASE_SPEED := 97.0
const NOSE := 270.0

var doing := Doing.STROLL
var timer := 3.0
var holding: Item
var touch: Touch

var _prey: Player
var _rethink := 0.0


func setup() -> void:
	dress("tio")
	voice = "tio"
	speed = 38.0
	touch = Touch.make(self, 30.0, _check, _use)
	touch.glow = sprite
	touch.priority = 1.0
	party.touches.append(touch)
	timer = 1.5
	bark("BARK_UNCLE_IN", 2.4)


func _exit_tree() -> void:
	super()
	if Party.now != null:
		party.touches.erase(touch)


func think(delta: float) -> void:
	timer -= delta
	match doing:
		Doing.STROLL:
			pose = -1
			if arrived():
				_rethink -= delta
				if _rethink <= 0.0:
					_rethink = party.rng.randf_range(1.0, 2.6)
					speed = 36.0
					go_to(party.grid.random_free(party.rng))
			if timer <= 0.0:
				_prey = _smell()
				if _prey != null:
					doing = Doing.CHASE
					timer = 6.5
					_rethink = 0.0
					bark("BARK_UNCLE", 1.8)
				else:
					timer = 0.5
		Doing.CHASE:
			pose = -1
			speed = CHASE_SPEED * party.mods.uncle_speed
			_rethink -= delta
			if _rethink <= 0.0:
				_rethink = 0.22
				go_to(_prey.position)
			if _prey.cold_beer() < 0:
				doing = Doing.STROLL
				timer = 0.8
				stop()
			elif position.distance_to(_prey.position) < 17.0 and _prey.mode != Player.Mode.DASH and stagger <= 0.0:
				_steal()
			elif timer <= 0.0:
				doing = Doing.PANT
				timer = 2.4
				stop()
				bark("BARK_UNCLE_TIRED", 1.8)
		Doing.PANT:
			pose = 3 if timer > 1.2 else -1
			if timer <= 0.0:
				doing = Doing.STROLL
				timer = 1.0
		Doing.DRINK:
			pose = 7
			if timer <= 0.0:
				party.drop(Item.make(Item.Kind.EMPTY), party.free_ground_near(position, 16.0))
				Audio.play("casco", -8.0, 0.85)
				holding = null
				doing = Doing.CALM
				timer = 9.0
				bark("BARK_UNCLE_HAPPY", 1.8)
		Doing.CALM:
			pose = 3 if int(Audio.beat() / 2.0) % 3 == 0 else -1
			if timer <= 0.0:
				doing = Doing.STROLL
				timer = 0.5


func hunting(player: Player) -> bool:
	return doing == Doing.CHASE and _prey == player


func _smell() -> Player:
	var best: Player = null
	for player in party.players:
		if player.cold_beer() >= 0 and position.distance_to(player.position) < NOSE:
			if best == null or position.distance_squared_to(player.position) < position.distance_squared_to(best.position):
				best = player
	return best


func _steal() -> void:
	var at := _prey.cold_beer()
	if at < 0:
		return
	holding = _prey.give(at)
	_start_drink()
	party.stats.uncle += 1
	bark("BARK_UNCLE_GOT", 2.0)
	Audio.play("roubo")
	party.fx.word(_prey.position + Vector2(0, -72), "-1 " + tr("COLD_ONE"), Ui.CORAL)


func _start_drink() -> void:
	stop()
	doing = Doing.DRINK
	timer = 5.5


func _check(player: Player) -> String:
	if doing == Doing.DRINK or doing == Doing.CALM:
		return ""
	return "GIVE" if player.cold_beer() >= 0 else ""


## Dar por vontade própria rende uns pontos e um tempo de paz.
func _use(player: Player) -> void:
	holding = player.give(player.cold_beer())
	_start_drink()
	timer = 7.0
	party.add_score(8, position + Vector2(0, -62))
	bark("BARK_UNCLE_GIFT", 2.0)
	Audio.play("serve")


func on_shove(_player: Player, _way: Vector2) -> void:
	stagger = 1.1
	if doing == Doing.CHASE:
		doing = Doing.PANT
		timer = 2.6
		stop()
	if holding != null:
		party.toss(Item.make(Item.Kind.EMPTY), position, position + _way * 26.0, null, null, true)
		holding = null
		doing = Doing.PANT
		timer = 2.6
	bark("BARK_BUMP", 1.4)
