class_name Skyline
extends Node2D
## Céu do Rio: degradê, estrelas, lua, nuvens, a cidade e as janelas acesas.
##
## A hora escolhe o clima, e os dois vizinhos da tabela se misturam. Com `wide`
## desligado aparece só a faixa por cima da mureta; ligado, a vista inteira dos menus.
## Desenha em pixels da tela.

const ART := "res://art/cenario/"
## hora, clima, cor da laje na sombra, cor das pessoas na sombra, força das lâmpadas
const MOODS := [
	[17.0, "tarde", Color(0.68, 0.52, 0.64), Color(1.0, 0.95, 0.94), 0.12],
	[18.3, "crepusculo", Color(0.56, 0.42, 0.62), Color(0.95, 0.87, 0.95), 0.6],
	[20.0, "noite", Color(0.3, 0.31, 0.56), Color(0.8, 0.83, 1.0), 1.0],
	[28.0, "noite", Color(0.28, 0.31, 0.58), Color(0.8, 0.84, 1.0), 1.0],
	[29.2, "amanhecer", Color(0.55, 0.46, 0.64), Color(0.95, 0.9, 0.97), 0.45],
	[30.0, "amanhecer", Color(0.72, 0.6, 0.66), Color(1.0, 0.98, 0.95), 0.05],
]
const STORM := "chuva"
## Cor das nuvens de longe e das de perto.
const CLOUDS := {
	"tarde": [Color("fcac8e"), Color("ffd6a0")],
	"crepusculo": [Color("5c2462"), Color("963460")],
	"noite": [Color("1c224e"), Color("282c5e")],
	"chuva": [Color("161e2e"), Color("283446")],
	"amanhecer": [Color("f6b0aa"), Color("ffdeb0")],
}
const KITES := [[Color("f47a74"), Color("fff1d0")], [Color("86e6c4"), Color("ffca73")]]
const SPARKS: Array[Color] = [Color("ffca73"), Color("f47a74"), Color("86e6c4"), Color("8fb8ff"), Color("fff1d0")]

@export var wide := false

var hour := 18.0
var storm := 0.0

var _time := 0.0
var _domes := {}
var _cities := {}
var _windows: Texture2D
var _far: Texture2D = preload("res://art/cenario/nuvens_1.png")
var _close: Texture2D = preload("res://art/cenario/nuvens_2.png")
var _stars: Array[Vector3] = []
var _rockets: Array[Dictionary] = []
var _bolt := PackedVector2Array()
var _bolt_life := 0.0


## As duas linhas da tabela que valem nesta hora, e quanto já se andou de uma para a outra.
static func mix(at: float) -> Array:
	var h := at if at >= 12.0 else at + 24.0
	for i in MOODS.size() - 1:
		if h >= MOODS[i][0] and h <= MOODS[i + 1][0]:
			return [MOODS[i], MOODS[i + 1], smoothstep(0.0, 1.0, (h - MOODS[i][0]) / (MOODS[i + 1][0] - MOODS[i][0]))]
	var edge: Array = MOODS[0] if h < MOODS[0][0] else MOODS[-1]
	return [edge, edge, 0.0]


func _ready() -> void:
	# Nos menus, atrás de tudo que a tela escreve.
	z_index = -100 if wide else 0
	var view := "vista_" if wide else "cidade_"
	var dome := "ceu_" if wide else "faixa_"
	for mood: String in CLOUDS:
		_domes[mood] = load(ART + dome + mood + ".png")
		_cities[mood] = load(ART + view + mood + ".png")
	_windows = load(ART + view + "luzes.png")
	var luck := RandomNumberGenerator.new()
	luck.seed = 21
	var area := Rect2(4, 2, 952, 150) if wide else Rect2(168, 0, 534, 78)
	for i in 130 if wide else 54:
		# Mais estrela no alto que perto do horizonte.
		var y := area.position.y + area.size.y * pow(luck.randf(), 1.5)
		_stars.append(Vector3(roundf(luck.randf_range(area.position.x, area.end.x)), roundf(y), luck.randf()))
	if wide:
		# O Cruzeiro do Sul, com a Intrometida.
		for star: Vector3 in [Vector3(118, 24, 0.95), Vector3(126, 66, 1.0), Vector3(104, 47, 0.97), Vector3(139, 41, 0.92), Vector3(133, 51, 0.5)]:
			_stars.append(star)


