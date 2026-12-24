class_name IntroCard
extends Control
## Cartão de abertura: que horas são, qual é a novidade e quem joga com o quê.

signal closed

## Quem é novidade em cada fase. Número depois do nome é a célula da folha.
const CAST := {
	1: ["coisas/isopor", ">", "atores/conv_1 3", ">", "casco", ">", "coisas/cesta", ">", "cheia"],
	2: ["coisas/carnes", ">", "coisas/grelha_acesa", ">", "espeto", "atores/caramelo 4"],
	3: ["atores/tia 3", "atores/cunhado 3", "coisas/caixa_som", "atores/conv_2 7"],
	4: ["coisas/tv", "atores/conv_4 7", "coisas/bola"],
	5: ["atores/vizinha 1", "coisas/caixa_som", "atores/tia 7"],
	6: ["atores/tio 3", "atores/tia 3", "atores/cunhado 3", "atores/vizinha 2", "atores/caramelo 7"],
}
## No infinito, a figura é a encrenca da rodada.
const TROUBLE_CAST := {
	"": ["atores/tio 3"],
	"sem_gelo": ["coisas/isopor"],
	"sofrencia": ["coisas/caixa_som", "coisas/pagode"],
	"tres_tias": ["atores/tia 3", "atores/tia 7", "atores/tia 3"],
	"classico": ["coisas/bola", "coisas/tv", "coisas/bola"],
	"toro": ["coisas/roupas", "atores/conv_4 7"],
	"festa_crianca": ["atores/sobrinho 1", "atores/sobrinho 3", "atores/sobrinho 2"],
	"matilha": ["atores/caramelo 1", "atores/caramelo 4", "atores/caramelo 7"],
	"chao_ensaboado": ["coisas/balde", "atores/conv_1 7", "coisas/balde"],
	"sede": ["cheia", "atores/conv_2 3", "cheia", "atores/conv_5 3", "cheia"],
	"casco_fraco": ["casco", "casco", "casco"],
	"vizinha_plantao": ["atores/vizinha 1", "atores/vizinha 2"],
	"dois_cunhados": ["atores/cunhado 3", "coisas/grelha_acesa", "atores/cunhado 3"],
	"trenzinho": ["atores/conv_1 7", "atores/conv_5 7", "atores/conv_3 7", "atores/conv_9 7"],
}
const BOX := Rect2(130, 62, 380, 230)

var party: Party

var _age := 0.0
## Cada figura: textura e recorte. Seta não tem textura.
var _pictures: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cast: Array = CAST.get(party.level.number, []) if Game.run == null else TROUBLE_CAST.get(Game.run.trouble, [])
	for entry: String in cast:
		_pictures.append(_picture(entry))


