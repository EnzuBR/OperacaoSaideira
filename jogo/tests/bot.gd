class_name Bot
extends RefCounted
## Robô que joga pelo jogador, usado nos testes e no ajuste de dificuldade.
##
## Só usa o que uma pessoa usaria: direção e os três botões. `skill` de 0 a 1
## muda o tempo de reação, o ritmo dos toques e quanto ele planeja.

var move := Vector2.ZERO
var act := false
var dash := false
var throw := false

var index := 0
var skill := 0.6
## Abaixo de zero é alguém que nunca jogou: no esquenta, só vai até o que está chamando.
var novice := false
## Segundos apertando qualquer coisa antes de começar a jogar.
var mess := 0.0
## O outro robô, para os dois não correrem atrás da mesma coisa.
var partner: Bot
var job := {}

var _think := 0.0
var _tap := 0.0
var _path := PackedVector2Array()
var _step := 0
var _repath := 0.0
var _stuck := 0.0
var _last := Vector2.ZERO
var _wiggle := 1.0
var _wiggle_wait := 0.0
var _dash_wait := 0.0
var _sidestep := 0.0
var _held := 0.0


static func make(number: int, level_of_skill: float) -> Bot:
	var bot := Bot.new()
	bot.index = number
	bot.skill = level_of_skill
	bot.novice = level_of_skill < 0.0
	return bot


func tick(party: Party, delta: float) -> void:
	var player := party.players[index]
	act = false
	dash = false
	throw = false
	move = Vector2.ZERO
	_dash_wait -= delta
	if party.state != Party.State.PLAYING:
		return
	if party.age < mess:
		_fumble(party)
		return
	if player.mode == Player.Mode.HUGGED:
		_wiggle_wait -= delta
		if _wiggle_wait <= 0.0:
			_wiggle_wait = lerpf(0.26, 0.13, skill)
			_wiggle = -_wiggle
		move = Vector2(_wiggle, 0)
		return
	if player.mode != Player.Mode.FREE:
		return
	_think -= delta
	if _think <= 0.0 or not _still_good(party, player):
		_think = lerpf(0.65, 0.2, skill)
		_choose(party, player)
	if job.is_empty():
		return
	_do(party, player, delta)


## Anda para um lado qualquer, segura e solta os botões sem saber o que fazem.
func _fumble(party: Party) -> void:
	var beat := int(party.age / 0.35)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([beat / 2, index, Party.fixed_seed])
	move = Vector2.from_angle(dice.randf() * TAU) if dice.randf() < 0.85 else Vector2.ZERO
	dice.seed = hash([beat, index, Party.fixed_seed, "botões"])
	act = dice.randf() < 0.45
	dash = dice.randf() < 0.12
	throw = dice.randf() < 0.3


# --- escolher ---------------------------------------------------------------------

func _still_good(party: Party, player: Player) -> bool:
	if job.is_empty():
		return false
	if job.has("throw"):
		return not player.stack.is_empty()
	if job.has("npc"):
		return is_instance_valid(job.npc)
	if not is_instance_valid(job.touch.node):
		return false
	return not job.touch.verb(player).is_empty() or player.position.distance_to(job.touch.place()) > 60.0 or party.age < 0.1


func _follow(party: Party, player: Player) -> void:
	job = {}
	_path = PackedVector2Array()
	_repath = 0.0
	var least := INF
	for touch in party.hud.coach.useful_to(player):
		var distance := player.position.distance_to(touch.place())
		if distance < least:
			least = distance
			job = {"touch": touch, "verb": touch.verb(player)}


