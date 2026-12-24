class_name Backdrop
extends Node2D
## Tudo que fica atrás da festa: céu, mureta, casas, chão, sombras e luzes.
##
## A hora da noite escolhe as cores. O chão escurece mais que as pessoas, para
## ninguém sumir no escuro. Desenha em pixels: a cena que usa põe a escala.

const ART := "res://art/cenario/"
const DOOR_SHUT := preload("res://art/coisas/porta.png")
const DOOR_OPEN := preload("res://art/coisas/porta_aberta.png")
const CLOTHES := preload("res://art/coisas/roupas.png")
const PAINTINGS := preload("res://art/cenario/pinturas.png")
const STORM_FLOOR := Color(0.44, 0.52, 0.68)
const STORM_PEOPLE := Color(0.84, 0.9, 1.0)
const DISCO: Array[Color] = [Color("86e6c4"), Color("ffb347"), Color("f47a74"), Color("7aa8ff")]
const FLAGS: Array[Color] = [Color("ffca73"), Color("f47a74"), Color("86e6c4"), Color("8fb8ff"), Color("fff1d0")]
## Canto da porta, topo da mureta e as duas pontas de cada poste.
const DOOR := Vector2(876, 64)
const LEDGE := 105.0
const POLE := Vector2(438, 8)
const MAST := Vector2(612, 40)

var hour := 18.0
var storm := 0.0
var light := 1.0
## Fora da festa (tela final) não há elenco para pintar.
var party: Party
var sky := Skyline.new()

var _ground := Node2D.new()
var _shade := Node2D.new()
var _walls := Node2D.new()
var _trims := Node2D.new()
var _glow := Node2D.new()
var _bulbs := Node2D.new()
var _floor: Sprite2D
var _door := 0.0
var _bulb_places := PackedVector2Array()
var _furniture: Array[Sprite2D] = []
var _clothes: Array[int] = [0, 4, 1]
var _painting := 0
var _painting_x := 452.0
var _beam: Texture2D = preload("res://art/cenario/clarao.png")
var _luz: Texture2D = preload("res://art/cenario/luz.png")
var _brilho: Texture2D = preload("res://art/cenario/brilho.png")


func _ready() -> void:
	z_index = -100
	add_child(sky)
	add_child(_ground)
	_floor = _picture(_ground, "piso_cimento", Vector2(-24, 150))
	_shade.draw.connect(_draw_shade)
	_ground.add_child(_shade)
	add_child(_walls)
	_picture(_walls, "mureta", Vector2(-24, LEDGE))
	_picture(_walls, "predio", Vector2(-24, -12))
	_picture(_walls, "fachada", Vector2(699, -12))
	_trims.draw.connect(_draw_trims)
	_walls.add_child(_trims)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_bulbs.draw.connect(_draw_bulbs)
	add_child(_bulbs)
	_hang(Vector2(168, 48), Vector2(POLE.x, 42), 15.0)
	_hang(Vector2(POLE.x, 42), Vector2(702, 46), 15.0)
	apply()


func setup(owner_party: Party) -> void:
	party = owner_party
	hour = party.hour()
	var level := party.level
	_floor.texture = load(ART + "piso_%s.png" % level.ground)
	_painting = level.painting
	_painting_x = level.painting_x
	for i in 3:
		_clothes[i] = (level.number * 3 + i * 5) % 8
	for solid in level.solids():
		var sprite := solid.get_node_or_null("Sprite") as Sprite2D
		if sprite != null:
			_furniture.append(sprite)
	apply()


## O que é pintado no chão vai para junto do piso, para escurecer com ele.
func lay(decals: Node2D) -> void:
	decals.reparent(_ground)
	_ground.move_child(_shade, -1)


func open_door() -> void:
	_door = 0.9


func _process(delta: float) -> void:
	_door = maxf(0.0, _door - delta)
	if party != null:
		hour = party.hour()
		storm = party.storm
	apply()
	for layer: Node2D in [_shade, _trims, _glow, _bulbs]:
		layer.queue_redraw()


