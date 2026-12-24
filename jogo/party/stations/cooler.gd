class_name Cooler
extends Station
## Isopor: a cerveja entra quente e sai trincando.

const CHILL_SECONDS := 8.5
## A partir daqui já dá para tirar.
const DRINKABLE := 0.5

var slots: Array[Item] = []


func setup() -> void:
	party.coolers.append(self)
	reach(36.0, _check, _use, 0.0, Vector2(0, -4))


func size() -> int:
	return party.mods.cooler_slots


func has_space() -> bool:
	return slots.size() < size()


func _physics_process(delta: float) -> void:
	if party.state != Party.State.PLAYING:
		return
	for item in slots:
		if meddler != null:
			# Tampa aberta: o gelo trabalha ao contrário.
			item.chill = maxf(0.0, item.chill - delta * 0.09)
			continue
		var before := item.chill
		item.chill = minf(1.0, item.chill + delta / CHILL_SECONDS * party.mods.cooling)
		if before < Item.ICY and item.chill >= Item.ICY:
			Audio.play("gelou", -8.0)
			for i in 4:
				party.fx.sparkle(global_position + Vector2(randf_range(-18, 18), -34))


func _coldest() -> int:
	var best := -1
	for i in slots.size():
		if best < 0 or slots[i].chill > slots[best].chill:
			best = i
	return best


## A cerveja mais quente que a pessoa carrega, se ainda vale gelar.
func _warmest(player: Player, limit: float) -> int:
	var worst := -1
	for i in player.stack.size():
		var item := player.stack[i]
		if item.kind == Item.Kind.BEER and item.chill < limit and (worst < 0 or item.chill < player.stack[worst].chill):
			worst = i
	return worst


func _check(player: Player) -> String:
	if has_space() and _warmest(player, 0.55) >= 0:
		return "CHILL"
	var cold := _coldest()
	if cold >= 0 and slots[cold].chill >= DRINKABLE:
		if player.has_room():
			return "TAKE_COLD"
		# Mãos cheias de cerveja quente e isopor lotado: troca uma pela outra.
		if _warmest(player, 0.55) >= 0:
			return "SWAP"
	if has_space() and _warmest(player, 0.97) >= 0:
		return "CHILL"
	return ""


func _use(player: Player) -> void:
	var verb := _check(player)
	if verb == "TAKE_COLD" or verb == "SWAP":
		var item: Item = slots.pop_at(_coldest())
		if verb == "SWAP":
			slots.append(player.give(_warmest(player, 0.55)))
			Audio.play("gelo", -4.0)
		player.take(item, global_position + Vector2(0, -30))
		Audio.play("pega")
		party.fx.sparkle(player.hands())
		return
	var at := _warmest(player, 0.55)
	if at < 0:
		at = _warmest(player, 0.97)
	slots.append(player.give(at))
	Audio.play("gelo")
	party.fx.burst(global_position + Vector2(randf_range(-14, 14), -32), [Ui.ICE, Color.WHITE], 5, 46.0, 240.0, 0.35)


func can_catch(item: Item) -> bool:
	return item.kind == Item.Kind.BEER and has_space() and item.chill < 0.97


func catch_point() -> Vector2:
	return global_position + Vector2(0, -6)


func do_catch(item: Item, _thrower: Player) -> void:
	slots.append(item)
	Audio.play("gelo")
	party.fx.burst(global_position + Vector2(0, -32), [Ui.ICE, Color.WHITE], 8, 60.0, 240.0, 0.4)


func can_meddle() -> bool:
	return meddler == null and slots.size() >= 2


func gossip() -> String:
	return "COOLER"


func _draw_top() -> void:
	# Duas fileiras quando não cabe numa só. Só o gargalo aparece acima do gelo.
	var count := slots.size()
	var per_row := 6
	for i in count:
		var row := i / per_row
		var column := i % per_row
		var x := -16.0 + column * 6.4 + (3.0 if row == 1 else 0.0)
		var y := -28.0 + row * 5.0
		var cut := 12.0
		top.draw_texture_rect_region(Item.ATLAS, Rect2(roundf(x) - 8.0, y - cut, 16, cut), Rect2(slots[i].frame() * 16, 5, 16, cut))
	if meddler != null and fposmod(party.clock, 0.5) < 0.3:
		Ui.small(top, Vector2(0, -52), tr("WARMING"), Ui.CORAL)
