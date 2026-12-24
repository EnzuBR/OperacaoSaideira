class_name Coach
extends Node2D
## Ajuda sem parar o jogo, e só até onde a pessoa precisa.
##
## O que serve para a mão de quem joga quica no ritmo do pagode. Quem hesita escuta a dica
## de um convidado, e só quem continua perdido vê uma seta. As novidades da noite ganham uma
## frase no alto da tela, uma vez por perfil.

## O ciclo do casco, do que vem primeiro para o que pode esperar.
const CYCLE: Array[String] = ["SERVE", "RETURN", "TRADE", "CHILL", "SWAP", "TAKE_COLD", "TAKE_FULL", "PICK"]
## Dicas avulsas: o acontecimento e o texto. Cada uma aparece uma vez por perfil.
const ONCE := {
	"EVENT_tio": "TIP_UNCLE", "HUGGED": "TIP_AUNT", "EVENT_cunhado": "TIP_BROTHER",
	"EVENT_caramelo": "TIP_DOG", "EVENT_chuva": "TIP_RAIN", "EVENT_gol": "TIP_GOAL",
	"NEIGHBOR": "TIP_NEIGHBOR", "QUIT": "TIP_QUIT", "EVENT_trenzinho": "TIP_CONGA",
	"LAST_CALL": "TIP_LAST_CALL", "GRILL": "TIP_GRILL",
}
## Segundos parado até alguém dar a dica em voz alta, até repetir, e até aparecer a seta.
const SPEAK := 5.5
const REPEAT := 8.0
const POINT := 11.0
const LEARNED := 5

var party: Party

var _tip := ""
var _tip_left := 0.0
var _queue: Array[String] = []
var _serves := 0
var _time := 0.0
var _look := 0.0
## Quem está quicando agora, e o mais perto de cada um que joga.
var _calling: Array[Touch] = []
var _nearest: Array[Touch] = [null, null]
## Há quanto tempo existe o que fazer e ninguém faz.
var _lost := 0.0
var _next_word := SPEAK


func setup(owner_party: Party) -> void:
	party = owner_party


## Depois de algumas vezes, a dica do botão perde o texto e fica só a tecla.
func still_learning(verb: String) -> bool:
	return int(Save.data.seen.get("verb_" + verb, 0)) < LEARNED


func heard(verb: String) -> void:
	var id := "verb_" + verb
	if int(Save.data.seen.get(id, 0)) < LEARNED:
		Save.data.seen[id] = int(Save.data.seen.get(id, 0)) + 1
	# Oferecer cerveja quente não conta como avanço: só a entrega aceita.
	if verb == "SERVED" or (verb != "SERVE" and CYCLE.has(verb)):
		_lost = 0.0
		_next_word = SPEAK
		Speech.cut_hints()
	if verb == "SERVED":
		_serves += 1
		if _serves == 9:
			_once("TIP_THROW")
	if ONCE.has(verb):
		_once(ONCE[verb])


func _once(tip: String) -> void:
	if Save.seen(tip):
		return
	Save.data.seen[tip] = true
	_queue.append(tip)


## Tudo que faz sentido agora para quem tem isso na mão. Vazio quando a hora é de esperar,
## ou quando a pessoa já sabe.
func useful_to(player: Player) -> Array[Touch]:
	var found: Array[Touch] = []
	var best := CYCLE.size()
	for touch in party.touches:
		var rank := CYCLE.find(touch.verb(player))
		if rank < 0 or rank > best or not _sensible(CYCLE[rank], touch, player):
			continue
		if rank < best:
			best = rank
			found.clear()
		found.append(touch)
	if not found.is_empty() and not party.warm_up and not still_learning(CYCLE[best]):
		found.clear()
	return found


