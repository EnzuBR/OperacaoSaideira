extends Node
## Leva de uma tela para outra e lembra o que está sendo jogado.

signal pad_lost

const SCREENS := {
	"title": "res://screens/title.tscn",
	"phases": "res://screens/phases.tscn",
	"party": "res://party/party.tscn",
	"perks": "res://screens/perks.tscn",
	"ending": "res://screens/ending.tscn",
	"credits": "res://screens/credits.tscn",
}
const LEVELS: Array[String] = [
	"res://party/levels/fase_1.tscn",
	"res://party/levels/fase_2.tscn",
	"res://party/levels/fase_3.tscn",
	"res://party/levels/fase_4.tscn",
	"res://party/levels/fase_5.tscn",
	"res://party/levels/fase_6.tscn",
]
const ENDLESS_LEVEL := "res://party/levels/infinito.tscn"

var players := 1
var level := 0
## Rodadas do "Só mais uma". Vazio quando se joga a campanha.
var run: EndlessRun = null
## Verdadeiro durante a passagem de uma tela para outra.
var busy := false
## Desligado nos testes, para o tempo do jogo não depender do relógio de verdade.
var freezes := true

var _curtain: Curtain
var _frozen := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	_curtain = Curtain.new()
	add_child(_curtain)
	add_child(Toast.new())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		leave()


## Fecha o jogo. O som para um instante antes: sair com a música tocando deixa erro no registro.
func leave() -> void:
	Audio.hush()
	await get_tree().create_timer(0.08, true, false, true).timeout
	get_tree().quit()


## Troca de tela por trás da espuma.
func go(screen: String) -> void:
	if busy:
		return
	busy = true
	Audio.stop_loops()
	Audio.muffle(false)
	await _curtain.close()
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(SCREENS[screen])
	await get_tree().process_frame
	await get_tree().process_frame
	Controls.flush()
	busy = false
	_curtain.open()


func start_level(index: int) -> void:
	run = null
	level = index
	Controls.assign(players)
	go("party")


func start_endless() -> void:
	run = EndlessRun.new()
	run.begin()
	Controls.assign(players)
	go("party")


func retry() -> void:
	if run != null:
		start_endless()
	else:
		go("party")


func level_scene() -> String:
	return ENDLESS_LEVEL if run != null else LEVELS[level]


## Segura o jogo por um instante para uma pancada pesar.
func freeze(seconds: float) -> void:
	if not freezes or _frozen or Save.setting("shake") <= 0.0:
		return
	_frozen = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
	_frozen = false


func on_pad_lost() -> void:
	pad_lost.emit()