func _process(delta: float) -> void:
	_time += delta
	_bolt_life = maxf(0.0, _bolt_life - delta)
	# Nos menus, alguma festa da cidade sempre solta um rojão.
	if wide and light() > 0.8 and randf() < delta * 0.14:
		celebrate(randi_range(1, 3))
	for i in range(_rockets.size() - 1, -1, -1):
		_rockets[i].age += delta
		if _rockets[i].age > 1.9:
			_rockets.remove_at(i)
	queue_redraw()


## Claridade das lâmpadas e das janelas, de 0 a 1.
func light() -> float:
	var now := mix(hour)
	return lerpf(lerpf(now[0][4], now[1][4], now[2]), 0.85, storm)


## Onde o sol está, em pixels, e quanto ele ainda ilumina (de 0 a 1).
func sun() -> Vector3:
	var h := hour if hour >= 12.0 else hour + 24.0
	var x := 620.0 if wide else 330.0
	var low := 176.0 if wide else 100.0
	var high := 96.0 if wide else 46.0
	if h < 20.0:
		var down := clampf((h - 17.0) / 1.7, 0.0, 1.0)
		return Vector3(x, lerpf(high, low + 22.0, down), (1.0 - smoothstep(0.55, 1.0, down)) * (1.0 - storm))
	var up := clampf((h - 28.9) / 1.1, 0.0, 1.0)
	return Vector3(x, lerpf(low + 22.0, high, up), smoothstep(0.1, 0.7, up) * (1.0 - storm))


## Fogos na cidade: o morro inteiro viu o gol.
func celebrate(count: int = 7) -> void:
	for i in count:
		var at := Vector2(randf_range(200, 760), randf_range(30, 120))
		if not wide:
			# Nas duas pontas da mureta: o meio some atrás do placar e dos avisos.
			at = Vector2(randf_range(214, 386) if i % 2 == 0 else randf_range(560, 682), randf_range(44, 80))
		_rockets.append({"at": at.round(), "age": -randf_range(0.12, 0.3) * i, "color": SPARKS.pick_random(), "size": randf_range(20, 36), "turn": randf()})


## O que os fogos e o raio acrescentam à luz da laje.
func blaze() -> Color:
	var sum := Color(0, 0, 0, 0)
	for rocket in _rockets:
		var glow := 1.0 - absf((rocket.age as float) - 0.5) / 0.4
		if glow > 0.0:
			sum += (rocket.color as Color) * glow * 0.12
	return sum + Color(0.5, 0.58, 0.72) * (_bolt_life / 0.34)


func flash() -> void:
	_bolt_life = 0.34
	_bolt.clear()
	var at := Vector2(randf_range(300, 660) if wide else randf_range(260, 640), -8)
	var end := 168.0 if wide else 92.0
	while at.y < end:
		_bolt.append(at.round())
		at += Vector2(randf_range(-15, 15), randf_range(9, 17))


