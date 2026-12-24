class_name Hud
extends CanvasLayer
## Placar, avisos e painéis por cima da festa.
##
## O placar mora no céu, em cima da mureta: nunca cobre a área onde se joga.

const BALL := preload("res://art/coisas/bola.png")

var party: Party
var coach := Coach.new()

var _board := Node2D.new()
var _world := Node2D.new()
var _banners: Array[Dictionary] = []
var _score_kick := 0.0
var _casco_kick := 0.0
var _shown_score := 0.0
## Há quanto tempo cada estrela da barra acendeu. Negativo: ainda apagada.
var _star_age: Array[float] = [-1.0, -1.0]
var _panel: Control
var _pause: PausePanel


func _ready() -> void:
	layer = 5
	_world.draw.connect(_draw_world)
	add_child(_world)
	_board.draw.connect(_draw_board)
	add_child(_board)
	add_child(coach)
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(owner_party: Party) -> void:
	party = owner_party
	coach.setup(party)
	Game.pad_lost.connect(pause)


func intro() -> void:
	var card := IntroCard.new()
	card.party = party
	card.closed.connect(party.begin)
	_show(card)


func banner(text: String, color: Color, big: bool = false) -> void:
	_banners.append({"text": text, "color": color, "big": big, "age": 0.0, "life": 2.6 if big else 2.1})
	if _banners.size() > 3:
		_banners.pop_front()


func bump_score() -> void:
	_score_kick = 1.0


func bump_cascos() -> void:
	_casco_kick = 1.0


func finish(victory: bool) -> void:
	var news := "PARTY_WON" if victory else ("PARTY_LOST" if party.cascos <= 0 else "PARTY_COLD")
	banner(tr(news), Ui.GOLD if victory else Ui.CORAL, true)
	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree() or Game.busy:
		return
	var result := ResultPanel.new()
	result.party = party
	_show(result)


func pause() -> void:
	if party == null or party.state != Party.State.PLAYING or is_instance_valid(_pause) or Game.busy:
		return
	_pause = PausePanel.new()
	add_child(_pause)


func _show(panel: Control) -> void:
	if is_instance_valid(_panel):
		_panel.queue_free()
	_panel = panel
	add_child(panel)


func _notification(what: int) -> void:
	match what:
		# Trocou de janela, ou o Windows abriu um aviso por cima: a festa espera.
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if Controls.bots[0] == null:
				pause.call_deferred()
		NOTIFICATION_WM_CLOSE_REQUEST:
			if Game.run != null and party != null and party.state == Party.State.PLAYING:
				Game.run.bank(party.score)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		pause()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_score_kick = move_toward(_score_kick, 0.0, delta * 5.0)
	_casco_kick = move_toward(_casco_kick, 0.0, delta * 2.0)
	if party != null:
		_shown_score = move_toward(_shown_score, party.score, delta * maxf(60.0, absf(party.score - _shown_score) * 6.0))
		_light_stars(delta)
	if not get_tree().paused:
		for i in range(_banners.size() - 1, -1, -1):
			_banners[i].age += delta
			if _banners[i].age > _banners[i].life:
				_banners.remove_at(i)
	_board.queue_redraw()
	_world.queue_redraw()


func _light_stars(delta: float) -> void:
	if Game.run != null:
		return
	var goals := star_scores(party)
	for i in 2:
		if _star_age[i] >= 0.0:
			_star_age[i] += delta
		elif party.score >= goals[i]:
			_star_age[i] = 0.0
			Audio.play("estrela", -3.0, 1.0 + 0.12 * i)


# --- placar ------------------------------------------------------------------------

func _draw_board() -> void:
	if party == null:
		return
	_draw_clock()
	_draw_cascos()
	_draw_score()
	_draw_banners()


func _draw_clock() -> void:
	var c := _board
	var left := ceili(party.time_left())
	Ui.panel(c, Rect2(5, 4, 98, 21))
	var hurry := party.last_call and left % 2 == 0
	Ui.big(c, Vector2(12, 21), "%d:%02d" % [left / 60, left % 60], Ui.CORAL if hurry else Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT, false)
	var hour := fposmod(party.hour(), 24.0)
	Ui.small(c, Vector2(96, 18), "%dh%02d" % [int(hour), int(fposmod(hour, 1.0) * 60.0)], Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, false)
	var t := party.time_left() / party.level_seconds()
	c.draw_rect(Rect2(6, 23, roundf(96.0 * t), 1), Ui.GOLD if not party.last_call else Ui.CORAL)


