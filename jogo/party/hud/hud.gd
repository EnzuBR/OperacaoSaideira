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
var _casco_gain := 0.0
var _shown_score := 0.0
## Quanto do relógio e dos pontos já desceu para a tela. No esquenta, cada um só aparece
## quando passa a querer dizer alguma coisa.
var _clock_in := 1.0
var _score_in := 1.0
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
	if party.warm_up:
		_clock_in = 0.0
		_score_in = 0.0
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


func gain_cascos() -> void:
	_casco_gain = 1.0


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
	_casco_gain = move_toward(_casco_gain, 0.0, delta * 1.2)
	if party != null:
		if not party.warm_up:
			_clock_in = move_toward(_clock_in, 1.0, delta * 2.4)
		if not party.warm_up or party.score > 0:
			_score_in = move_toward(_score_in, 1.0, delta * 2.4)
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
	_slide_in(_clock_in)
	_draw_clock()
	_slide_in(1.0)
	_draw_cascos()
	_slide_in(_score_in)
	_draw_score()
	_slide_in(1.0)
	_draw_banners()


## O que se desenha daqui para a frente desce do alto da tela, com um tranco no fim.
func _slide_in(part: float) -> void:
	var over := sin(part * PI) * 10.0 * part
	_board.draw_set_transform(Vector2(0, roundf((1.0 - pow(1.0 - part, 3.0)) * 62.0 - 62.0 + over)))