func _draw() -> void:
	var now := mix(hour)
	var layers: Array = [[now[0][1], 1.0]]
	if now[0][1] != now[1][1]:
		layers.append([now[1][1], now[2]])
	if storm > 0.01:
		layers.append([STORM, storm])
	var dome := Rect2(0, 0, 960, 180) if wide else Rect2(138, -12, 600, 108)
	for layer: Array in layers:
		draw_texture_rect(_domes[layer[0]], dome, true, Color(1, 1, 1, layer[1]))
	_draw_stars()
	_draw_moon()
	_draw_sun()
	_draw_clouds(layers)
	if _bolt_life > 0.0 and _bolt.size() > 1:
		draw_rect(dome, Color(0.8, 0.88, 1.0, 0.5 * _bolt_life / 0.34))
		draw_polyline(_bolt, Color(0.7, 0.82, 1.0, 0.6), 4.0)
		draw_polyline(_bolt, Color.WHITE, 2.0)
	_draw_plane()
	var corner := Vector2.ZERO if wide else Vector2(138, 0)
	for layer: Array in layers:
		draw_texture(_cities[layer[0]], corner, Color(1, 1, 1, layer[1]))
	_draw_windows(corner)
	_draw_cable_car()
	_draw_kites()
	_draw_birds()
	_draw_rockets()


func _draw_stars() -> void:
	var h := hour if hour >= 12.0 else hour + 24.0
	var night := clampf((h - 18.8) / 1.2, 0.0, 1.0) * clampf((29.1 - h) / 1.0, 0.0, 1.0) * (1.0 - storm)
	if night <= 0.02:
		return
	for star in _stars:
		var blink := 0.6 + 0.4 * sin(_time * (0.6 + star.z * 1.8) + star.x)
		var tone := Color(1.0, 0.94, 0.86) if star.z < 0.3 else Color(0.86, 0.92, 1.0)
		var at := Vector2(star.x, star.y)
		draw_rect(Rect2(at, Vector2.ONE), Color(tone, night * blink * (0.5 + star.z * 0.5)))
		if star.z > 0.86:
			# As maiores piscam em cruz.
			var arm := Color(tone, night * blink * 0.45)
			draw_rect(Rect2(at - Vector2(2, 0), Vector2(2, 1)), arm)
			draw_rect(Rect2(at + Vector2(1, 0), Vector2(2, 1)), arm)
			draw_rect(Rect2(at - Vector2(0, 2), Vector2(1, 2)), arm)
			draw_rect(Rect2(at + Vector2(0, 1), Vector2(1, 2)), arm)


## A lua atravessa a noite num arco baixo.
func _draw_moon() -> void:
	var h := hour if hour >= 12.0 else hour + 24.0
	var shown := clampf((h - 19.0) / 0.8, 0.0, 1.0) * clampf((29.0 - h) / 0.8, 0.0, 1.0) * (1.0 - storm)
	if shown <= 0.0:
		return
	var t := clampf((h - 19.0) / 10.0, 0.0, 1.0)
	var arc := sin(t * PI)
	var at := Vector2(lerpf(180, 800, t), 104 - arc * 58) if wide else Vector2(lerpf(214, 662, t), 46 - arc * 18)
	at = at.round()
	for ring: float in [34.0, 26.0, 20.0]:
		draw_circle(at, ring, Color(0.7, 0.78, 1.0, 0.055 * shown))
	draw_texture(preload("res://art/cenario/lua.png"), at - Vector2(16, 16), Color(1, 1, 1, shown))


func _draw_sun() -> void:
	var at := sun()
	if at.z <= 0.0 and at.y > (170.0 if wide else 100.0):
		return
	var place := Vector2(at.x, at.y).round()
	var force := maxf(at.z, 0.25 * (1.0 - storm))
	for ring: float in [92.0, 66.0, 46.0, 34.0]:
		draw_circle(place, ring, Color(1.0, 0.82, 0.5, 0.09 * force))
	draw_texture(preload("res://art/cenario/sol.png"), place - Vector2(24, 24), Color(1, 1, 1, 1.0 - storm))


