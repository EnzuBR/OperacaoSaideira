class_name Ui
## Cores, fontes e jeitos de escrever na tela, iguais no jogo todo.

const SMALL := preload("res://fonts/saideira.fnt")
const BIG := preload("res://fonts/Jersey10-Regular.ttf")
const SMALL_SIZE := 12
const BIG_SIZE := 20

const INK := Color("0b1222")
const NAVY := Color("111c32")
const PANEL := Color("16233f")
const LINE := Color("2c3f63")
const MINT := Color("86e6c4")
const GOLD := Color("ffca73")
const CORAL := Color("f47a74")
const CREAM := Color("fff1d0")
const MUTED := Color("acbdcc")
const ICE := Color("a8dcf4")

const TINY_STAR: Array[String] = ["...#...", "..###..", "#######", ".#####.", "..###..", ".##.##.", ".#...#."]

## Cor de cada jogador, usada no marcador, no contorno e no alvo.
const PLAYER: Array[Color] = [Color("86e6c4"), Color("ff9a5c")]


## Texto pequeno com contorno. `where` é o meio da base quando `align` é CENTER.
static func small(canvas: CanvasItem, where: Vector2, text: String, color: Color = CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, outline: bool = true) -> void:
	_write(canvas, SMALL, SMALL_SIZE, where, text, color, align, outline)


static func big(canvas: CanvasItem, where: Vector2, text: String, color: Color = CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, outline: bool = true) -> void:
	_write(canvas, BIG, BIG_SIZE, where, text, color, align, outline)


static func small_width(text: String) -> float:
	return SMALL.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x


static func big_width(text: String) -> float:
	return BIG.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, BIG_SIZE).x


## Quebra em linhas que cabem em `width`.
static func wrap(text: String, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for word in text.split(" "):
		var attempt := word if line.is_empty() else line + " " + word
		if small_width(attempt) > width and not line.is_empty():
			lines.append(line)
			line = word
		else:
			line = attempt
	if not line.is_empty():
		lines.append(line)
	return lines


## Como `wrap`, mas sem deixar uma palavra sozinha na última linha.
static func balance(text: String, width: float) -> PackedStringArray:
	var lines := Ui.wrap(text, width)
	if lines.size() < 2:
		return lines
	var narrow := width
	while narrow > width * 0.5:
		narrow -= 8.0
		var attempt := Ui.wrap(text, narrow)
		if attempt.size() > lines.size():
			break
		lines = attempt
	return lines


## Painel com canto cortado de um pixel, no lugar de canto redondo borrado.
static func panel(canvas: CanvasItem, rect: Rect2, fill: Color = NAVY, border: Color = LINE) -> void:
	canvas.draw_rect(Rect2(rect.position + Vector2(1, 0), rect.size - Vector2(2, 0)), border)
	canvas.draw_rect(Rect2(rect.position + Vector2(0, 1), rect.size - Vector2(0, 2)), border)
	canvas.draw_rect(rect.grow(-1), fill)


## Desenho de tecla ou botão com a letra dentro. Devolve a largura usada.
static func key(canvas: CanvasItem, where: Vector2, label: String, pressed: bool = false) -> float:
	var width := maxf(13.0, small_width(label) + 7.0)
	var rect := Rect2(where + Vector2(0, 1 if pressed else 0), Vector2(width, 13))
	canvas.draw_rect(Rect2(rect.position + Vector2(1, 0), Vector2(width - 2, 15 if not pressed else 14)), INK)
	canvas.draw_rect(Rect2(rect.position + Vector2(0, 1), Vector2(width, 13 if not pressed else 12)), INK)
	if not pressed:
		canvas.draw_rect(Rect2(rect.position + Vector2(1, 11), Vector2(width - 2, 2)), Color("b9a988"))
	canvas.draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(width - 2, 10)), CREAM)
	small(canvas, rect.position + Vector2(floorf(width / 2.0), 9), label, INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	return width


## Estrela de cinco pontas com contorno. Apagada quando `on` é falso.
static func star(canvas: CanvasItem, at: Vector2, size: float, on: bool) -> void:
	for ring in 2:
		var reach := size + (size * 0.17 if ring == 0 else 0.0)
		var points := PackedVector2Array()
		for i in 10:
			points.append(at + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (reach if i % 2 == 0 else reach * 0.48))
		canvas.draw_colored_polygon(points, INK if ring == 0 else (GOLD if on else Color("2a3657")))


## Estrelinha de 7 px, desenhada ponto a ponto para não borrar.
static func tiny_star(canvas: CanvasItem, at: Vector2, color: Color) -> void:
	for ring in 2:
		for y in TINY_STAR.size():
			for x in TINY_STAR[y].length():
				if TINY_STAR[y][x] != "#":
					continue
				var dot := at + Vector2(x - 3, y - 3)
				if ring == 0:
					canvas.draw_rect(Rect2(dot - Vector2.ONE, Vector2(3, 3)), INK)
				else:
					canvas.draw_rect(Rect2(dot, Vector2.ONE), color)


static func _write(canvas: CanvasItem, font: Font, size: int, where: Vector2, text: String, color: Color, align: HorizontalAlignment, outline: bool) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := where.round()
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= floorf(width / 2.0)
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= width
	if outline:
		var ink := Color(INK, color.a)
		for step: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 2)]:
			canvas.draw_string(font, at + step, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
