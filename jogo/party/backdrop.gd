class_name Backdrop
extends Node2D
## Tudo que fica atrás da festa: céu, mureta, casas, chão, sombras e luzes.
##
## A hora da noite escolhe as cores, e `Lamplight` ilumina o chão e as paredes. As pessoas
## escurecem menos, para ninguém sumir. Desenha em pixels: a cena que usa põe a escala.

const ART := "res://art/cenario/"
const DOOR_SHUT := preload("res://art/coisas/porta.png")
const DOOR_OPEN := preload("res://art/coisas/porta_aberta.png")
const CLOTHES := preload("res://art/coisas/roupas.png")
const MAT := preload("res://art/enfeites/capacho.png")
const NEON := preload("res://art/enfeites/neon.png")
const SOOT := preload("res://art/enfeites/fuligem.png")
const STORM_FLOOR := Color(0.3, 0.37, 0.54)
const STORM_PEOPLE := Color(0.78, 0.86, 1.0)
const BULB := Color(1.0, 0.84, 0.58)
const EMBER := Color(1.0, 0.62, 0.36)
const DISCO: Array[Color] = [Color("86e6c4"), Color("ffb347"), Color("f47a74"), Color("7aa8ff")]
const FLAGS := {
	"junina": [Color("ffca73"), Color("f47a74"), Color("86e6c4"), Color("8fb8ff"), Color("fff1d0")],
	"copa": [Color("4cc46e"), Color("ffd84e"), Color("4cc46e"), Color("ffd84e"), Color("5c8cf0")],
}
## Canto da porta, topo da mureta e as duas pontas de cada poste.
const DOOR := Vector2(876, 64)
const LEDGE := 105.0
const POLE := Vector2(438, 8)
const MAST := Vector2(612, 40)
## Canto do letreiro na parede da casa, e o tamanho de cada um dos três desenhos dele.
const SIGN := Vector2(700, 72)
const SIGN_SIZE := Vector2(84, 72)

var hour := 18.0
var storm := 0.0
var light := 1.0
## Fora da festa (tela final) não há elenco para pintar.
var party: Party
var sky := Skyline.new()
var lamps := Lamplight.new()
## Cor de quem está longe das luzes.
var people := Color.WHITE

var _ground := Node2D.new()
var _marks := Node2D.new()
var _shade := Node2D.new()
var _wet := Node2D.new()
var _walls := Node2D.new()
var _fixed := Node2D.new()
var _trims := Node2D.new()
var _glow := Node2D.new()
var _bulbs := Node2D.new()
var _floor: Sprite2D
var _door := 0.0
var _bulb_places := PackedVector2Array()
var _furniture: Array[Sprite2D] = []
var _clothes: Array[int] = [0, 4, 1]
var _flags: Array = FLAGS.junina
var _beyond: Texture2D
var _beyond_x := 0.0
var _neon := true
var _beam: Texture2D = preload("res://art/cenario/clarao.png")
var _luz: Texture2D = preload("res://art/cenario/luz.png")
var _brilho: Texture2D = preload("res://art/cenario/brilho.png")


func _ready() -> void:
	z_index = -100
	add_child(sky)
	add_child(_ground)
	_floor = _picture(_ground, "piso_cimento", Vector2(-24, 150))
	_marks.draw.connect(_draw_marks)
	_ground.add_child(_marks)
	var flat := ShaderMaterial.new()
	flat.shader = preload("res://party/shadow.gdshader")
	_shade.material = flat
	_shade.draw.connect(_draw_shade)
	_ground.add_child(_shade)
	_wet.draw.connect(_draw_wet)
	_ground.add_child(_wet)
	add_child(_walls)
	_picture(_walls, "mureta", Vector2(-24, LEDGE))
	_picture(_walls, "predio", Vector2(-24, -12))
	_picture(_walls, "fachada", Vector2(699, -12))
	_fixed.draw.connect(_draw_fixed)
	_walls.add_child(_fixed)
	add_child(lamps)
	_trims.draw.connect(_draw_trims)
	add_child(_trims)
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
	_flags = FLAGS[level.flags]
	_neon = level.neon
	if level.ground_beyond != "nenhum":
		_beyond = load(ART + "piso_%s.png" % level.ground_beyond)
		_beyond_x = level.beyond_x
	for i in 3:
		_clothes[i] = (level.number * 3 + i * 5) % 8
	for solid in level.solids():
		var sprite := solid.get_node_or_null("Sprite") as Sprite2D
		if sprite != null:
			_furniture.append(sprite)
	apply()