## Mistura as duas horas vizinhas da tabela.
func apply() -> void:
	sky.hour = hour
	sky.storm = storm
	light = sky.light()
	var now := Skyline.mix(hour)
	var ground := (now[0][2] as Color).lerp(now[1][2], now[2]).lerp(STORM_FLOOR, storm * 0.8)
	_ground.modulate = ground
	_walls.modulate = ground
	if party != null:
		party.cast.modulate = (now[0][3] as Color).lerp(now[1][3], now[2]).lerp(STORM_PEOPLE, storm * 0.8)
		party.under.modulate = ground.lerp(Color.WHITE, 0.45)


func _picture(parent: Node, file: String, at: Vector2) -> Sprite2D:
	var picture := Sprite2D.new()
	picture.texture = load(ART + file + ".png")
	picture.centered = false
	picture.position = at
	parent.add_child(picture)
	return picture


# --- sombras e reflexos ----------------------------------------------------------------

## O sol baixo atrás da cidade estica a sombra de tudo na direção de quem olha.
## No chão molhado, em vez de sombra, aparece o reflexo.
func _draw_shade() -> void:
	if party == null:
		return
	var sun := sky.sun()
	var low := 0.55 + clampf((sun.y - 40.0) / 60.0, 0.0, 1.0) * 0.5
	if sun.z > 0.02:
		var tone := Color(0.16, 0.07, 0.2, 0.3 * sun.z)
		for sprite in _furniture:
			_lay_down(sprite, sun.x, low, tone)
		for actor in _actors():
			_lay_down(actor, sun.x, low, tone)
	if party.rain > 0.02:
		var tone := Color(0.8, 0.9, 1.0, 0.2 * party.rain)
		for sprite in _furniture:
			_mirror(sprite, tone)
		for actor in _actors():
			_mirror(actor, tone)
	_shade.draw_set_transform_matrix(Transform2D.IDENTITY)


func _actors() -> Array[Sprite2D]:
	var found: Array[Sprite2D] = []
	for player in party.players:
		found.append(player.sprite)
	for npc in party.crowd:
		if not npc.seated:
			found.append(npc.sprite)
	return found


## Deita o desenho no chão a partir do pé dele.
func _lay_down(sprite: Sprite2D, sun_x: float, reach: float, tone: Color) -> void:
	if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
		return
	var foot := (sprite.get_parent() as Node2D).global_position * Ui.UNIT + Vector2(0, -3)
	var lean := clampf((foot.x - sun_x) / 620.0, -0.8, 0.8)
	_shade.draw_set_transform_matrix(Transform2D(Vector2(-1.0 if sprite.flip_h else 1.0, 0), Vector2(-lean, -reach), foot))
	_print(sprite, tone)


func _mirror(sprite: Sprite2D, tone: Color) -> void:
	if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
		return
	var foot := (sprite.get_parent() as Node2D).global_position * Ui.UNIT + Vector2(0, -2)
	var ripple := roundf(sin(Time.get_ticks_msec() * 0.006 + foot.x) * 1.2)
	_shade.draw_set_transform_matrix(Transform2D(Vector2(-1.0 if sprite.flip_h else 1.0, 0), Vector2(0, -0.8), foot + Vector2(ripple, 0)))
	_print(sprite, tone)


func _print(sprite: Sprite2D, tone: Color) -> void:
	var cell := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
	var from := Vector2(sprite.frame % sprite.hframes, sprite.frame / sprite.hframes) * cell
	_shade.draw_texture_rect_region(sprite.texture, Rect2(sprite.offset, cell), Rect2(from, cell), tone)


# --- paredes -----------------------------------------------------------------------------

func _hang(from: Vector2, to: Vector2, sag: float) -> void:
	for i in 12:
		var t := (i + 0.5) / 12.0
		_bulb_places.append(from.lerp(to, t) + Vector2(0, sin(t * PI) * sag))


## Cordão de bandeirinhas, sobra da festa junina.
func _draw_flags(from: Vector2, to: Vector2, sag: float) -> void:
	var time := Time.get_ticks_msec() * 0.001
	var count := int(from.distance_to(to) / 17.0)
	var last := from
	for i in count + 1:
		var t := float(i) / count
		var at := (from.lerp(to, t) + Vector2(0, sin(t * PI) * sag)).round()
		_trims.draw_line(last, at, Color("4a4458"), 1.0)
		last = at
		if i == 0 or i == count:
			continue
		var sway := roundf(sin(time * (2.0 + storm * 5.0) + i * 0.8) * (1.4 + storm * 4.0))
		var tone := FLAGS[i % FLAGS.size()]
		var hem := Vector2(sway, 0)
		_trims.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 0), at + Vector2(6, 0), at + Vector2(6, 13) + hem, at + Vector2(0.5, 8) + hem, at + Vector2(-5, 13) + hem]), tone)
		_trims.draw_rect(Rect2(at + Vector2(-5, 0), Vector2(11, 2)), tone.lightened(0.35))


