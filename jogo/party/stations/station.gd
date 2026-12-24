class_name Station
extends StaticBody2D
## Móvel que serve para alguma coisa. A origem do nó é o meio da base, no chão.

var party: Party
var sprite: Sprite2D
## Camada por cima do sprite, para o que muda o tempo todo. Desenha em pixels.
var top := Node2D.new()
var meddler: Brother


func _ready() -> void:
	party = Party.now
	sprite = get_node_or_null("Sprite")
	top.scale = Vector2.ONE * Ui.PX
	add_child(top)
	top.draw.connect(_draw_top)
	setup()


func _process(_delta: float) -> void:
	top.queue_redraw()


func setup() -> void:
	pass


func _draw_top() -> void:
	pass


## Cria e registra o ponto de contato desta estação.
func reach(radius: float, check: Callable, use: Callable, seconds: float = 0.0, offset: Vector2 = Vector2.ZERO) -> Touch:
	var touch := Touch.make(self, radius, check, use, seconds)
	touch.offset = offset
	touch.glow = sprite
	party.touches.append(touch)
	return touch


## Onde ficar em pé para mexer aqui.
func work_place() -> Vector2:
	return party.grid.nearest_free(global_position + Vector2(0, 9))


# --- cunhado -------------------------------------------------------------------

func can_meddle() -> bool:
	return false


func meddle(who: Brother) -> void:
	meddler = who


func leave_alone(who: Brother) -> void:
	if meddler == who:
		meddler = null


## Assunto do palpite, para escolher a fala.
func gossip() -> String:
	return "GRILL"
