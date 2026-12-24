class_name Tarp
extends Station
## Lona enrolada com manivela. Puxada, guarda a brasa e o chão da chuva.

## Área coberta, em relação à fase.
@export var cover := Rect2(170, 100, 300, 130)

var open := 0.0
var pulled := false

var _roof := Node2D.new()


func setup() -> void:
	party.tarp = self
	reach(30.0, _check, _use, 1.3)
	_roof.z_index = 40
	party.air.add_child(_roof)
	_roof.draw.connect(_draw_roof)


func _physics_process(delta: float) -> void:
	open = move_toward(open, 1.0 if pulled else 0.0, delta * 2.6)
	if pulled and party.rain <= 0.0 and not party.director.rain_coming:
		pulled = false
		Audio.play("lona", -6.0, 0.8)
	_roof.queue_redraw()


func covers(point: Vector2) -> bool:
	return open > 0.6 and cover.has_point(point)


func _check(_player: Player) -> String:
	return "COVER" if not pulled and (party.rain > 0.0 or party.director.rain_coming) else ""


func _use(_player: Player) -> void:
	pulled = true
	Audio.play("lona")
	party.add_score(12, global_position + Vector2(0, -50))


func _draw_top() -> void:
	top.draw_rect(Rect2(-4, -34, 8, 34), Ui.INK)
	top.draw_rect(Rect2(-3, -33, 6, 32), Color("8a5a3c"))
	top.draw_rect(Rect2(-3, -33, 2, 32), Color("b87c50"))
	top.draw_rect(Rect2(-6, -4, 12, 4), Ui.INK)
	var turn := party.clock * 6.0 if open > 0.0 and open < 1.0 else 0.6
	top.draw_line(Vector2(0, -26), Vector2(0, -26) + Vector2.from_angle(turn) * 8.0, Ui.INK, 4.0)
	top.draw_line(Vector2(0, -26), Vector2(0, -26) + Vector2.from_angle(turn) * 7.0, Color("c8a064"), 2.0)
	top.draw_circle(Vector2(0, -26), 3.0, Ui.INK)
	if _check(null) != "" and fposmod(party.clock, 0.6) < 0.4:
		Ui.small(top, Vector2(0, -46), "!", Ui.CORAL)


func _draw_roof() -> void:
	# Rolo sempre à vista, preso no alto.
	var edge := cover.position + Vector2(0, -34)
	_roof.draw_rect(Rect2(edge + Vector2(-2, -4), Vector2(cover.size.x + 4, 7)), Ui.INK)
	_roof.draw_rect(Rect2(edge + Vector2(-1, -3), Vector2(cover.size.x + 2, 5)), Color("3f7fc0"))
	_roof.draw_rect(Rect2(edge + Vector2(-1, -3), Vector2(cover.size.x + 2, 1)), Color("8fc4f0"))
	if open <= 0.0:
		return
	var height := (cover.size.y) * open
	var sway := sin(party.clock * 7.0) * 1.5 * party.rain
	var step := 12
	for i in int(cover.size.x / step):
		var x := edge.x + i * step
		var tone := Color("4a90d4") if i % 2 == 0 else Color("3f7fc0")
		_roof.draw_rect(Rect2(x, edge.y + 3, step, height + roundf(sin(i * 0.9 + party.clock * 5.0) * 1.0 + sway)), Color(tone, 0.34))
	_roof.draw_rect(Rect2(edge.x, edge.y + 2 + height, cover.size.x, 2), Color("8fc4f0", 0.7))
	for x: float in [edge.x, edge.x + cover.size.x - 1]:
		_roof.draw_line(Vector2(x, edge.y + height + 3), Vector2(x, edge.y + height + 40), Color("d8b27a", 0.7), 1.0)