## Tudo que está preso nas paredes e na mureta.
func _draw_trims() -> void:
	var c := _trims
	var row := Rect2(0, _painting * 32.0, PAINTINGS.get_width(), 32)
	c.draw_texture_rect_region(PAINTINGS, Rect2(_painting_x, 117, row.size.x, 32), row)
	c.draw_texture(preload("res://art/coisas/parabolica.png"), Vector2(178, 52))
	c.draw_texture(preload("res://art/coisas/samambaia.png"), Vector2(706, 6))
	c.draw_texture(preload("res://art/coisas/ar.png"), Vector2(772, 46))
	c.draw_texture(preload("res://art/coisas/prateleira.png"), Vector2(786, 96))
	c.draw_texture(DOOR_OPEN if _door > 0.0 else DOOR_SHUT, DOOR)
	# Arandela ao lado da porta.
	c.draw_rect(Rect2(858, 84, 9, 5), Ui.INK)
	c.draw_rect(Rect2(859, 89, 7, 9), Ui.INK)
	c.draw_rect(Rect2(860, 89, 5, 8), Color("ffe6a8") if light > 0.1 else Color("b8b0a0"))
	c.draw_rect(Rect2(861, 90, 2, 5), Color.WHITE if light > 0.1 else Color("dcd6c8"))
	_draw_poles()
	_draw_flags(Vector2(168, 12), POLE + Vector2(0, 3), 15.0)
	_draw_flags(POLE + Vector2(0, 3), Vector2(702, 12), 15.0)
	_draw_line_of_clothes()
	_draw_cat()
	# Beira da laje, na frente de tudo.
	c.draw_rect(Rect2(-24, 527, 1008, 1), Color(0.2, 0.16, 0.24, 0.7))
	c.draw_rect(Rect2(-24, 528, 1008, 2), Color("d2c6c0"))
	c.draw_rect(Rect2(-24, 530, 1008, 16), Color("6e5a68"))


func _draw_poles() -> void:
	var c := _trims
	# Caibro que segura as lâmpadas, amarrado na mureta.
	c.draw_rect(Rect2(POLE.x - 5, POLE.y, 11, 145), Ui.INK)
	c.draw_rect(Rect2(POLE.x - 4, POLE.y + 1, 9, 143), Color("8a5a3c"))
	c.draw_rect(Rect2(POLE.x - 4, POLE.y + 1, 2, 143), Color("b87c50"))
	c.draw_rect(Rect2(POLE.x + 3, POLE.y + 1, 2, 143), Color("6a4030"))
	for y: float in [31.0, 58.0, 77.0, 118.0]:
		c.draw_rect(Rect2(POLE.x - 1, POLE.y + y, 1, 9), Color("6a4030"))
	for y: float in [104.0, 132.0]:
		c.draw_rect(Rect2(POLE.x - 6, POLE.y + y, 13, 5), Ui.INK)
		c.draw_rect(Rect2(POLE.x - 5, POLE.y + y + 1, 11, 3), Color("c9c2b4"))
	# Cano do varal.
	c.draw_rect(Rect2(MAST.x - 4, MAST.y, 7, 112), Ui.INK)
	c.draw_rect(Rect2(MAST.x - 3, MAST.y + 1, 5, 110), Color("8a93a8"))
	c.draw_rect(Rect2(MAST.x - 2, MAST.y + 1, 1, 110), Color("c6cedc"))
	c.draw_rect(Rect2(MAST.x - 6, MAST.y + 16, 11, 5), Ui.INK)
	c.draw_rect(Rect2(MAST.x - 5, MAST.y + 17, 9, 3), Color("a4adc0"))


