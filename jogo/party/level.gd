class_name Level
extends Node2D
## Uma fase: a arrumação da laje e os números dela. Tudo aqui se ajusta no Inspector.
##
## Onde aparece um par de números, o primeiro vale para uma pessoa e o segundo para dupla.

@export var number := 1

## Os nós `Chao`, `Parede` e `Mureta` guardam só enfeite: o fundo toma conta deles, para
## receberem a mesma luz do piso, das paredes e do que aparece contra o céu.
@export_group("Cenário")
@export_enum("cimento", "ceramica", "claro") var ground := "cimento"
## Piso da laje do lado, a partir de `beyond_x`, em pixels.
@export_enum("nenhum", "cimento", "ceramica", "claro") var ground_beyond := "nenhum"
@export var beyond_x := 516.0
@export_enum("junina", "copa") var flags := "junina"
@export var neon := true

@export_group("Relógio")
## Hora da noite no começo e no fim. 25.5 é uma e meia da manhã.
@export var hour_start := 17.5
@export var hour_end := 19.0
@export var seconds := 150.0

## Geladas na laje antes de a festa valer: o relógio espera a primeira volta do casco.
## Zero: a fase já começa com o tempo correndo.
@export var opening := Vector2i.ZERO

@export_group("Convidados")
@export var guests_start := Vector2i(2, 3)
@export var guests_max := Vector2i(4, 6)
## Segundos que um convidado espera antes de ir embora.
@export var patience := 28.0
## Menor e maior descanso entre um pedido e outro.
@export var rest := Vector2(4.0, 8.0)
## Parte dos pedidos que é de carne.
@export_range(0.0, 1.0, 0.05) var meat := 0.0

@export_group("Cascos e estrelas")
@export var cascos := Vector2i(9, 12)
@export var two_stars := Vector2i(200, 300)
@export var three_stars := Vector2i(320, 480)

@export_group("Confusão")
## Uma linha por acontecimento: segundo e nome. Nomes: tio, tia, cunhado,
## caramelo, primo, crianca, trenzinho, chuva, gol, vizinha.
@export_multiline var agenda := ""


## No "Só mais uma", cada rodada parece outra laje. Troca só enfeite: os móveis ficam onde estão.
func redecorate(turn: int, trouble: String) -> void:
	var cup := trouble == "classico"
	ground = ["cimento", "ceramica", "claro"][turn % 3]
	flags = "copa" if cup else "junina"
	($Chao/Tapete as Rug).tile = "caquinho" if turn % 2 == 0 else "ladrilho"
	var words: String = "hexa" if cup else ["uma", "laje", "fiado", "som"][turn % 4]
	($Parede/Frase as Sprite2D).texture = load("res://art/enfeites/frase_%s.png" % words)
	($Planta/Sprite as Sprite2D).texture = load("res://art/coisas/%s.png" % ["espada", "costela_de_adao", "arbusto"][turn % 3])
	if trouble == "festa_crianca":
		($Mureta/Baloes as Balloons).count = 7


func door() -> Vector2:
	return $Porta.global_position


func start(player: int) -> Vector2:
	return get_node("Inicio%d" % (player + 1)).global_position


## No esquenta a turma ocupa os lugares na ordem da cena, para o primeiro casco cair no
## caminho entre o isopor e a cesta.
func opening_spot(turn: int) -> Spot:
	return $Lugares.get_child(turn)


func spots() -> Array[Spot]:
	var found: Array[Spot] = []
	for node in get_tree().get_nodes_in_group("lugar"):
		if is_ancestor_of(node):
			found.append(node)
	return found


## Buracos entre uma laje e outra: o que cair ali não volta.
func gaps() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for node in get_tree().get_nodes_in_group("vao"):
		if is_ancestor_of(node):
			for child in node.get_children():
				if child is CollisionShape2D:
					var size: Vector2 = child.shape.size
					found.append(Rect2(child.global_position - size / 2.0, size))
	return found


func solids() -> Array[Node]:
	return get_tree().get_nodes_in_group("solido").filter(func(node: Node) -> bool: return is_ancestor_of(node))
