class_name Speaker
extends Station
## Caixa de som. Alta, a festa tem paciência. Baixa, a vizinha tem.

var loud := true
## O cunhado botou sofrência.
var sad := false

var _note := 0.0
var _base := Vector2.ONE * Ui.PX


func setup() -> void:
	party.speaker = self
	reach(30.0, _check, _use, 0.55)
	sad = party.mods.sad_music


func _physics_process(delta: float) -> void:
	if party.state != Party.State.PLAYING or not loud:
		return
	_note -= delta
	if _note <= 0.0:
		_note = 60.0 / Audio.BPM * 2.0
		party.fx.word(global_position + Vector2(randf_range(-14, 14), -44), "♪", Color("8fb4ff") if sad else [Ui.MINT, Ui.GOLD, Ui.CORAL].pick_random(), false, 0.9)


func _process(delta: float) -> void:
	super(delta)
	if sprite != null:
		var kick := Audio.pulse(4.0) * (0.05 if loud else 0.0)
		sprite.scale = _base * Vector2(1.0 + kick, 1.0 - kick * 0.6)


func set_loud(value: bool) -> void:
	loud = value
	Audio.muffle(not loud)


func set_sad(value: bool) -> void:
	sad = value
	party.pick_music()


func _check(_player: Player) -> String:
	if sad and not party.mods.sad_music:
		return "MUSIC_BACK"
	if loud and party.neighbor != null and party.neighbor.complaining():
		return "TURN_DOWN"
	if not loud:
		return "TURN_UP"
	return ""


func _use(player: Player) -> void:
	match _check(player):
		"MUSIC_BACK":
			set_sad(false)
			party.add_score(8, global_position + Vector2(0, -56))
			party.fx.word(global_position + Vector2(0, -70), tr("PAGODE_BACK"), Ui.MINT)
		"TURN_DOWN":
			set_loud(false)
		"TURN_UP":
			set_loud(true)
			if party.neighbor == null or not party.neighbor.complaining():
				party.add_score(5, global_position + Vector2(0, -56))
	Audio.play("botao")


func can_meddle() -> bool:
	return meddler == null and not sad and loud


func meddle(who: Brother) -> void:
	super(who)
	set_sad(true)
	Audio.play("botao")


func gossip() -> String:
	return "SPEAKER"


func _draw_top() -> void:
	if loud:
		return
	Ui.small(top, Vector2(0, -80), tr("LOW_VOLUME"), Ui.MUTED)
