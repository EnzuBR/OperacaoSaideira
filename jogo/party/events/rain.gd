class_name Rain
extends Node2D
## Chuva de verão: avisa com vento e trovão, cai de uma vez, vai embora sorrindo.

enum Doing { NONE, WARNING, FALLING, ENDING }

const WARNING_SECONDS := 6.5
const FALL_SECONDS := 21.0
const DROPS := 150

var doing := Doing.NONE

var _timer := 0.0
var _puddle := 0.0
var _flash := 0.0
var _time := 0.0


func _ready() -> void:
	scale = Vector2.ONE * Ui.PX


func begin() -> void:
	if doing != Doing.NONE:
		return
	doing = Doing.WARNING
	_timer = WARNING_SECONDS
	var party := Party.now
	party.director.rain_coming = true
	_strike(0.5)
	Audio.play("trovao", -2.0)
	party.hud.banner(tr("EVENT_RAIN"), Ui.ICE)


func _physics_process(delta: float) -> void:
	var party := Party.now
	_time += delta
	_flash = maxf(0.0, _flash - delta)
	if party.state != Party.State.PLAYING:
		return
	_timer -= delta
	match doing:
		Doing.NONE:
			return
		Doing.WARNING:
			party.storm = move_toward(party.storm, 0.8, delta * 0.3)
			if _timer <= 0.0:
				doing = Doing.FALLING
				_timer = FALL_SECONDS
				party.director.rain_coming = false
				Audio.play("trovao")
				Audio.loop("chuva", true, -9.0)
				_strike(0.6)
				party.shake(3.0)
				for guest in party.guests:
					if party.rng.randf() < 0.35:
						guest.bark("BARK_RAIN", 1.8)
		Doing.FALLING:
			party.rain = move_toward(party.rain, 1.0, delta * 1.5)
			party.storm = move_toward(party.storm, 1.0, delta)
			_puddle -= delta
			if _puddle <= 0.0:
				_puddle = 1.5
				_drop_puddle(party)
			if party.rng.randf() < delta * 0.12:
				_strike(0.4)
				Audio.play("trovao", -8.0, party.rng.randf_range(0.8, 1.2))
			if _timer <= 0.0:
				doing = Doing.ENDING
				Audio.loop("chuva", false)
		Doing.ENDING:
			party.rain = move_toward(party.rain, 0.0, delta * 0.7)
			party.storm = move_toward(party.storm, 0.0, delta * 0.25)
			if party.rain <= 0.0 and party.storm <= 0.0:
				doing = Doing.NONE


func _process(delta: float) -> void:
	var party := Party.now
	if party.rain > 0.0 and randf() < delta * 60.0 * party.rain:
		var at := Vector2(randf_range(18, 622), randf_range(106, 350))
		if not party.is_covered(at):
			party.fx.splash(at)
	queue_redraw()


## Raio no morro e clarão na laje. Quem desligou o tremor da tela fica sem nenhum dos dois.
func _strike(power: float) -> void:
	_flash = power
	if Save.setting("shake") > 0.0:
		Party.now.backdrop.sky.flash()


func _drop_puddle(party: Party) -> void:
	if party.puddles.size() > 10:
		return
	for i in 6:
		var at := party.grid.random_free(party.rng)
		if not party.is_covered(at) and not party.is_wet(at):
			party.add_puddle(at, false, 16.0)
			return


func _draw() -> void:
	var party := Party.now
	if _flash > 0.0 and Save.setting("shake") > 0.0:
		draw_rect(Rect2(-30, -30, 1020, 600), Color(0.85, 0.92, 1.0, 0.32 * _flash))
	if party.rain <= 0.0:
		return
	# Três cortinas: a de longe é fina e lenta, a de perto é grossa e rápida.
	var count := int(DROPS * party.rain)
	for i in count:
		var near := i % 3
		var length := 9.0 + near * 5.0
		var x := fposmod(i * 145.97 - _time * (110.0 + near * 24.0), 1020.0) - 30.0
		var y := fposmod(i * 80.66 + _time * (560.0 + near * 110.0 + (i % 5) * 20.0), 590.0) - 30.0
		if party.is_covered(Vector2(x, y + 45.0) * Ui.PX):
			continue
		draw_line(Vector2(x, y), Vector2(x - length * 0.2, y + length), Color(0.74, 0.88, 1.0, 0.24 + near * 0.1), 1.0 + float(near == 2))
