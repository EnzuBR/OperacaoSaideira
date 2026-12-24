extends Node
## Joga uma fase com robôs, confere as regras a cada quadro e resume em uma linha.
##
## Uso: godot --headless --fixed-fps 60 --path jogo res://tests/play.tscn -- level=0 players=1 skill=0.6 seed=7
## Outras opções: endless=1, perks=a+b, trouble=x, fotos=3+20+60 pasta=C:/x (precisa de janela), idle=1, limite=30
## rajada=17+52 guarda 24 quadros seguidos a partir desses segundos, e suave=0 desliga a interpolação.
## bagunca=20 faz o robô apertar qualquer coisa nesses primeiros segundos.
## peso=1 diz a cada segundo quanto custa um quadro (precisa de janela, --disable-vsync e --max-fps 0).
## Com endless=1 e rodadas=12, joga o infinito inteiro, escolhendo ajudas ao acaso.

var _args := {"level": "0", "players": "1", "skill": "0.6", "seed": "7", "endless": "0", "perks": "", "trouble": "", "fotos": "", "pasta": "", "idle": "0", "limite": "0", "calm": "0", "lang": "pt_BR", "round": "1", "rodadas": "1", "meta": "1", "log": "0", "suave": "", "rajada": "", "peso": "0", "bagunca": "0"}
var _party: Party
var _bots: Array[Bot] = []
var _photos: Array[float] = []
var _bursts: Array[float] = []
var _bad := 0
var _first_bad := ""
var _lowest := 999
var _held := 0.0
var _curve := PackedStringArray()
## Em que segundo do relógio cada convidado desistiu.
var _quits := PackedInt32Array()
var _said := ""
var _weight_left := 3.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split("=")
		if parts.size() == 2:
			_args[parts[0]] = parts[1]
	Save.persistent = false
	Save.data = Save.DEFAULTS.duplicate(true)
	Save.data.settings.calm = _args.calm == "1"
	Save.data.settings.lang = _args.lang
	TranslationServer.set_locale(_args.lang)
	Game.freezes = false
	if _args.suave != "":
		get_tree().physics_interpolation = _args.suave == "1"
	Party.fixed_seed = int(_args.seed)
	seed(int(_args.seed))
	Game.players = int(_args.players)
	Game.level = int(_args.level)
	Controls.assign(Game.players)
	if _args.endless == "1":
		Game.run = EndlessRun.new()
		Game.run.begin(int(_args.seed))
		Game.run.round_number = int(_args.round)
		Game.run.trouble = _args.trouble
		for id in (_args.perks as String).split("+", false):
			Game.run.perks.append(id)
	for t in (_args.fotos as String).split("+", false):
		_photos.append(t.to_float())
	for t in (_args.rajada as String).split("+", false):
		_bursts.append(t.to_float())
	_open()
	for i in Game.players:
		var bot := Bot.make(i, float(_args.skill))
		bot.mess = float(_args.bagunca)
		_bots.append(bot)
		if _args.idle == "0":
			Controls.bots[i] = bot
	if _bots.size() == 2:
		_bots[0].partner = _bots[1]
		_bots[1].partner = _bots[0]
	if not _photos.is_empty() and _photos[0] < 0.0:
		_photos.pop_front()
		await get_tree().create_timer(0.6).timeout
		await _photo("abertura")
	if is_instance_valid(_party.hud._panel):
		_party.hud._panel.queue_free()
	_party.begin()


func _open() -> void:
	_party = (load("res://party/party.tscn") as PackedScene).instantiate()
	add_child(_party)
	if _args.meta == "0":
		_party.quota = 0


