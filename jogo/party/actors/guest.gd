class_name Guest
extends Npc
## Convidado: chega, descansa, pede, bebe, larga o casco. Se cansar de esperar,
## vai embora levando uma garrafa debaixo do braço.

enum Mood { ARRIVING, RESTING, WANTING, ENJOYING, GRABBING, LEAVING, WATCHING }

const LOOKS: Array[String] = [
	"conv_1", "conv_2", "conv_3", "conv_4", "conv_5",
	"conv_6", "conv_7", "conv_8", "conv_9", "conv_10",
]

var mood := Mood.ARRIVING
var spot: Spot
var want := Item.Kind.BEER
var patience := 1.0
var wait := 26.0
var timer := 0.0
## Garrafa na mão: bebendo, ou levando embora.
var holding: Item
var touch: Touch
var bubble := Bubble.new()
## Está no trenzinho: quem decide por onde ele anda é a fila.
var conga := false

var _prey: Dictionary = {}
var _rethink := 0.0
var _dances := false
var _thirsty := false
## Quanto falta para agradecer. O gole vem antes, e os pontos sobem sem balão na frente.
var _thanks := 0.0


func setup() -> void:
	speed = party.rng.randf_range(42.0, 52.0)
	voice = "conv"
	dress(party.free_look())
	_dances = party.rng.randf() < 0.55
	add_child(bubble)
	touch = Touch.make(self, 33.0, _check, _use)
	touch.priority = 2.0
	touch.glow = sprite
	party.touches.append(touch)
	party.guests.append(self)


func _exit_tree() -> void:
	super()
	if Party.now != null:
		party.touches.erase(touch)
		party.guests.erase(self)


## Já começa a fase no lugar, sem precisar entrar pela porta.
func settle(at: Spot) -> void:
	_claim(at)
	position = at.global_position
	_sit()
	timer = party.rng.randf_range(0.6, 3.5)


func enter(at: Spot) -> void:
	_claim(at)
	mood = Mood.ARRIVING
	go_to(at.global_position)


# --- decisão ------------------------------------------------------------------

func think(delta: float) -> void:
	bubble.shown = asking()
	bubble.angry = mood != Mood.WANTING
	bubble.patience = patience
	bubble.kind = want
	bubble.position = Vector2(0, -56 + sink)
	bubble.hop = touch.hop()
	leap = touch.hop() * 6.0
	if _thanks > 0.0:
		_thanks -= delta
		if _thanks <= 0.0:
			bark("BARK_THANKS", 1.4)
	if party.warm_up:
		_keep_place()
	if conga:
		_ride(delta)
		return
	match mood:
		Mood.ARRIVING:
			if arrived():
				_sit()
		Mood.RESTING:
			_groove()
			if stagger <= 0.0 and arrived():
				timer -= delta * party.thirst()
				if timer <= 0.0 and party.director.may_ask():
					ask()
		Mood.WANTING:
			# Braço para cima, uma batida sim e outra não: "é aqui!"
			pose = 7 if touch.calling and int(Audio.beat() + _offbeat) % 2 == 0 else -1
			_lose_patience(delta)
		Mood.ENJOYING:
			timer -= delta
			# Vira a garrafa em goles, não de uma vez.
			pose = 3 if drinking() and fposmod(timer, 2.4) > 1.0 else -1
			if timer <= 0.0:
				_finish()
		Mood.GRABBING:
			pose = -1
			if _prey.what == "hands":
				_chase(delta)
			elif arrived():
				_grab()
		Mood.LEAVING:
			pose = -1
			if arrived():
				_gone()
		Mood.WATCHING:
			pose = -1
			if arrived():
				looking_up = true


## Tem pedido em cima da cabeça.
func asking() -> bool:
	return mood == Mood.WANTING or mood == Mood.GRABBING or (mood == Mood.LEAVING and holding == null)


func drinking() -> bool:
	return mood == Mood.ENJOYING and holding != null and holding.kind == Item.Kind.BEER


func ask(what: int = -1) -> void:
	mood = Mood.WANTING
	if what >= 0:
		want = what as Item.Kind
	else:
		var hungry := party.level.meat > 0.0 and not party.mods.only_beer and party.has_grill()
		want = Item.Kind.MEAT if hungry and party.rng.randf() < party.level.meat else Item.Kind.BEER
	patience = 1.0
	wait = party.patience_seconds() * party.rng.randf_range(0.92, 1.1)
	pose = -1
	looking_up = false if not seated else looking_up
	Audio.play("pede", -8.0, 1.0 if want == Item.Kind.BEER else 0.86)
	if party.rng.randf() < 0.2 or (party.warm_up and party.stats.served == 0):
		bark("BARK_BEER" if want == Item.Kind.BEER else "BARK_MEAT", 1.6)


