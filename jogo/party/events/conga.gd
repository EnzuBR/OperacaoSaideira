class_name Conga
extends Node
## Trenzinho: a turma vira vagão e atravessa a laje sem olhar para os lados, puxando
## quem encontra. Ninguém para de ter sede: é servir andando ou arremessar.

const MOST := 8
## A que distância da cabeça alguém é puxado para o fim da fila.
const PULL := 34.0
const GAP := 18.0
const SPEED := 66.0
const SECONDS := 15.0

var line: Array[Guest] = []

var _trail := PackedVector2Array()
var _goals := PackedVector2Array()
var _timer := 0.0


func running() -> bool:
	return not line.is_empty()


func begin() -> void:
	if running():
		return
	var party := Party.now
	for guest in party.guests:
		if line.size() < MOST and guest.up_for_conga():
			line.append(guest)
	if line.size() < 2:
		line.clear()
		return
	var first := line[0].position
	line.sort_custom(func(a: Guest, b: Guest) -> bool: return a.position.distance_to(first) < b.position.distance_to(first))
	for guest in line:
		guest.join_conga()
	_timer = SECONDS
	_trail = PackedVector2Array([line[0].position])
	_goals = PackedVector2Array()
	party.hud.banner(tr("EVENT_CONGA"), Ui.MINT)
	Audio.play("apito", -3.0, 1.3)


func _physics_process(delta: float) -> void:
	var party := Party.now
	if not running() or party.state != Party.State.PLAYING:
		return
	_timer -= delta
	line = line.filter(func(guest: Guest) -> bool: return is_instance_valid(guest) and guest.conga)
	if line.size() < 2 or _timer <= 0.0:
		_end(party)
		return
	_move_head(party, delta)
	for guest in party.guests:
		if line.size() < MOST and guest.up_for_conga() and guest.position.distance_to(line[0].position) < PULL:
			guest.join_conga()
			line.append(guest)
	for i in line.size():
		var at := _behind(i * GAP)
		var guest := line[i]
		# Quem está longe do trem corre até a vaga dele.
		var next := guest.position.move_toward(at, SPEED * (1.0 if i == 0 else 1.9) * delta)
		if next.distance_to(guest.position) > 0.1:
			guest.face(next - guest.position)
		guest.position = next
		guest.pose = (1 if int(Audio.beat() * 2.0) % 2 == 0 else 2) + (4 if guest.looking_up else 0)
		if guest.drinking() and fposmod(guest.timer, 2.4) > 1.0:
			guest.pose = 3
		elif i % 2 == int(Audio.beat() / 2.0) % 2 and not guest.looking_up:
			guest.pose = 7


func _move_head(party: Party, delta: float) -> void:
	var head := _trail[-1]
	if _goals.is_empty():
		var far := party.grid.random_free(party.rng)
		for i in 5:
			var other := party.grid.random_free(party.rng)
			if absf(other.distance_to(head) - 230.0) < absf(far.distance_to(head) - 230.0):
				far = other
		_goals = party.grid.path(head, far)
	var next := head.move_toward(_goals[0], SPEED * delta)
	if next.distance_to(_goals[0]) < 0.5:
		_goals.remove_at(0)
	_trail.append(next)
	if _trail.size() > 900:
		_trail = _trail.slice(200)


## Ponto do caminho a uma certa distância da cabeça.
func _behind(distance: float) -> Vector2:
	var left := distance
	for i in range(_trail.size() - 1, 0, -1):
		var step := _trail[i].distance_to(_trail[i - 1])
		if step >= left:
			return _trail[i].move_toward(_trail[i - 1], left)
		left -= step
	return _trail[0]


func _end(party: Party) -> void:
	var gap := 0.5
	for guest in line:
		guest.leave_conga()
		if guest.mood == Guest.Mood.ARRIVING:
			guest.timer = maxf(guest.timer, gap)
			gap += party.rng.randf_range(0.8, 1.8)
	line.clear()
