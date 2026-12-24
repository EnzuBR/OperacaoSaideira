class_name FloorItem
extends Node2D
## Casco ou comida no chão, esperando alguém recolher.

## A regra dos cinco segundos vale: depois disso a carne é do cachorro.
const CLEAN_SECONDS := 5.0

var item: Item
var touch: Touch
var age := 0.0
## Alguém que não é jogador já está vindo buscar.
var claimed: Node2D
var tilt := 0.0

var _hop := 0.0


static func make(what: Item, at: Vector2) -> FloorItem:
	var node := FloorItem.new()
	node.item = what
	node.position = at
	node.tilt = [PI / 2.0, -PI / 2.0].pick_random()
	return node


func _ready() -> void:
	touch = Touch.make(self, 20.0, _check, _use)
	touch.priority = 3.0
	Party.now.touches.append(touch)
	Party.now.floor_items.append(self)
	_hop = 1.0


func _exit_tree() -> void:
	if Party.now != null:
		Party.now.touches.erase(touch)
		Party.now.floor_items.erase(self)


func _physics_process(delta: float) -> void:
	age += delta
	_hop = move_toward(_hop, 0.0, delta * 5.0)
	if item.is_food() and age > CLEAN_SECONDS and item.kind != Item.Kind.BURNT:
		item.kind = Item.Kind.BURNT
	if item.is_food() and age > 26.0:
		queue_free()
	if touch.calling and randf() < delta * 5.0:
		Party.now.fx.sparkle(position, Ui.GOLD)
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(Npc.SHADOW, Rect2(-11, -3, 22, 6), false)
	var lift := maxf(absf(sin(_hop * PI * 2.0)) * 5.0 * _hop, touch.hop() * 5.0)
	# Deitada: o meio da garrafa fica no ponto do chão.
	item.draw(self, Vector2(-10.0 * signf(tilt), -3.0 - lift), tilt)
	if item.is_food() and item.kind != Item.Kind.BURNT:
		var left := ceili(CLEAN_SECONDS - age)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
		Ui.small(self, Vector2(0, -18), str(left), Ui.GOLD if left > 2 else Ui.CORAL)
		draw_set_transform(Vector2.ZERO)


func _check(player: Player) -> String:
	# Dois podem abaixar no mesmo quadro: só o primeiro leva.
	return "PICK" if player.has_room() and not is_queued_for_deletion() else ""


func _use(player: Player) -> void:
	player.take(item, global_position)
	if item.kind == Item.Kind.EMPTY:
		Audio.play("casco", -4.0)
		Party.now.stats.empties += 1
	elif item.kind == Item.Kind.MEAT:
		Party.now.fx.word(global_position + Vector2(0, -14), tr("FIVE_SECONDS"), Ui.GOLD)
	queue_free()