## Recebe o item se for o que pediu. Devolve falso quando recusa.
func serve(item: Item, player: Player, thrown: bool) -> bool:
	if not _accepts(item):
		return false
	var back := mood != Mood.WANTING
	var quick := patience > 0.6 and not back
	if holding != null:
		party.drop(holding, position + Vector2(party.rng.randf_range(-14, 14), 6))
	holding = item
	_prey = {}
	stop()
	mood = Mood.ENJOYING
	timer = party.rng.randf_range(6.5, 10.0) if item.kind == Item.Kind.BEER else party.rng.randf_range(3.5, 5.5)
	if party.warm_up:
		# Sede de quem acabou de chegar: o casco aparece antes de a pessoa se perguntar "e agora?".
		timer *= 0.35
	_squash = Vector2(0.88, 1.14)
	party.served(self, item, player, quick, thrown, back)
	return true


func thank() -> void:
	_thanks = 0.8


func give_up() -> void:
	conga = false
	party.guest_quit(self)
	_free_spot()
	bark("BARK_LEAVE", 2.4)
	mood = Mood.GRABBING
	_hunt()


# --- trechos --------------------------------------------------------------------

func _lose_patience(delta: float) -> void:
	if party.warm_up:
		return
	patience -= delta * party.hurry() / wait
	if patience <= 0.0:
		give_up()
	elif patience < 0.25 and fposmod(party.clock, 1.0) < delta:
		Audio.play("tique", -10.0)


## No trenzinho a vida continua: dá sede, a paciência gasta e o gole é andando.
func _ride(delta: float) -> void:
	match mood:
		Mood.RESTING:
			timer -= delta * party.thirst()
			if timer <= 0.0 and party.director.may_ask():
				ask()
		Mood.WANTING:
			_lose_patience(delta)
		Mood.ENJOYING:
			timer -= delta
			if timer <= 0.0:
				_finish()


## No esquenta, quem foi empurrado volta para onde estava: a laje fica fácil de ler.
func _keep_place() -> void:
	if spot != null and arrived() and position.distance_to(spot.global_position) > 10.0 and not party.guarded(position, 26.0):
		go_to(spot.global_position)


func _groove() -> void:
	if not _dances or seated or not arrived() or not party.music_on():
		pose = -1
		return
	# Dança dois compassos, descansa dois.
	var beat := Audio.beat() + _offbeat
	if int(beat / 4.0) % 2 == 0:
		pose = 7
		flip = int(beat) % 2 == 0
	else:
		pose = -1


func _sit() -> void:
	mood = Mood.RESTING
	timer = party.rest_seconds() if timer <= 0.0 else timer
	if spot == null:
		return
	seated = spot.seated
	sink = spot.lower if seated else 0.0
	looking_up = spot.look_up
	flip = party.rng.randf() < 0.5
	if seated:
		position = spot.global_position


func _finish() -> void:
	pose = -1
	if holding != null and holding.kind == Item.Kind.BEER:
		party.drop(Item.make(Item.Kind.EMPTY), party.free_ground_near(position, 17.0))
		Audio.play("casco", -8.0, 0.9)
		# O primeiro casco da noite cai com um "valeu!", para o olho voltar para lá.
		if party.warm_up and party.floor_items.is_empty() and party.stats.empties == 0:
			bark("BARK_THANKS", 1.6)
	holding = null
	if _thirsty:
		_thirsty = false
		mood = Mood.RESTING
		timer = 0.2
		return
	if conga:
		mood = Mood.RESTING
		timer = party.rest_seconds()
		return
	if spot == null:
		var place := party.free_spot(position)
		if place != null:
			enter(place)
			return
	mood = Mood.RESTING
	timer = party.rest_seconds()
	if party.rng.randf() < 0.3 and not party.warm_up:
		var other := party.free_spot(position)
		if other != null:
			_free_spot()
			enter(other)


## Escolhe a garrafa mais fácil de levar e vai até ela.
func _hunt() -> void:
	_prey = party.nearest_bottle(position)
	if _prey.is_empty():
		_leave()
		return
	go_to(_prey.at)
	if _prey.what == "hands":
		timer = 8.0
		speed = 66.0
		bark("BARK_YOURS", 2.0)


## Atrás da pilha de quem está servindo. Cansa depois de um tempo.
func _chase(delta: float) -> void:
	var player: Player = _prey.node
	timer -= delta
	_rethink -= delta
	if player.top_bottle() < 0:
		_hunt()
	elif stagger <= 0.0 and player.mode != Player.Mode.DASH and position.distance_to(player.position) < 19.0:
		_grab()
	elif timer <= 0.0:
		_prey = {}
		_leave()
	elif _rethink <= 0.0:
		_rethink = 0.25
		go_to(player.position)


func _grab() -> void:
	var item: Item = party.snatch(_prey)
	_prey = {}
	if item == null:
		# Alguém tirou da frente: tenta a próxima mais perto.
		_hunt()
		return
	holding = item
	Audio.play("larga", -2.0, 0.8)
	party.fx.word(position + Vector2(0, -60), tr("MINE"), Ui.CORAL)
	_leave()


func _leave() -> void:
	mood = Mood.LEAVING
	speed = 54.0
	go_to(party.level.door())


