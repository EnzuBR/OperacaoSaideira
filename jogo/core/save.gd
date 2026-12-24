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
	_open_window()
	apply_settings()


func _process(_delta: float) -> void:
	# A tela do jogo tem tamanho fixo, então a janela não avisa quando muda.
	if get_window().size != _fitted:
		_fit_pixels()


func load_file() -> void:
	data = DEFAULTS.duplicate(true)
	# Quem abre o jogo pronto espera tela cheia; quem testa pelo editor, uma janela.
	data.settings.fullscreen = OS.has_feature("template") and not OS.has_feature("web")
	# O computador pode cair no meio de uma gravação: vale a primeira que abrir inteira.
	for path: String in [PATH, PATH + ".novo", PATH + ".antes"]:
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			_merge(data, parsed)
			return


func write() -> void:
	changed.emit()
	if not persistent:
		return
	# Grava ao lado e troca no fim. A gravação anterior fica de reserva.
	var file := FileAccess.open(PATH + ".novo", FileAccess.WRITE)
	if file == null:
		push_warning("Não foi possível salvar: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	var dir := DirAccess.open("user://")
	var main := PATH.get_file()
	if dir.file_exists(main):
		dir.rename(main, main + ".antes")
	dir.rename(main + ".novo", main)


func setting(key: String) -> Variant:
	return data.settings.get(key, DEFAULTS.settings.get(key))


func set_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	apply_settings()
	write()


func apply_settings() -> void:
	var lang: String = setting("lang")
	if lang.is_empty():
		lang = _guess_lang()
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
	# O modo exclusivo ocupa a tela exata. O outro deixa uma linha de fora, e a escala
	# inteira cairia para a de baixo.
	var wanted := Window.MODE_EXCLUSIVE_FULLSCREEN if setting("fullscreen") else Window.MODE_WINDOWED
	if window.mode != wanted and not (wanted == Window.MODE_WINDOWED and window.mode == Window.MODE_MAXIMIZED):
		window.mode = wanted
	_smooth_motion()


## A festa anda a 60 passos por segundo. Num monitor mais rápido, o desenho completa o
## caminho entre um passo e o próximo. Num de 60 Hz isso só atrasaria a imagem.
func _smooth_motion() -> void:
	var fast := DisplayServer.screen_get_refresh_rate(get_window().current_screen) > 75.0
	get_tree().physics_interpolation = fast
	Engine.physics_jitter_fix = 0.0 if fast else 0.5


## Muita gente no Brasil usa o Windows em inglês: ter um teclado em português também conta.
func _guess_lang() -> String:
	if OS.get_locale_language() == "pt":
		return "pt_BR"
	if not DisplayServer.get_name() in ["headless", "web"]:
		for i in DisplayServer.keyboard_get_layout_count():
			if DisplayServer.keyboard_get_layout_language(i).begins_with("pt"):
				return "pt_BR"
	return "en"


## Fora da tela cheia, a janela abre no maior múltiplo inteiro do jogo que couber no monitor.
func _open_window() -> void:
	if not OS.has_feature("template") or OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	# Desconta a moldura e a barra de título.
	var room := DisplayServer.screen_get_usable_rect(window.current_screen).size - Vector2i(40, 80)
	var times := mini(room.x / 640, room.y / 360)
	if times < 2:
		window.mode = Window.MODE_MAXIMIZED
	elif times > 2:
		window.size = Vector2i(640, 360) * times
		window.move_to_center()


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
