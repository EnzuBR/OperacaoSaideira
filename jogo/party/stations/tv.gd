class_name Tv
extends Station
## TV de tubo com bombril na antena. Só pega se alguém ficar segurando o jeito dela.

## O vidro, em pixels a partir do meio da base.
const SCREEN := Rect2(-20, -49, 32, 24)

## 1 é imagem limpa, 0 é chuvisco.
var signal_quality := 1.0
var needs_fix := false
var cheering := 0.0

var _wobble := 0.0
var _ball := Vector2(16, 12)
var _ball_way := Vector2(14, 8)


func setup() -> void:
	party.tv = self
	reach(32.0, _check, _use, 2.2, Vector2(0, -2))


func _physics_process(delta: float) -> void:
	cheering = maxf(0.0, cheering - delta)
	_wobble = maxf(0.0, _wobble - delta)
	signal_quality = move_toward(signal_quality, 0.0 if needs_fix else 1.0, delta * 3.0)
	Audio.loop("estatica", needs_fix and party.state == Party.State.PLAYING, -17.0)
	_ball += _ball_way * delta
	if _ball.x < 2.0 or _ball.x > 28.0:
		_ball_way.x = -_ball_way.x
	if _ball.y < 2.0 or _ball.y > 20.0:
		_ball_way.y = -_ball_way.y
	_ball = _ball.clamp(Vector2(2, 2), Vector2(28, 20))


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
	var shake := sin(party.clock * 40.0) * _wobble * 9.0
	# Antenas e o chumaço de palha de aço.
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(side * 17.0 + shake, -84.0 + absf(shake) * 0.4)
		c.draw_line(Vector2(0, -60), tip, Ui.INK, 4.0)
		c.draw_line(Vector2(0, -60), tip, Color("a9b3c4"), 2.0)
		if side > 0.0:
			c.draw_circle(tip, 6.0, Ui.INK)
			c.draw_circle(tip, 4.0, Color("b8c0cc"))
			c.draw_rect(Rect2(tip.round() + Vector2(-2, -2), Vector2(2, 1)), Color.WHITE)
			c.draw_rect(Rect2(tip.round() + Vector2(0, 1), Vector2(2, 1)), Color("7a8494"))
	c.draw_rect(Rect2(-6, -63, 12, 5), Ui.INK)
	_draw_match(c)
	if signal_quality < 0.98:
		var grain := 1.0 - signal_quality
		for i in int(90 * grain):
			var at := Vector2(randi_range(0, 14) * 2, randi_range(0, 11) * 2)
			var tone := randf_range(0.2, 0.95)
			c.draw_rect(Rect2(SCREEN.position + at, Vector2(4, 2)), Color(tone, tone, tone))
	if cheering > 0.0 and fposmod(party.clock, 0.4) < 0.25:
		c.draw_rect(SCREEN, Color(1, 0.9, 0.3, 0.9))
		Ui.small(c, SCREEN.get_center() + Vector2(0, 6), "GOL", Color("1c6a38"), HORIZONTAL_ALIGNMENT_CENTER, false)
	# Reflexo do vidro.
	c.draw_rect(Rect2(SCREEN.position + Vector2(2, 1), Vector2(8, 1)), Color(1, 1, 1, 0.5))
	c.draw_rect(Rect2(SCREEN.position + Vector2(1, 2), Vector2(1, 5)), Color(1, 1, 1, 0.5))
	if needs_fix and fposmod(party.clock, 0.6) < 0.4:
		Ui.big(c, Vector2(0, -96), "!", Ui.CORAL)


## Imagem: gramado listrado, dois times de camisa e calção, e a bola.
func _draw_match(c: Node2D) -> void:
	var at := SCREEN.position
	c.draw_rect(SCREEN, Color("3f9a4c"))
	for i in 4:
		c.draw_rect(Rect2(at + Vector2(i * 8, 0), Vector2(4, SCREEN.size.y)), Color("4caf5a"))
	c.draw_rect(Rect2(at + Vector2(15, 0), Vector2(1, SCREEN.size.y)), Color("c8ecc0"))
	c.draw_arc(at + Vector2(15.5, 12), 5.0, 0.0, TAU, 14, Color("c8ecc0"), 1.0)
	c.draw_rect(Rect2(at + Vector2(0, 7), Vector2(2, 10)), Color("e8f6e4"))
	c.draw_rect(Rect2(at + Vector2(30, 7), Vector2(2, 10)), Color("e8f6e4"))
	for i in 5:
		var t := party.clock * (0.5 + i * 0.13)
		var home := (at + Vector2(6 + i * 4.0 + sin(t + i) * 4.0, 3 + i * 3.6 + cos(t * 1.3) * 3.0)).round()
		var away := (at + Vector2(9 + i * 4.0 + cos(t * 0.9 + i) * 4.0, 18 - i * 3.4 + sin(t) * 3.0)).round()
		c.draw_rect(Rect2(home, Vector2(2, 2)), Color("ffe24a"))
		c.draw_rect(Rect2(home + Vector2(0, 2), Vector2(2, 1)), Color("2f5fc8"))
		c.draw_rect(Rect2(away, Vector2(2, 2)), Color("e84a4a"))
		c.draw_rect(Rect2(away + Vector2(0, 2), Vector2(2, 1)), Color("f4f0e6"))
	c.draw_rect(Rect2((at + _ball).round(), Vector2(2, 2)), Color.WHITE)
