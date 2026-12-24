class_name FlyingItem
extends Node2D
## Garrafa ou espeto no ar. Quem estiver embaixo a tempo pega; senão, chão.

var item: Item
var from := Vector2.ZERO
var to := Vector2.ZERO
var seconds := 0.5
var height := 40.0
## Quem jogou. Vazio quando foi derrubada.
var thrower: Player
## Quem vai receber, quando o arremesso tinha destino.
var receiver: Node2D
var fell := false

var _time := 0.0
var _start_height := 46.0
var _spin := 0.0


func _ready() -> void:
	Party.now.flying.append(self)
	_spin = [-1.0, 1.0].pick_random() * (13.0 if fell else 17.0)
	position = from


func _exit_tree() -> void:
	if Party.now != null:
		Party.now.flying.erase(self)


func progress() -> float:
	return _time / seconds


func _physics_process(delta: float) -> void:
	_time += delta
	var t := clampf(progress(), 0.0, 1.0)
	if is_instance_valid(receiver):
		to = receiver.catch_point()
	position = from.lerp(to, t)
	queue_redraw()
	if t > (0.42 if fell else 0.5) and _try_players():
		return
	if t < 1.0:
		return
	if is_instance_valid(receiver) and receiver.can_catch(item):
		receiver.do_catch(item, thrower)
	else:
		Party.now.land(item, position)
	queue_free()


func _try_players() -> bool:
	for player in Party.now.players:
		if player == thrower and not fell:
			continue
		# O arremesso certeiro para outra pessoa não é roubado no meio do caminho.
		if is_instance_valid(receiver) and receiver != player:
			continue
		if player.can_catch(item) and player.position.distance_to(position) < Player.CATCH_RADIUS:
			player.do_catch(item, thrower)
			if fell:
				Party.now.saved(player)
			queue_free()
			return true
	return false


func _draw() -> void:
	var t := clampf(progress(), 0.0, 1.0)
	var lift := lerpf(_start_height, 0.0, t) + sin(t * PI) * height
	draw_texture_rect(Npc.SHADOW, Rect2(-8, -3, 16, 6), false)
	# Alvo no chão para quem quiser salvar.
	if fell and item.is_bottle():
		var pulse := 17.0 + sin(_time * 24.0) * 3.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
		draw_arc(Vector2.ZERO, pulse, 0.0, TAU, 24, Ui.INK, 4.0)
		draw_arc(Vector2.ZERO, pulse, 0.0, TAU, 24, Ui.CORAL, 2.0)
		draw_set_transform(Vector2.ZERO)
	item.draw(self, Vector2(0, -lift - 10.0) + Vector2(0, 10).rotated(_spin * _time), _spin * _time)