## A roupa no varal avisa quando vem vento.
func _draw_line_of_clothes() -> void:
	var c := _trims
	var time := Time.get_ticks_msec() * 0.001
	var from := MAST + Vector2(2, 19)
	var to := Vector2(702, 57)
	c.draw_polyline(PackedVector2Array([from, from.lerp(to, 0.5) + Vector2(0, 3), to]), Color("e6e0d2"), 1.0)
	for i in 3:
		var at := Vector2(631 + i * 27, 60)
		var swing := sin(time * (1.6 + storm * 4.0) + i * 1.7) * (0.05 + storm * 0.24) + storm * 0.4
		c.draw_set_transform(at, swing)
		c.draw_texture_rect_region(CLOTHES, Rect2(-18, 0, 36, 42), Rect2(_clothes[i] * 36, 0, 36, 42))
	c.draw_set_transform(Vector2.ZERO)


## O gato da vizinha mora na mureta. Só sai quando chove.
func _draw_cat() -> void:
	if storm > 0.4:
		return
	var art: Texture2D = preload("res://art/coisas/gato.png")
	var time := Time.get_ticks_msec() * 0.001
	var turned := fposmod(time, 19.0) > 11.0
	var at := Vector2(556, LEDGE + 3.0)
	_trims.draw_set_transform(at, 0.0, Vector2(-1 if turned else 1, 1))
	_trims.draw_texture(art, Vector2(-roundf(art.get_width() / 2.0), -art.get_height()))
	_trims.draw_set_transform(Vector2.ZERO)


# --- luzes ---------------------------------------------------------------------------------

func _spot(art: Texture2D, center: Vector2, tone: Color) -> void:
	_glow.draw_texture(art, (center - art.get_size() / 2.0).round(), tone)


func _draw_glow() -> void:
	if light <= 0.02:
		return
	var pulse := Audio.pulse(2.0)
	var warm := Color(1.0, 0.7, 0.36)
	for x: float in [180.0, 375.0, 570.0, 765.0]:
		_spot(_beam, Vector2(x, 238), Color(warm, light * 0.19))
	_spot(_luz, Vector2(866, 186), Color(warm, light * 0.3))
	if _door > 0.0:
		_spot(_luz, Vector2(908, 190), Color(1.0, 0.8, 0.5, 0.5))
	if party == null:
		return
	for grill in party.grills:
		if grill.lit:
			var flick := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.013)
			_spot(_beam, grill.global_position * Ui.UNIT, Color(1.0, 0.46, 0.16, light * 0.42 * flick))
	if party.speaker != null and party.speaker.loud and not party.speaker.sad:
		# Pista: uma cor por batida em volta da caixa.
		var at := party.speaker.global_position * Ui.UNIT
		var beat := int(Audio.beat())
		for i in 2:
			var tone := DISCO[(beat + i * 2) % DISCO.size()]
			_spot(_luz, at + Vector2(-45 + i * 90, 10 + i * 21), Color(tone, light * (0.1 + 0.18 * pulse)))
	if party.tv != null:
		_spot(_luz, party.tv.global_position * Ui.UNIT + Vector2(0, 12), Color(0.5, 1.0, 0.6, light * (0.2 + randf() * 0.04)))


func _draw_bulbs() -> void:
	var c := _bulbs
	var wire := Color("1a1a2c")
	var last := Vector2(168, 48)
	for at in _bulb_places:
		c.draw_line(last, at, wire, 1.0)
		last = at
	c.draw_line(last, Vector2(702, 46), wire, 1.0)
	var beat := int(Audio.beat())
	var sad := party != null and party.speaker != null and (party.speaker.sad or not party.speaker.loud)
	var on := light > 0.05
	for i in _bulb_places.size():
		var at := _bulb_places[i].round()
		var bright := light * (0.75 + 0.25 * float((i + beat) % 2 == 0)) if not sad else light * 0.6
		if on:
			c.draw_texture(_brilho, at - Vector2(24, 19), Color(1.0, 0.72, 0.34, 0.5 * bright))
		var glass := Color("ffe2a0").lerp(Color("8c8478"), 1.0 - minf(1.0, light + 0.2)) if on else Color("b8b0a0")
		c.draw_rect(Rect2(at + Vector2(-1, 0), Vector2(3, 3)), Color("3a3040"))
		c.draw_rect(Rect2(at + Vector2(-2, 3), Vector2(5, 4)), glass)
		c.draw_rect(Rect2(at + Vector2(-1, 7), Vector2(3, 1)), glass.darkened(0.15))
		c.draw_rect(Rect2(at + Vector2(-1, 3), Vector2(1, 2)), Color(1, 1, 1, 0.9 if on else 0.4))
