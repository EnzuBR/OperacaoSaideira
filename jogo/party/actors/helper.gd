class_name Helper
extends Npc
## Quem ajuda a recolher casco: o primo, ou o Caramelo depois de adestrado.

const BAG := 2

var as_dog := false
var carrying: Array[Item] = []

var _target: FloorItem
var _wait := 0.0


func setup() -> void:
	speed = 74.0
	if as_dog:
		dress("caramelo")
		sprite.offset = Vector2(-36, -54)
		grooves = false
	else:
		dress("conv_7")
		voice = "conv"
		bark("BARK_HELPER", 2.4)


func head_height() -> float:
	return -32.0 if as_dog else -52.0


func think(delta: float) -> void:
	_wait -= delta
	var basket := party.home_basket()
	if carrying.size() >= (1 if as_dog else BAG) or (_target == null and not carrying.is_empty() and _wait <= 0.0 and _find() == null):
		if basket == null or basket.free_room() == 0:
			return
		if position.distance_to(basket.work_place()) < 16.0:
			while not carrying.is_empty() and basket.free_room() > 0:
				basket.deposit(carrying.pop_back())
			_wait = 0.4
		elif arrived():
			go_to(basket.work_place())
		return
	if not is_instance_valid(_target) or _target.is_queued_for_deletion():
		_target = null
		if _wait <= 0.0:
			_wait = 0.4
			_target = _find()
			if _target != null:
				_target.claimed = self
				go_to(_target.position)
			elif arrived() and party.rng.randf() < 0.2:
				go_to(party.grid.random_free(party.rng))
		return
	if position.distance_to(_target.position) < 14.0:
		carrying.append(_target.item)
		_target.queue_free()
		_target = null
		Audio.play("casco", -10.0)
	elif arrived():
		go_to(_target.position)


func _find() -> FloorItem:
	var best: FloorItem = null
	for node in party.floor_items:
		if node.item.kind != Item.Kind.EMPTY or node.is_queued_for_deletion() or (is_instance_valid(node.claimed) and node.claimed != self):
			continue
		if best == null or node.position.distance_squared_to(position) < best.position.distance_squared_to(position):
			best = node
	return best


func on_shove(_player: Player, way: Vector2) -> void:
	for item in carrying:
		party.drop(item, party.free_ground_near(position + way * 12.0, 14.0))
	carrying.clear()
	_target = null
	if as_dog:
		Audio.play("ganido", -4.0)
	else:
		bark("BARK_BUMP", 1.4)


func animate(delta: float) -> void:
	if not as_dog:
		pose = 7 if not carrying.is_empty() and not walking else -1
		super(delta)
		return
	var frame := 0
	if walking:
		_phase += speed * delta / 9.0
		frame = 1 + int(_phase) % 3
	else:
		frame = 4
	sprite.frame = frame
	sprite.flip_h = flip
	sprite.scale = _squash * Ui.PX
	queue_redraw()


func _draw() -> void:
	super()
	var side := -1.0 if flip else 1.0
	for i in carrying.size():
		var foot := Vector2(14.0 * side, -10) if as_dog else Vector2((15.0 if i == 0 else -15.0) * side, -12)
		carrying[i].draw(self, foot, PI / 2.0 if as_dog else 0.0)
