class_name Backdrop
extends Node2D
## Tudo que fica atrás da festa: céu, cidade, mureta, casa, chão e as luzes.
##
## A hora da noite escolhe as cores. O chão escurece mais que as pessoas, para
## ninguém sumir no escuro.

const ART := "res://art/cenario/"
const DOOR_SHUT := preload("res://art/coisas/porta.png")
const DOOR_OPEN := preload("res://art/coisas/porta_aberta.png")
## hora, céu, cor da laje, cor das pessoas, força das lâmpadas
const MOODS := [
	[17.0, "tarde", Color(1.0, 0.86, 0.76), Color(1.0, 0.97, 0.93), 0.12],
	[18.3, "crepusculo", Color(0.86, 0.68, 0.76), Color(0.98, 0.92, 0.95), 0.6],
	[20.0, "noite", Color(0.5, 0.52, 0.76), Color(0.9, 0.9, 1.0), 1.0],
	[28.0, "noite", Color(0.48, 0.52, 0.78), Color(0.9, 0.9, 1.0), 1.0],
	[29.2, "amanhecer", Color(0.9, 0.76, 0.82), Color(1.0, 0.95, 0.95), 0.45],
	[30.0, "amanhecer", Color(1.04, 0.94, 0.86), Color(1.0, 1.0, 0.97), 0.05],
]
const STORM_FLOOR := Color(0.4, 0.48, 0.64)
const STORM_PEOPLE := Color(0.84, 0.9, 1.0)
const DISCO: Array[Color] = [Color("86e6c4"), Color("ffb347"), Color("f47a74"), Color("7aa8ff")]
const FLAGS: Array[Color] = [Color("ffca73"), Color("f47a74"), Color("86e6c4"), Color("8fb8ff"), Color("fff1d0")]
const CLOTHES := [[424, 0], [444, 4], [462, 1]]

var hour := 18.0
var storm := 0.0
var light := 1.0
## Fora da festa (menus) não há elenco para pintar.
var party: Party

var _skies: Dictionary = {}
var _cities: Dictionary = {}
var _walls := Node2D.new()
var _sky := Node2D.new()
var _glow := Node2D.new()
var _bulbs := Node2D.new()
var _door := 0.0
var _bulb_places := PackedVector2Array()
var _luz: Texture2D = preload("res://art/cenario/luz.png")
var _brilho: Texture2D = preload("res://art/cenario/brilho.png")


func _ready() -> void:
	z_index = -100
	# As camadas do céu trocam de ordem entre si, mas sempre atrás dos muros.
	_sky.z_index = -10
	add_child(_sky)
	for mood in ["tarde", "crepusculo", "noite", "chuva", "amanhecer"]:
		_skies[mood] = _picture(_sky, "ceu_" + mood, Vector2(-16, -10))
	var stars := Node2D.new()
	stars.draw.connect(_draw_stars.bind(stars))
	_sky.add_child(stars)
	for mood in ["tarde", "crepusculo", "noite", "chuva", "amanhecer"]:
		_cities[mood] = _picture(_sky, "cidade_" + mood, Vector2(-16, -10))
	add_child(_walls)
	_picture(_walls, "piso", Vector2(-16, 100))
	_picture(_walls, "mureta", Vector2(-16, 72))
	_picture(_walls, "vizinha", Vector2(-16, -8))
	_picture(_walls, "fachada", Vector2(468, -8))
	var trims := Node2D.new()
	trims.draw.connect(_draw_trims.bind(trims))
	_walls.add_child(trims)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_bulbs.draw.connect(_draw_bulbs)
	add_child(_bulbs)
	_hang(Vector2(112, 30), Vector2(292, 24), 13.0)
	_hang(Vector2(292, 24), Vector2(468, 28), 13.0)
	apply()


func setup(owner_party: Party) -> void:
	party = owner_party
	hour = party.hour()
	apply()


## O que é pintado no chão vai para junto do piso, para escurecer com ele.
func lay(decals: Node2D) -> void:
	decals.reparent(_walls)


func open_door() -> void:
	_door = 0.9


func _process(delta: float) -> void:
	_door = maxf(0.0, _door - delta)
	if party != null:
		hour = party.hour()
		storm = party.storm
	apply()
	for child in _walls.get_children():
		if not child is Sprite2D:
			child.queue_redraw()
	_sky.get_child(5).queue_redraw()
	_glow.queue_redraw()
	_bulbs.queue_redraw()


