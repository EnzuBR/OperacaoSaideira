class_name Neighbor
extends Node2D
## Janela da vizinha. Som alto demais, por tempo demais, vira balde d'água.

enum Doing { SHUT, WARNING, ANGRY, THROW, HAPPY, QUIET }

const PATIENCE := 13.0
const SHUT_ART := preload("res://art/coisas/janela.png")
const OPEN_ART := preload("res://art/coisas/janela_aberta.png")
const LADY := preload("res://art/atores/vizinha.png")
const BUCKET := preload("res://art/coisas/balde.png")
## Canto do desenho da janela e altura do parapeito, em pixels a partir do meio dela.
const FRAME := Vector2(-48, -45)
const SILL := 27.0

var party: Party
var doing := Doing.SHUT
var anger := 0.0

var _timer := 0.0
var _quiet := 0.0
var _speech: Speech
var _rise := 0.0
var _touch: Touch


func _ready() -> void:
	party = Party.now
	party.neighbor = self
	_touch = Touch.make(self, 38.0, _check, _use)
	_touch.offset = Vector2(0, 32)
	_touch.priority = 2.0
	party.touches.append(_touch)


func complaining() -> bool:
	return doing == Doing.WARNING or doing == Doing.ANGRY


## Chamado pela agenda da fase.
func complain() -> void:
	if doing != Doing.SHUT:
		return
	if party.speaker != null and not party.speaker.loud:
		return
	doing = Doing.WARNING
	_timer = 2.2
	anger = 0.0
	_quiet = 0.0
	Audio.play("janela")
	party.hud.banner(tr("EVENT_NEIGHBOR"), Ui.CORAL)
	party.used("NEIGHBOR")


func _physics_process(delta: float) -> void:
	_rise = move_toward(_rise, 0.0 if doing == Doing.SHUT else 1.0, delta * 4.0)
	queue_redraw()
	if party.state != Party.State.PLAYING:
		return
	_timer -= delta
	var loud := party.speaker == null or party.speaker.loud
	match doing:
		Doing.WARNING:
			if _timer <= 0.0:
				doing = Doing.ANGRY
				_say("BARK_NEIGHBOR")
		Doing.ANGRY:
			if loud:
				_quiet = 0.0
				anger += delta / PATIENCE / maxf(0.7, party.mods.patience)
				if _timer <= 0.0:
					_timer = 3.4
					_say("BARK_NEIGHBOR")
				if anger >= 1.0:
					doing = Doing.THROW
					_timer = 1.0
					Audio.play("vizinha")
			else:
				_quiet += delta
				if _quiet > 3.0:
					_settle(false)
		Doing.THROW:
			if _timer <= 0.5 and _timer + delta > 0.5:
				_splash()
			if _timer <= 0.0:
				doing = Doing.SHUT
				Audio.play("janela", 0.0, 0.8)
		Doing.HAPPY, Doing.QUIET:
			if _timer <= 0.0:
				doing = Doing.SHUT
				Audio.play("janela", -4.0, 0.9)


func _settle(with_food: bool) -> void:
	doing = Doing.HAPPY if with_food else Doing.QUIET
	_timer = 7.0 if with_food else 2.4
	_say("BARK_NEIGHBOR_FOOD" if with_food else "BARK_NEIGHBOR_OK")
	party.add_score(25 if with_food else 12, global_position + Vector2(40, 10))
	party.stats.neighbor += 1
	party.achieve("vizinha")
	Audio.play("serve_bom" if with_food else "serve")


func _splash() -> void:
	Audio.play("balde")
	party.shake(5.0)
	party.hud.banner(tr("SPLASH"), Ui.ICE)
	for grill in party.grills:
		grill.douse()
	for i in 5:
		party.add_puddle(party.grid.random_free(party.rng, Rect2(40, 116, 250, 110)), false, 12.0)
	for i in 40:
		party.fx.burst(Vector2(randf_range(40, 280), randf_range(110, 210)), [Ui.ICE, Color.WHITE], 1, 70.0, 260.0, 0.4)
	party.break_combo()


func _check(player: Player) -> String:
	return "GIVE" if complaining() and player.find(Item.Kind.MEAT) >= 0 else ""


## Um espetinho resolve qualquer briga de condomínio.
func _use(player: Player) -> void:
	player.give(player.find(Item.Kind.MEAT))
	_settle(true)


func can_catch(item: Item) -> bool:
	return complaining() and item.kind == Item.Kind.MEAT


func catch_point() -> Vector2:
	return global_position + Vector2(0, 30)


func do_catch(_item: Item, _thrower: Player) -> void:
	_settle(true)


func _say(id: String) -> void:
	if is_instance_valid(_speech):
		_speech.queue_free()
	var options: Array[String] = []
	for i in range(1, 9):
		if tr("%s_%d" % [id, i]) == "%s_%d" % [id, i]:
			break
		options.append("%s_%d" % [id, i])
	_speech = Speech.new()
	_speech.text = tr(options.pick_random())
	_speech.seconds = 2.2
	_speech.position = Vector2(34, -12)
	add_child(_speech)
	Audio.voice("vizinha")


func _draw() -> void:
	var open := _rise > 0.2
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * Ui.PX)
	draw_texture(OPEN_ART if open else SHUT_ART, FRAME)
	if open:
		_draw_lady()
	draw_set_transform(Vector2.ZERO)


## Ela aparece de trás do parapeito, que é desenhado de novo por cima.
func _draw_lady() -> void:
	var frame := 0
	var bucket := Vector2.INF
	match doing:
		Doing.ANGRY: frame = 1 if int(party.clock * 6.0) % 2 == 0 else 0
		Doing.THROW:
			frame = 2
			bucket = Vector2(4, -42) if _timer > 0.5 else Vector2(24, -12)
		Doing.HAPPY: frame = 2 if int(Audio.beat()) % 2 == 0 else 0
	var height := roundf(46.0 * _rise)
	draw_texture_rect_region(LADY, Rect2(-36, SILL - height, 72, height), Rect2(frame * 72, 6, 72, height))
	draw_texture_rect_region(OPEN_ART, Rect2(FRAME.x, SILL, 96, 45.0 - SILL), Rect2(0, SILL - FRAME.y, 96, 45.0 - SILL))
	if bucket != Vector2.INF:
		draw_texture(BUCKET, bucket)
	if doing == Doing.ANGRY:
		# Termômetro da raiva embaixo do parapeito.
		draw_rect(Rect2(-31, 36, 62, 9), Ui.INK)
		draw_rect(Rect2(-29, 38, 58, 5), Color("2a3657"))
		draw_rect(Rect2(-29, 38, roundf(58.0 * minf(anger, 1.0)), 5), Ui.CORAL if anger > 0.6 else Ui.GOLD)