func _draw_clock() -> void:
	var c := _board
	var left := ceili(party.time_left())
	Ui.panel(c, Rect2(9, 8, 150, 36))
	var hurry := party.last_call and left % 2 == 0
	Ui.big(c, Vector2(19, 32), "%d:%02d" % [left / 60, left % 60], Ui.CORAL if hurry else Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT, false)
	var hour := fposmod(party.hour(), 24.0)
	Ui.small(c, Vector2(149, 31), "%dh%02d" % [int(hour), int(fposmod(hour, 1.0) * 60.0)], Ui.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_meter(c, Rect2(13, 37, 142, 3), party.time_left() / party.level_seconds(), Ui.GOLD if not party.last_call else Ui.CORAL)


static func _meter(c: Node2D, rect: Rect2, part: float, tone: Color) -> void:
	c.draw_rect(rect, Color("0d1526"))
	c.draw_rect(Rect2(rect.position, Vector2(roundf(rect.size.x * clampf(part, 0.0, 1.0)), rect.size.y)), tone)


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
	var gap := 12 if total <= 14 else 10
	var width := maxi(total, 4) * gap + 16
	var left := 480 - width / 2
	var shake := roundf(sin(_casco_kick * 40.0) * 3.0 * _casco_kick)
	var danger := total <= 3 and not party.warm_up and fposmod(party.clock, 0.6) < 0.3
	var fill := Ui.NAVY.lerp(Ui.CORAL, 0.6 * _casco_kick).lerp(Ui.MINT, 0.5 * _casco_gain)
	Ui.panel(c, Rect2(left + shake, 8, width, 36), fill, Ui.CORAL if danger else Ui.LINE.lerp(Ui.MINT, _casco_gain))
	for i in total:
		var state := 3
		if i < cold:
			state = 0
		elif i < cold + warm:
			state = 1
		elif i < cold + warm + used:
			state = 2
		_small_bottle(c, Vector2(left + 10 + i * gap + shake, 14), state)


## Garrafinha de 8 x 24: gelada, quente, na mão de alguém ou casco vazio.
static func _small_bottle(c: Node2D, at: Vector2, state: int) -> void:
	var glass: Color = [Ui.ICE, Color("b8622e"), Ui.GOLD, Color("4d5b76")][state]
	var shine := glass.lightened(0.5)
	c.draw_rect(Rect2(at + Vector2(2, 1), Vector2(4, 8)), glass)
	c.draw_rect(Rect2(at + Vector2(1, 8), Vector2(6, 2)), glass)
	c.draw_rect(Rect2(at + Vector2(0, 10), Vector2(8, 14)), glass)
	c.draw_rect(Rect2(at + Vector2(6, 10), Vector2(2, 14)), glass.darkened(0.22))
	c.draw_rect(Rect2(at + Vector2(1, 10), Vector2(1, 13)), shine)
	if state != 3:
		c.draw_rect(Rect2(at + Vector2(2, 0), Vector2(4, 2)), Color("ffe08a"))
		c.draw_rect(Rect2(at + Vector2(0, 14), Vector2(8, 6)), Color("fff6e0"))
		c.draw_rect(Rect2(at + Vector2(2, 16), Vector2(4, 2)), Color("e0605a") if state != 0 else Color("4f8fcf"))


func _draw_score() -> void:
	var c := _board
	Ui.panel(c, Rect2(781, 8, 170, 36))
	var lift := roundf(_score_kick * 3.0)
	Ui.big(c, Vector2(941, 32 - lift), str(roundi(_shown_score)), Ui.CREAM.lerp(Ui.GOLD, _score_kick), HORIZONTAL_ALIGNMENT_RIGHT, false)
	# Multiplicador e quanto falta para o próximo.
	var tone: Color = [Ui.MUTED, Ui.MINT, Ui.GOLD, Ui.CORAL][party.combo - 1]
	Ui.big(c, Vector2(791, 32), "x%d" % party.combo, tone, HORIZONTAL_ALIGNMENT_LEFT, false)
	for i in 3:
		var on := party.combo >= Party.TOP_COMBO or i < party.streak % 3
		c.draw_rect(Rect2(823, 27 - i * 6, 6, 5), tone if on else Color("263654"))
	if Game.run != null:
		_draw_quota(c)
		return
	# Estrelas pelo caminho.
	var goals := star_scores(party)
	var full := float(goals.y) * 1.08
	_meter(c, Rect2(785, 37, 162, 3), _shown_score / full, Ui.GOLD)
	for i in 2:
		var age := _star_age[i]
		var color := Color("63738f")
		var hop := 0.0
		if age >= 0.0:
			color = Ui.CREAM if age < 0.6 and fposmod(age, 0.16) < 0.08 else Ui.GOLD
			hop = roundf(sin(minf(age * 7.0, PI)) * 9.0)
		Ui.tiny_star(c, Vector2(roundf(785.0 + 162.0 * goals[i] / full), 43.0 - hop), color)


## A meta da rodada: a barra enche e muda de cor quando bate.
func _draw_quota(c: Node2D) -> void:
	var met := party.score >= party.quota
	var tone := Ui.MINT if met else Ui.GOLD
	if party.last_call and not met and fposmod(party.clock, 0.6) < 0.3:
		tone = Ui.CORAL
	_meter(c, Rect2(785, 37, 162, 3), _shown_score / maxf(1.0, party.quota), tone)
	Ui.small(c, Vector2(949, 64), tr("QUOTA_DONE") if met else tr("QUOTA") % party.quota, tone, HORIZONTAL_ALIGNMENT_RIGHT)


static func star_scores(from: Party) -> Vector2i:
	var solo := from.players.size() == 1
	return Vector2i(from.level.two_stars.x if solo else from.level.two_stars.y, from.level.three_stars.x if solo else from.level.three_stars.y)


func _draw_banners() -> void:
	var c := _board
	var y := 92.0
	for entry in _banners:
		var enter := minf(1.0, entry.age * 6.0)
		var leave := clampf((entry.life - entry.age) * 5.0, 0.0, 1.0)
		var open := enter * leave
		var high := 54.0 if entry.big else 36.0
		var words: float = Ui.huge_width(entry.text) if entry.big else Ui.big_width(entry.text)
		var half := roundf((words + 90.0) * open / 2.0)
		var middle := y + high / 2.0
		c.draw_rect(Rect2(Ui.MIDDLE - half, y, half * 2.0, high), Color(Ui.INK, 0.88))
		# As pontas da faixa somem em degraus, como fita desfiada.
		for i in 4:
			var strip := Vector2(6, high - 6.0 - i * high * 0.22)
			for side: float in [-1.0, 1.0]:
				var x := Ui.MIDDLE + side * (half + 5.0 + i * 8.0) - 3.0
				c.draw_rect(Rect2(Vector2(x, roundf(middle - strip.y / 2.0)), Vector2(strip.x, roundf(strip.y))), Color(entry.color, (0.7 - i * 0.16) * open))
		c.draw_rect(Rect2(Ui.MIDDLE - half, y, half * 2.0, 2), entry.color)
		c.draw_rect(Rect2(Ui.MIDDLE - half, y + high - 2.0, half * 2.0, 2), entry.color)
		if open > 0.7:
			var bounce := roundf(sin(minf(entry.age * 9.0, PI)) * 4.0)
			var color: Color = entry.color
			if entry.big:
				if fposmod(entry.age, 0.24) < 0.12:
					color = Ui.CREAM
				Ui.huge(c, Vector2(Ui.MIDDLE, middle + 13.0 - bounce), entry.text, color)
			else:
				Ui.big(c, Vector2(Ui.MIDDLE, middle + 8.0 - bounce), entry.text, color)
		y += high + 6.0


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
		_draw_escape(c, player, prompts)
		if player.mode == Player.Mode.HUGGED:
			_draw_wiggle(c, player)


## Ponto da festa, medido em unidades, no pixel da tela.
static func on_screen(point: Vector2) -> Vector2:
	return (point * Ui.UNIT).round()


## `taken` guarda onde já há dica escrita, para a do outro jogador ir para a linha de baixo.
func _draw_prompt(c: Node2D, player: Player, taken: Array[Rect2]) -> void:
	if player.target == null or player.mode != Player.Mode.FREE:
		return
	var verb: String = player.target.verb(player)
	if verb.is_empty():
		return
	# No esquenta o nome da ação aparece para todo mundo.
	var text := tr("VERB_" + verb) if party.warm_up or coach.still_learning(verb) else ""
	_draw_key(c, player, "act", Controls.Btn.ACT, text, taken)


## A tecla da arrancada aparece quando ela é a resposta: com o tio no encalço.
func _draw_escape(c: Node2D, player: Player, taken: Array[Rect2]) -> void:
	if player.mode != Player.Mode.FREE or not coach.still_learning("DASH"):
		return
	for npc in party.crowd:
		if npc is Uncle and npc.hunting(player) and npc.position.distance_to(player.position) < 130.0:
			_draw_key(c, player, "dash", Controls.Btn.DASH, tr("KEY_DASH"), taken)
			return


func _draw_key(c: Node2D, player: Player, action: String, button: Controls.Btn, text: String, taken: Array[Rect2]) -> void:
	var label := Controls.label(player.index, action)
	var width := Ui.key_width(label) + (Ui.small_width(text) + 7.0 if not text.is_empty() else 0.0)
	var foot := on_screen(player.position)
	var at := Vector2(clampf(foot.x - width / 2.0, 6.0, 954.0 - width), foot.y + 10.0)
	if at.y > 510.0:
		at.y = foot.y - 134.0
	var box := Rect2(at.round(), Vector2(width, 25))
	for other in taken:
		if other.intersects(box):
			box.position.y = other.end.y
	taken.append(box)
	at = box.position
	var used := Ui.key(c, at, label, Controls.held(player.index, button))
	if not text.is_empty():
		Ui.small(c, at + Vector2(used + 7.0, 17.0), text, Ui.CREAM, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_progress(c: Node2D, player: Player) -> void:
	if player.target == null or player.target.progress <= 0.0:
		return
	var at := on_screen(player.target.place()) + Vector2(0, -52)
	c.draw_circle(at, 16.0, Ui.INK)
	c.draw_circle(at, 13.0, Color("2a3657"))
	c.draw_arc(at, 9.5, -PI / 2.0, -PI / 2.0 + TAU * player.target.progress, 32, Ui.MINT, 6.0)


func _draw_aim(c: Node2D, player: Player) -> void:
	if player.aim.is_empty():
		return
	var from := on_screen(player.hands())
	var to := on_screen(player.aim.to)
	var color := Ui.PLAYER[player.index]
	var height := 18.0 + from.distance_to(to) * 0.16
	var time := Time.get_ticks_msec() * 0.004
	for i in 16:
		var t := fposmod((i + time) / 16.0, 1.0)
		var at := (from.lerp(to, t) - Vector2(0, sin(t * PI) * height)).round()
		c.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Ui.INK)
		c.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), color)
	if player.aim.node != null:
		c.draw_arc(to, 20.0 + sin(time * 4.0) * 2.0, 0.0, TAU, 28, Ui.INK, 5.0)
		c.draw_arc(to, 20.0 + sin(time * 4.0) * 2.0, 0.0, TAU, 28, color, 3.0)
	else:
		for angle: float in [0.25, 0.75, 1.25, 1.75]:
			var way := Vector2.from_angle(angle * PI)
			c.draw_line(to + way * 3.0, to + way * 13.0, Ui.INK, 5.0)
			c.draw_line(to + way * 4.0, to + way * 12.0, Ui.CORAL, 3.0)


