class_name Item
extends RefCounted
## Uma coisa que cabe na mão: garrafa cheia, casco ou espeto.

enum Kind { BEER, EMPTY, RAW, MEAT, BURNT }

## Abaixo disso o convidado devolve: está quente.
const REFUSED := 0.35
## Daqui para cima vale o elogio, e os pontos a mais.
const ICY := 0.78

const ATLAS := preload("res://art/itens.png")
const CELL := Vector2(24, 36)
## Onde o fundo da garrafa encosta, dentro da célula.
const FOOT := Vector2(12, 33)

var kind: Kind
## Quanto a cerveja está gelada, de 0 a 1.
var chill := 0.0
## Há quantos segundos a carne saiu da grelha.
var age := 0.0


static func make(what: Kind, cold: float = 0.0) -> Item:
	var item := Item.new()
	item.kind = what
	item.chill = cold
	return item


func is_bottle() -> bool:
	return kind == Kind.BEER or kind == Kind.EMPTY


func is_food() -> bool:
	return kind == Kind.RAW or kind == Kind.MEAT or kind == Kind.BURNT


func is_cold() -> bool:
	return kind == Kind.BEER and chill >= REFUSED


func icy() -> bool:
	return kind == Kind.BEER and chill >= ICY


## O tempo passa para o que está na mão: a cerveja esquenta, a carne esfria.
func tick(delta: float, warming: float = 1.0) -> void:
	age += delta
	if kind == Kind.BEER:
		chill = maxf(0.0, chill - delta * 0.036 * warming)


func frame() -> int:
	match kind:
		Kind.BEER:
			return 2 if chill >= ICY else (1 if chill >= REFUSED else 0)
		Kind.EMPTY: return 3
		Kind.RAW: return 4
		Kind.MEAT: return 5
	return 6


## Desenha com o pé da garrafa em `foot`. `tilt` em radianos. Quem já desenha em
## pixels, e não em unidades da festa, pede `size` igual a um.
func draw(canvas: CanvasItem, foot: Vector2, tilt: float = 0.0, size: Vector2 = Vector2.ONE * Ui.PX, tint: Color = Color.WHITE) -> void:
	canvas.draw_set_transform(foot, tilt, size)
	canvas.draw_texture_rect_region(ATLAS, Rect2(-FOOT, CELL), Rect2(Vector2(frame() * CELL.x, 0), CELL), tint)
	canvas.draw_set_transform(Vector2.ZERO)