func _draw_clouds(layers: Array) -> void:
	var tones: Array = [Color.TRANSPARENT, Color.TRANSPARENT]
	for layer: Array in layers:
		for i in 2:
			var tone: Color = CLOUDS[layer[0]][i]
			tones[i] = tone if tones[i].a <= 0.0 else (tones[i] as Color).lerp(tone, layer[1])
	var hurry := 1.0 + storm * 5.0
	var top := Vector2(-84, -96) if wide else Vector2(-118, -150)
	for i in 2:
		var sheet: Texture2D = _far if i == 0 else _close
		var width := float(sheet.get_width())
		var x := -fposmod(_time * (2.2 + i * 2.6) * hurry + 380.0 * i, width)
		var tone := Color(tones[i], (0.72 if i == 0 else 0.62) + storm * 0.3)
		for turn in 3:
			var at := Vector2(floorf(x) + turn * width, top[i])
			if at.x < 960.0 and at.x + width > 0.0:
				draw_texture(sheet, at, tone)


## Cada grupo de janelas acende numa hora e tremula no seu tempo.
func _draw_windows(corner: Vector2) -> void:
	var force := light()
	var size := Vector2(_windows.get_width(), _windows.get_height() / 3.0)
	var h := hour if hour >= 12.0 else hour + 24.0
	for i in 3:
		var on := smoothstep(0.08 + i * 0.16, 0.42 + i * 0.2, force)
		# De madrugada uma parte da cidade já foi dormir.
		if i == 2:
			on *= lerpf(1.0, 0.3, smoothstep(24.5, 27.0, h))
		var wobble := 0.9 + 0.1 * sin(_time * (1.3 + i * 0.7) + i * 2.0)
		if on > 0.01:
			draw_texture_rect_region(_windows, Rect2(corner, size), Rect2(Vector2(0, i * size.y), size), Color(1.12, 1.06, 1.0, on * wobble))


## O bondinho, do Morro da Urca ao Pão de Açúcar.
func _draw_cable_car() -> void:
	if storm > 0.5:
		return
	var low := Vector2(452, 180) if wide else Vector2(450, 100)
	var high := Vector2(385, 147) if wide else Vector2(395, 74)
	var night := light()
	draw_line(low, high, Color(0.12, 0.1, 0.2, 0.5), 1.0)
	# Vai, espera na estação e volta.
	var way := clampf(pingpong(_time / 26.0, 1.0) * 1.3 - 0.15, 0.0, 1.0)
	var at := low.lerp(high, way).round()
	draw_rect(Rect2(at + Vector2(-2, 1), Vector2(5, 3)), Color(0.16, 0.13, 0.24))
	draw_rect(Rect2(at + Vector2(-1, 2), Vector2(3, 1)), Color(1.0, 0.88, 0.6) if night > 0.3 else Color(0.86, 0.9, 0.96))


## Avião chegando no Santos Dumont, com a luzinha piscando.
func _draw_plane() -> void:
	var h := hour if hour >= 12.0 else hour + 24.0
	if h < 18.6 or h > 29.0 or storm > 0.3:
		return
	var turn := fposmod(_time + 11.0, 46.0)
	if turn > 20.0:
		return
	var at := (Vector2(960 - turn * 52.0, 40 + turn * 3.4) if wide else Vector2(720 - turn * 30.0, 12 + turn * 1.9)).round()
	draw_rect(Rect2(at, Vector2(5, 1)), Color(0.6, 0.66, 0.84, 0.8))
	if fposmod(_time, 1.2) < 0.16:
		draw_rect(Rect2(at + Vector2(4, 0), Vector2(2, 2)), Color("ff6a5e"))
	if fposmod(_time + 0.5, 1.2) < 0.12:
		draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)