func _draw_wiggle(c: Node2D, player: Player) -> void:
	var at := on_screen(player.position) + Vector2(0, 14)
	var side := roundf(sin(party.clock * 16.0) * 7.0)
	Ui.small(c, at + Vector2(side - 18, 14), "←", Ui.GOLD)
	Ui.small(c, at + Vector2(side + 18, 14), "→", Ui.GOLD)
	c.draw_rect(Rect2(at + Vector2(-25, 19), Vector2(50, 7)), Ui.INK)
	c.draw_rect(Rect2(at + Vector2(-23, 21), Vector2(roundf(46.0 * minf(1.0, player.escape)), 3)), Ui.MINT)


func _draw_danger(c: Node2D) -> void:
	var goal := party.director.goal
	if party.tv == null or goal == null or goal.danger() <= 0.0:
		return
	# A bola com um anel que esvazia: quanto falta para o lance acabar.
	var at := on_screen(party.tv.global_position) + Vector2(0, -112)
	var hurry := goal.danger() < 0.4
	if hurry and party.tv.needs_fix:
		at.x += roundf(sin(party.clock * 40.0) * 2.0)
	c.draw_circle(at, 22.0, Ui.INK)
	c.draw_circle(at, 19.0, Color("2a3657"))
	c.draw_arc(at, 16.5, -PI / 2.0, -PI / 2.0 + TAU * goal.danger(), 36, Ui.CORAL if hurry else Ui.GOLD, 5.0)
	c.draw_texture(BALL, at - (BALL.get_size() / 2.0).floor())
