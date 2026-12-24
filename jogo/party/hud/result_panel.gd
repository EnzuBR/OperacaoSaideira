class_name ResultPanel
extends Control
## Fim da festa: estrelas, pontos e a fofoca da noite.

var party: Party

var _age := 0.0
var _stars := 0
var _beaten := false
var _lines: Array[String] = []
var _rung := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_count_up()
	_lines = _gossip()
	var menu := Menu.new()
	menu.position = Vector2(236, 246)
	add_child(menu)
	if Game.run != null:
		_endless_buttons(menu)
	else:
		_campaign_buttons(menu)
	menu.ready_up()
	menu.modulate.a = 0.0
	create_tween().tween_property(menu, "modulate:a", 1.0, 0.25).set_delay(0.9)


func _count_up() -> void:
	var players := party.players.size()
	if Game.run != null:
		if not party.won:
			_beaten = Platform.submit_endless(players, Game.run.round_number, Game.run.score + party.score, Game.run.relaxed)
		if Game.run.round_number >= 5:
			Platform.achieve("so_mais_uma_5")
		if Game.run.round_number >= 10:
			Platform.achieve("so_mais_uma_10")
		return
	if not party.won:
		return
	var goals := Hud.star_scores(party)
	_stars = 1 + int(party.score >= goals.x) + int(party.score >= goals.y)
	_beaten = Save.record(Game.level, players, _stars, party.score)
	Platform.achieve("primeira_gelada")
	if _stars == 3:
		Platform.achieve("tres_estrelas")
	if party.stats.broken + party.stats.stolen == 0:
		Platform.achieve("casco_zero")
	if players == 2:
		Platform.achieve("dupla")
	if Game.level == Game.LEVELS.size() - 1:
		Platform.achieve("amanheceu")


## Três fatos, os mais fora do comum primeiro.
func _gossip() -> Array[String]:
	var s := party.stats
	var facts: Array = [
		[float(s.aunt) / 6.0, tr("FACT_AUNT") % int(ceilf(s.aunt)), s.aunt > 2.0],
		[s.saves * 1.4, tr("FACT_SAVES") % s.saves, s.saves > 0],
		[s.broken * 1.1, tr("FACT_BROKEN") % s.broken, s.broken > 0],
		[s.stolen * 1.2, tr("FACT_STOLEN") % s.stolen, s.stolen > 0],
		[s.uncle * 1.2, tr("FACT_UNCLE") % s.uncle, s.uncle > 0],
		[s.dog * 1.6, tr("FACT_DOG") % s.dog, s.dog > 0],
		[s.pets * 1.0, tr("FACT_PETS") % s.pets, s.pets > 0],
		[s.slips * 1.3, tr("FACT_SLIPS") % s.slips, s.slips > 0],
		[s.burnt * 0.9, tr("FACT_BURNT") % s.burnt, s.burnt > 0],
		[s.goals * 1.5, tr("FACT_GOALS") % s.goals, s.goals > 0],
		[s.rescued * 2.0, tr("FACT_RESCUED") % s.rescued, s.rescued > 0],
		[0.4, tr("FACT_SERVED") % s.served, true],
		[0.3 + s.best_combo * 0.1, tr("FACT_COMBO") % s.best_combo, s.best_combo > 1],
	]
	facts = facts.filter(func(fact: Array) -> bool: return fact[2])
	facts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var picked: Array[String] = []
	for fact: Array in facts.slice(0, 3):
		picked.append(fact[1])
	return picked


func _campaign_buttons(menu: Menu) -> void:
	if party.won:
		if Game.level == Game.LEVELS.size() - 1:
			menu.add("SEE_DAWN", func() -> void: Game.go("ending"))
		elif Save.unlocked(Game.level + 1):
			menu.add("NEXT_PHASE", func() -> void: Game.start_level(Game.level + 1))
	menu.add("RETRY", func() -> void: Game.retry())
	menu.add("PHASES", func() -> void: Game.go("phases"))


func _endless_buttons(menu: Menu) -> void:
	if party.won:
		var points := party.score
		var left := party.cascos
		menu.add("CHOOSE_HELP", func() -> void:
			Game.run.finish_round(points, left)
			Game.go("perks"))
	else:
		menu.add("RETRY", func() -> void: Game.start_endless())
	menu.add("LEAVE_PARTY", func() -> void: Game.go("title"))


func _process(delta: float) -> void:
	_age += delta
	var due := int(clampf((_age - 0.35) / 0.32, 0.0, _stars))
	if due > _rung:
		_rung = due
		Audio.play("estrela", 0.0, 0.9 + 0.15 * _rung)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(Ui.INK, 0.7 * minf(1.0, _age * 4.0)))
	var drop := roundf((1.0 - minf(1.0, _age * 5.0)) * 30.0)
	var box := Rect2(150, 38 + drop, 340, 202)
	Ui.panel(self, box, Ui.NAVY, Ui.GOLD if party.won else Ui.CORAL)
	var title := tr("RESULT_WON") if party.won else tr("RESULT_LOST")
	if Game.run != null:
		title = tr("ROUND_DONE") % Game.run.round_number if party.won else tr("ENDLESS_OVER") % Game.run.round_number
	Ui.big(self, Vector2(320, box.position.y + 24), title, Ui.GOLD if party.won else Ui.CORAL, HORIZONTAL_ALIGNMENT_CENTER, false)
	var y := box.position.y + 34.0
	if Game.run == null and party.won:
		for i in 3:
			var enter := clampf((_age - 0.35 - i * 0.32) * 5.0, 0.0, 1.0)
			var size := 15.0 * (1.0 + 0.5 * sin(enter * PI)) if i < _rung else 13.0
			Ui.star(self, Vector2(320 + (i - 1) * 46, y + 24 - (4 if i == 1 else 0)), size, i < _rung)
	else:
		var text := tr("CASCOS_LEFT") % party.cascos
		if not party.won:
			text = tr("LOST_WHY") if party.cascos <= 0 else tr("LOST_QUOTA") % (party.quota - party.score)
		Ui.small(self, Vector2(320, y + 28), text, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)
	y += 66.0
	var total := party.score + (Game.run.score if Game.run != null else 0)
	Ui.big(self, Vector2(320, y), tr("POINTS") % total, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)
	y += 14.0
	var note := ""
	if _beaten:
		note = tr("NEW_RECORD")
	elif Game.run == null and party.won and _stars < 3:
		var goals := Hud.star_scores(party)
		note = tr("NEXT_STAR") % ((goals.x if _stars < 2 else goals.y) - party.score)
	Ui.small(self, Vector2(320, y), note, Ui.MINT, HORIZONTAL_ALIGNMENT_CENTER, false)
	draw_rect(Rect2(170, y + 9, 300, 1), Ui.LINE)
	if Game.run == null and party.won and Game.level + 1 < Game.LEVELS.size() and not Save.unlocked(Game.level + 1):
		Ui.small(self, Vector2(320, box.end.y - 10), tr("NEXT_GATE") % Save.missing_stars(Game.level + 1), Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)
	y += 25.0
	for i in _lines.size():
		if _age > 0.7 + i * 0.25:
			Ui.small(self, Vector2(320, y + i * 14), _lines[i], Ui.MUTED, HORIZONTAL_ALIGNMENT_CENTER, false)
