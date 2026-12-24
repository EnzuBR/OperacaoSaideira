extends Node
## Progresso, recordes e opções, gravados em `user://saideira.json`.

signal changed

const PATH := "user://saideira.json"
const VERSION := 1
## Estrelas somadas que abrem cada festa. Terminar uma festa já vale uma.
const GATES: Array[int] = [0, 1, 3, 5, 7, 9]

const DEFAULTS := {
	"version": VERSION,
	"settings": {
		"music": 0.8, "effects": 0.9, "shake": 1.0, "rumble": true,
		"fullscreen": false, "sharp": true, "calm": false, "lang": "", "keys": {},
	},
	# Uma lista por quantidade de jogadores: recorde de solo não disputa com o de dupla.
	"stars": {"1": [], "2": []},
	"best": {"1": [], "2": []},
	"endless": {"1": {"round": 0, "score": 0}, "2": {"round": 0, "score": 0}},
	"stats": {},
	"seen": {},
	"achievements": [],
}

## Desligado nos testes, para não mexer no progresso de quem joga.
var persistent := true
var data: Dictionary = {}

var _fitted := Vector2i.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_file()
	apply_settings()


func _process(_delta: float) -> void:
	# A tela do jogo tem tamanho fixo, então a janela não avisa quando muda.
	if get_window().size != _fitted:
		_fit_pixels()


func load_file() -> void:
	data = DEFAULTS.duplicate(true)
	if not FileAccess.file_exists(PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		_merge(data, parsed)
	else:
		# Arquivo corrompido: guarda uma cópia em vez de apagar o progresso de vez.
		DirAccess.copy_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(PATH + ".quebrado"))


func write() -> void:
	changed.emit()
	if not persistent:
		return
	# Grava ao lado e troca no fim, para uma queda no meio não perder tudo.
	var file := FileAccess.open(PATH + ".novo", FileAccess.WRITE)
	if file == null:
		push_warning("Não foi possível salvar: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	var dir := DirAccess.open("user://")
	if dir.file_exists(PATH.get_file()):
		dir.remove(PATH.get_file())
	dir.rename(PATH.get_file() + ".novo", PATH.get_file())


func setting(key: String) -> Variant:
	return data.settings.get(key, DEFAULTS.settings.get(key))


func set_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	apply_settings()
	write()


func apply_settings() -> void:
	var lang: String = setting("lang")
	if lang.is_empty():
		lang = "pt_BR" if OS.get_locale_language() == "pt" else "en"
	TranslationServer.set_locale(lang)
	_volume("Music", setting("music"))
	_volume("Effects", setting("effects"))
	if DisplayServer.get_name() == "headless":
		return
	_fit_pixels()
	if OS.has_feature("web"):
		return
	var window := get_window()
	window.min_size = Vector2i(640, 360)
	var wanted := Window.MODE_FULLSCREEN if setting("fullscreen") else Window.MODE_WINDOWED
	if window.mode != wanted and not (wanted == Window.MODE_WINDOWED and window.mode == Window.MODE_MAXIMIZED):
		window.mode = wanted


## Pixel exato só cresce de inteiro em inteiro e deixa borda. Quando a borda
## comeria mais de um quarto da janela, o jogo estica até preencher.
func _fit_pixels() -> void:
	var window := get_window()
	_fitted = window.size
	var times := minf(window.size.x / 640.0, window.size.y / 360.0)
	var exact: bool = setting("sharp") and times >= 1.0 and floorf(times) / times >= 0.75
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if exact else Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func stars(level: int, players: int) -> int:
	var list: Array = data.stars[str(players)]
	return int(list[level]) if level < list.size() else 0


## Maior resultado entre solo e dupla: é o que libera a próxima fase.
func best_stars(level: int) -> int:
	return maxi(stars(level, 1), stars(level, 2))


func best(level: int, players: int) -> int:
	var list: Array = data.best[str(players)]
	return int(list[level]) if level < list.size() else 0


func record(level: int, players: int, count: int, score: int) -> bool:
	var key := str(players)
	for list: Array in [data.stars[key], data.best[key]]:
		while list.size() <= level:
			list.append(0)
	var beaten := score > int(data.best[key][level])
	data.stars[key][level] = maxi(int(data.stars[key][level]), count)
	data.best[key][level] = maxi(int(data.best[key][level]), score)
	write()
	return beaten


func total_stars() -> int:
	var total := 0
	for level in GATES.size():
		total += best_stars(level)
	return total


## Quantas estrelas faltam para abrir uma festa.
func missing_stars(level: int) -> int:
	return maxi(0, GATES[level] - total_stars())


func unlocked(level: int) -> bool:
	return level == 0 or (best_stars(level - 1) > 0 and missing_stars(level) == 0)


func endless_unlocked() -> bool:
	return best_stars(2) > 0


func add_stat(key: String, amount: float = 1.0) -> float:
	data.stats[key] = float(data.stats.get(key, 0.0)) + amount
	return data.stats[key]


func stat(key: String) -> float:
	return float(data.stats.get(key, 0.0))


func seen(key: String) -> bool:
	return data.seen.get(key, false)


func mark_seen(key: String) -> void:
	if not seen(key):
		data.seen[key] = true
		write()


func _volume(bus: String, amount: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(amount, 0.0001)))
	AudioServer.set_bus_mute(index, amount <= 0.001)


func _merge(base: Dictionary, over: Dictionary) -> void:
	for key: String in over:
		if base.get(key) is Dictionary and over[key] is Dictionary:
			_merge(base[key], over[key])
		else:
			base[key] = over[key]