## Mistura as duas horas vizinhas da tabela.
func apply() -> void:
	var a: Array = MOODS[0]
	var b: Array = MOODS[-1]
	var h := hour if hour >= 12.0 else hour + 24.0
	for i in MOODS.size() - 1:
		if h >= MOODS[i][0] and h <= MOODS[i + 1][0]:
			a = MOODS[i]
			b = MOODS[i + 1]
	var t := 0.0 if a == b else clampf((h - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	t = smoothstep(0.0, 1.0, t)
	var shown := {}
	shown[a[1]] = 1.0
	shown[b[1]] = maxf(shown.get(b[1], 0.0), t) if a[1] != b[1] else 1.0
	shown["chuva"] = storm
	# O de cima vai sumindo ou aparecendo por cima do outro, já opaco.
	var order := [a[1], b[1], "chuva"]
	for group: Dictionary in [_skies, _cities]:
		for mood: String in group:
			var picture: Sprite2D = group[mood]
			picture.visible = shown.get(mood, 0.0) > 0.01
			picture.modulate.a = shown.get(mood, 0.0)
			picture.z_index = order.rfind(mood) if mood in order else 0
	light = lerpf(a[4], b[4], t)
	light = lerpf(light, 0.85, storm)
	var ground := (a[2] as Color).lerp(b[2], t).lerp(STORM_FLOOR, storm * 0.8)
	_walls.modulate = ground
	if party != null:
		party.cast.modulate = (a[3] as Color).lerp(b[3], t).lerp(STORM_PEOPLE, storm * 0.8)
		party.under.modulate = ground.lerp(Color.WHITE, 0.45)


func _picture(parent: Node, file: String, at: Vector2) -> Sprite2D:
	var picture := Sprite2D.new()
	picture.texture = load(ART + file + ".png")
	picture.centered = false
	picture.position = at
	parent.add_child(picture)
	return picture


func _hang(from: Vector2, to: Vector2, sag: float) -> void:
	for i in 12:
		var t := (i + 0.5) / 12.0
		_bulb_places.append(from.lerp(to, t) + Vector2(0, sin(t * PI) * sag))


func _draw_stars(c: Node2D) -> void:
	c.z_index = 3
	var h := hour if hour >= 12.0 else hour + 24.0
	var night := clampf((h - 19.0) / 1.2, 0.0, 1.0) * clampf((29.0 - h) / 1.0, 0.0, 1.0) * (1.0 - storm)
	var time := Time.get_ticks_msec() * 0.001
	if night > 0.02:
		for i in 46:
			var at := Vector2(fposmod(i * 83.7, 372.0) + 106.0, fposmod(i * i * 7.13, 44.0))
			var blink := 0.55 + 0.45 * sin(time * (0.7 + (i % 5) * 0.3) + i)
			c.draw_rect(Rect2(at.round(), Vector2.ONE), Color(0.95, 0.95, 1.0, night * blink * (0.9 if i % 3 == 0 else 0.5)))
		# Lua quase cheia, mordida de um lado.
		c.draw_circle(Vector2(208, 17), 8.0, Color(1.0, 0.96, 0.82, night))
		c.draw_circle(Vector2(204, 15), 7.0, Color(0.06, 0.08, 0.19, night * 0.92))
	var dawn := clampf((h - 28.9) / 1.1, 0.0, 1.0)
	if dawn > 0.0 and h < 32.0:
		var at := Vector2(268, lerpf(72.0, 34.0, dawn))
		c.draw_circle(at, 17.0, Color(1.0, 0.86, 0.5, 0.35))
		c.draw_circle(at, 12.0, Color(1.0, 0.95, 0.72))


## Cordão de bandeirinhas, sobra da festa junina.
func _draw_flags(c: Node2D, from: Vector2, to: Vector2, sag: float) -> void:
	var time := Time.get_ticks_msec() * 0.001
	var count := int(from.distance_to(to) / 11.0)
	var last := from
	for i in count + 1:
		var t := float(i) / count
		var at := from.lerp(to, t) + Vector2(0, sin(t * PI) * sag)
		c.draw_line(last, at, Color("4a4458"), 1.0)
		last = at
		if i == 0 or i == count:
			continue
		var sway := sin(time * (2.0 + storm * 5.0) + i * 0.8) * (1.0 + storm * 3.0)
		var tone := FLAGS[i % FLAGS.size()]
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(-3, 0), at + Vector2(4, 0), at + Vector2(4 + sway, 8), at + Vector2(0.5 + sway, 5), at + Vector2(-3 + sway, 8)]), tone)