## Para a cena que não tem festa: todo desenho embaixo desse nó ganha sombra e luz.
func shine_on(root: Node) -> void:
	for sprite: Sprite2D in root.find_children("*", "Sprite2D", true, false):
		_furniture.append(sprite)


## Os enfeites da fase vão para junto do piso, da parede ou do varal, para pegar a luz deles.
func adopt(level: Level) -> void:
	for part: Array in [["Chao", _ground], ["Parede", _walls], ["Mureta", _trims]]:
		var node := level.get_node_or_null(part[0] as String)
		if node != null:
			node.reparent(part[1])
	_ground.move_child(_shade, -1)
	_ground.move_child(_wet, -1)


func open_door() -> void:
	_door = 0.9


func _process(delta: float) -> void:
	_door = maxf(0.0, _door - delta)
	if party != null:
		hour = party.hour()
		storm = party.storm
	apply()
	for layer: Node2D in [_marks, _shade, _wet, _fixed, _trims, _glow, _bulbs]:
		layer.queue_redraw()


## Mistura as duas horas vizinhas da tabela e acende o que estiver aceso.
func apply() -> void:
	sky.hour = hour
	sky.storm = storm
	light = sky.light()
	var now := Skyline.mix(hour)
	lamps.shade = (now[0][2] as Color).lerp(now[1][2], now[2]).lerp(STORM_FLOOR, storm * 0.8) + sky.blaze()
	people = (now[0][3] as Color).lerp(now[1][3], now[2]).lerp(STORM_PEOPLE, storm * 0.8)
	var sun := sky.sun()
	lamps.sun = Vector3(sun.x, _reach(sun), sun.z)
	lamps.corners = 0.34 * light
	lamps.clear()
	_light_up()
	lamps.apply()
	# O que está contra o céu fica ao lado das lâmpadas: pega a cor delas.
	_trims.modulate = lamps.shade.lerp(Color.WHITE, 0.4).lerp(BULB, 0.45 * light)
	for sprite in _furniture:
		_paint(sprite)
	for actor in _actors():
		_paint(actor)
	if party != null:
		party.under.modulate = lamps.shade.lerp(Color.WHITE, 0.45)


func _light_up() -> void:
	var beat := 1.0 - 0.07 * Audio.pulse(2.0)
	for x: float in [180.0, 375.0, 570.0, 765.0]:
		lamps.add(Vector2(x, 236), 205, BULB, light * 0.8 * beat)
	for x: float in [270.0, 480.0, 690.0]:
		lamps.add(Vector2(x, 424), 236, BULB, light * 0.52 * beat)
	# O cordão de lâmpadas passa rente à mureta.
	for x: float in [240.0, 380.0, 520.0, 650.0]:
		lamps.add(Vector2(x, 102), 120, BULB, light * 0.62 * beat, 0.62)
	# Arandelas: a da porta, na parede e no chão, e a do vizinho.
	lamps.add(Vector2(862, 94), 130, BULB, light * 0.95, 0.9)
	lamps.add(Vector2(872, 184), 170, BULB, light * 0.6)
	lamps.add(Vector2(144, 92), 120, BULB, light * 0.85, 0.9)
	var tubes := _sign_light()
	if tubes > 0.0:
		lamps.add(SIGN + Vector2(42, 48), 92, Color(1.0, 0.6, 0.82), tubes * 0.9, 0.8)
		lamps.add(SIGN + Vector2(42, 104), 120, Color(1.0, 0.62, 0.86), tubes * 0.45)
	if party == null:
		return
	for grill in party.grills:
		if grill.lit:
			var flick := 0.86 + 0.14 * sin(Time.get_ticks_msec() * 0.013)
			lamps.add(grill.global_position * Ui.UNIT + Vector2(0, 14), 176, EMBER, minf(1.0, light + 0.2) * 0.95 * flick, 0.6)
	if party.tv != null:
		lamps.add(party.tv.global_position * Ui.UNIT + Vector2(0, 26), 130, Color(0.62, 1.0, 0.78), light * 0.7)
	if party.speaker != null and party.speaker.loud and not party.speaker.sad:
		# Pista: uma cor por batida em volta da caixa.
		var at := party.speaker.global_position * Ui.UNIT
		var turn := int(Audio.beat())
		for i in 2:
			var tone := DISCO[(turn + i * 2) % DISCO.size()]
			lamps.add(at + Vector2(-60 + i * 120, 18 + i * 14), 120, tone, light * (0.35 + 0.4 * Audio.pulse(2.0)))


## O letreiro liga ao escurecer e tem mau contato.
func _sign_light() -> float:
	if not _neon or light < 0.55:
		return 0.0
	var turn := fposmod(Time.get_ticks_msec() * 0.001, 13.0)
	if turn > 12.2 and turn < 12.62 and fposmod(turn, 0.14) < 0.07:
		return 0.15
	return smoothstep(0.55, 0.7, light)


