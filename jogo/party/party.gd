class_name Party
extends Node2D
## Uma festa em andamento: relógio, cascos, pontos e todo mundo que está na laje.
##
## Os objetos se registram aqui ao entrar e perguntam o que precisam por
## `Party.now`. A regra de ouro: a soma das garrafas espalhadas pela fase é
## sempre igual a `cascos`. Quem some com uma garrafa chama `lose_casco`.

enum State { INTRO, PLAYING, OVER }

const FLOOR := Rect2(20, 108, 600, 240)
## Nos últimos segundos todo mundo pede e tudo vale o dobro.
const LAST_CALL := 30.0
const TOP_COMBO := 4

static var now: Party
## Os testes fixam a sorte para repetir a mesma partida.
static var fixed_seed := 0

var state := State.INTRO
var level: Level
var mods: Mods
var rng := RandomNumberGenerator.new()
var grid := Grid.new()

var clock := 0.0
## Segundos desde o começo. Anda também no esquenta, quando o relógio espera.
var age := 0.0
## O esquenta: ninguém desiste e garrafa não quebra, até um casco dar a volta completa.
var warm_up := false
## Garrafas que o bar ainda vai mandar. Sobem na cesta, junto com as trocadas.
var owed := 0
var last_call := false
var score := 0
## Meta de pontos da rodada no infinito. Na campanha é zero: basta chegar ao fim.
var quota := 0
var cascos := 0
var combo := 1
var streak := 0
## 0 é céu limpo. `storm` escurece, `rain` molha.
var rain := 0.0
var storm := 0.0
var won := false

var players: Array[Player] = []
var guests: Array[Guest] = []
var crowd: Array[Npc] = []
var dogs: Array[Dog] = []
var touches: Array[Touch] = []
var floor_items: Array[FloorItem] = []
var flying: Array[FlyingItem] = []
var puddles: Array[Puddle] = []

var coolers: Array[Cooler] = []
var baskets: Array[Basket] = []
var grills: Array[Grill] = []
var meat_boxes: Array[MeatBox] = []
var speaker: Speaker
var tv: Tv
var tarp: Tarp
var neighbor: Neighbor

## Números para a tela de resultado e para as conquistas.
var stats := {
	"served": 0, "empties": 0, "returned": 0, "broken": 0, "stolen": 0, "saves": 0,
	"rescued": 0, "slips": 0, "uncle": 0, "aunt": 0.0, "dog": 0, "pets": 0, "burnt": 0,
	"goals": 0, "neighbor": 0, "quit": 0, "best_combo": 1, "throws": 0,
}

var _shake := 0.0
var _looks: Array[String] = []
var _shown_looks: Array[Touch] = []

@onready var camera: Camera2D = $Camera
@onready var backdrop: Backdrop = $Backdrop
@onready var under: Node2D = $Under
@onready var cast: Node2D = $Cast
@onready var air: Node2D = $Air
@onready var fx: Fx = $Fx
@onready var hud: Hud = $Hud
@onready var director: Director = $Director


func _enter_tree() -> void:
	now = self


func _exit_tree() -> void:
	Audio.stop_loops()
	Audio.speed(1.0)
	Audio.muffle(false)
	if now == self:
		now = null


func _ready() -> void:
	if fixed_seed != 0:
		rng.seed = fixed_seed
	else:
		rng.randomize()
	if Game.run != null:
		mods = Game.run.mods()
		quota = Game.run.goal(Game.players)
	else:
		mods = Mods.new()
		if Save.setting("calm"):
			mods.calm()
	level = (load(Game.level_scene()) as PackedScene).instantiate()
	cast.add_child(level)
	if Game.run != null:
		level.redecorate(Game.run.round_number - 1, Game.run.trouble)
	backdrop.adopt(level)
	grid.build(level.solids(), FLOOR)
	for i in Game.players:
		var player := Player.make(i, level.start(i))
		cast.add_child(player)
		players.append(player)
	warm_up = Game.run == null and level.opening.x > 0
	_stock()
	director.setup(self)
	director.fill()
	backdrop.setup(self)
	hud.setup(self)
	pick_music()
	Audio.layers = 1.0
	# Quem chega para o esquenta já entra andando: não há relógio para esperar por ninguém.
	if warm_up:
		begin()
	else:
		hud.intro()