## Porta, ar-condicionado, varal, poste das lâmpadas e a beira da laje.
func _draw_trims(c: Node2D) -> void:
	c.draw_texture(DOOR_OPEN if _door > 0.0 else DOOR_SHUT, Vector2(584, 43))
	c.draw_texture(preload("res://art/coisas/ar.png"), Vector2(496, 34))
	c.draw_rect(Rect2(570, 62, 6, 4), Ui.INK)
	c.draw_rect(Rect2(571, 66, 4, 5), Color("ffe6a8"))
	# Poste de madeira no meio da mureta.
	c.draw_rect(Rect2(289, 16, 6, 84), Ui.INK)
	c.draw_rect(Rect2(290, 17, 4, 82), Color("8a5a3c"))
	c.draw_rect(Rect2(290, 17, 1, 82), Color("b87c50"))
	c.draw_rect(Rect2(405, 26, 5, 74), Ui.INK)
	c.draw_rect(Rect2(406, 27, 3, 72), Color("8a93a8"))
	_draw_flags(c, Vector2(112, 46), Vector2(290, 40), 12.0)
	_draw_flags(c, Vector2(294, 40), Vector2(406, 46), 9.0)
	# Varal: a roupa avisa quando vem vento.
	var wind := 0.35 + storm * 2.4
	var time := Time.get_ticks_msec() * 0.001
	c.draw_line(Vector2(408, 42), Vector2(468, 40), Color("d8d2c4"), 1.0)
	var sheet: Texture2D = preload("res://art/coisas/roupas.png")
	for entry: Array in CLOTHES:
		var swing := sin(time * (1.6 + storm * 4.0) + entry[0]) * 0.12 * wind + storm * 0.35
		c.draw_set_transform(Vector2(entry[0], 40), swing)
		c.draw_texture_rect_region(sheet, Rect2(-12, 0, 24, 28), Rect2(entry[1] * 24, 0, 24, 28))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(-16, 352, 672, 10), Color("6e5a68"))
	c.draw_rect(Rect2(-16, 352, 672, 1), Color("c8bcb8"))
	c.draw_rect(Rect2(-16, 351, 672, 1), Color(0.2, 0.16, 0.24, 0.7))


func _draw_glow() -> void:
	if light <= 0.02:
		return
	var c := _glow
	var pulse := Audio.pulse(2.0)
	var warm := Color(1.0, 0.7, 0.36)
	for x: float in [120.0, 250.0, 380.0, 510.0]:
		c.draw_texture_rect(_luz, Rect2(x - 110, 104, 220, 110), false, Color(warm, light * 0.17))
	c.draw_texture_rect(_luz, Rect2(524, 88, 160, 90), false, Color(warm, light * 0.26))
	if _door > 0.0:
		c.draw_texture_rect(_luz, Rect2(545, 92, 120, 70), false, Color(1.0, 0.8, 0.5, 0.5))
	if party == null:
		return
	for grill in party.grills:
		if grill.lit:
			var flick := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.013)
			var at := grill.global_position
			c.draw_texture_rect(_luz, Rect2(at.x - 80, at.y - 46, 160, 92), false, Color(1.0, 0.46, 0.16, light * 0.42 * flick))
	if party.speaker != null and party.speaker.loud and not party.speaker.sad:
		# Pista: uma cor por batida em volta da caixa.
		var at := party.speaker.global_position
		var beat := int(Audio.beat())
		for i in 2:
			var tone := DISCO[(beat + i * 2) % DISCO.size()]
			c.draw_texture_rect(_luz, Rect2(at.x - 100 + i * 60, at.y - 30 + i * 14, 140, 74), false, Color(tone, light * (0.1 + 0.16 * pulse)))
	if party.tv != null:
		var at := party.tv.global_position
		c.draw_texture_rect(_luz, Rect2(at.x - 60, at.y - 22, 120, 60), false, Color(0.5, 1.0, 0.6, light * (0.18 + randf() * 0.04)))


func _draw_bulbs() -> void:
	var c := _bulbs
	var last := Vector2(112, 30)
	for i in _bulb_places.size():
		var at := _bulb_places[i]
		c.draw_line(last, at, Color("1a1a2c"), 1.0)
		last = at
	c.draw_line(last, Vector2(468, 28), Color("1a1a2c"), 1.0)
	var beat := int(Audio.beat())
	var sad := party != null and party.speaker != null and (party.speaker.sad or not party.speaker.loud)
	for i in _bulb_places.size():
		var at := _bulb_places[i].round()
		var on := light > 0.05
		var bright := light * (0.75 + 0.25 * float((i + beat) % 2 == 0)) if not sad else light * 0.6
		if on:
			c.draw_texture_rect(_brilho, Rect2(at - Vector2(13, 9), Vector2(26, 26)), false, Color(1.0, 0.72, 0.34, 0.42 * bright))
		c.draw_rect(Rect2(at + Vector2(-1, 0), Vector2(3, 2)), Color("3a3040"))
		c.draw_rect(Rect2(at + Vector2(-1, 2), Vector2(3, 3)), Color("ffe2a0").lerp(Color("8c8478"), 1.0 - minf(1.0, light + 0.2)) if on else Color("b8b0a0"))