## Pipas da molecada, só enquanto há luz do dia.
func _draw_kites() -> void:
	var day := (1.0 - smoothstep(18.1, 18.7, hour)) * (1.0 - storm) if hour >= 12.0 else 0.0
	if day <= 0.0:
		return
	for i in 2:
		var ground := (Vector2(250 + i * 420, 250) if wide else Vector2(236 + i * 330, 100))
		var reach := 1.6 if wide else 1.0
		var pull := Vector2(sin(_time * (0.5 + i * 0.13) + i * 2.0) * 30.0 + 34.0 - i * 60.0, -52.0 + sin(_time * (0.9 + i * 0.2)) * 12.0)
		var at := (ground + pull * reach).round()
		draw_line(ground, at, Color(1, 1, 1, 0.28 * day), 1.0)
		var tilt := Vector2(roundf(cos(_time * 1.1 + i)), 0)
		var pair: Array = KITES[i]
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(6, 0) + tilt, at + Vector2(0, 8), at + Vector2(-6, 0) + tilt]), Color(pair[0], day))
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + tilt, at + Vector2(0, 8), at + Vector2(-6, 0) + tilt]), Color(pair[1], day))
		for k in 6:
			var tail := at + Vector2(roundf(sin(_time * 5.0 - k * 0.9) * 2.0), 10 + k * 3)
			draw_rect(Rect2(tail, Vector2(2, 2)), Color(pair[k % 2], day * (1.0 - k * 0.12)))


func _draw_birds() -> void:
	var h := hour if hour >= 12.0 else hour + 24.0
	var day := maxf(1.0 - smoothstep(18.2, 18.8, h), smoothstep(28.8, 29.4, h)) * (1.0 - storm)
	if day <= 0.0:
		return
	var turn := fposmod(_time + 6.0, 24.0)
	var lead := Vector2(-40 + turn * 58.0, 96 - turn * 2.0) if wide else Vector2(150 + turn * 31.0, 40 - turn * 0.9)
	for i in 5:
		var at := (lead + Vector2(-9.0 * absf(i - 2.0) - i, (i - 2.0) * 6.0)).round()
		if not wide and (at.x < 160.0 or at.x > 710.0):
			continue
		var up := sin(_time * 9.0 + i * 1.3) > 0.0
		var tone := Color(0.2, 0.14, 0.28, 0.85 * day)
		draw_rect(Rect2(at, Vector2(2, 1)), tone)
		draw_rect(Rect2(at + Vector2(-3, -1 if up else 1), Vector2(3, 1)), tone)
		draw_rect(Rect2(at + Vector2(2, -1 if up else 1), Vector2(3, 1)), tone)


func _draw_rockets() -> void:
	for rocket in _rockets:
		var age: float = rocket.age
		if age < 0.0:
			continue
		var at: Vector2 = rocket.at
		var tone: Color = rocket.color
		if age < 0.35:
			# Sobe riscando antes de abrir.
			var rise := at + Vector2(0, (0.35 - age) * 200.0)
			draw_rect(Rect2(rise.round(), Vector2(2, 5)), Color(tone, 0.8))
			continue
		var t := (age - 0.35) / 1.55
		var spread: float = rocket.size * (1.0 - pow(1.0 - t, 3.0))
		draw_circle(at, spread * 1.15, Color(tone, 0.16 * (1.0 - t)))
		if t < 0.1:
			draw_circle(at, 9.0, Color(1, 1, 1, 0.7))
		for i in 24:
			# Estala no fim: cada faísca pisca antes de apagar.
			if t > 0.6 and fposmod(age * 13.0 + i * 0.37, 1.0) < 0.45:
				continue
			var way := Vector2.from_angle((i + (rocket.turn as float)) * TAU / 24.0)
			var ring := 1.0 if i % 2 > 0 else 0.62
			var spark := (at + way * spread * ring + Vector2(0, t * t * 16.0)).round()
			var color := tone if i % 2 > 0 else tone.lightened(0.55)
			if t < 0.45:
				draw_line(spark - way * 5.0 * (1.0 - t), spark, Color(color, 0.7), 1.0)
			var side := 2.0 if t < 0.7 else 1.0
			draw_rect(Rect2(spark, Vector2(side, side)), Color(color, 1.0 - t * t * 0.7))
