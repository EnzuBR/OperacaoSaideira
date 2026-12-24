class_name Touch
extends RefCounted
## Um ponto da laje onde a mão do anfitrião alcança alguma coisa.
##
## Cada objeto cria o seu e registra na festa. O jogador só procura o melhor
## ponto por perto e pergunta: "dá para fazer algo aqui com o que eu carrego?"

var node: Node2D
var offset := Vector2.ZERO
var radius := 26.0
## Desempate quando há mais de um ao alcance. Cada ponto vale uns pixels de distância.
var priority := 0.0
## Recebe o jogador e devolve o verbo possível agora, ou vazio se nenhum.
var check: Callable
## Recebe o jogador e faz a ação.
var use: Callable
## Zero acontece na hora. Acima disso, é preciso segurar o botão por esse tempo.
var seconds := 0.0
var progress := 0.0
## Desenho que ganha contorno quando está ao alcance.
var glow: CanvasItem
## Serve para o que está na mão de quem joga, e quem joga ainda está aprendendo: quica no ritmo.
var calling := false

var _worked := false
var _eager := 0.0


static func make(owner: Node2D, reach: float, on_check: Callable, on_use: Callable, hold: float = 0.0) -> Touch:
	var touch := Touch.new()
	touch.node = owner
	touch.radius = reach
	touch.check = on_check
	touch.use = on_use
	touch.seconds = hold
	return touch


## O verbo possível agora. Vazio se não há o que fazer ou se o dono já saiu de cena.
func verb(player: Player) -> String:
	return check.call(player) if is_instance_valid(node) and check.is_valid() else ""


func place() -> Vector2:
	return node.global_position + offset


## Um jogador segurando o botão. Dois juntos terminam na metade do tempo.
func work(player: Player, delta: float) -> bool:
	_worked = true
	progress += delta / seconds
	if progress < 1.0:
		return false
	progress = 0.0
	use.call(player)
	return true


## Altura do pulo de quem está chamando, de 0 a 1. Cai no chão junto com a batida.
func hop() -> float:
	return absf(sin(Audio.beat() * PI)) * _eager


## Largar no meio não zera na hora, mas o trabalho vai se desfazendo.
func tick(delta: float) -> void:
	if not _worked and progress > 0.0:
		progress = maxf(0.0, progress - delta * 0.6)
	_eager = move_toward(_eager, 1.0 if calling else 0.0, delta * 5.0)
	_worked = false
