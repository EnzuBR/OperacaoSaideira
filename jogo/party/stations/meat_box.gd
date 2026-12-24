class_name MeatBox
extends Station
## Bacia de espetinho cru. Não acaba: o tio já tinha avisado que comprou demais.


func setup() -> void:
	party.meat_boxes.append(self)
	reach(32.0, _check, _use, 0.0, Vector2(0, -2))


func _check(player: Player) -> String:
	return "TAKE_RAW" if player.has_room() else ""


func _use(player: Player) -> void:
	player.take(Item.make(Item.Kind.RAW), global_position + Vector2(0, -28))
	Audio.play("carne")
