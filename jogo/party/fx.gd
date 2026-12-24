class_name Fx
extends Node2D
## Partículas e letreiros. Tudo quadradinho, desenhado de uma vez só.
##
## Quem chama fala em unidades da festa; o desenho sai em pixels.

const LIMIT := 420

var _bits: Array[Dictionary] = []
var _words: Array[Dictionary] = []
var _rings: Array[Dictionary] = []


func _ready() -> void:
	scale *= Ui.PX if get_parent() is Node2D else 1.0


func _process(delta: float) -> void:
	for i in range(_bits.size() - 1, -1, -1):
		var bit := _bits[i]
		bit.life -= delta
		if bit.life <= 0.0:
			_bits[i] = _bits[-1]
			_bits.pop_back()
			continue
		bit.speed.y += bit.gravity * delta
		bit.speed *= 1.0 - bit.drag * delta
		bit.at += bit.speed * delta
		# Quica uma vez no chão, quando tem chão.
		if bit.floor > 0.0 and bit.at.y > bit.floor and bit.speed.y > 0.0:
			bit.at.y = bit.floor
			bit.speed = Vector2(bit.speed.x * 0.5, -bit.speed.y * 0.35)
	for i in range(_words.size() - 1, -1, -1):
		_words[i].age += delta
		if _words[i].age > _words[i].life:
			_words.remove_at(i)
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i].age += delta
		if _rings[i].age > 0.35:
			_rings.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for ring in _rings:
		var t: float = ring.age / 0.35
		draw_arc((ring.at as Vector2) * Ui.UNIT, lerpf(6.0, ring.size * Ui.UNIT, 1.0 - pow(1.0 - t, 3.0)), 0.0, TAU, 28, Color(ring.color, 1.0 - t), 2.0 + (1.0 - t) * 2.0, false)
	for bit in _bits:
		var fade := clampf(bit.life / bit.fade, 0.0, 1.0)
		var side := roundf((bit.size if fade > 0.5 else maxf(1.0, bit.size - 1.0)) * Ui.UNIT)
		var size := Vector2(side, side)
		# Papel picado vira no ar: some e volta a largura.
		if bit.spin > 0.0:
			size.x = maxf(1.0, roundf(side * absf(cos(bit.life * bit.spin))))
		draw_rect(Rect2(((bit.at as Vector2) * Ui.UNIT - size / 2.0).round(), size), Color(bit.color, bit.color.a * minf(1.0, fade * 2.0)))
	for word in _words:
		var t: float = word.age / word.life
		var rise := 21.0 * (1.0 - pow(1.0 - minf(1.0, t * 1.6), 3.0))
		var alpha := clampf((1.0 - t) * 4.0, 0.0, 1.0)
		# Entra com um tranco de dois quadros antes de assentar.
		var kick := 5.0 if word.age < 0.05 else (2.0 if word.age < 0.1 else 0.0)
		var where: Vector2 = (word.at as Vector2) * Ui.UNIT - Vector2(0, rise + kick)
		where.x = clampf(where.x, 51.0, 909.0)
		where.y = maxf(where.y, 64.0)
		if word.big:
			Ui.big(self, where, word.text, Color(word.color, alpha))
		else:
			Ui.small(self, where, word.text, Color(word.color, alpha))


func word(at: Vector2, text: String, color: Color = Ui.CREAM, big: bool = false, life: float = 1.0) -> void:
	# Letreiros no mesmo lugar sobem uma linha em vez de se atropelar.
	for other in _words:
		if other.age < 0.5 and absf(other.at.x - at.x) < 40.0 and absf(other.at.y - at.y) < 10.0:
			at.y = other.at.y - (18.0 if big else 13.0)
	_words.append({"at": at, "text": text, "color": color, "big": big, "age": 0.0, "life": life})


func ring(at: Vector2, color: Color = Ui.CREAM, size: float = 22.0) -> void:
	_rings.append({"at": at, "color": color, "size": size, "age": 0.0})


func burst(at: Vector2, colors: Array, count: int, power: float = 70.0, gravity: float = 260.0, life: float = 0.5, ground: float = 0.0) -> void:
	for i in count:
		var angle := randf() * TAU
		_add(at, Vector2.from_angle(angle) * power * randf_range(0.35, 1.0) - Vector2(0, power * 0.5), colors.pick_random(), life * randf_range(0.6, 1.2), gravity, float(randi_range(1, 3)), 0.0, ground)


func dust(at: Vector2, way: Vector2 = Vector2.ZERO) -> void:
	for i in 4:
		_add(at + Vector2(randf_range(-4, 4), randf_range(-1, 1)), -way * randf_range(10, 34) + Vector2(randf_range(-12, 12), randf_range(-16, -4)), Color(0.86, 0.82, 0.8, 0.55), randf_range(0.2, 0.42), 0.0, float(randi_range(1, 3)), 3.0)


func smoke(at: Vector2, dark: float = 0.0) -> void:
	var tone := lerpf(0.86, 0.28, dark)
	_add(at + Vector2(randf_range(-3, 3), 0), Vector2(randf_range(-4, 8), randf_range(-22, -12)), Color(tone, tone, tone * 1.05, 0.4), randf_range(0.7, 1.4), -6.0, float(randi_range(2, 4)), 0.4)


func sparkle(at: Vector2, color: Color = Ui.ICE) -> void:
	_add(at + Vector2(randf_range(-6, 6), randf_range(-8, 4)), Vector2(0, -8), color, randf_range(0.25, 0.5), 0.0, 1.0 if randf() < 0.6 else 2.0, 0.0)


func ember(at: Vector2) -> void:
	_add(at + Vector2(randf_range(-14, 14), 0), Vector2(randf_range(-8, 8), randf_range(-34, -16)), [Color("ffca73"), Color("ff8a4c"), Color("ffe6a8")].pick_random(), randf_range(0.4, 0.9), -8.0, 1.0, 0.6)


func hearts(at: Vector2, count: int = 4) -> void:
	for i in count:
		_words.append({"at": at + Vector2(randf_range(-12, 12), randf_range(-6, 6)), "text": "♥", "color": Ui.CORAL, "big": false, "age": -randf() * 0.2, "life": randf_range(0.6, 1.0)})


func confetti(count: int = 90) -> void:
	for i in count:
		_add(Vector2(randf_range(20, 620), randf_range(-30, 30)), Vector2(randf_range(-30, 30), randf_range(20, 80)), [Ui.MINT, Ui.GOLD, Ui.CORAL, Ui.CREAM, Color("6fa8ff")].pick_random(), randf_range(1.6, 3.2), 40.0, float(randi_range(2, 3)), 0.6, 0.0, randf_range(5.0, 12.0))


func splash(at: Vector2) -> void:
	_add(at, Vector2(randf_range(-20, 20), randf_range(-42, -20)), Color(0.75, 0.9, 1.0, 0.8), 0.22, 260.0, 1.0, 0.0)


func _add(at: Vector2, speed: Vector2, color: Color, life: float, gravity: float, size: float, drag: float, ground: float = 0.0, spin: float = 0.0) -> void:
	if _bits.size() >= LIMIT:
		return
	_bits.append({"at": at, "speed": speed, "color": color, "life": life, "fade": maxf(life, 0.01), "gravity": gravity, "size": size, "drag": drag, "floor": ground, "spin": spin})
