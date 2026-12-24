class_name Ball
extends Node2D
## Bola de futebol largada na laje. Não vale ponto: é só para chutar.

const ART := preload("res://art/coisas/bola.png")

var speed := Vector2.ZERO
var height := 0.0
var _lift := 0.0
var _turn := 0.0


func _physics_process(delta: float) -> void:
	var party := Party.now
	if party == null or party.state == Party.State.OVER:
		return
	for player in party.players:
		_kick(player.position, player.velocity)
	for npc in party.crowd:
		if npc is Kid or npc is Dog:
			_kick(npc.position, (position - npc.position).normalized() * npc.speed if npc.walking else Vector2.ZERO)
	height = maxf(0.0, height + _lift * delta)
	_lift = _lift - 420.0 * delta if height > 0.0 else maxf(0.0, -_lift * 0.5 if _lift < -40.0 else 0.0)
	if speed.length() < 3.0:
		speed = Vector2.ZERO
		return
	_turn += speed.x * delta * 0.18
	for axis in 2:
		var next := position
		next[axis] += speed[axis] * delta
		if party.grid.is_free(next) or not party.grid.is_free(position):
			position = next.clamp(Party.FLOOR.position, Party.FLOOR.end)
		else:
			speed[axis] = -speed[axis] * 0.7
	speed = speed.move_toward(Vector2.ZERO, delta * (90.0 if height <= 0.0 else 20.0))
	queue_redraw()


func _kick(from: Vector2, push: Vector2) -> void:
	var gap := position - from
	if gap.length() > 11.0 or push.length() < 20.0 or height > 14.0:
		return
	speed = (gap.normalized() + push.normalized()).normalized() * clampf(push.length() * 1.7, 90.0, 420.0)
	_lift = clampf(push.length() * 0.7, 40.0, 150.0)
	Audio.play("bola", -6.0)


func _draw() -> void:
	draw_texture_rect(Npc.SHADOW, Rect2(-7, -3, 14, 5), false)
	draw_set_transform(Vector2(0, -6.0 - height), snappedf(_turn, PI / 4.0), Vector2.ONE * Ui.PX)
	draw_texture(ART, -ART.get_size() / 2.0)
	draw_set_transform(Vector2.ZERO)
