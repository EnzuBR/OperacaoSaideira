class_name Director
extends Node
## Quem chega, quando pede e o que dá errado. Lê a agenda da fase.

var party: Party
var rain_coming := false
var rain: Rain
var goal: Goal
var conga: Conga

var _agenda: Array[Dictionary] = []
var _arrival := 4.0
var _ask_gap := 0.0


func setup(owner_party: Party) -> void:
	party = owner_party
	var lines := party.level.agenda.split("\n")
	if Game.run != null:
		lines.append_array(PackedStringArray(party.mods.events))
	for line in lines:
		var parts := line.strip_edges().split(" ", false)
		if parts.size() >= 2 and parts[0].is_valid_float():
			_agenda.append({"at": parts[0].to_float(), "what": parts[1]})
	_agenda.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	rain = Rain.new()
	goal = Goal.new()
	conga = Conga.new()
	party.air.add_child(rain)
	party.add_child(goal)
	party.add_child(conga)
	if party.mods.helper:
		_agenda.push_front({"at": 0.5, "what": "primo"})
	for i in party.mods.kids:
		_agenda.push_front({"at": 1.0, "what": "crianca"})


## Gente que já está na laje quando a fase começa.
func fill() -> void:
	var start := _per_players(party.level.guests_start)
	for i in start + party.mods.guests:
		var spot := party.level.opening_spot(i) if party.warm_up else party.free_spot(Vector2.INF)
		if spot == null:
			break
		var guest := Guest.new()
		party.cast.add_child(guest)
		guest.settle(spot)
		guest.timer = 1.0 + i * 0.2 if party.warm_up else 1.2 + i * 2.6


func tick(delta: float) -> void:
	_ask_gap -= delta
	_arrival -= delta
	while not _agenda.is_empty() and _agenda[0].at <= party.clock:
		happen(_agenda.pop_front().what)
	if _arrival <= 0.0 and not party.warm_up and party.guests.size() < crowd_wanted() and party.time_left() > 12.0:
		_arrival = party.rng.randf_range(4.0, 7.0)
		_arrive()


func crowd_wanted() -> int:
	var most := _per_players(party.level.guests_max)
	if Game.run != null:
		most = Game.run.guests(party.players.size())
	var least := _per_players(party.level.guests_start)
	var ramp := clampf(party.clock / (party.level.seconds * 0.45), 0.0, 1.0)
	return roundi(lerpf(least, most, ramp)) + party.mods.guests


## Espalha os pedidos, para ninguém ser soterrado por azar.
func may_ask() -> bool:
	if party.last_call:
		return true
	if _ask_gap > 0.0:
		return false
	var waiting := 0
	for guest in party.guests:
		if guest.mood == Guest.Mood.WANTING:
			waiting += 1
	# No esquenta, um pedido para cada um que joga. Depois da primeira entrega, a turma toda.
	if party.warm_up and party.stats.served == 0 and waiting >= party.players.size():
		return false
	if waiting >= 2 + party.players.size() + party.guests.size() / 4:
		return false
	_ask_gap = 1.3 if party.players.size() == 1 else 0.8
	return true


## Fim do esquenta: mais gente na porta, uma pessoa para cada um que joga.
func kick_off() -> void:
	for i in party.players.size():
		_arrive()


func guest_left() -> void:
	_arrival = maxf(_arrival, 6.0)


func happen(what: String) -> void:
	match what:
		"tio": _spawn(Uncle.new())
		"tia":
			for i in party.mods.aunts:
				_spawn(Aunt.new())
		"cunhado":
			for i in party.mods.brothers:
				_spawn(Brother.new())
		"caramelo":
			if party.mods.dog_trained:
				var helper := Helper.new()
				helper.as_dog = true
				_spawn(helper)
			else:
				for i in party.mods.dogs:
					_spawn(Dog.new())
		"primo": _spawn(Helper.new())
		"crianca": _spawn(Kid.new())
		"trenzinho": conga.begin()
		"chuva": rain.begin()
		"gol":
			if party.tv != null:
				goal.begin()
		"vizinha":
			if party.neighbor != null:
				party.neighbor.complain()
		_: push_warning("Agenda da fase com nome desconhecido: " + what)
	party.used("EVENT_" + what)


func last_call() -> void:
	var gap := 0.4
	for guest in party.guests:
		guest.get_thirsty(gap)
		gap += party.rng.randf_range(0.3, 0.9)


func _spawn(npc: Npc) -> void:
	if npc is Dog:
		# O cachorro já mora ali: aparece dormindo num canto.
		npc.position = party.grid.random_free(party.rng, Rect2(40, 240, 560, 96))
	else:
		npc.position = party.level.door()
		party.door_used()
	party.cast.add_child(npc)
	if npc is Dog:
		npc.timer = 6.0 if party.clock > 2.0 else 16.0
	elif not npc is Helper:
		npc.go_to(party.grid.random_free(party.rng, Rect2(120, 150, 400, 160)))


func _arrive() -> void:
	var spot := party.free_spot(Vector2.INF)
	if spot == null:
		return
	var guest := Guest.new()
	guest.position = party.level.door()
	party.cast.add_child(guest)
	guest.enter(spot)
	party.door_used()
	if party.rng.randf() < 0.5:
		guest.bark("BARK_ARRIVE", 1.8)


func _per_players(pair: Vector2i) -> int:
	return pair.x if party.players.size() == 1 else pair.y
