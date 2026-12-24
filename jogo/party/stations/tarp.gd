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
	# Por cima das pessoas, por baixo dos pedidos e das falas.
	_roof.z_index = 5
	_roof.scale = Vector2.ONE * Ui.PX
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
	var c := top
	c.draw_rect(Rect2(-6, -51, 12, 51), Ui.INK)
	c.draw_rect(Rect2(-4, -49, 8, 47), Color("8a5a3c"))
	c.draw_rect(Rect2(-4, -49, 2, 47), Color("b87c50"))
	c.draw_rect(Rect2(2, -49, 2, 47), Color("6a4230"))
	c.draw_rect(Rect2(-10, -6, 20, 6), Ui.INK)
	c.draw_rect(Rect2(-8, -5, 16, 3), Color("a9b3c4"))
	var turn := party.clock * 6.0 if open > 0.0 and open < 1.0 else 0.6
	var axis := Vector2(0, -39)
	var tip := axis + Vector2.from_angle(turn) * 13.0
	c.draw_line(axis, tip, Ui.INK, 7.0)
	c.draw_line(axis, tip, Color("c8a064"), 3.0)
	c.draw_circle(axis, 6.0, Ui.INK)
	c.draw_circle(axis, 4.0, Color("a9b3c4"))
	c.draw_circle(tip, 5.0, Ui.INK)
	c.draw_circle(tip, 3.0, Ui.CORAL)
	if _check(null) != "" and fposmod(party.clock, 0.6) < 0.4:
		Ui.big(c, Vector2(0, -66), "!", Ui.CORAL)


func _draw_roof() -> void:
	# Rolo sempre à vista, preso no alto.
	var edge := (cover.position + Vector2(0, -34)) * Ui.UNIT
	var size := cover.size * Ui.UNIT
	var blue := Color("3f7fc0")
	var light := Color("8fc4f0")
	if open > 0.0:
		var height := roundf(size.y * open)
		var sway := sin(party.clock * 7.0) * 2.0 * party.rain
		var step := 18
		for i in int(size.x / step):
			var x := edge.x + i * step
			var tone := Color("4a90d4") if i % 2 == 0 else blue
			var fall := height + roundf(sin(i * 0.9 + party.clock * 5.0) * 1.5 + sway)
			_roof.draw_rect(Rect2(x, edge.y + 5, step, fall), Color(tone, 0.34))
			# Barra ondulada na ponta de cada pano.
			_roof.draw_rect(Rect2(x, edge.y + 5 + fall, step, 3), Color(light, 0.75))
			_roof.draw_rect(Rect2(x + 3, edge.y + 8 + fall, step - 6, 3), Color(tone, 0.55))
		for x: float in [edge.x, edge.x + size.x - 2]:
			_roof.draw_line(Vector2(x, edge.y + height + 5), Vector2(x, edge.y + height + 60), Color("d8b27a", 0.7), 2.0)
	_roof.draw_rect(Rect2(edge + Vector2(-4, -7), Vector2(size.x + 8, 12)), Ui.INK)
	_roof.draw_rect(Rect2(edge + Vector2(-2, -5), Vector2(size.x + 4, 8)), blue)
	_roof.draw_rect(Rect2(edge + Vector2(-2, -5), Vector2(size.x + 4, 2)), light)
	_roof.draw_rect(Rect2(edge + Vector2(-2, 1), Vector2(size.x + 4, 2)), Color("2c5c94"))
	for i in int(size.x / 54.0) + 1:
		_roof.draw_rect(Rect2(edge + Vector2(i * 54.0, -7), Vector2(4, 12)), Color("d8b27a"))