## Quatro já gelando, ou mais quando a cesta não dá conta do resto. No esquenta são poucas,
## todas geladas, e o bar fica devendo o resto do engradado.
func _stock() -> void:
	if Game.run != null:
		cascos = Game.run.cascos
	else:
		cascos = (level.cascos.x if players.size() == 1 else level.cascos.y) + mods.cascos
	if warm_up:
		var few := mini(cascos, level.opening.x if players.size() == 1 else level.opening.y)
		owed = cascos - few
		cascos = few
	var left := cascos
	var cold := maxi(4, ceili(float(cascos - baskets.size() * Basket.ROOM) / coolers.size()))
	for cooler in coolers:
		while left > 0 and cooler.slots.size() < mini(cold, cooler.size()):
			cooler.slots.append(Item.make(Item.Kind.BEER, 1.0))
			left -= 1
	for basket in baskets:
		while left > 0 and basket.items.size() < Basket.ROOM:
			basket.items.append(Item.make(Item.Kind.BEER, 0.0))
			left -= 1
	# O que não coube espera no chão, perto da cesta.
	while left > 0:
		drop(Item.make(Item.Kind.EMPTY), free_ground_near(baskets[0].work_place() + Vector2(0, 14), 34.0))
		left -= 1


func begin() -> void:
	if state != State.INTRO:
		return
	state = State.PLAYING
	Controls.flush()
	if not warm_up:
		Audio.play("comeca")
	pick_music()


# --- quadro a quadro -------------------------------------------------------------

func _physics_process(delta: float) -> void:
	for touch in touches:
		touch.tick(delta)
	if state != State.PLAYING:
		return
	age += delta
	if not warm_up:
		clock += delta
	elif _came_full_circle():
		_kick_off()
	director.tick(delta)
	_bump_into_each_other(delta)
	if warm_up:
		# A roda vai chegando junto com as primeiras entregas.
		Audio.layers = 1.0 + 0.5 * minf(stats.served, 2.0)
	elif speaker == null or speaker.loud:
		Audio.layers = 5.0 if last_call else 2.0 + 2.0 * clampf(clock / (level_seconds() * 0.6), 0.0, 1.0)
	if not last_call and time_left() <= LAST_CALL:
		_start_last_call()
	if cascos <= 0:
		finish(false)
	elif time_left() <= 0.0:
		finish(score >= quota)


func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 14.0)
	var power: float = _shake * Save.setting("shake")
	camera.offset = (Vector2(randf_range(-power, power), randf_range(-power, power)) * Ui.UNIT).round() / Ui.UNIT
	_highlight()


func _highlight() -> void:
	for touch in _shown_looks:
		if is_instance_valid(touch.glow):
			touch.glow.material = null
	_shown_looks.clear()
	for player in players:
		if player.target != null and is_instance_valid(player.target.glow):
			player.target.glow.material = Outline.of(player.index)
			_shown_looks.append(player.target)


## Corpos não atravessam corpos. Andando empurra de leve; correndo, derruba.
func _bump_into_each_other(delta: float) -> void:
	for player in players:
		for npc in crowd:
			if npc.seated:
				continue
			var gap := npc.position - player.position
			gap.y *= 1.5
			var room := 12.0 if npc is Dog or npc is Kid else 14.0
			var distance := gap.length()
			if distance >= room:
				continue
			var way := (npc.position - player.position).normalized() if distance > 0.1 else Vector2.RIGHT
			if player.mode == Player.Mode.DASH:
				var charge := player.velocity.normalized()
				npc.shove(player, charge)
				player.crash(charge, false)
				continue
			var overlap := room - distance
			player.move_and_collide(-way * overlap * 0.6)
			var next := npc.position + way * overlap * 0.4
			if grid.is_free(next):
				npc.position = next
			if player.mode == Player.Mode.FREE and player.velocity.dot(way) > 55.0 and npc.nudge(player):
				player.stumble(0.62 if _in_line(npc) or npc is Kid else 0.44, way)
	for i in crowd.size():
		var a := crowd[i]
		if a.seated or _in_line(a):
			continue
		for j in range(i + 1, crowd.size()):
			var b := crowd[j]
			if b.seated or _in_line(b):
				continue
			var gap := b.position - a.position
			var distance := gap.length()
			if distance > 13.0 or distance < 0.1:
				continue
			var step := gap / distance * (13.0 - distance) * delta * 5.0
			if grid.is_free(a.position - step):
				a.position -= step
			if grid.is_free(b.position + step):
				b.position += step