## Uma garrafinha por casco, com a cor do que está acontecendo com ela.
func _draw_cascos() -> void:
	var c := _board
	var cold := 0
	var warm := 0
	var used := 0
	for cooler in party.coolers:
		for item in cooler.slots:
			cold += int(item.is_cold())
			warm += int(not item.is_cold())
	for player in party.players:
		for item in player.stack:
			cold += int(item.is_cold())
			warm += int(item.kind == Item.Kind.BEER and not item.is_cold())
	for basket in party.baskets:
		warm += basket.count(Item.Kind.BEER)
	for guest in party.guests:
		used += int(guest.holding != null and guest.holding.kind == Item.Kind.BEER)
	var total := maxi(0, party.cascos)
	var gap := 8 if total <= 14 else 7
	var width := maxi(total, 4) * gap + 11
	var left := 320 - width / 2
	var shake := roundf(sin(_casco_kick * 40.0) * 2.0 * _casco_kick)
	var danger := total <= 3 and fposmod(party.clock, 0.6) < 0.3
	Ui.panel(c, Rect2(left + shake, 4, width, 21), Ui.NAVY.lerp(Ui.CORAL, 0.6 * _casco_kick), Ui.CORAL if danger else Ui.LINE)
	for i in total:
		var tone := Color("5d6b84")
		if i < cold:
			tone = Ui.ICE
		elif i < cold + warm:
			tone = Color("c8733a")
		elif i < cold + warm + used:
			tone = Ui.GOLD
		var x := left + 6 + i * gap + shake
		c.draw_rect(Rect2(x + 1, 7, 3, 5), tone.darkened(0.12))
		c.draw_rect(Rect2(x, 11, 5, 10), tone)
		c.draw_rect(Rect2(x, 14, 5, 3), tone.lightened(0.45))


func _draw_score() -> void:
	var c := _board
	Ui.panel(c, Rect2(521, 4, 114, 21))
	var lift := roundf(_score_kick * 2.0)
	Ui.big(c, Vector2(628, 21 - lift), str(roundi(_shown_score)), Ui.CREAM.lerp(Ui.GOLD, _score_kick), HORIZONTAL_ALIGNMENT_RIGHT, false)
	# Multiplicador e quanto falta para o próximo.
	var tone: Color = [Ui.MUTED, Ui.MINT, Ui.GOLD, Ui.CORAL][party.combo - 1]
	Ui.big(c, Vector2(528, 21), "x%d" % party.combo, tone, HORIZONTAL_ALIGNMENT_LEFT, false)
	for i in 3:
		var on := party.combo >= Party.TOP_COMBO or i < party.streak % 3
		c.draw_rect(Rect2(549, 17 - i * 4, 4, 3), tone if on else Ui.LINE)
	if Game.run != null:
		_draw_quota(c)
		return
	# Estrelas pelo caminho.
	var goals := star_scores(party)
	var full := float(goals.y) * 1.08
	c.draw_rect(Rect2(522, 23, 112, 1), Ui.LINE)
	c.draw_rect(Rect2(522, 23, roundf(112.0 * minf(1.0, _shown_score / full)), 1), Ui.GOLD)
	for i in 2:
		var age := _star_age[i]
		var color := Color("63738f")
		var hop := 0.0
		if age >= 0.0:
			color = Ui.CREAM if age < 0.6 and fposmod(age, 0.16) < 0.08 else Ui.GOLD
			hop = roundf(sin(minf(age * 7.0, PI)) * 6.0)
		Ui.tiny_star(c, Vector2(roundf(522.0 + 112.0 * goals[i] / full), 28.0 - hop), color)


## A meta da rodada: a barra enche e muda de cor quando bate.
func _draw_quota(c: Node2D) -> void:
	var met := party.score >= party.quota
	var tone := Ui.MINT if met else Ui.GOLD
	if party.last_call and not met and fposmod(party.clock, 0.6) < 0.3:
		tone = Ui.CORAL
	c.draw_rect(Rect2(522, 23, 112, 1), Ui.LINE)
	c.draw_rect(Rect2(522, 23, roundf(112.0 * minf(1.0, _shown_score / maxf(1.0, party.quota))), 1), tone)
	Ui.small(c, Vector2(633, 36), tr("QUOTA_DONE") if met else tr("QUOTA") % party.quota, tone, HORIZONTAL_ALIGNMENT_RIGHT)


static func star_scores(from: Party) -> Vector2i:
	var solo := from.players.size() == 1
	return Vector2i(from.level.two_stars.x if solo else from.level.two_stars.y, from.level.three_stars.x if solo else from.level.three_stars.y)


func _draw_banners() -> void:
	var c := _board
	for i in _banners.size():
		var entry := _banners[i]
		var enter := minf(1.0, entry.age * 6.0)
		var leave := clampf((entry.life - entry.age) * 5.0, 0.0, 1.0)
		var open := enter * leave
		var y := 62.0 + i * 24.0
		var width: float = (Ui.big_width(entry.text) + 60.0) * open
		c.draw_rect(Rect2(320 - width / 2.0, y - 11, width, 22), Color(Ui.INK, 0.88))
		c.draw_rect(Rect2(320 - width / 2.0, y - 11, width, 1), entry.color)
		c.draw_rect(Rect2(320 - width / 2.0, y + 10, width, 1), entry.color)
		if open > 0.7:
			var bounce := roundf(sin(minf(entry.age * 9.0, PI)) * 3.0)
			var color: Color = entry.color
			if entry.big and fposmod(entry.age, 0.24) < 0.12:
				color = Ui.CREAM
			Ui.big(c, Vector2(320, y + 7 - bounce), entry.text, color)