func _picture(entry: String) -> Dictionary:
	if entry == ">":
		return {"texture": null, "part": Rect2(0, 0, 9, 10)}
	if entry in ["casco", "cheia", "espeto"]:
		return {"texture": Item.ATLAS, "part": Rect2({"casco": 3, "cheia": 0, "espeto": 5}[entry] * 16, 0, 16, 24)}
	var parts := entry.split(" ")
	var texture: Texture2D = load("res://art/%s.png" % parts[0])
	var cell := Rect2i(Vector2i.ZERO, texture.get_size())
	if parts.size() > 1:
		var height := 64 if texture.get_height() >= 64 else 40
		cell = Rect2i(parts[1].to_int() * 48, 0, 48, height)
	# Recorta só o que está pintado, para as figuras ficarem lado a lado de verdade.
	var used := texture.get_image().get_region(cell).get_used_rect()
	return {"texture": texture, "part": Rect2(cell.position + used.position, used.size)}


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _age < 0.4 or Game.busy or (event is InputEventKey and event.alt_pressed):
		return
	var go: bool = event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed)
	if event is InputEventKey and event.pressed and not event.echo:
		var code := Controls.key_code(event)
		go = go or code in Controls.keys("left", "act") or code in Controls.keys("right", "act")
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
		go = true
	if go:
		get_viewport().set_input_as_handled()
		Audio.play("clique")
		closed.emit()
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(Ui.INK, 0.62 * minf(1.0, _age * 4.0)))
	var drop := roundf((1.0 - minf(1.0, _age * 4.0)) * -40.0)
	var box := Rect2(BOX.position + Vector2(0, drop), BOX.size)
	Ui.panel(self, box, Ui.NAVY, Ui.GOLD)
	var hour := fposmod(party.hour(), 24.0)
	var clock := "%dh%02d" % [int(hour), int(fposmod(hour, 1.0) * 60.0)]
	var title := ""
	var line := ""
	if Game.run != null:
		title = tr("ROUND") % Game.run.round_number
		clock = tr("TROUBLE_" + Game.run.trouble.to_upper()) if not Game.run.trouble.is_empty() else tr("ENDLESS")
		line = tr("TROUBLE_%s_INFO" % Game.run.trouble.to_upper()) if not Game.run.trouble.is_empty() else tr("ENDLESS_INFO")
	else:
		title = tr("PHASE_%d" % party.level.number)
		line = tr("PHASE_%d_INFO" % party.level.number)
	Ui.small(self, Vector2(320, box.position.y + 18), clock, Ui.MINT, HORIZONTAL_ALIGNMENT_CENTER, false)
	Ui.big(self, Vector2(320, box.position.y + 40), title, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)
	var y := box.position.y + 58.0
	for text in Ui.balance(line, 340.0):
		Ui.small(self, Vector2(320, y), text, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)
		y += 13.0
	if Game.run != null:
		Ui.small(self, Vector2(320, y + 4), tr("QUOTA_ROUND") % party.quota, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)
	_draw_pictures(box.position.y + 148.0)
	draw_rect(Rect2(150, box.position.y + 158, 340, 1), Ui.LINE)
	for i in party.players.size():
		_draw_controls(Vector2(150, box.position.y + (173 if party.players.size() == 1 else 165) + i * 20), i)
	if fposmod(_age, 1.0) < 0.7:
		Ui.small(self, Vector2(320, box.end.y - 9), tr("PRESS_START") % Controls.label(0, "act"), Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_pictures(base: float) -> void:
	var gap := 12.0
	var width := -gap
	for picture in _pictures:
		width += picture.part.size.x + gap
	var x := 320.0 - roundf(width / 2.0)
	for i in _pictures.size():
		var picture := _pictures[i]
		var size: Vector2 = picture.part.size
		# Uma por vez, com um pulinho.
		var enter := clampf((_age - 0.25 - i * 0.09) * 6.0, 0.0, 1.0)
		var hop := roundf(sin(enter * PI) * 6.0)
		if enter > 0.0:
			if picture.texture == null:
				Ui.small(self, Vector2(x + 4, base - 18), "→", Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)
			else:
				draw_texture_rect_region(picture.texture, Rect2(Vector2(x, base - size.y - hop), size), picture.part)
		x += size.x + gap


func _draw_controls(at: Vector2, player: int) -> void:
	draw_circle(at + Vector2(5, 7), 4.0, Ui.PLAYER[player])
	var x := at.x + 14.0
	var source := Controls.sources[player]
	var moves := tr("STICK")
	if source >= 100:
		moves = tr("ARROWS") if source == Controls.KEYS_RIGHT else "%s%s%s%s" % [
			Controls.key_name(Controls.keys("left", "up")[0]), Controls.key_name(Controls.keys("left", "left")[0]),
			Controls.key_name(Controls.keys("left", "down")[0]), Controls.key_name(Controls.keys("left", "right")[0])]
	for pair: Array in [[moves, "DO_MOVE"], [Controls.label(player, "act"), "DO_ACT"], [Controls.label(player, "dash"), "DO_DASH"], [Controls.label(player, "throw"), "DO_THROW"]]:
		x += Ui.key(self, Vector2(x, at.y), pair[0]) + 3.0
		var text := tr(pair[1])
		Ui.small(self, Vector2(x, at.y + 9), text, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT, false)
		x += Ui.small_width(text) + 8.0
