class_name Basket
extends Station
## Cesta na corda: desce com casco, sobe com cerveja quente do bar lá embaixo.

enum Where { HOME, LEAVING, AWAY, COMING }

const ROOM := 6
const LEDGE := -38.0
const HOIST := 0.55

const WICKER := preload("res://art/coisas/cesta.png")
const PULLEY := preload("res://art/coisas/roldana.png")

var where := Where.HOME
var items: Array[Item] = []

var _timer := 0.0
var _since := 0.0


func setup() -> void:
	party.baskets.append(self)
	reach(36.0, _check, _use, 0.0, Vector2(0, -2))


func free_room() -> int:
	return ROOM - items.size() if where == Where.HOME else 0


func count(kind: Item.Kind) -> int:
	var total := 0
	for item in items:
		if item.kind == kind:
			total += 1
	return total


func deposit(item: Item) -> void:
	items.append(item)
	_since = 0.0
	Audio.play("casco", -2.0, 1.1)


func _physics_process(delta: float) -> void:
	if party.state != Party.State.PLAYING:
		return
	_timer -= delta
	_since += delta
	match where:
		Where.HOME:
			var empties := count(Item.Kind.EMPTY)
			var full := count(Item.Kind.BEER)
			if empties > 0 and ((empties >= 3 and _since > 0.5 and full == 0) or (_since > 2.4 and full == 0) or items.size() == ROOM and empties >= 4):
				where = Where.LEAVING
				_timer = HOIST
				Audio.play("cesta_desce", -3.0)
		Where.LEAVING:
			if _timer <= 0.0:
				where = Where.AWAY
				_timer = maxf(0.6, party.mods.basket_trip - HOIST * 2.0)
		Where.AWAY:
			if _timer <= 0.0:
				for item in items:
					if item.kind == Item.Kind.EMPTY:
						item.kind = Item.Kind.BEER
						item.chill = 0.0
				where = Where.COMING
				_timer = HOIST
				Audio.play("cesta_sobe", -3.0)
		Where.COMING:
			if _timer <= 0.0:
				where = Where.HOME
				_since = 0.0
				party.fx.dust(global_position)
				Audio.play("larga", -4.0)


func _check(player: Player) -> String:
	if where != Where.HOME:
		return ""
	var empties := player.find(Item.Kind.EMPTY) >= 0
	if empties and items.size() < ROOM:
		return "RETURN"
	if count(Item.Kind.BEER) == 0:
		return ""
	if player.has_room():
		return "TAKE_FULL"
	# Mãos cheias de casco e cesta cheia de cerveja: troca um pela outra.
	return "TRADE" if empties else ""


func _use(player: Player) -> void:
	var verb := _check(player)
	var full: Item = null
	if verb != "RETURN":
		for i in items.size():
			if items[i].kind == Item.Kind.BEER:
				full = items.pop_at(i)
				break
	if verb != "TAKE_FULL":
		deposit(player.give(player.find(Item.Kind.EMPTY)))
		party.stats.returned += 1
	if verb == "TRADE":
		party.used("RETURN")
	if full != null:
		player.take(full, global_position + Vector2(0, -20))
		Audio.play("pega", 0.0, 0.9)


func can_catch(item: Item) -> bool:
	return item.kind == Item.Kind.EMPTY and free_room() > 0


func catch_point() -> Vector2:
	return global_position


func do_catch(item: Item, _thrower: Player) -> void:
	deposit(item)
	party.stats.returned += 1


## Quanto falta para voltar, de 0 a 1. Serve para o relógio em cima da mureta.
func trip_left() -> float:
	if where == Where.HOME:
		return 0.0
	var total := party.mods.basket_trip
	match where:
		Where.LEAVING: return (_timer + total - HOIST) / total
		Where.AWAY: return (_timer + HOIST) / total
	return _timer / total


func _draw_top() -> void:
	var c := top
	# Braço da roldana preso na mureta.
	c.draw_rect(Rect2(-16, -62, 3, 30), Ui.INK)
	c.draw_rect(Rect2(-15, -61, 1, 29), Color("8a93a8"))
	c.draw_rect(Rect2(-16, -64, 20, 3), Ui.INK)
	c.draw_rect(Rect2(-15, -63, 18, 1), Color("aab3c6"))
	c.draw_texture(PULLEY, Vector2(-8, -68))
	var rise := 0.0
	var behind := false
	match where:
		Where.LEAVING:
			var t := 1.0 - _timer / HOIST
			rise = lerpf(0.0, 34.0, minf(1.0, t * 1.7)) if t < 0.6 else 34.0 - (t - 0.6) / 0.4 * 34.0
			behind = t >= 0.6
		Where.AWAY:
			behind = true
			rise = -60.0
		Where.COMING:
			var t := _timer / HOIST
			rise = lerpf(0.0, 34.0, minf(1.0, t * 1.7)) if t < 0.6 else 34.0 - (t - 0.6) / 0.4 * 34.0
			behind = t >= 0.6
	# Corda, da roldana até a alça.
	var handle := -40.0 - rise
	if behind:
		handle = maxf(handle, LEDGE - 6.0) if rise > -20.0 else LEDGE
	c.draw_line(Vector2(0.5, -50), Vector2(0.5, minf(handle + 3.0, LEDGE if behind else 0.0)), Color("d8b27a"), 1.0)
	if where == Where.AWAY:
		_draw_clock(c)
		return
	var base := Vector2(-24, -48 - rise)
	var cut := 52.0
	if behind:
		cut = clampf(LEDGE - base.y, 0.0, 52.0)
	c.draw_texture_rect_region(WICKER, Rect2(base, Vector2(48, cut)), Rect2(0, 0, 48, cut))
	if behind:
		return
	# Gargalos aparecendo por cima da borda.
	for i in items.size():
		var x := -11.0 + i * 4.4
		c.draw_texture_rect_region(Item.ATLAS, Rect2(roundf(x) - 8.0, -31.0 - rise, 16, 10), Rect2(items[i].frame() * 16, 5, 16, 10))
	c.draw_texture_rect_region(WICKER, Rect2(base + Vector2(0, 28), Vector2(48, 24)), Rect2(0, 28, 48, 24))


func _draw_clock(c: CanvasItem) -> void:
	var at := Vector2(0, -26)
	c.draw_circle(at, 8.0, Ui.INK)
	c.draw_circle(at, 6.5, Color("2a3657"))
	var points := PackedVector2Array([at])
	var turn := 1.0 - trip_left()
	for i in 17:
		points.append(at + Vector2.from_angle(-PI / 2.0 + TAU * turn * i / 16.0) * 6.0)
	if turn > 0.03:
		c.draw_colored_polygon(points, Ui.GOLD)


func _draw() -> void:
	if where == Where.HOME:
		draw_texture(preload("res://art/cenario/sombra.png"), Vector2(-11, -5))
