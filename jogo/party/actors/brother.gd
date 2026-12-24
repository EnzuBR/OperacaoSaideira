class_name Brother
extends Npc
## O cunhado palpiteiro. Escolhe uma coisa que está funcionando e vai "ajudar".

enum Doing { STROLL, GO, MEDDLE, SULK, HAPPY }

var doing := Doing.STROLL
var timer := 5.0
var touch: Touch
## Onde está mexendo: churrasqueira, isopor ou caixa de som.
var job: Node2D


func setup() -> void:
	dress("cunhado")
	voice = "cunhado"
	speed = 44.0
	touch = Touch.make(self, 30.0, _check, _use)
	touch.glow = sprite
	touch.priority = 1.0
	party.touches.append(touch)
	bark("BARK_BROTHER_IN", 2.4)


func _exit_tree() -> void:
	super()
	_let_go()
	if Party.now != null:
		party.touches.erase(touch)


func think(delta: float) -> void:
	timer -= delta
	match doing:
		Doing.STROLL:
			pose = 3 if arrived() and int(party.clock) % 3 == 0 else -1
			if timer <= 0.0:
				job = _pick()
				if job != null:
					doing = Doing.GO
					go_to(job.work_place())
					bark("BARK_BROTHER_GO", 1.8)
				else:
					timer = 1.0
			elif arrived() and party.rng.randf() < delta * 0.4:
				go_to(party.grid.random_free(party.rng))
		Doing.GO:
			pose = -1
			if arrived():
				doing = Doing.MEDDLE
				timer = 7.5
				job.meddle(self)
				bark("BARK_BROTHER_" + job.gossip(), 2.4)
		Doing.MEDDLE:
			pose = 7
			looking_up = true
			if timer <= 0.0:
				_let_go()
				doing = Doing.STROLL
				timer = 9.0
				go_to(party.grid.random_free(party.rng))
				bark("BARK_BROTHER_DONE", 2.0)
		Doing.SULK:
			pose = -1
			if timer <= 0.0:
				doing = Doing.STROLL
				timer = 5.0
		Doing.HAPPY:
			pose = 3 if int(Audio.beat() / 2.0) % 2 == 0 else -1
			if timer <= 0.0:
				doing = Doing.STROLL
				timer = 4.0


func _pick() -> Node2D:
	var options: Array[Node2D] = []
	for node in party.meddle_spots():
		if node.can_meddle():
			options.append(node)
	return null if options.is_empty() else options[party.rng.randi_range(0, options.size() - 1)]


func _let_go() -> void:
	if is_instance_valid(job):
		job.leave_alone(self)
	job = null


func _check(player: Player) -> String:
	if doing == Doing.HAPPY:
		return ""
	return "GIVE" if player.cold_beer() >= 0 else ""


## Cerveja na mão, palpite no bolso.
func _use(player: Player) -> void:
	player.give(player.cold_beer())
	party.drop(Item.make(Item.Kind.EMPTY), party.free_ground_near(position, 16.0))
	party.add_score(8, position + Vector2(0, -62))
	Audio.play("serve")
	_let_go()
	stop()
	doing = Doing.HAPPY
	timer = 22.0
	bark("BARK_BROTHER_GIFT", 2.0)


func on_nudge(_player: Player) -> void:
	if doing == Doing.MEDDLE:
		say(tr("BARK_BROTHER_NUDGE"), 1.2)


func on_shove(_player: Player, way: Vector2) -> void:
	_let_go()
	stagger = 0.9
	doing = Doing.SULK
	timer = 7.0
	go_to(party.grid.nearest_free(position + way * 70.0))
	bark("BARK_BROTHER_SHOVE", 1.8)