func _choose(party: Party, player: Player) -> void:
	if novice and party.warm_up:
		_follow(party, player)
		return
	var options: Array[Dictionary] = []
	var wants := {Item.Kind.BEER: 0, Item.Kind.MEAT: 0}
	var least := 1.0
	for guest in party.guests:
		if guest.mood == Guest.Mood.WANTING:
			wants[guest.want] += 1
			least = minf(least, guest.patience)
	var carried := {Item.Kind.BEER: 0, Item.Kind.EMPTY: 0, Item.Kind.RAW: 0, Item.Kind.MEAT: 0, Item.Kind.BURNT: 0}
	var chilled := 0
	for item in player.stack:
		carried[item.kind] += 1
		chilled += int(item.is_cold())
	var cold := chilled > 0
	for touch in party.touches:
		if not is_instance_valid(touch.node):
			continue
		var verb: String = touch.verb(player)
		if verb.is_empty():
			continue
		var value := 0.0
		var node := touch.node
		match verb:
			"SERVE":
				var guest := node as Guest
				if guest._accepts(player.stack[player.find(guest.want)]):
					value = 95.0 + 60.0 * (1.0 - guest.patience)
			"TAKE_COLD":
				var need: int = wants[Item.Kind.BEER] - chilled
				if need > 0:
					value = 74.0
					# Já está no isopor: leva uma para cada um que pediu.
					if skill > 0.4 and cold and player.position.distance_to(touch.place()) < 48.0:
						value = 170.0
				elif not cold and party.time_left() > 5.0 and skill > 0.4:
					value = 12.0
			"PICK":
				var item := (node as FloorItem).item
				if item.kind == Item.Kind.EMPTY:
					value = 44.0 if carried[Item.Kind.BEER] == 0 or not cold else 22.0
				elif item.kind == Item.Kind.MEAT and wants[Item.Kind.MEAT] > 0:
					value = 60.0
			"RETURN": value = 52.0 + 9.0 * carried[Item.Kind.EMPTY]
			"TRADE": value = 52.0
			"TAKE_FULL": value = 48.0 if carried[Item.Kind.EMPTY] == 0 else 20.0
			"CHILL": value = 56.0 if not cold else 0.0
			"SWAP": value = 72.0 if wants[Item.Kind.BEER] > 0 else 14.0
			"GRILL": value = 66.0
			"TAKE_MEAT": value = 78.0 if wants[Item.Kind.MEAT] > carried[Item.Kind.MEAT] else 0.0
			"TAKE_BURNT": value = 24.0
			"TAKE_RAW":
				var cooking := 0
				for grill in party.grills:
					for slot in grill.slots:
						cooking += int(slot >= 0.0 and slot < 2.0)
					if not grill.lit:
						cooking = 9
				if carried[Item.Kind.RAW] == 0 and cooking + carried[Item.Kind.MEAT] < maxi(1, wants[Item.Kind.MEAT]) and party.level.meat > 0.0:
					value = 50.0 if wants[Item.Kind.MEAT] > 0 else 26.0
			"LIGHT": value = 58.0
			"MUSIC_BACK": value = 60.0
			"TURN_DOWN": value = 88.0
			"TURN_UP": value = 62.0 if party.neighbor == null or not party.neighbor.complaining() else 0.0
			"FIX": value = 120.0
			"COVER": value = 90.0
			"GIVE":
				if node is Uncle and (node as Uncle).doing == Uncle.Doing.CHASE and carried[Item.Kind.BEER] >= 2 and skill > 0.5:
					value = 50.0
				elif node is Neighbor:
					value = 110.0
			"FREE": value = 100.0
			"PET":
				# Carinho só vale a viagem quando a carne corre risco.
				if (node as Dog).mouth != null:
					value = 70.0
				elif (node as Dog).full <= 0.0 and skill > 0.5:
					value = 20.0
		if value <= 0.0:
			continue
		if partner != null and not partner.job.is_empty() and partner.job.get("touch") == touch and verb in ["SERVE", "PICK", "FIX", "COVER", "TURN_DOWN", "TURN_UP", "LIGHT", "TAKE_RAW", "MUSIC_BACK"]:
			value *= 0.25
		var distance := player.position.distance_to(touch.place())
		# Longe vale menos, mas nunca nada: sem isto ele ficava parado com a mão cheia.
		options.append({"touch": touch, "verb": verb, "score": maxf(value - distance * 0.16, value * 0.15)})
	# Queimado na mão não serve para ninguém: larga jogando.
	if carried[Item.Kind.BURNT] > 0 or (carried[Item.Kind.MEAT] > 0 and wants[Item.Kind.MEAT] == 0 and player.stack.size() >= party.mods.capacity):
		options.append({"throw": true, "verb": "THROW", "score": 40.0})
	for node in party.flying:
		if node.fell and node.item.is_bottle() and node.progress() < 0.6 and player.has_room():
			var far := player.position.distance_to(node.to)
			if far < lerpf(20.0, 70.0, skill):
				options.append({"npc": node, "verb": "SAVE", "score": 130.0 - far})
	var fragile: int = carried[Item.Kind.BEER] + carried[Item.Kind.EMPTY]
	for npc in party.crowd:
		if fragile > 0 and skill > 0.4:
			break
		var near := player.position.distance_to(npc.position)
		if npc is Guest and npc.mood == Guest.Mood.LEAVING and npc.holding != null and near < lerpf(60.0, 170.0, skill):
			options.append({"npc": npc, "verb": "BUMP", "score": 86.0 - near * 0.2})
		elif npc is Brother and npc.doing == Brother.Doing.MEDDLE and near < lerpf(80.0, 240.0, skill):
			options.append({"npc": npc, "verb": "BUMP", "score": 64.0 - near * 0.12})
	job = {}
	var best := 0.0
	for option in options:
		if option.score > best:
			best = option.score
			job = option
	_path = PackedVector2Array()
	_repath = 0.0


