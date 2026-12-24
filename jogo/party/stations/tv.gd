class_name Tv
extends Station
## TV de tubo com bombril na antena. Só pega se alguém ficar segurando o jeito dela.

const SCREEN := Rect2(-13, -32, 21, 16)

## 1 é imagem limpa, 0 é chuvisco.
var signal_quality := 1.0
var needs_fix := false
var cheering := 0.0

var _wobble := 0.0
var _ball := Vector2(10, 8)
var _ball_way := Vector2(9, 5)


func setup() -> void:
	party.tv = self
	reach(32.0, _check, _use, 2.2, Vector2(0, -2))


func _physics_process(delta: float) -> void:
	cheering = maxf(0.0, cheering - delta)
	_wobble = maxf(0.0, _wobble - delta)
	signal_quality = move_toward(signal_quality, 0.0 if needs_fix else 1.0, delta * 3.0)
	Audio.loop("estatica", needs_fix and party.state == Party.State.PLAYING, -17.0)
	_ball += _ball_way * delta
	if _ball.x < 2.0 or _ball.x > 18.0:
		_ball_way.x = -_ball_way.x
	if _ball.y < 2.0 or _ball.y > 13.0:
		_ball_way.y = -_ball_way.y
	_ball = _ball.clamp(Vector2(2, 2), Vector2(18, 13))


func lose_signal() -> void:
	needs_fix = true
	Audio.play("chuvisco", -4.0)


func _check(_player: Player) -> String:
	return "FIX" if needs_fix else ""


func _use(player: Player) -> void:
	needs_fix = false
	_wobble = 0.4
	Audio.play("botao")
	party.add_score(10, global_position + Vector2(0, -66))
	player.cheer(0.6)


func _draw_top() -> void:
	var c := top
	var shake := sin(party.clock * 40.0) * _wobble * 6.0
	# Antenas e o chumaço de palha de aço.
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(side * 11.0 + shake, -55.0 + absf(shake) * 0.4)
		c.draw_line(Vector2(0, -40), tip, Ui.INK, 3.0)
		c.draw_line(Vector2(0, -40), tip, Color("a9b3c4"), 1.0)
		if side > 0.0:
			c.draw_circle(tip, 3.5, Ui.INK)
			c.draw_circle(tip, 2.5, Color("b8c0cc"))
	c.draw_rect(Rect2(-4, -42, 8, 3), Ui.INK)
	# Imagem: gramado, dois times de um pixel e a bola.
	c.draw_rect(SCREEN, Color("3f9a4c"))
	for i in 3:
		c.draw_rect(Rect2(SCREEN.position + Vector2(i * 7 + 1, 0), Vector2(4, SCREEN.size.y)), Color("48a856"))
	c.draw_rect(Rect2(SCREEN.position + Vector2(10, 0), Vector2(1, SCREEN.size.y)), Color("bfe6b8"))
	for i in 5:
		var t := party.clock * (0.5 + i * 0.13)
		c.draw_rect(Rect2(SCREEN.position + Vector2(4 + i * 2.6 + sin(t + i) * 3.0, 3 + i * 2.5 + cos(t * 1.3) * 2.0).round(), Vector2(1, 2)), Color("ffe24a"))
		c.draw_rect(Rect2(SCREEN.position + Vector2(6 + i * 2.6 + cos(t * 0.9 + i) * 3.0, 12 - i * 2.3 + sin(t) * 2.0).round(), Vector2(1, 2)), Color("e84a4a"))
	c.draw_rect(Rect2((SCREEN.position + _ball).round(), Vector2.ONE), Color.WHITE)
	if signal_quality < 0.98:
		var grain := 1.0 - signal_quality
		for i in int(60 * grain):
			var at := Vector2(randi_range(0, 19), randi_range(0, 15))
			var tone := randf_range(0.2, 0.95)
			c.draw_rect(Rect2(SCREEN.position + at, Vector2(2, 1)), Color(tone, tone, tone))
	if cheering > 0.0 and fposmod(party.clock, 0.4) < 0.25:
		c.draw_rect(SCREEN, Color(1, 0.9, 0.3, 0.85))
		Ui.small(c, SCREEN.get_center() + Vector2(0, 4), "GOL", Color("1c6a38"), HORIZONTAL_ALIGNMENT_CENTER, false)
	if needs_fix and fposmod(party.clock, 0.6) < 0.4:
		Ui.small(c, Vector2(0, -64), "!", Ui.CORAL)
