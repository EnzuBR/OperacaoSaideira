class_name Toast
extends CanvasLayer
## Aviso de conquista, no canto de baixo. Um de cada vez.

const SECONDS := 4.0

var _queue: Array[String] = []
var _age := SECONDS
var _canvas := Node2D.new()


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas.draw.connect(_draw_note)
	add_child(_canvas)
	Platform.unlocked.connect(func(id: String) -> void: _queue.append(id))


func _process(delta: float) -> void:
	if _queue.is_empty():
		return
	if _age >= SECONDS:
		_age = 0.0
		Audio.play("estrela", -2.0)
	_age += delta
	if _age >= SECONDS:
		_queue.pop_front()
	_canvas.queue_redraw()


func _draw_note() -> void:
	if _queue.is_empty():
		return
	var title := tr("ACH_" + _queue[0].to_upper())
	var line := tr("ACH_%s_INFO" % _queue[0].to_upper())
	var width := maxf(Ui.big_width(title), Ui.small_width(line)) + 44.0
	var slide := minf(1.0, _age * 5.0) * clampf((SECONDS - _age) * 5.0, 0.0, 1.0)
	var box := Rect2(roundf(634.0 - width), roundf(366.0 - 46.0 * slide), width, 38)
	Ui.panel(_canvas, box, Ui.PANEL, Ui.GOLD)
	Ui.star(_canvas, box.position + Vector2(18, 19), 10.0, true)
	Ui.big(_canvas, box.position + Vector2(34, 18), title, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT, false)
	Ui.small(_canvas, box.position + Vector2(34, 31), line, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT, false)