func _reach(sun: Vector3) -> float:
	return 0.55 + clampf((sun.y - 40.0) / 60.0, 0.0, 1.0) * 0.5


func _paint(sprite: Sprite2D) -> void:
	if is_instance_valid(sprite):
		sprite.self_modulate = lamps.on(_foot(sprite), people)


## Onde a pessoa ou o móvel encosta no chão. O pulinho do desenho não conta.
func _foot(sprite: Sprite2D) -> Vector2:
	return (sprite if party == null else sprite.get_parent() as Node2D).global_position * Ui.UNIT


func _picture(parent: Node, file: String, at: Vector2) -> Sprite2D:
	var picture := Sprite2D.new()
	picture.texture = load(ART + file + ".png")
	picture.centered = false
	picture.position = at
	parent.add_child(picture)
	return picture


# --- chão, sombras e reflexos -----------------------------------------------------------

## O piso da laje do lado e a mancha de carvão embaixo de cada churrasqueira.
func _draw_marks() -> void:
	if _beyond != null:
		var from := _beyond_x + 24.0
		var size := Vector2(_beyond.get_width() - from, _beyond.get_height())
		_marks.draw_texture_rect_region(_beyond, Rect2(Vector2(_beyond_x, 150), size), Rect2(Vector2(from, 0), size))
	_marks.draw_texture(MAT, Vector2(872, 157))
	if party != null:
		for grill in party.grills:
			_marks.draw_texture(SOOT, (grill.global_position * Ui.UNIT + Vector2(-69, -16)).round())


## O sol baixo atrás da cidade estica a sombra de tudo na direção de quem olha.
## No chão molhado, em vez de sombra, aparece o reflexo.
func _draw_shade() -> void:
	var sun := sky.sun()
	var low := _reach(sun)
	if sun.z > 0.02:
		var tone := Color(0.24, 0.1, 0.3, 0.42 * sun.z)
		for sprite in _furniture:
			_lay_down(sprite, sun.x, low, tone)
		for actor in _actors():
			_lay_down(actor, sun.x, low, tone)


func _draw_wet() -> void:
	if party == null or party.rain <= 0.02:
		return
	var tone := Color(0.8, 0.9, 1.0, 0.24 * party.rain)
	for sprite in _furniture:
		_mirror(sprite, tone)
	for actor in _actors():
		_mirror(actor, tone)


func _actors() -> Array[Sprite2D]:
	var found: Array[Sprite2D] = []
	if party == null:
		return found
	for player in party.players:
		found.append(player.sprite)
	for npc in party.crowd:
		if not npc.seated:
			found.append(npc.sprite)
	return found


## Deita o desenho no chão a partir do pé dele.
func _lay_down(sprite: Sprite2D, sun_x: float, reach: float, tone: Color) -> void:
	if not is_instance_valid(sprite) or not sprite.is_visible_in_tree() or absf(sprite.rotation) > 0.5:
		return
	var foot := _foot(sprite) + Vector2(0, -3)
	var lean := clampf((foot.x - sun_x) / 620.0, -0.8, 0.8)
	_shade.draw_set_transform_matrix(Transform2D(Vector2(-1.0 if sprite.flip_h else 1.0, 0), Vector2(-lean, -reach), foot))
	_print(_shade, sprite, tone)


func _mirror(sprite: Sprite2D, tone: Color) -> void:
	if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
		return
	var foot := _foot(sprite) + Vector2(0, -2)
	var ripple := roundf(sin(Time.get_ticks_msec() * 0.006 + foot.x) * 1.2)
	_wet.draw_set_transform_matrix(Transform2D(Vector2(-1.0 if sprite.flip_h else 1.0, 0), Vector2(0, -0.8), foot + Vector2(ripple, 0)))
	_print(_wet, sprite, tone)


func _print(layer: Node2D, sprite: Sprite2D, tone: Color) -> void:
	var cell := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
	var from := Vector2(sprite.frame % sprite.hframes, sprite.frame / sprite.hframes) * cell
	layer.draw_texture_rect_region(sprite.texture, Rect2(sprite.offset, cell), Rect2(from, cell), tone)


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
		var tone: Color = _flags[i % _flags.size()]
		var hem := Vector2(sway, 0)
		_trims.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 0), at + Vector2(6, 0), at + Vector2(6, 13) + hem, at + Vector2(0.5, 8) + hem, at + Vector2(-5, 13) + hem]), tone)
		_trims.draw_rect(Rect2(at + Vector2(-5, 0), Vector2(11, 2)), tone.lightened(0.35))


