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
	var top := lerpf(384.0, -24.0, _level)
	var rect := Rect2(0, top, 640, 384.0 - top + 4.0)
	if _falling:
		rect = Rect2(0, -4, 640, lerpf(0.0, 392.0, _level))
	c.draw_rect(rect, Color("e8a33c"))
	c.draw_rect(Rect2(0, rect.position.y, 640, rect.size.y), Color("f0b352", 0.5))
	for i in 34:
		var y := fposmod(i * 71.3 - _time * (40.0 + i % 4 * 18.0), 400.0) - 20.0
		if y > rect.position.y + 10.0 and y < rect.end.y - 10.0:
			c.draw_rect(Rect2(fposmod(i * 137.1, 640.0), y, 2, 2), Color("ffe2a0"))
	var edge := rect.position.y if not _falling else rect.end.y
	for i in 27:
		var x := i * 25.0 - 4.0
		var size := 15.0 + 5.0 * sin(i * 2.4 + _time * 5.0)
		c.draw_circle(Vector2(x, edge + (4.0 if not _falling else -4.0)), size, Color("fff6e0"))
	c.draw_rect(Rect2(0, edge - 5.0 if not _falling else edge - 14.0, 640, 19), Color("fff6e0"))
