class_name Grill
extends Station
## Churrasqueira de tijolo. Carne no ponto dura pouco; brasa apagada não assa nada.

const SLOTS := 4
const COOK_SECONDS := 9.0
const BURN_SECONDS := 8.0
const LIT := preload("res://art/coisas/grelha_acesa.png")
const OUT := preload("res://art/coisas/grelha_apagada.png")

## Cada vaga: -1 vazia, 0 a 1 assando, 1 a 2 no ponto, 2 queimada.
var slots: Array[float] = [-1.0, -1.0, -1.0, -1.0]
var lit := true

var _wet := 0.0


func setup() -> void:
	party.grills.append(self)
	reach(37.0, _check, _use, 0.0, Vector2(0, -3))
	reach(37.0, _check_light, _light, 1.6, Vector2(0, -3))


func _physics_process(delta: float) -> void:
	if party.state != Party.State.PLAYING:
		return
	var cooking := false
	if lit:
		var heat := party.mods.cook * (2.4 if meddler != null else 1.0)
		for i in SLOTS:
			if slots[i] < 0.0 or slots[i] >= 2.0:
				continue
			cooking = true
			var before := slots[i]
			if before < 1.0:
				slots[i] = minf(1.0, before + delta / COOK_SECONDS * heat)
				if slots[i] >= 1.0:
					Audio.play("pronto", -3.0)
					party.fx.sparkle(_slot_place(i), Ui.GOLD)
			else:
				slots[i] = before + delta / (BURN_SECONDS * party.mods.burn_window) * heat
				if slots[i] >= 2.0:
					slots[i] = 2.0
					Audio.play("queimou", -4.0)
					party.stats.burnt += 1
		if randf() < delta * (9.0 if meddler != null else 3.0):
			party.fx.ember(global_position + Vector2(0, -34))
		if randf() < delta * (6.0 if cooking else 1.5):
			party.fx.smoke(global_position + Vector2(randf_range(-14, 14), -40), 0.8 if _burning() else 0.0)
	Audio.loop("chiado", lit and cooking, -14.0)
	# Chuva sem lona apaga a brasa.
	if lit and party.rain > 0.3 and not party.is_covered(global_position):
		_wet += delta
		if _wet > 2.2:
			douse()
	else:
		_wet = 0.0


func douse() -> void:
	if not lit:
		return
	lit = false
	_wet = 0.0
	Audio.play("apagou")
	for i in 10:
		party.fx.smoke(global_position + Vector2(randf_range(-16, 16), -30), 0.4)
	party.fx.word(global_position + Vector2(0, -58), tr("FIRE_OUT"), Ui.CORAL)


func _burning() -> bool:
	for value in slots:
		if value >= 1.75:
			return true
	return false


func ready_slot() -> int:
	var best := -1
	for i in SLOTS:
		if slots[i] >= 1.0 and slots[i] < 2.0 and (best < 0 or slots[i] > slots[best]):
			best = i
	return best


func take_ready() -> Item:
	var at := ready_slot()
	if at < 0:
		return null
	slots[at] = -1.0
	return Item.make(Item.Kind.MEAT)


func _check(player: Player) -> String:
	if player.has_room() and ready_slot() >= 0:
		return "TAKE_MEAT"
	if lit and player.find(Item.Kind.RAW) >= 0 and slots.has(-1.0):
		return "GRILL"
	# Com a brasa apagada, o urgente é acender: a limpeza espera.
	if lit and player.has_room() and slots.has(2.0):
		return "TAKE_BURNT"
	return ""


func _use(player: Player) -> void:
	match _check(player):
		"TAKE_MEAT":
			player.take(take_ready(), global_position + Vector2(0, -34))
			Audio.play("pega", 0.0, 1.15)
		"GRILL":
			player.give(player.find(Item.Kind.RAW))
			slots[slots.find(-1.0)] = 0.0
			Audio.play("grelha")
			party.fx.smoke(global_position + Vector2(0, -36))
		"TAKE_BURNT":
			slots[slots.find(2.0)] = -1.0
			player.take(Item.make(Item.Kind.BURNT), global_position + Vector2(0, -34))
			Audio.play("pega", 0.0, 0.7)


func _check_light(_player: Player) -> String:
	return "" if lit else "LIGHT"


func _light(_player: Player) -> void:
	lit = true
	Audio.play("acende")
	for i in 12:
		party.fx.ember(global_position + Vector2(0, -30))
	party.add_score(5, global_position + Vector2(0, -56))


func can_catch(item: Item) -> bool:
	return item.kind == Item.Kind.RAW and lit and slots.has(-1.0)


func catch_point() -> Vector2:
	return global_position + Vector2(0, -4)


func do_catch(_item: Item, _thrower: Player) -> void:
	slots[slots.find(-1.0)] = 0.0
	Audio.play("grelha")


func can_meddle() -> bool:
	return meddler == null and lit


func _slot_place(i: int) -> Vector2:
	return global_position + Vector2(-13.5 + i * 9.0, -34)


func _draw_top() -> void:
	sprite.texture = LIT if lit else OUT
	var c := top
	for i in SLOTS:
		var value := slots[i]
		if value < 0.0:
			continue
		var x := roundf(-20.25 + i * 13.5)
		var tone := Color("ec6a62")
		if value < 1.0:
			tone = tone.lerp(Color("bb6a38"), value)
		elif value < 2.0:
			tone = Color("bb6a38").lerp(Color("4a2c26"), pow(value - 1.0, 2.0))
		else:
			tone = Color("2f2632")
		# O palito, da brasa até a mão de quem vai pegar.
		c.draw_rect(Rect2(x - 2, -66, 4, 30), Ui.INK)
		c.draw_rect(Rect2(x - 1, -65, 2, 28), Color("e8be76"))
		for k in 3:
			var y := -62.0 + k * 8.0
			var face := tone if k != 1 else tone.lerp(Color("ffe6a8"), 0.42 if value < 2.0 else 0.08)
			c.draw_rect(Rect2(x - 5, y, 11, 9), Ui.INK)
			c.draw_rect(Rect2(x - 4, y + 1, 9, 7), face)
			c.draw_rect(Rect2(x - 4, y + 1, 9, 2), face.lightened(0.26))
			c.draw_rect(Rect2(x - 4, y + 6, 9, 2), face.darkened(0.24))
			if value >= 0.8:
				c.draw_rect(Rect2(x - 2, y + 3, 2, 3), face.darkened(0.45))
				c.draw_rect(Rect2(x + 2, y + 3, 2, 3), face.darkened(0.45))
	# Um marcador por espeto: enche, fica verde, pisca, queima.
	for i in SLOTS:
		var value := slots[i]
		if value < 0.0:
			continue
		var box := Rect2(roundf(-20.25 + i * 13.5) - 5.0, -79, 11, 11)
		c.draw_rect(box, Ui.INK)
		var inner := box.grow(-2)
		if value < 1.0:
			c.draw_rect(inner, Color("2a3657"))
			var height := ceilf(7.0 * value)
			c.draw_rect(Rect2(inner.position.x, inner.end.y - height, 7, height), Ui.GOLD)
		elif value < 2.0:
			var hurry := value > 1.55 and fposmod(party.clock, 0.3) < 0.15
			c.draw_rect(inner, Ui.CORAL if hurry else Ui.MINT)
			c.draw_rect(Rect2(inner.position, Vector2(7, 2)), Color(1, 1, 1, 0.45))
		else:
			c.draw_rect(inner, Color("4a4452"))
	if not lit and fposmod(party.clock, 0.8) < 0.5:
		Ui.big(c, Vector2(0, -78), "!", Ui.CORAL)
