class_name Goal
extends Node
## Final do campeonato: a galera corre para a TV, o sinal cai, alguém segura a antena.

enum Doing { NONE, RUSH, ATTACK, AFTER }

const RUSH_SECONDS := 3.0
const ATTACK_SECONDS := 10.0

var doing := Doing.NONE
var timer := 0.0

var _watchers: Array[Guest] = []


func begin() -> void:
	if doing != Doing.NONE:
		return
	var party := Party.now
	doing = Doing.RUSH
	timer = RUSH_SECONDS
	party.hud.banner(tr("EVENT_GOAL"), Ui.GOLD)
	Audio.play("apito")
	_watchers.clear()
	var places := _places(party)
	for guest in party.guests:
		if guest.free_to_play() and _watchers.size() < places.size():
			guest.watch(places[_watchers.size()])
			_watchers.append(guest)


## Quanto falta para o lance acabar, de 0 a 1. O placar mostra.
func danger() -> float:
	return timer / ATTACK_SECONDS if doing == Doing.ATTACK else 0.0


func _physics_process(delta: float) -> void:
	var party := Party.now
	if doing == Doing.NONE or party.state != Party.State.PLAYING:
		return
	timer -= delta
	if timer > 0.0:
		return
	match doing:
		Doing.RUSH:
			doing = Doing.ATTACK
			timer = ATTACK_SECONDS
			party.tv.lose_signal()
			for guest in _alive():
				if party.rng.randf() < 0.5:
					guest.bark("BARK_SIGNAL", 2.0)
		Doing.ATTACK:
			doing = Doing.AFTER
			timer = 2.4
			if party.tv.needs_fix:
				_missed(party)
			else:
				_scored(party)
		Doing.AFTER:
			doing = Doing.NONE
			var gap := 0.4
			for guest in _alive():
				guest.back_to_party()
				guest.get_thirsty(guest.timer if guest.mood == Guest.Mood.RESTING else gap)
				gap += 0.7
			_watchers.clear()


func _scored(party: Party) -> void:
	party.tv.cheering = 4.0
	party.hud.banner(tr("GOAL"), Ui.GOLD, true)
	party.fx.confetti()
	party.backdrop.sky.celebrate(9)
	party.shake(6.0)
	Audio.duck(14.0)
	Audio.play("gol", 2.0)
	party.stats.goals += 1
	party.add_score(40, party.tv.global_position + Vector2(0, -70))
	party.achieve("gol")
	for guest in party.guests:
		guest.calm_down(1.0)
		if guest in _watchers:
			guest.pose = 7
			guest.say(tr("GOAL"), 1.8)
	for player in party.players:
		player.cheer(2.0)


func _missed(party: Party) -> void:
	party.tv.needs_fix = false
	party.hud.banner(tr("GOAL_MISSED"), Ui.CORAL)
	Audio.play("aaah")
	party.break_combo()
	for guest in party.guests:
		guest.calm_down(-0.22)
	for guest in _alive():
		guest.bark("BARK_MISSED", 2.2)


func _alive() -> Array[Guest]:
	return _watchers.filter(func(guest: Guest) -> bool: return is_instance_valid(guest) and guest.mood == Guest.Mood.WATCHING)


func _places(party: Party) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var base := party.tv.global_position
	for row in 3:
		for column in 4:
			var at := base + Vector2((column - 1.5) * 25.0 + (row % 2) * 9.0, 34.0 + row * 17.0)
			if Party.FLOOR.has_point(at) and party.grid.is_free(at):
				found.append(at)
	return found
