class_name Curtain
extends CanvasLayer
## Passagem de tela: a cerveja enche o copo com colarinho e depois escorre.

const SECONDS := 0.38

var _level := 0.0
var _falling := false
var _canvas := Node2D.new()
var _time := 0.0


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas.draw.connect(_draw_beer)
	add_child(_canvas)
	visible = false


func close() -> void:
	visible = true
	_falling = false
	Audio.play("cortina", -8.0)
	await _move(0.0, 1.0)


func open() -> void:
	_falling = true
	await _move(1.0, 0.0)
	if _falling:
		visible = false


func _move(from: float, to: float) -> void:
	_level = from
	if DisplayServer.get_name() == "headless":
		_level = to
		return
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.set_ignore_time_scale(true)
	tween.tween_property(self, "_level", to, SECONDS)
	await tween.finished


func _process(delta: float) -> void:
	if visible:
		_time += delta
		_canvas.queue_redraw()


func _draw_beer() -> void:
	if _level <= 0.001:
		return
	# Enche de baixo para cima; na saída, a cor escorre para fora por cima.
	var c := _canvas
	var top := roundf(lerpf(576.0, -36.0, _level))
	var rect := Rect2(0, top, 960, 576.0 - top + 6.0)
	if _falling:
		rect = Rect2(0, -6, 960, roundf(lerpf(0.0, 588.0, _level)))
	c.draw_rect(rect, Color("eaa63f"))
	# O copo é mais claro onde a luz bate.
	for stripe: Vector3 in [Vector3(0, 60, 0.10), Vector3(96, 150, 0.16), Vector3(300, 54, 0.10), Vector3(690, 84, 0.12), Vector3(852, 108, 0.07)]:
		c.draw_rect(Rect2(stripe.x, rect.position.y, stripe.y, rect.size.y), Color(1.0, 0.9, 0.6, stripe.z))
	for i in 60:
		var size := 3.0 + i % 3
		var y := roundf(fposmod(i * 107.3 - _time * (60.0 + i % 4 * 27.0), 600.0) - 30.0)
		if y > rect.position.y + 15.0 and y < rect.end.y - 15.0:
			var x := roundf(fposmod(i * 205.7, 960.0) + sin(_time * 3.0 + i) * 3.0)
			c.draw_rect(Rect2(x + 1.0, y, size - 2.0, size), Color("ffe2a0"))
			c.draw_rect(Rect2(x, y + 1.0, size, size - 2.0), Color("ffe2a0"))
	var edge := rect.position.y if not _falling else rect.end.y
	var way := 1.0 if not _falling else -1.0
	for i in 34:
		var x := i * 30.0 - 10.0
		var size := roundf(20.0 + 7.0 * sin(i * 2.4 + _time * 5.0))
		c.draw_circle(Vector2(x, edge + way * 9.0), size, Color("f3dcae"))
	for i in 34:
		var x := i * 30.0 - 6.0
		var size := roundf(21.0 + 7.0 * sin(i * 2.4 + _time * 5.0))
		c.draw_circle(Vector2(x, edge + way * 3.0), size, Color("fff6e0"))
	c.draw_rect(Rect2(0, edge - 8.0 if not _falling else edge - 20.0, 960, 28), Color("fff6e0"))
