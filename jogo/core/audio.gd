extends Node
## Música em camadas, efeitos e o pulso que faz a festa dançar junta.
##
## O pagode é um conjunto de faixas gravadas no mesmo andamento e tocadas em
## sincronia. `layers` diz quantas entram: a festa esquenta, a roda enche.

const BPM := 104.0
const MUSIC := "res://audio/music/"
const EFFECTS := "res://audio/sfx/"
## Ordem de entrada. A última só aparece na saideira.
const STEMS: Array[String] = ["base", "cavaco", "baixo", "melodia", "batucada"]
const SILENT := -60.0
const POOL := 18

var layers := 0.0
var track := ""

var _players: Dictionary = {}
var _stems: AudioStreamSynchronized
var _gain: Array[float] = []
var _clock := 0.0
var _speed := 1.0
var _pool: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _last_played: Dictionary = {}
var _loops: Dictionary = {}
var _low_pass_amount := 0.0
var _low_pass_target := 0.0
var _duck := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		add_child(player)
		_pool.append(player)


func _process(delta: float) -> void:
	_clock += delta * _speed
	_low_pass_amount = move_toward(_low_pass_amount, _low_pass_target, delta * 3.0)
	_apply_low_pass()
	_duck = move_toward(_duck, 0.0, delta * 9.0)
	for id: String in _players:
		var player: AudioStreamPlayer = _players[id]
		var wanted := (0.0 if id == track else SILENT) - _duck
		if player.playing:
			player.volume_db = move_toward(player.volume_db, wanted, delta * (90.0 if id == track else 70.0))
			if id != track and player.volume_db <= SILENT + 1.0:
				player.stop()
	if _stems != null:
		for i in _stems.stream_count:
			var target := clampf(layers - float(i), 0.0, 1.0)
			_gain[i] = move_toward(_gain[i], target, delta * 1.4)
			_stems.set_sync_stream_volume(i, linear_to_db(maxf(_gain[i], 0.001)))
	for id: String in _loops:
		var entry: Dictionary = _loops[id]
		entry.player.volume_db = move_toward(entry.player.volume_db, entry.volume if entry.on else SILENT, delta * 80.0)
		if not entry.on and entry.player.volume_db <= SILENT + 1.0 and entry.player.playing:
			entry.player.stop()


# --- música ---------------------------------------------------------------

## Troca a música com passagem suave. `amount` é quantas camadas do pagode tocam.
func music(id: String, amount: float = -1.0) -> void:
	if amount >= 0.0:
		layers = amount
	if id == track:
		return
	track = id
	if id.is_empty():
		return
	if not _players.has(id):
		var stream := _load_music(id)
		if stream == null:
			return
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		player.stream = stream
		player.volume_db = SILENT
		add_child(player)
		_players[id] = player
	var current: AudioStreamPlayer = _players[id]
	if not current.playing:
		current.volume_db = -24.0
		current.play()
		if id == "pagode":
			_clock = 0.0


## Acelera a roda inteira. Usado na saideira.
func speed(value: float) -> void:
	_speed = value
	for id: String in _players:
		_players[id].pitch_scale = value


## Som abafado: vizinha reclamou, ou o jogo está pausado.
func muffle(on: bool) -> void:
	_low_pass_target = 1.0 if on else 0.0


## Abre espaço para um efeito importante.
func duck(decibels: float = 10.0) -> void:
	_duck = maxf(_duck, decibels)


## Tempo musical contínuo: a parte inteira é a batida, a fração é o quanto dela passou.
func beat() -> float:
	return _clock * BPM / 60.0


## 1 em cima da batida, caindo até 0. Bom para luz e balanço.
func pulse(sharpness: float = 3.0) -> float:
	return pow(1.0 - fposmod(beat(), 1.0), sharpness)


# --- efeitos --------------------------------------------------------------

func play(id: String, volume: float = 0.0, pitch: float = 1.0, spread: float = 0.05) -> void:
	var stream := _effect(id)
	if stream == null:
		return
	# O mesmo som várias vezes no mesmo instante só faz volume, não faz informação.
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(id, -1000)) < 35:
		return
	_last_played[id] = now
	for player in _pool:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume
			player.pitch_scale = pitch * randf_range(1.0 - spread, 1.0 + spread)
			player.play()
			return


## Uma fala enrolada do personagem, sorteada entre as gravações dele.
func voice(who: String, volume: float = -3.0) -> void:
	var options: Array[String] = []
	for i in range(1, 6):
		if ResourceLoader.exists(EFFECTS + "voz_%s_%d.wav" % [who, i]):
			options.append("voz_%s_%d" % [who, i])
	if not options.is_empty():
		play(options.pick_random(), volume, 1.0, 0.03)


## Som contínuo ligado ou desligado com passagem suave.
func loop(id: String, on: bool, volume: float = -6.0) -> void:
	if not _loops.has(id):
		if not on:
			return
		var stream := _effect(id)
		if stream == null:
			return
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		player.stream = stream
		player.volume_db = SILENT
		add_child(player)
		_loops[id] = {"player": player, "on": false, "volume": volume}
	var entry: Dictionary = _loops[id]
	entry.volume = volume
	entry.on = on
	if on and not entry.player.playing:
		entry.player.volume_db = -30.0
		entry.player.play()


func stop_loops() -> void:
	for id: String in _loops:
		_loops[id].on = false


## Silêncio na hora, para fechar o jogo.
func hush() -> void:
	for player: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", false, false):
		player.stop()


# --- interno --------------------------------------------------------------

func _load_music(id: String) -> AudioStream:
	if id == "pagode":
		var found: Array[AudioStream] = []
		for stem in STEMS:
			var path := MUSIC + "pagode_%s.ogg" % stem
			if ResourceLoader.exists(path):
				found.append(load(path))
		if found.is_empty():
			return null
		_stems = AudioStreamSynchronized.new()
		_stems.stream_count = found.size()
		_gain.resize(found.size())
		for i in found.size():
			_gain[i] = clampf(layers - float(i), 0.0, 1.0)
			_stems.set_sync_stream(i, found[i])
			_stems.set_sync_stream_volume(i, linear_to_db(maxf(_gain[i], 0.001)))
		return _stems
	var file := MUSIC + id + ".ogg"
	return load(file) if ResourceLoader.exists(file) else null


func _effect(id: String) -> AudioStream:
	if not _cache.has(id):
		var path := EFFECTS + id + ".wav"
		_cache[id] = load(path) if ResourceLoader.exists(path) else null
	return _cache[id]


func _apply_low_pass() -> void:
	var bus := AudioServer.get_bus_index(&"Music")
	if bus < 0 or AudioServer.get_bus_effect_count(bus) == 0:
		return
	var active := _low_pass_amount > 0.01
	if AudioServer.is_bus_effect_enabled(bus, 0) != active:
		AudioServer.set_bus_effect_enabled(bus, 0, active)
	if active:
		var filter := AudioServer.get_bus_effect(bus, 0) as AudioEffectLowPassFilter
		filter.cutoff_hz = lerpf(9000.0, 520.0, _low_pass_amount)
