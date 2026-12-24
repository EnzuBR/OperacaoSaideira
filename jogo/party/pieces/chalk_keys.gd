class_name ChalkKeys
extends Node2D
## Como se anda, riscado de giz no chão, embaixo de quem vai jogar.
##
## Mostra o aparelho de cada um e se refaz quando a pessoa troca as teclas. Depois do
## esquenta o giz gasta, como tudo que se pisa.

const CHALK: Array[Color] = [Color("fffaea"), Color("ffb680")]
const ARROWS := {KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→"}
const HIGH := 21.0
const GAP := 4.0
## A sombra da tarde cai para a direita: o desenho fica à esquerda dos pés, no claro.
const ASIDE := Vector2(-27, 33)
## Quanto sobra do desenho no resto da noite.
const WORN := 0.45

var _shown := ""


func _process(delta: float) -> void:
	var party := Party.now
	if party == null:
		return
	if not party.warm_up:
		modulate.a = move_toward(modulate.a, WORN, delta * 0.12)
	elif _still(party):
		# Giz fresco: respira até alguém dar o primeiro passo.
		modulate.a = 0.88 + 0.12 * sin(party.age * 5.0)
	else:
		modulate.a = 1.0
	var now := ""
	for i in party.players.size():
		now += " ".join(_labels(i)) + "|"
	if now != _shown:
		_shown = now
		queue_redraw()


func _still(party: Party) -> bool:
	for i in party.players.size():
		if party.players[i].position.distance_to(party.level.start(i)) > 12.0:
			return false
	return true


## Cima, esquerda, baixo e direita. Vazio para quem joga no direcional.
func _labels(player: int) -> PackedStringArray:
	var source := Controls.sources[player]
	var found := PackedStringArray()
	if source < Controls.KEYS_ALL:
		return found
	var side := "right" if source == Controls.KEYS_RIGHT else "left"
	for action: String in ["up", "left", "down", "right"]:
		var code: int = Controls.keys(side, action)[0]
		found.append(ARROWS[code] if ARROWS.has(code) else Controls.key_name(code))
	return found


func _draw() -> void:
	var party := Party.now
	if party == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in party.players.size():
		var at := party.level.start(i) * Ui.UNIT + ASIDE
		# Em dupla, cada desenho abre um pouco para o seu lado.
		if party.players.size() > 1:
			at.x += -18.0 if i == 0 else 7.0
		var labels := _labels(i)
		if labels.is_empty():
			_stick(at + Vector2(0, 14), CHALK[i], dice)
		else:
			_keys(at, labels, CHALK[i], dice)
	draw_set_transform(Vector2.ZERO)


func _keys(at: Vector2, labels: PackedStringArray, tone: Color, dice: RandomNumberGenerator) -> void:
	var wide := HIGH
	for label in labels:
		wide = maxf(wide, ceilf(Ui.small_width(label)) + 9.0)
	var places := [Vector2(0, 0), Vector2(-wide - GAP, HIGH + GAP), Vector2(0, HIGH + GAP), Vector2(wide + GAP, HIGH + GAP)]
	for k in 4:
		var box := Rect2((at + places[k] - Vector2(wide / 2.0, HIGH / 2.0)).round(), Vector2(wide, HIGH))
		draw_rect(box.grow(-2.0), Color(tone, 0.24))
		_square(box, tone, dice)
		Ui.small(self, box.position + Vector2(floorf(wide / 2.0), 16), labels[k], tone, HORIZONTAL_ALIGNMENT_CENTER, false)


## Direcional: uma bola com quatro setinhas.
func _stick(at: Vector2, tone: Color, dice: RandomNumberGenerator) -> void:
	for i in 24:
		if dice.randf() > 0.1:
			draw_arc(at, 12.0, TAU * i / 24.0, TAU * (i + 1) / 24.0, 3, Color(tone, dice.randf_range(0.6, 0.95)), 2.0)
	for i in 4:
		var way := Vector2.from_angle(PI / 2.0 * i)
		var side := Vector2(-way.y, way.x)
		for k in 4:
			var strip := at + way * (24.0 - k * 2.0)
			draw_line(strip - side * (1.0 + k * 2.0), strip + side * (1.0 + k * 2.0), Color(tone, 0.85), 2.0)


## Quadrado riscado à mão: o giz falha onde o cimento é liso.
func _square(box: Rect2, tone: Color, dice: RandomNumberGenerator) -> void:
	_scratch(box.position + Vector2(1, 0), Vector2.RIGHT, box.size.x - 2.0, tone, dice)
	_scratch(box.position + Vector2(1, box.size.y - 2.0), Vector2.RIGHT, box.size.x - 2.0, tone, dice)
	_scratch(box.position + Vector2(0, 1), Vector2.DOWN, box.size.y - 2.0, tone, dice)
	_scratch(box.position + Vector2(box.size.x - 2.0, 1), Vector2.DOWN, box.size.y - 2.0, tone, dice)


func _scratch(from: Vector2, way: Vector2, long: float, tone: Color, dice: RandomNumberGenerator) -> void:
	var done := 0.0
	while done < long:
		var step := minf(float(dice.randi_range(3, 7)), long - done)
		var force: float = [1.0, 1.0, 0.9, 0.8, 0.5, 0.0][dice.randi() % 6]
		if force > 0.0:
			draw_rect(Rect2(from + way * done, Vector2(step, 2) if way.x > 0.0 else Vector2(2, step)), Color(tone, force))
		done += step
