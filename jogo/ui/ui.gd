class_name Ui
## Cores, fontes e jeitos de escrever na tela, iguais no jogo todo.
##
## A tela tem 960 x 540 pixels. A festa mede em unidades, e cabem 640 x 360 delas na tela:
## as regras não mudam se um dia o desenho ficar ainda maior.

## Tamanho de um pixel em unidades da festa, e quantos pixels há em cada unidade.
const PX := 2.0 / 3.0
const UNIT := 1.5
const SCREEN := Rect2(0, 0, 960, 540)
const MIDDLE := 480.0

const SMALL := preload("res://fonts/Jersey20-Regular.ttf")
const BIG := preload("res://fonts/Jersey25-Regular.ttf")
const SYMBOLS := preload("res://fonts/simbolos.fnt")
## Fonte de pixel só fica nítida no tamanho em que foi desenhada, ou em múltiplos dele.
const SMALL_SIZE := 20
const BIG_SIZE := 25
const HUGE_SIZE := 40

const INK := Color("0b1222")
const NAVY := Color("111c32")
const PANEL := Color("16233f")
const LINE := Color("34496f")
const MINT := Color("86e6c4")
const GOLD := Color("ffca73")
const CORAL := Color("f47a74")
const CREAM := Color("fff1d0")
const MUTED := Color("acbdcc")
const ICE := Color("a8dcf4")

const TINY_STAR: Array[String] = [
	".....#.....", ".....#.....", "....###....", "....###....", "###########", ".#########.",
	"..#######..", "..#######..", ".####.####.", ".###...###.", ".#.......#.",
]
const EDGE: Array[Vector2] = [
	Vector2(-2, -1), Vector2(-1, -2), Vector2(1, -2), Vector2(2, -1), Vector2(2, 1), Vector2(1, 2), Vector2(-1, 2), Vector2(-2, 1), Vector2(0, 3),
]

## Cor de cada jogador, usada no marcador, no contorno e no alvo.
const PLAYER: Array[Color] = [Color("86e6c4"), Color("ff9a5c")]


static func _static_init() -> void:
	var spare: Array[Font] = [SYMBOLS]
	SMALL.set_fallbacks(spare)
	BIG.set_fallbacks(spare)


## Texto pequeno com contorno. `where` é o meio da base quando `align` é CENTER.
static func small(canvas: CanvasItem, where: Vector2, text: String, color: Color = CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, outline: bool = true) -> void:
	_write(canvas, SMALL, SMALL_SIZE, where, text, color, align, outline)


static func big(canvas: CanvasItem, where: Vector2, text: String, color: Color = CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, outline: bool = true) -> void:
	_write(canvas, BIG, BIG_SIZE, where, text, color, align, outline)


## Letreiro: os gritos da festa e os títulos de tela.
static func huge(canvas: CanvasItem, where: Vector2, text: String, color: Color = CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, outline: bool = true) -> void:
	_write(canvas, SMALL, HUGE_SIZE, where, text, color, align, outline)


static func small_width(text: String) -> float:
	return SMALL.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL_SIZE).x


static func big_width(text: String) -> float:
	return BIG.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, BIG_SIZE).x


static func huge_width(text: String) -> float:
	return SMALL.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, HUGE_SIZE).x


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
		narrow -= 12.0
		var attempt := Ui.wrap(text, narrow)
		if attempt.size() > lines.size():
			break
		lines = attempt
	return lines


## Painel de canto cortado: contorno escuro, filete colorido e um fio de luz em cima.
static func panel(canvas: CanvasItem, rect: Rect2, fill: Color = NAVY, border: Color = LINE) -> void:
	slab(canvas, rect.grow(2.0), Color(INK, border.a))
	slab(canvas, rect, border)
	slab(canvas, rect.grow(-2.0), fill)
	canvas.draw_rect(Rect2(rect.position + Vector2(5, 2), Vector2(rect.size.x - 10, 1)), Color(fill.lightened(0.14), fill.a))


## Retângulo com os cantos em degrau. As faixas não se cobrem, para cor transparente não somar.
static func slab(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	var high := rect.size.y
	for band: Vector3 in [Vector3(3, 0, 1), Vector3(1, 1, 2), Vector3(0, 3, high - 6.0), Vector3(1, high - 3.0, 2), Vector3(3, high - 1.0, 1)]:
		canvas.draw_rect(Rect2(rect.position + Vector2(band.x, band.y), Vector2(rect.size.x - band.x * 2.0, band.z)), color)


## Desenho de tecla ou botão com a letra dentro. Devolve a largura usada.
static func key(canvas: CanvasItem, where: Vector2, label: String, pressed: bool = false) -> float:
	var width := key_width(label)
	var down := 3.0 if pressed else 0.0
	var rect := Rect2(where + Vector2(0, down), Vector2(width, 20))
	slab(canvas, Rect2(rect.position, Vector2(width, 23.0 - down)), INK)
	if not pressed:
		canvas.draw_rect(Rect2(rect.position + Vector2(2, 17), Vector2(width - 4, 4)), Color("b08f6a"))
	canvas.draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2(width - 4, 16)), CREAM)
	canvas.draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2(width - 4, 1)), Color.WHITE)
	small(canvas, rect.position + Vector2(floorf(width / 2.0), 16), label, INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	return width


static func key_width(label: String) -> float:
	return maxf(21.0, small_width(label) + 11.0)


## Estrela de cinco pontas em relevo. Apagada quando `on` é falso.
static func star(canvas: CanvasItem, at: Vector2, size: float, on: bool) -> void:
	var edge := size + maxf(2.0, size * 0.16)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 10:
		var way := Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (1.0 if i % 2 == 0 else 0.5)
		outer.append(at + way * edge)
		inner.append(at + way * size)
	canvas.draw_colored_polygon(outer, INK)
	var face := GOLD if on else Color("2a3657")
	for i in 10:
		var next := (i + 1) % 10
		var tone := face.lightened(0.28) if i % 2 == 1 else face.darkened(0.14)
		# A luz vem do alto, pela esquerda.
		if i in [1, 2, 3]:
			tone = face.darkened(0.2) if i % 2 == 0 else face
		canvas.draw_colored_polygon(PackedVector2Array([at, inner[i], inner[next]]), tone)


## Estrelinha de 11 px, desenhada ponto a ponto para não borrar.
static func tiny_star(canvas: CanvasItem, at: Vector2, color: Color) -> void:
	for ring in 2:
		for y in TINY_STAR.size():
			var from := TINY_STAR[y].find("#")
			var line := TINY_STAR[y]
			while from >= 0:
				var to := from
				while to < line.length() and line[to] == "#":
					to += 1
				var strip := Rect2(at + Vector2(from - 5, y - 5), Vector2(to - from, 1))
				canvas.draw_rect(strip.grow(2.0) if ring == 0 else strip, INK if ring == 0 else color)
				from = line.find("#", to)


static func _write(canvas: CanvasItem, font: Font, size: int, where: Vector2, text: String, color: Color, align: HorizontalAlignment, outline: bool) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := where.round()
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= floorf(width / 2.0)
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= width
	if outline:
		var ink := Color(INK, color.a)
		for step in EDGE:
			canvas.draw_string(font, at + step, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
