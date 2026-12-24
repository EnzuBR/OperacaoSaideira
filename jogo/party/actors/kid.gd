class_name Kid
extends Npc
## Criança em festa de adulto: corre sem parar e não olha para onde vai.

var _rest := 0.0


func setup() -> void:
	dress("sobrinho")
	voice = "crianca"
	speed = 98.0


func head_height() -> float:
	return -40.0


func think(delta: float) -> void:
	if not arrived():
		return
	_rest -= delta
	pose = 7 if _rest > 0.0 else -1
	if _rest <= 0.0:
		_rest = party.rng.randf_range(0.2, 1.4)
		go_to(party.grid.random_free(party.rng))
		if party.rng.randf() < 0.2:
			bark("BARK_KID", 1.4)


func on_shove(_player: Player, _way: Vector2) -> void:
	bark("BARK_KID", 1.4)
