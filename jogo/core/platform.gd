extends Node
## Conquistas e placar mundial.
##
## Sem a Steam, tudo fica guardado no computador. Com o plug-in GodotSteam
## instalado e um App ID, as mesmas chamadas passam a valer na Steam. Nenhum
## outro arquivo do jogo precisa saber a diferença.

signal unlocked(id: String)

## Preencher quando a Steam liberar o número do jogo.
const APP_ID := 0

const ACHIEVEMENTS: Array[String] = [
	"primeira_gelada", "salvou", "carinho", "tia", "gol", "vizinha",
	"casco_zero", "tres_estrelas", "amanheceu", "so_mais_uma_5", "so_mais_uma_10", "dupla",
]

var steam: Object = null
var _boards: Dictionary = {}
var _pending: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if APP_ID == 0 or not Engine.has_singleton("Steam"):
		return
	steam = Engine.get_singleton("Steam")
	var answer: Dictionary = steam.steamInitEx(APP_ID, true)
	if int(answer.get("status", 1)) != 0:
		push_warning("Steam indisponível: %s" % answer.get("verbal", ""))
		steam = null
		return
	steam.leaderboard_find_result.connect(_on_board_found)
	# Conquistas ganhas antes de a Steam responder também contam.
	for id: String in Save.data.achievements:
		steam.setAchievement(id)
	steam.storeStats()


func online() -> bool:
	return steam != null


func achieve(id: String) -> void:
	assert(id in ACHIEVEMENTS, "Conquista desconhecida: " + id)
	if id in Save.data.achievements:
		return
	Save.data.achievements.append(id)
	Save.write()
	unlocked.emit(id)
	if steam != null:
		steam.setAchievement(id)
		steam.storeStats()


## Envia o resultado do infinito. Guarda no computador de qualquer jeito.
## Partida no modo tranquilo (`relaxed`) não disputa o placar mundial.
func submit_endless(players: int, round_reached: int, score: int, relaxed: bool = false) -> bool:
	var mine: Dictionary = Save.data.endless[str(players)]
	var beaten := score > int(mine.score)
	if beaten:
		mine.score = score
	mine.round = maxi(int(mine.round), round_reached)
	Save.write()
	if steam != null and not relaxed:
		var board := "so_mais_uma_solo" if players == 1 else "so_mais_uma_dupla"
		if _boards.has(board):
			steam.uploadLeaderboardScore(score, true, PackedInt32Array([round_reached]), _boards[board])
		else:
			_pending.append({"board": board, "score": score, "round": round_reached})
			steam.findOrCreateLeaderboard(board, steam.LEADERBOARD_SORT_METHOD_DESCENDING, steam.LEADERBOARD_DISPLAY_TYPE_NUMERIC)
	return beaten


func _on_board_found(handle: int, found: int) -> void:
	if found == 0 or _pending.is_empty():
		return
	var entry: Dictionary = _pending.pop_front()
	_boards[entry.board] = handle
	steam.uploadLeaderboardScore(entry.score, true, PackedInt32Array([entry.round]), handle)
