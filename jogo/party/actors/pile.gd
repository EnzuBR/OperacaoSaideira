class_name Pile
extends Node2D
## As garrafas equilibradas nas mãos. Balançam com a pressa de quem carrega.

const BASE_Y := -47.0

var player: Player

var _sway := 0.0
var _speed := 0.0
var _last := 0.0
var _pop := 0.0
var _from := Vector2.ZERO


## A garrafa que acabou de chegar vem voando da origem até a mão.
func pop(from: Vector2) -> void:
	_pop = 1.0
	_from = (from - player.position) if from != Vector2.INF else Vector2(0, BASE_Y - 10.0)


func kick(force: float) -> void:
	_speed += force


func _process(delta: float) -> void:
	var push := (player.velocity.x - _last) * 0.022
	_last = player.velocity.x
	_speed += -push - (_sway * 95.0 + _speed * 6.5) * delta
	_sway = clampf(_sway + _speed * delta, -0.5, 0.5)
	_pop = move_toward(_pop, 0.0, delta * 9.0)
	queue_redraw()


func _draw() -> void:
	var count := player.stack.size()
	if count == 0 or player.mode == Player.Mode.SLIP:
		return
	var gap := 9.0 if count <= 3 else 7.0
	var time := Time.get_ticks_msec() * 0.001
	var fear := player.balance
	for i in count:
		var x := (float(i) - float(count - 1) / 2.0) * gap
		var wobble := sin(time * 19.0 + i * 1.3) * fear * 0.22
		var tilt := _sway * (0.8 + 0.12 * i) + wobble
		var foot := Vector2(x + tilt * 3.0, BASE_Y + absf(tilt) * 2.0 - absf(x) * 0.1)
		var size := Vector2.ONE
		if i == count - 1 and _pop > 0.0:
			foot = foot.lerp(_from, _pop * _pop)
			size = Vector2.ONE * (1.0 + 0.35 * _pop)
		player.stack[i].draw(self, foot, tilt, size)
	if fear > 0.35:
		Ui.small(self, Vector2(17, BASE_Y - 12), "!", Ui.CORAL)