## Tudo que está preso nas paredes.
func _draw_fixed() -> void:
	var c := _fixed
	c.draw_texture(preload("res://art/coisas/samambaia.png"), Vector2(706, 6))
	c.draw_texture(preload("res://art/coisas/ar.png"), Vector2(772, 46))
	c.draw_texture(preload("res://art/coisas/prateleira.png"), Vector2(786, 96))
	c.draw_texture(DOOR_OPEN if _door > 0.0 else DOOR_SHUT, DOOR)
	if _neon:
		c.draw_texture_rect_region(NEON, Rect2(SIGN, SIGN_SIZE), Rect2(Vector2.ZERO, SIGN_SIZE))
	# Beira da laje, na frente de tudo.
	c.draw_rect(Rect2(-24, 527, 1008, 1), Color(0.2, 0.16, 0.24, 0.7))
	c.draw_rect(Rect2(-24, 528, 1008, 2), Color("d2c6c0"))
	c.draw_rect(Rect2(-24, 530, 1008, 16), Color("6e5a68"))


## O que aparece contra o céu, por cima da mureta.
func _draw_trims() -> void:
	_trims.draw_texture(preload("res://art/coisas/parabolica.png"), Vector2(178, 52))
	_draw_poles()
	_draw_flags(Vector2(168, 12), POLE + Vector2(0, 3), 15.0)
	_draw_flags(POLE + Vector2(0, 3), Vector2(702, 12), 15.0)
	_draw_line_of_clothes()
	_draw_cat()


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
	var warm := Color(1.0, 0.7, 0.36)
	_spot(_luz, Vector2(866, 186), Color(warm, light * 0.14))
	var tubes := _sign_light()
	if tubes > 0.0:
		_glow.draw_texture_rect_region(NEON, Rect2(SIGN, SIGN_SIZE), Rect2(Vector2(SIGN_SIZE.x * 2.0, 0), SIGN_SIZE), Color(1, 1, 1, tubes * 0.8))
	if _door > 0.0:
		_spot(_luz, Vector2(908, 190), Color(1.0, 0.8, 0.5, 0.5))
	if party == null:
		return
	for grill in party.grills:
		if grill.lit:
			var flick := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.013)
			_spot(_beam, grill.global_position * Ui.UNIT, Color(1.0, 0.46, 0.16, light * 0.2 * flick))


func _draw_bulbs() -> void:
	var c := _bulbs
	for at: Vector2 in [Vector2(858, 84), Vector2(140, 82)]:
		_draw_sconce(at)
	var tubes := _sign_light()
	if tubes > 0.0:
		c.draw_texture_rect_region(NEON, Rect2(SIGN, SIGN_SIZE), Rect2(Vector2(SIGN_SIZE.x, 0), SIGN_SIZE), Color(1, 1, 1, tubes))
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
	_draw_moths()


## Arandela de parede: tampa preta e vidro leitoso.
func _draw_sconce(at: Vector2) -> void:
	var c := _bulbs
	var on := light > 0.1
	c.draw_rect(Rect2(at, Vector2(9, 5)), Ui.INK)
	c.draw_rect(Rect2(at + Vector2(1, 5), Vector2(7, 9)), Ui.INK)
	c.draw_rect(Rect2(at + Vector2(2, 5), Vector2(5, 8)), Color("ffe6a8") if on else Color("b8b0a0"))
	c.draw_rect(Rect2(at + Vector2(3, 6), Vector2(2, 5)), Color.WHITE if on else Color("dcd6c8"))
	if on:
		c.draw_texture(_brilho, at + Vector2(-20, -15), Color(1.0, 0.72, 0.34, 0.5 * light))


## Mariposa não larga lâmpada. Some quando venta.
func _draw_moths() -> void:
	if light < 0.7 or storm > 0.3:
		return
	var time := Time.get_ticks_msec() * 0.001
	for i in 7:
		var home := _bulb_places[(i * 7 + 3) % _bulb_places.size()] if i < 5 else Vector2(862 if i == 5 else 144, 92)
		var t := time * (1.7 + i * 0.23) + i * 2.4
		var at := (home + Vector2(sin(t) * 11.0 + sin(t * 2.7) * 4.0, 4.0 + cos(t * 1.3) * 7.0 + sin(t * 3.1) * 3.0)).round()
		var open := 3.0 if fposmod(time * 11.0 + i * 0.37, 1.0) < 0.5 else 1.0
		_bulbs.draw_rect(Rect2(at - Vector2(floorf(open / 2.0), 0), Vector2(open, 1)), Color(1.0, 0.95, 0.82, 0.85))