# --- em cima do mundo ------------------------------------------------------------------

func _draw_world() -> void:
	if party == null or party.state != Party.State.PLAYING:
		return
	var c := _world
	var prompts: Array[Rect2] = []
	_draw_danger(c)
	for player in party.players:
		_draw_aim(c, player)
		_draw_progress(c, player)
		_draw_prompt(c, player, prompts)
		if player.mode == Player.Mode.HUGGED:
			_draw_wiggle(c, player)


## `taken` guarda onde já há dica escrita, para a do outro jogador ir para a linha de baixo.
func _draw_prompt(c: Node2D, player: Player, taken: Array[Rect2]) -> void:
	if player.target == null or player.mode != Player.Mode.FREE:
		return
	var verb: String = player.target.verb(player)
	if verb.is_empty():
		return
	var label := Controls.label(player.index, "act")
	var text := tr("VERB_" + verb) if coach.still_learning(verb) else ""
	var width := maxf(13.0, Ui.small_width(label) + 7.0) + (Ui.small_width(text) + 4.0 if not text.is_empty() else 0.0)
	var at := Vector2(player.position.x - width / 2.0, player.position.y + 7.0)
	at.x = clampf(at.x, 4.0, 636.0 - width)
	if at.y > 342.0:
		at.y = player.position.y - 88.0
	at = at.round()
	var box := Rect2(at, Vector2(width, 14))
	for other in taken:
		if other.intersects(box):
			box.position.y = other.end.y
	taken.append(box)
	at = box.position
	var used := Ui.key(c, at, label, Controls.held(player.index, Controls.Btn.ACT))
	if not text.is_empty():
		Ui.small(c, at + Vector2(used + 4.0, 9.0), text, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_progress(c: Node2D, player: Player) -> void:
	if player.target == null or player.target.progress <= 0.0:
		return
	var at := (player.target.place() + Vector2(0, -34)).round()
	c.draw_circle(at, 10.0, Ui.INK)
	c.draw_circle(at, 8.0, Color("2a3657"))
	c.draw_arc(at, 6.0, -PI / 2.0, -PI / 2.0 + TAU * player.target.progress, 24, Ui.MINT, 4.0)


func _draw_aim(c: Node2D, player: Player) -> void:
	if player.aim.is_empty():
		return
	var from := player.hands()
	var to: Vector2 = player.aim.to
	var color := Ui.PLAYER[player.index]
	var height := 12.0 + from.distance_to(to) * 0.16
	var time := Time.get_ticks_msec() * 0.004
	for i in 14:
		var t := fposmod((i + time) / 14.0, 1.0)
		var at := from.lerp(to, t) - Vector2(0, sin(t * PI) * height)
		c.draw_rect(Rect2(at.round() - Vector2.ONE, Vector2(2, 2)), Color(color, 0.9))
	if player.aim.node != null:
		c.draw_arc(to, 13.0 + sin(time * 4.0) * 1.5, 0.0, TAU, 20, color, 2.0)
	else:
		for angle in [0.25, 0.75, 1.25, 1.75]:
			c.draw_line(to + Vector2.from_angle(angle * PI) * 3.0, to + Vector2.from_angle(angle * PI) * 8.0, Ui.CORAL, 2.0)


func _draw_wiggle(c: Node2D, player: Player) -> void:
	var at := player.position + Vector2(0, 10)
	var side := roundf(sin(party.clock * 16.0) * 5.0)
	Ui.small(c, at + Vector2(side - 12, 8), "←", Ui.GOLD)
	Ui.small(c, at + Vector2(side + 12, 8), "→", Ui.GOLD)
	c.draw_rect(Rect2(at + Vector2(-16, 12), Vector2(32, 4)), Ui.INK)
	c.draw_rect(Rect2(at + Vector2(-15, 13), Vector2(roundf(30.0 * minf(1.0, player.escape)), 2)), Ui.MINT)


func _draw_danger(c: Node2D) -> void:
	var goal := party.director.goal
	if party.tv == null or goal == null or goal.danger() <= 0.0:
		return
	# A bola com um anel que esvazia: quanto falta para o lance acabar.
	var at := party.tv.global_position + Vector2(0, -72)
	var hurry := goal.danger() < 0.4
	if hurry and party.tv.needs_fix:
		at.x += roundf(sin(party.clock * 40.0))
	c.draw_circle(at, 14.0, Ui.INK)
	c.draw_circle(at, 12.5, Color("2a3657"))
	c.draw_arc(at, 11.0, -PI / 2.0, -PI / 2.0 + TAU * goal.danger(), 28, Ui.CORAL if hurry else Ui.GOLD, 3.0)
	c.draw_texture(BALL, at - Vector2(10, 9))