# --- fazer --------------------------------------------------------------------------

func _do(party: Party, player: Player, delta: float) -> void:
	if job.has("throw"):
		var hold := fposmod(party.age, 0.5) < 0.25
		throw = hold
		move = Vector2(0, 1) if player.position.y < 230 else Vector2(0, -1)
		return
	var bumping := job.has("npc")
	var place: Vector2 = job.npc.position if bumping else job.touch.place()
	var gap := place - player.position
	if job.verb == "SAVE":
		gap = (job.npc as FlyingItem).to - player.position
		move = gap.normalized() if gap.length() > 3.0 else Vector2.ZERO
		return
	if bumping and gap.length() < 46.0 and _dash_wait <= 0.0 and party.grid.line_clear(player.position, place):
		move = gap.normalized()
		dash = true
		_dash_wait = 0.9
		return
	if not bumping and player.target == job.touch:
		var verb: String = job.touch.verb(player)
		if job.touch.seconds > 0.0:
			# Terminou: solta o botão, porque o jogo só começa outra ação depois disso.
			act = job.touch.progress >= _held
			_held = job.touch.progress if act else 0.0
			return
		_tap -= delta
		if _tap <= 0.0:
			_tap = lerpf(0.3, 0.15, skill)
			act = true
		if verb != job.verb:
			_think = 0.0
		return
	# Outra coisa do mesmo móvel está na frente: resolve ela primeiro, como uma pessoa faria.
	if not bumping and player.target != null and player.target.node == job.touch.node and player.target.seconds == 0.0:
		_tap -= delta
		if _tap <= 0.0:
			_tap = lerpf(0.3, 0.15, skill)
			act = true
		return
	_walk_to(party, player, place, delta, 6.0 if bumping else 12.0)


func _walk_to(party: Party, player: Player, place: Vector2, delta: float, close: float) -> void:
	_repath -= delta
	if _repath <= 0.0 or _path.is_empty():
		_repath = 0.4
		_path = party.grid.path(player.position, party.grid.nearest_free(place))
		_step = 0
	while _step < _path.size() - 1 and player.position.distance_to(_path[_step]) < 5.0:
		_step += 1
	var goal := _path[_step] if _step < _path.size() else place
	var way := goal - player.position
	if player.position.distance_to(place) < close:
		way = place - player.position
	if way.length() < 1.0:
		way = place - player.position
	move = way.normalized()
	# Desvia de quem está no caminho.
	for npc in party.crowd:
		if npc.seated or (job.has("npc") and job.npc == npc):
			continue
		var gap := npc.position - player.position
		if gap.length() < 30.0 and gap.normalized().dot(move) > 0.45:
			var side := Vector2(-move.y, move.x)
			if side.dot(gap) > 0.0:
				side = -side
			move = (move + side * lerpf(0.4, 1.1, skill)).normalized()
	# Preso num canto: anda de lado um instante.
	if player.position.distance_to(_last) < 0.3:
		_stuck += delta
	else:
		_stuck = maxf(0.0, _stuck - delta * 2.0)
	_last = player.position
	if _stuck > 0.5:
		_stuck = 0.0
		_sidestep = 0.3
	if _sidestep > 0.0:
		_sidestep -= delta
		move = move.rotated(1.4 if index == 0 else -1.4)
	# Arrancada em trecho longo e livre, sem poça e sem gente no caminho.
	if skill > 0.55 and _dash_wait <= 0.0 and way.length() > 90.0 and party.grid.line_clear(player.position, player.position + move * 62.0):
		var clear := not party.mods.soapy
		for puddle in party.puddles:
			if puddle.position.distance_to(player.position + move * 32.0) < 40.0:
				clear = false
		for npc in party.crowd:
			var ahead := npc.position - player.position
			if ahead.length() < 78.0 and ahead.normalized().dot(move) > 0.7:
				clear = false
		if clear:
			dash = true
			_dash_wait = 1.2