func _gone() -> void:
	if holding != null:
		party.lose_casco(position + Vector2(0, -20), "stolen")
		holding = null
	party.door_used()
	party.director.guest_left()
	queue_free()


# --- toque e pancada ---------------------------------------------------------------

func _accepts(item: Item) -> bool:
	if mood == Mood.WANTING or mood == Mood.GRABBING or mood == Mood.LEAVING:
		return item.kind == want and (item.kind != Item.Kind.BEER or item.is_cold())
	return false


func can_catch(item: Item) -> bool:
	return _accepts(item)


func catch_point() -> Vector2:
	return position


func do_catch(item: Item, thrower: Player) -> void:
	serve(item, thrower, true)


func _check(player: Player) -> String:
	if mood != Mood.WANTING and mood != Mood.GRABBING and mood != Mood.LEAVING:
		return ""
	return "SERVE" if player.find(want) >= 0 else ""


func _use(player: Player) -> void:
	var at := player.find(want)
	var item := player.stack[at]
	if not _accepts(item):
		bark("BARK_WARM", 1.8)
		if not party.warm_up:
			patience = maxf(0.05, patience - 0.06)
		Audio.play("recusa")
		_squash = Vector2(1.12, 0.9)
		return
	player.give(at)
	serve(item, player, false)


func on_nudge(_player: Player) -> void:
	if mood == Mood.RESTING and party.rng.randf() < 0.3:
		bark("BARK_BUMP", 1.3)


func on_shove(player: Player, way: Vector2) -> void:
	if mood == Mood.LEAVING and holding != null:
		# Deu tempo: o casco voa da mão de quem ia levando.
		party.toss(holding, position, position + way * 30.0, null, null, true)
		holding = null
		say(tr("BARK_HEY"), 1.4)
		party.stats.rescued += 1
		player.cheer(0.6)
	elif not seated:
		bark("BARK_BUMP", 1.4)
	if conga:
		leave_conga()
	if holding != null and mood == Mood.ENJOYING and holding.kind == Item.Kind.BEER and not seated:
		party.toss(holding, position, position + way * 26.0, null, null, true)
		holding = null
		ask(Item.Kind.BEER)


# --- conversa -------------------------------------------------------------------------

## Conversa de convidado é tempero: com três balões na tela, os outros ficam quietos.
func bark(id: String, seconds: float = 2.0) -> void:
	var hint := id.begins_with("HINT_")
	if hint or id in ["BARK_LEAVE", "BARK_YOURS", "BARK_WARM"] or party.talkers() < 3:
		super(id, seconds)
		if hint and talking():
			_speech.hint = true


## Com um pedido no caminho, a fala sobe um andar.
func head_height() -> float:
	return super() - (28.0 if asking() else 0.0)


# --- eventos --------------------------------------------------------------------------

## Sede geral: gol, saideira, fim de samba.
func get_thirsty(after: float) -> void:
	if mood == Mood.RESTING or mood == Mood.WATCHING:
		mood = Mood.RESTING
		timer = after
		want = Item.Kind.BEER
	elif mood == Mood.ENJOYING:
		_thirsty = true


func calm_down(amount: float) -> void:
	if mood == Mood.WANTING:
		patience = minf(1.0, patience + amount)


func free_to_play() -> bool:
	return mood == Mood.RESTING and timer > 0.5 and stagger <= 0.0 and not conga


## Só não entra no trenzinho quem está chegando, indo embora ou vendo o jogo.
func up_for_conga() -> bool:
	return not conga and stagger <= 0.0 and mood in [Mood.RESTING, Mood.WANTING, Mood.ENJOYING]


func join_conga() -> void:
	conga = true
	_free_spot()
	stop()


## Desce do trem, porque ele acabou ou porque alguém atropelou.
func leave_conga() -> void:
	conga = false
	pose = -1
	if mood == Mood.RESTING:
		back_to_party()


func watch(point: Vector2) -> void:
	_free_spot()
	seated = false
	sink = 0.0
	mood = Mood.WATCHING
	timer = maxf(timer, 1.0)
	go_to(point)


func back_to_party() -> void:
	pose = -1
	var place := party.free_spot(position)
	if place == null:
		mood = Mood.RESTING
		timer = party.rest_seconds()
		return
	enter(place)


func _claim(at: Spot) -> void:
	_free_spot()
	spot = at
	at.taken = self


func _free_spot() -> void:
	if spot != null:
		spot.taken = null
	spot = null
	seated = false
	sink = 0.0


func _draw() -> void:
	super()
	if holding == null or mood == Mood.ENJOYING and pose == 3:
		return
	var side := -1.0 if flip else 1.0
	if holding.kind == Item.Kind.BEER or holding.kind == Item.Kind.EMPTY:
		holding.draw(self, Vector2(15.0 * side, -11 + sink), 0.12 * side)
	else:
		holding.draw(self, Vector2(13.0 * side, -14 + sink), 0.5 * side)