func _in_line(npc: Npc) -> bool:
	return npc is Guest and (npc as Guest).conga


# --- relógio -----------------------------------------------------------------------

func level_seconds() -> float:
	return EndlessRun.SECONDS if Game.run != null else level.seconds


func time_left() -> float:
	return maxf(0.0, level_seconds() - clock)


## Hora da noite dentro da história, para o céu e para o relógio do placar.
func hour() -> float:
	if Game.run != null:
		# No infinito a noite nunca acaba: cada rodada anda uma hora.
		return 20.0 + fposmod(float(Game.run.round_number - 1) + clock / level_seconds(), 7.0)
	return lerpf(level.hour_start, level.hour_end, clampf(clock / level.seconds, 0.0, 1.0))


## Um casco desceu, voltou cheio e entrou no gelo: quem joga já viu a volta inteira.
func _came_full_circle() -> bool:
	if stats.returned == 0:
		return false
	for cooler in coolers:
		for item in cooler.slots:
			if item.chill < Cooler.DRINKABLE:
				return true
	return false


## Acabou o esquenta. Chega mais gente e o relógio começa a valer.
func _kick_off() -> void:
	warm_up = false
	hud.banner(tr("KICK_OFF"), Ui.GOLD, true)
	backdrop.sky.celebrate(4)
	Audio.play("comeca")
	Audio.play("eee", -6.0)
	director.kick_off()


func _start_last_call() -> void:
	last_call = true
	hud.banner(tr("LAST_CALL"), Ui.GOLD, true)
	Audio.play("saideira", 1.0)
	Audio.duck(9.0)
	Audio.speed(1.06)
	director.last_call()
	shake(3.0)
	used("LAST_CALL")


func finish(victory: bool) -> void:
	if state != State.PLAYING:
		return
	state = State.OVER
	won = victory
	Audio.stop_loops()
	Audio.speed(1.0)
	if victory:
		fx.confetti(70)
		backdrop.sky.celebrate(12)
		Audio.play("vitoria")
		for player in players:
			player.cheer(3.0)
	else:
		Audio.play("derrota")
		Audio.music("")
	hud.finish(victory)


# --- regras da turma ------------------------------------------------------------------

func music_on() -> bool:
	return speaker == null or speaker.loud


func pick_music() -> void:
	var sad := mods.sad_music or (speaker != null and speaker.sad)
	Audio.music("sofrencia" if sad else "pagode")


## Quanto a sede anda mais rápido.
func thirst() -> float:
	return 1.0 / mods.rest


## Quanto a paciência gasta mais rápido.
func hurry() -> float:
	var value := 1.0
	if not music_on():
		value *= 1.35
	elif speaker != null and speaker.sad:
		value *= 1.4
	return value


func patience_seconds() -> float:
	var value := level.patience * mods.patience
	if Game.run != null:
		value *= Game.run.patience()
	# Quem está sozinho atravessa a laje inteira para tudo.
	if players.size() == 1:
		value *= 1.12
	if last_call:
		value = maxf(value, 24.0)
	return value


func rest_seconds() -> float:
	if last_call:
		return rng.randf_range(1.0, 3.0)
	return rng.randf_range(level.rest.x, level.rest.y)


func has_grill() -> bool:
	return not grills.is_empty()