## Fecha a rodada, escolhe uma ajuda ao acaso e abre a próxima.
func _next_round() -> void:
	set_physics_process(false)
	print("rodada %d: %d pontos, %d cascos, %d servidos, %d desistiram, encrenca %s" % [Game.run.round_number, _party.score, _party.cascos, _party.stats.served, _party.stats.quit, Game.run.trouble])
	Game.run.finish_round(_party.score, _party.cascos)
	var pick: String = Game.run.choices[Game.run.rng.randi_range(0, Game.run.choices.size() - 1)]
	Game.run.choose(pick)
	print("ajuda: %s, agora com %s" % [pick, Game.run.perks])
	print("memória: %d objetos, %d nós, %d soltos, %.1f MB" % [
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	_party.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	for bot in _bots:
		bot.job = {}
	_open()
	if is_instance_valid(_party.hud._panel):
		_party.hud._panel.queue_free()
	_party.begin()
	set_physics_process(true)


func _process(delta: float) -> void:
	if _args.peso != "1":
		return
	_weight_left -= delta
	if _weight_left > 0.0:
		return
	_weight_left = 1.0
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	print("PESO %d quadros/s, contas %.2f ms, física %.2f ms, desenho %.2f ms na CPU e %.2f ms na GPU, %d chamadas, %d peças" % [
		Performance.get_monitor(Performance.TIME_FPS), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.viewport_get_measured_render_time_gpu(view),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])


func _physics_process(delta: float) -> void:
	if _party == null or _party.state == Party.State.INTRO:
		return
	if _args.idle == "0":
		for bot in _bots:
			bot.tick(_party, delta)
			if _args.log == "1":
				_log(bot)
	if _party.state == Party.State.PLAYING:
		_check()
		if int(_party.clock / 30.0) >= _curve.size():
			_curve.append("%d/%d" % [_party.score, _party.cascos])
	if not _photos.is_empty() and _party.age >= _photos[0]:
		_photo("%03d" % int(_photos.pop_front()))
	if not _bursts.is_empty() and _party.age >= _bursts[0]:
		_burst("%05.1f" % _bursts.pop_front())
	if _party.state == Party.State.OVER and _party.won and Game.run != null and Game.run.round_number < int(_args.rodadas):
		_next_round()
		return
	var limit := float(_args.limite)
	if _party.state == Party.State.OVER or (limit > 0.0 and _party.age >= limit):
		set_physics_process(false)
		if _args.pasta != "":
			await get_tree().create_timer(4.6).timeout
			await _photo("fim")
		_report()


func _log(bot: Bot) -> void:
	var player := _party.players[bot.index]
	var hands := ""
	for item in player.stack:
		hands += "BERMQ"[item.kind] + ("%d" % int(item.chill * 9.0) if item.kind == Item.Kind.BEER else "")
	var line := "%s [%s] %s" % [bot.job.get("verb", "-"), hands, Player.Mode.keys()[player.mode]]
	if line != _said:
		_said = line
		print("%6.2f %s em %s" % [_party.age, line, player.position.round()])


func _check() -> void:
	var total := _party.count_bottles()
	_lowest = mini(_lowest, _party.cascos)
	if _party.stats.quit > _quits.size():
		_quits.append(int(_party.clock))
	if total != _party.cascos:
		_bad += 1
		if _first_bad.is_empty():
			_first_bad = "%.2fs contei %d, esperado %d" % [_party.clock, total, _party.cascos]
	for player in _party.players:
		if not Party.FLOOR.grow(1.0).has_point(player.position):
			_bad += 1
			_first_bad = "%.2fs jogador fora do piso %s" % [_party.clock, player.position]


func _photo(id: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [_args.pasta, id])


func _burst(id: String) -> void:
	for i in 24:
		await _photo("%s_%02d" % [id, i])


func _report() -> void:
	var s := _party.stats
	print("RESULTADO ", JSON.stringify({
		"fase": _party.level.number, "jogadores": _party.players.size(), "seed": int(_args.seed), "skill": float(_args.skill), "venceu": _party.won,
		"tempo": snappedf(_party.clock, 0.1), "esquenta": snappedf(_party.age - _party.clock, 0.1), "pontos": _party.score, "cascos": _party.cascos, "servidos": s.served, "desistiram": s.quit,
		"quebrados": s.broken, "levados": s.stolen, "salvos": s.saves, "tio": s.uncle, "tia": snappedf(s.aunt, 0.1), "cachorro": s.dog, "queimados": s.burnt,
		"rodada": Game.run.round_number if Game.run != null else 0, "total": Game.run.score + _party.score if Game.run != null else 0,
		"tombos": s.slips, "gols": s.goals, "vizinha": s.neighbor, "combo": s.best_combo, "furos": _bad, "furo": _first_bad, "curva": " ".join(_curve), "quando": Array(_quits),
	}))
	Controls.bots = [null, null]
	get_tree().quit(0 if _bad == 0 else 1)