## O que dá para fazer nem sempre é o que resolve.
func _sensible(verb: String, touch: Touch, player: Player) -> bool:
	match verb:
		"SERVE":
			return touch.node is Guest and touch.node.can_catch(player.stack[player.find(touch.node.want)])
		"CHILL", "SWAP":
			return player.stack.any(func(item: Item) -> bool: return item.kind == Item.Kind.BEER and not item.is_cold())
		"TAKE_COLD":
			var thirsty := 0
			for guest in party.guests:
				thirsty += int(guest.asking() and guest.want == Item.Kind.BEER)
			return thirsty > player.stack.filter(func(item: Item) -> bool: return item.is_cold()).size()
		"TAKE_FULL":
			return party.coolers.any(func(cooler: Cooler) -> bool: return cooler.has_space())
		"PICK":
			return (touch.node as FloorItem).item.kind == Item.Kind.EMPTY
	return true


func _process(delta: float) -> void:
	_time += delta
	_tip_left -= delta
	if _tip_left <= 0.0:
		_tip = ""
		if not _queue.is_empty() and party != null and party.state == Party.State.PLAYING:
			_tip = _queue.pop_front()
			_tip_left = 6.5
	if party != null and not get_tree().paused:
		_look_around(delta)
	queue_redraw()


func _look_around(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.1
		_call()
	if _nearest[0] == null and _nearest[1] == null:
		_lost = 0.0
		_next_word = SPEAK
		return
	_lost += delta
	if _lost >= _next_word:
		_next_word += REPEAT
		_speak_up()


func _call() -> void:
	for touch in _calling:
		touch.calling = false
	_calling.clear()
	for i in _nearest.size():
		_nearest[i] = null
		if i >= party.players.size() or party.state != Party.State.PLAYING:
			continue
		var player := party.players[i]
		var least := INF
		for touch in useful_to(player):
			touch.calling = true
			_calling.append(touch)
			var distance := player.position.distance_to(touch.place())
			if distance < least:
				least = distance
				_nearest[i] = touch


## A dica sai da boca de um convidado: do dono do pedido, ou de quem estiver mais perto.
func _speak_up() -> void:
	for i in party.players.size():
		if _nearest[i] == null:
			continue
		var player := party.players[i]
		var friend := _nearest[i].node as Guest
		if friend == null:
			var least := INF
			for guest in party.guests:
				var distance := guest.position.distance_to(player.position)
				if distance < least:
					least = distance
					friend = guest
		if friend != null:
			friend.bark("HINT_" + _nearest[i].verb(player), 3.0)
			Audio.play("dica", -10.0)
		return


func _draw() -> void:
	if party == null or party.state != Party.State.PLAYING or get_tree().paused:
		return
	if _lost > POINT:
		for touch in _nearest:
			if touch != null and is_instance_valid(touch.node):
				_arrow(Hud.on_screen(_above(touch.node)))
	if not _tip.is_empty():
		_panel(tr(_tip))


func _above(node: Node2D) -> Vector2:
	if node is Guest:
		return node.position + Vector2(0, -86 + (node as Guest).sink)
	if node is FloorItem:
		return node.position + Vector2(0, -12)
	return node.global_position + Vector2(0, -50 if node is Basket else -44)


func _arrow(at: Vector2) -> void:
	var tip := at - Vector2(0, roundf(absf(sin(_time * 5.0)) * 8.0))
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-13, -17), tip + Vector2(13, -17), tip + Vector2(0, 2)]), Ui.INK)
	draw_rect(Rect2(tip + Vector2(-7, -31), Vector2(14, 16)), Ui.INK)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -15), tip + Vector2(9, -15), tip + Vector2(0, -2)]), Ui.GOLD)
	draw_rect(Rect2(tip + Vector2(-4, -28), Vector2(8, 14)), Ui.GOLD)
	draw_rect(Rect2(tip + Vector2(-4, -28), Vector2(2, 14)), Color("ffe6b0"))


func _panel(text: String) -> void:
	text = text.replace("{act}", Controls.label(0, "act")).replace("{dash}", Controls.label(0, "dash")).replace("{throw}", Controls.label(0, "throw"))
	var width := Ui.small_width(text) + 28.0
	var box := Rect2(roundf(Ui.MIDDLE - width / 2.0), 52, width, 26)
	Ui.panel(self, box, Color(Ui.PANEL, 0.96), Ui.GOLD)
	Ui.small(self, Vector2(Ui.MIDDLE, 71), text, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)