## Quantas pessoas estão com balão de fala agora.
func talkers() -> int:
	var total := 0
	for npc in crowd:
		total += int(npc.talking())
	return total


## Um visual que ainda não está na festa, enquanto houver.
func free_look() -> String:
	if _looks.is_empty():
		_looks.assign(Guest.LOOKS)
		if mods.helper:
			_looks.erase("conv_7")
		for i in range(_looks.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var held := _looks[i]
			_looks[i] = _looks[j]
			_looks[j] = held
	return _looks.pop_back()


func free_spot(_near: Vector2) -> Spot:
	var free: Array[Spot] = []
	for spot in level.spots():
		if spot.taken == null:
			free.append(spot)
	return null if free.is_empty() else free[rng.randi_range(0, free.size() - 1)]


## Tem jogador por perto tomando conta?
func guarded(place: Vector2, radius: float) -> bool:
	for player in players:
		if player.position.distance_to(place) < radius:
			return true
	return false


func meddle_spots() -> Array[Node2D]:
	var found: Array[Node2D] = []
	found.append_array(grills)
	found.append_array(coolers)
	if speaker != null:
		found.append(speaker)
	return found


func home_basket() -> Basket:
	for basket in baskets:
		if basket.where == Basket.Where.HOME:
			return basket
	return baskets[0] if not baskets.is_empty() else null


## Todo mundo que pode receber alguma coisa pelo ar.
func catchers() -> Array[Node2D]:
	var found: Array[Node2D] = []
	found.append_array(players)
	found.append_array(guests)
	found.append_array(dogs)
	found.append_array(coolers)
	found.append_array(baskets)
	found.append_array(grills)
	if neighbor != null:
		found.append(neighbor)
	return found


# --- pontos -----------------------------------------------------------------------------

func served(guest: Guest, item: Item, player: Player, quick: bool, thrown: bool, back: bool) -> void:
	var points := 10
	var praise := ""
	if item.icy() or (item.kind == Item.Kind.MEAT and item.age < 9.0):
		points += 5
		praise = tr("ICY") if item.kind == Item.Kind.BEER else tr("JUICY")
	if quick:
		points += 5
	if thrown:
		points += 5
		praise = tr("NICE_THROW")
	if back:
		praise = tr("CAME_BACK")
	streak += 1
	stats.served += 1
	var before := combo
	combo = mini(1 + streak / 3, TOP_COMBO)
	stats.best_combo = maxi(stats.best_combo, combo)
	var where := guest.position + Vector2(0, -64)
	if not praise.is_empty():
		fx.word(where + Vector2(0, -12), praise, Ui.ICE if item.kind == Item.Kind.BEER else Ui.GOLD)
	add_score(points * combo * (2 if last_call else 1), where)
	Audio.play("serve_bom" if points >= 20 else "serve", 0.0, 1.0 + 0.06 * (combo - 1))
	if combo > before:
		Audio.play("combo", -2.0, 1.0 + 0.12 * (combo - 2))
	if player != null:
		player.cheer(0.45)
	if rng.randf() < 0.3:
		guest.thank()
	used("SERVED")


func add_score(points: int, where: Vector2) -> void:
	if score < quota and score + points >= quota:
		hud.banner(tr("QUOTA_MET"), Ui.MINT)
		Audio.play("estrela", 0.0, 1.2)
	score += points
	fx.word(where, "+%d" % points, Ui.GOLD if points >= 30 else Ui.CREAM)
	hud.bump_score()


func break_combo() -> void:
	if combo > 1:
		Audio.play("combo_fim", -4.0)
	streak = 0
	combo = 1


func guest_quit(guest: Guest) -> void:
	stats.quit += 1
	break_combo()
	Audio.play("desistiu")
	# No pé: em cima da cabeça já estão o balão e o que a pessoa fala.
	fx.word(guest.position + Vector2(0, 20), tr("QUIT"), Ui.CORAL)
	used("QUIT")


## Alguém pegou uma garrafa derrubada antes do chão.
func saved(player: Player) -> void:
	stats.saves += 1
	add_score(5, player.position + Vector2(0, -70))
	fx.word(player.position + Vector2(0, -84), tr("SAVED"), Ui.MINT, true)
	Audio.play("salvou")
	player.cheer(0.5)
	Save.add_stat("saves")
	if Save.stat("saves") >= 10.0:
		achieve("salvou")


# --- garrafas -------------------------------------------------------------------------------

## Joga um item pelo ar. `fell` é tombo: qualquer pessoa pode salvar.
func toss(item: Item, from: Vector2, to: Vector2, thrower: Player, receiver: Node2D, fell: bool = false) -> void:
	var node := FlyingItem.new()
	node.item = item
	node.from = from
	node.to = to.clamp(FLOOR.position, FLOOR.end) if receiver == null else to
	node.thrower = thrower
	node.receiver = receiver
	node.fell = fell
	if fell:
		node.seconds = mods.fall_time
		node.height = 26.0
	else:
		var distance := from.distance_to(to)
		node.seconds = 0.26 + distance / 420.0
		node.height = 10.0 + distance * 0.16
		stats.throws += 1
	air.add_child(node)


## O item chegou ao chão sem ninguém pegar.
func land(item: Item, where: Vector2) -> void:
	for gap in level.gaps():
		if gap.has_point(where):
			if item.is_bottle():
				lose_casco(where, "fell")
				Audio.play("quebra", -10.0, 0.8)
			return
	if item.is_bottle():
		if warm_up:
			drop(item, where)
			Audio.play("casco", -2.0, 0.8)
			fx.word(where + Vector2(0, -16), tr("PHEW"), Ui.MINT)
			return
		if mods.tape > 0:
			mods.tape -= 1
			drop(item, where)
			fx.word(where + Vector2(0, -16), tr("TAPED"), Ui.MINT)
			return
		_break(where)
	else:
		drop(item, where)
		Audio.play("larga", -4.0)


func drop(item: Item, where: Vector2) -> void:
	# No chão, cerveja cheia vira casco: ninguém serve garrafa que rolou.
	if item.kind == Item.Kind.BEER:
		item.kind = Item.Kind.EMPTY
	cast.add_child.call_deferred(FloorItem.make(item, grid.nearest_free(where)))
	_pending_drops += 1
	_settle_drops.call_deferred()


var _pending_drops := 0


func _settle_drops() -> void:
	_pending_drops = maxi(0, _pending_drops - 1)


func _break(where: Vector2) -> void:
	stats.broken += 1
	add_puddle(where, true, 13.0)
	Audio.play("quebra")
	fx.burst(where + Vector2(0, -4), [Color("9c5026"), Color("eea452"), Color("ffe6a8")], 14, 95.0, 320.0, 0.55, where.y + 3.0)
	shake(4.0)
	Game.freeze(0.05)
	lose_casco(where + Vector2(0, -14), "broken")
	break_combo()
	# Toda festa brasileira comemora copo quebrado.
	var cheers := 0
	for guest in guests:
		if cheers < 3 and guest.mood != Guest.Mood.WANTING and rng.randf() < 0.6 and not guest.talking():
			guest.say(tr("BARK_BREAK"), 1.3)
			cheers += 1
	if cheers > 0:
		Audio.play("eee", -4.0)


func lose_casco(where: Vector2, why: String) -> void:
	cascos -= 1
	if why == "stolen":
		stats.stolen += 1
		Audio.play("perdeu")
	fx.word(where, tr("MINUS_CASCO"), Ui.CORAL, false, 1.4)
	hud.bump_cascos()


## Casco desceu, o bar ficou contente: manda junto o que faltava do engradado.
func restock(basket: Basket) -> void:
	var extra := mini(owed, Basket.ROOM - basket.items.size())
	if extra <= 0:
		return
	for i in extra:
		basket.items.append(Item.make(Item.Kind.BEER))
	owed -= extra
	cascos += extra
	var text := tr("PLUS_CASCO") if extra == 1 else tr("PLUS_CASCOS") % extra
	fx.word(basket.global_position + Vector2(0, -46), text, Ui.MINT, true, 1.8)
	Audio.play("estrela", -6.0, 0.9)
	hud.gain_cascos()


func add_puddle(where: Vector2, glass: bool, seconds: float) -> void:
	under.add_child(Puddle.make(where, glass, seconds))


func is_wet(point: Vector2) -> bool:
	if mods.soapy:
		return true
	for puddle in puddles:
		if puddle.touches(point):
			return true
	return false


func is_covered(point: Vector2) -> bool:
	return tarp != null and tarp.covers(point)


func free_ground_near(center: Vector2, radius: float) -> Vector2:
	for i in 12:
		var at := center + Vector2.from_angle(rng.randf() * TAU) * radius * rng.randf_range(0.7, 1.1)
		if FLOOR.has_point(at) and grid.is_free(at):
			return at
	return grid.nearest_free(center)


## Onde está a garrafa mais fácil de levar: chão, isopor, cesta.
func nearest_bottle(from: Vector2) -> Dictionary:
	var best := {}
	var best_distance := INF
	for node in floor_items:
		if node.item.is_bottle() and not node.is_queued_for_deletion():
			var distance := node.position.distance_to(from)
			if distance < best_distance:
				best_distance = distance
				best = {"what": "floor", "node": node, "at": node.position}
	for cooler in coolers:
		# Prefere casco largado: só mexe no isopor se não houver nada por perto.
		var distance := cooler.work_place().distance_to(from) + 90.0
		if not cooler.slots.is_empty() and distance < best_distance:
			best_distance = distance
			best = {"what": "cooler", "node": cooler, "at": cooler.work_place()}
	for basket in baskets:
		var distance := basket.work_place().distance_to(from) + 90.0
		if basket.where == Basket.Where.HOME and not basket.items.is_empty() and distance < best_distance:
			best_distance = distance
			best = {"what": "basket", "node": basket, "at": basket.work_place()}
	# Nada dando sopa: sobra a pilha de quem está servindo.
	if best.is_empty():
		for player in players:
			var distance := player.position.distance_to(from)
			if player.top_bottle() >= 0 and distance < best_distance:
				best_distance = distance
				best = {"what": "hands", "node": player, "at": player.position}
	return best


## Tira a garrafa de onde ela estava. Nulo se alguém foi mais rápido.
func snatch(prey: Dictionary) -> Item:
	var node: Variant = prey.get("node")
	if not is_instance_valid(node) or (node as Node).is_queued_for_deletion():
		return null
	match prey.what:
		"floor":
			var item: Item = node.item
			node.queue_free()
			floor_items.erase(node)
			return item
		"cooler":
			return null if node.slots.is_empty() else node.slots.pop_back()
		"basket":
			return null if node.items.is_empty() or node.where != Basket.Where.HOME else node.items.pop_back()
		"hands":
			var at: int = node.top_bottle()
			if at >= 0:
				node.pile.kick(6.0)
				Audio.play("roubo", -4.0)
				return node.give(at)
	return null


## Confere a regra de ouro. Usado nos testes.
func count_bottles() -> int:
	var total := _pending_drops
	for cooler in coolers:
		total += cooler.slots.size()
	for basket in baskets:
		total += basket.items.size()
	for player in players:
		for item in player.stack:
			total += int(item.is_bottle())
	for node in floor_items:
		total += int(node.item.is_bottle() and not node.is_queued_for_deletion())
	for node in flying:
		total += int(node.item.is_bottle() and not node.is_queued_for_deletion())
	for npc in crowd:
		if npc is Guest and npc.holding != null and npc.holding.is_bottle():
			total += 1
		elif npc is Uncle and npc.holding != null:
			total += 1
		elif npc is Helper:
			total += npc.carrying.size()
	return total


# --- avisos --------------------------------------------------------------------------------------

func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func door_used() -> void:
	backdrop.open_door()


## Avisa a ajuda que algo aconteceu.
func used(verb: String) -> void:
	hud.coach.heard(verb)


func achieve(id: String) -> void:
	Platform.achieve(id)
