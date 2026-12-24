class_name Aunt
extends Npc
## A tia do "já vai?". Quem ela alcança fica preso na conversa.

enum Doing { STROLL, APPROACH, TALK, REST, HAPPY }

const SIGHT := 150.0
const LONGEST := 4.6

var doing := Doing.REST
var timer := 2.0
var touch: Touch

var _victim: Player
var _next_line := 0.0
var _line := 0


func setup() -> void:
	dress("tia")
	voice = "tia"
	speed = 38.0
	touch = Touch.make(self, 30.0, _check, _use)
	touch.glow = sprite
	party.touches.append(touch)
	bark("BARK_AUNT_IN", 2.4)


func _exit_tree() -> void:
	super()
	if Party.now != null:
		party.touches.erase(touch)
	if is_instance_valid(_victim) and _victim.hugger == self:
		_victim.release()


func think(delta: float) -> void:
	timer -= delta
	match doing:
		Doing.REST:
			pose = -1
			if arrived() and timer <= 0.0:
				doing = Doing.STROLL
		Doing.STROLL:
			pose = -1
			speed = 40.0
			if arrived():
				go_to(party.grid.random_free(party.rng))
			_victim = _look_for_someone()
			if _victim != null:
				doing = Doing.APPROACH
				timer = 7.0
				say(tr("BARK_AUNT_SPOT"), 1.4)
		Doing.APPROACH:
			speed = 58.0
			if fposmod(party.clock, 0.25) < delta:
				go_to(_victim.position)
			pose = -1 if position.distance_to(_victim.position) > 34.0 else 3
			if position.distance_to(_victim.position) < 19.0 and _victim.immune <= 0.0:
				_start_talk()
			elif timer <= 0.0 or _victim.immune > 0.0 or position.distance_to(_victim.position) > SIGHT * 1.5:
				_back_off(3.0)
		Doing.TALK:
			_talk(delta)
		Doing.HAPPY:
			pose = 3 if int(Audio.beat()) % 4 < 2 else -1
			if timer <= 0.0:
				doing = Doing.STROLL


func _look_for_someone() -> Player:
	if timer > 0.0:
		return null
	for player in party.players:
		if player.immune <= 0.0 and player.mode != Player.Mode.HUGGED and position.distance_to(player.position) < SIGHT:
			return player
	return null


func _start_talk() -> void:
	stop()
	look_at_point(_victim.position)
	looking_up = false
	if party.mods.aunt_grip <= 0.0:
		# Com fone de ouvido, ela fala sozinha.
		bark("BARK_AUNT_TALK", 2.0)
		_back_off(9.0)
		return
	doing = Doing.TALK
	timer = LONGEST * clampf(party.mods.aunt_grip, 0.4, 1.0)
	_next_line = 0.0
	_line = 0
	pose = 3
	_victim.hug(self)
	Audio.play("tia")
	party.used("HUGGED")


func _talk(delta: float) -> void:
	party.stats.aunt += delta
	_next_line -= delta
	if _next_line <= 0.0:
		_next_line = 1.45
		bark("BARK_AUNT_TALK", 1.4)
		_line += 1
	pose = 7 if int(party.clock * 5.0) % 2 == 0 else 0
	if _line <= 1:
		pose = 3
	if _victim.hugger != self:
		_back_off(8.0)
	elif _victim.escape >= 1.0 or timer <= 0.0:
		free_victim()


## Solta quem está preso. Também vale quando a dupla chega para salvar.
func free_victim() -> void:
	if doing != Doing.TALK:
		return
	_victim.release()
	say(tr("BARK_AUNT_BYE"), 1.6)
	Audio.play("solta")
	_back_off(9.0)


func _back_off(seconds: float) -> void:
	doing = Doing.REST
	timer = seconds
	pose = -1
	speed = 40.0
	go_to(party.grid.random_free(party.rng))


func _check(player: Player) -> String:
	if doing == Doing.TALK:
		return "FREE" if player != _victim else ""
	if doing == Doing.HAPPY:
		return ""
	return "GIVE" if player.find(Item.Kind.MEAT) >= 0 or player.cold_beer() >= 0 else ""


func _use(player: Player) -> void:
	if doing == Doing.TALK:
		free_victim()
		party.achieve("tia")
		return
	var at := player.find(Item.Kind.MEAT)
	var item := player.give(at if at >= 0 else player.cold_beer())
	if item.is_bottle():
		party.drop(Item.make(Item.Kind.EMPTY), party.free_ground_near(position, 16.0))
	party.add_score(8, position + Vector2(0, -60))
	bark("BARK_AUNT_GIFT", 2.0)
	Audio.play("serve")
	party.fx.hearts(position + Vector2(0, -44))
	stop()
	doing = Doing.HAPPY
	timer = 24.0


func on_shove(player: Player, _way: Vector2) -> void:
	if doing == Doing.TALK:
		if player != _victim:
			free_victim()
			party.achieve("tia")
		return
	say(tr("BARK_AUNT_BUMP"), 1.6)
	if doing == Doing.APPROACH:
		_back_off(4.0)
