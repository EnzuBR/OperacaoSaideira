class_name Coach
extends Node2D
## Ensina na hora em que a coisa acontece, uma vez, e sai da frente.

## Cada passo aparece quando `ready` permite e some quando o verbo é usado.
const FIRST_STEPS: Array[Dictionary] = [
	{"text": "TIP_TAKE", "until": "TAKE_COLD", "point": "cooler"},
	{"text": "TIP_SERVE", "until": "SERVED", "point": "guest"},
	{"text": "TIP_PICK", "until": "PICK", "point": "empty"},
	{"text": "TIP_RETURN", "until": "RETURN", "point": "basket"},
	{"text": "TIP_CHILL", "until": "CHILL", "point": "full"},
]
## Dicas avulsas: o acontecimento e o texto. Cada uma aparece uma vez por perfil.
const ONCE := {
	"EVENT_tio": "TIP_UNCLE", "HUGGED": "TIP_AUNT", "EVENT_cunhado": "TIP_BROTHER",
	"EVENT_caramelo": "TIP_DOG", "EVENT_chuva": "TIP_RAIN", "EVENT_gol": "TIP_GOAL",
	"NEIGHBOR": "TIP_NEIGHBOR", "QUIT": "TIP_QUIT", "EVENT_trenzinho": "TIP_CONGA",
	"LAST_CALL": "TIP_LAST_CALL", "GRILL": "TIP_GRILL",
}
const LEARNED := 5

var party: Party

var _step := -1
var _tip := ""
var _tip_left := 0.0
var _queue: Array[String] = []
var _serves := 0
var _time := 0.0
## Para quem a seta aponta. Fica no mesmo até ele ser servido.
var _guest: Guest = null


func setup(owner_party: Party) -> void:
	party = owner_party
	if Game.run == null and party.level.number == 1 and not Save.seen("basics"):
		_step = 0


## Depois de algumas vezes, a dica do botão perde o texto e fica só a tecla.
func still_learning(verb: String) -> bool:
	return int(Save.data.seen.get("verb_" + verb, 0)) < LEARNED


func heard(verb: String) -> void:
	var id := "verb_" + verb
	if int(Save.data.seen.get(id, 0)) < LEARNED:
		Save.data.seen[id] = int(Save.data.seen.get(id, 0)) + 1
	if _step >= 0 and FIRST_STEPS[_step].until == verb:
		_step += 1
		Audio.play("dica", -8.0)
		if _step >= FIRST_STEPS.size():
			_step = -1
			Save.mark_seen("basics")
	if verb == "SERVED":
		_serves += 1
		if _serves == 5:
			_once("TIP_DASH")
		elif _serves == 9:
			_once("TIP_THROW")
	if ONCE.has(verb):
		_once(ONCE[verb])


func _once(tip: String) -> void:
	if Save.seen(tip):
		return
	Save.data.seen[tip] = true
	_queue.append(tip)


func _process(delta: float) -> void:
	_time += delta
	_tip_left -= delta
	if _tip_left <= 0.0:
		_tip = ""
		if not _queue.is_empty() and party != null and party.state == Party.State.PLAYING:
			_tip = _queue.pop_front()
			_tip_left = 6.5
	queue_redraw()


func _draw() -> void:
	if party == null or party.state != Party.State.PLAYING or get_tree().paused:
		return
	if not _tip.is_empty():
		_panel(tr(_tip))
		return
	if _step < 0:
		return
	var step := FIRST_STEPS[_step]
	var at := _place(step.point)
	if at == Vector2.INF:
		return
	var bob := roundf(absf(sin(_time * 5.0)) * 8.0)
	var tip := Hud.on_screen(at) - Vector2(0, bob)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-13, -17), tip + Vector2(13, -17), tip + Vector2(0, 2)]), Ui.INK)
	draw_rect(Rect2(tip + Vector2(-7, -31), Vector2(14, 16)), Ui.INK)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -15), tip + Vector2(9, -15), tip + Vector2(0, -2)]), Ui.GOLD)
	draw_rect(Rect2(tip + Vector2(-4, -28), Vector2(8, 14)), Ui.GOLD)
	draw_rect(Rect2(tip + Vector2(-4, -28), Vector2(2, 14)), Color("ffe6b0"))
	_panel(tr(step.text))


func _panel(text: String) -> void:
	text = text.replace("{act}", Controls.label(0, "act")).replace("{dash}", Controls.label(0, "dash")).replace("{throw}", Controls.label(0, "throw"))
	var width := Ui.small_width(text) + 28.0
	var box := Rect2(roundf(Ui.MIDDLE - width / 2.0), 52, width, 26)
	Ui.panel(self, box, Color(Ui.PANEL, 0.96), Ui.GOLD)
	Ui.small(self, Vector2(Ui.MIDDLE, 71), text, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)


func _place(what: String) -> Vector2:
	match what:
		"cooler":
			return party.coolers[0].global_position + Vector2(0, -44)
		"basket", "full":
			var basket := party.baskets[0]
			if basket.where != Basket.Where.HOME or (what == "full" and basket.count(Item.Kind.BEER) == 0 and party.players[0].find(Item.Kind.BEER) < 0):
				return Vector2.INF
			if what == "full" and party.players[0].find(Item.Kind.BEER) >= 0:
				return party.coolers[0].global_position + Vector2(0, -44)
			return basket.global_position + Vector2(0, -50)
		"guest":
			if not is_instance_valid(_guest) or _guest.mood != Guest.Mood.WANTING:
				_guest = _closest_guest()
			if _guest != null:
				return _guest.position + Vector2(0, -86 + _guest.sink)
		"empty":
			for node in party.floor_items:
				if node.item.kind == Item.Kind.EMPTY:
					return node.position + Vector2(0, -12)
	return Vector2.INF


## O mais perto de quem joga. Encostado na mureta fica por último, porque lá a seta
## divide espaço com o texto.
func _closest_guest() -> Guest:
	var best: Guest = null
	var least := INF
	for guest in party.guests:
		if guest.mood != Guest.Mood.WANTING:
			continue
		var cost := guest.position.distance_to(party.players[0].position) + (300.0 if guest.position.y < 160.0 else 0.0)
		if cost < least:
			least = cost
			best = guest
	return best
