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
const BOX := Rect2(158, 88, 644, 352)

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
		return {"texture": null, "part": Rect2(0, 0, 14, 15)}
	if entry in ["casco", "cheia", "espeto"]:
		return {"texture": Item.ATLAS, "part": Rect2(Vector2({"casco": 3, "cheia": 0, "espeto": 5}[entry] * Item.CELL.x, 0), Item.CELL)}
	var parts := entry.split(" ")
	var texture: Texture2D = load("res://art/%s.png" % parts[0])
	var cell := Rect2i(Vector2i.ZERO, texture.get_size())
	if parts.size() > 1:
		var height := 96 if texture.get_height() >= 96 else 60
		cell = Rect2i(parts[1].to_int() * 72, 0, 72, height)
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
	draw_rect(Ui.SCREEN, Color(Ui.INK, 0.62 * minf(1.0, _age * 4.0)))
	var drop := roundf((1.0 - minf(1.0, _age * 4.0)) * -60.0)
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
	Ui.small(self, Vector2(Ui.MIDDLE, box.position.y + 27), clock, Ui.MINT, HORIZONTAL_ALIGNMENT_CENTER, false)
	Ui.huge(self, Vector2(Ui.MIDDLE, box.position.y + 62), title, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)
	var y := box.position.y + 90.0
	for text in Ui.balance(line, 540.0):
		Ui.small(self, Vector2(Ui.MIDDLE, y), text, Ui.CREAM, HORIZONTAL_ALIGNMENT_CENTER, false)
		y += 20.0
	if Game.run != null:
		Ui.small(self, Vector2(Ui.MIDDLE, y + 5), tr("QUOTA_ROUND") % party.quota, Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)
	_draw_pictures(box.position.y + 232.0)
	draw_rect(Rect2(box.position.x + 30, box.position.y + 246, box.size.x - 60, 2), Ui.LINE)
	for i in party.players.size():
		_draw_controls(box.position.y + (268 if party.players.size() == 1 else 256) + i * 30, i)
	if fposmod(_age, 1.0) < 0.7:
		Ui.small(self, Vector2(Ui.MIDDLE, box.end.y - 14), tr("PRESS_START") % Controls.label(0, "act"), Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_pictures(base: float) -> void:
	var gap := 18.0
	var width := -gap
	for picture in _pictures:
		width += picture.part.size.x + gap
	var x := Ui.MIDDLE - roundf(width / 2.0)
	for i in _pictures.size():
		var picture := _pictures[i]
		var size: Vector2 = picture.part.size
		# Uma por vez, com um pulinho.
		var enter := clampf((_age - 0.25 - i * 0.09) * 6.0, 0.0, 1.0)
		var hop := roundf(sin(enter * PI) * 9.0)
		if enter > 0.0:
			if picture.texture == null:
				Ui.small(self, Vector2(x + 7, base - 28), "→", Ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER, false)
			else:
				draw_texture_rect_region(picture.texture, Rect2(Vector2(x, base - size.y - hop), size), picture.part)
		x += size.x + gap


func _draw_controls(y: float, player: int) -> void:
	var source := Controls.sources[player]
	var moves := tr("STICK")
	if source >= 100:
		moves = tr("ARROWS") if source == Controls.KEYS_RIGHT else "%s%s%s%s" % [
			Controls.key_name(Controls.keys("left", "up")[0]), Controls.key_name(Controls.keys("left", "left")[0]),
			Controls.key_name(Controls.keys("left", "down")[0]), Controls.key_name(Controls.keys("left", "right")[0])]
	var pairs := [[moves, "DO_MOVE"], [Controls.label(player, "act"), "DO_ACT"], [Controls.label(player, "dash"), "DO_DASH"], [Controls.label(player, "throw"), "DO_THROW"]]
	var width := 22.0
	for pair: Array in pairs:
		width += Ui.key_width(pair[0]) + 6.0 + Ui.small_width(tr(pair[1]))
	# Tecla de nome comprido aperta as outras em vez de sair da ficha.
	var gap := clampf(floorf((BOX.size.x - 44.0 - width) / 3.0), 6.0, 16.0)
	var x := roundf(Ui.MIDDLE - (width + gap * 3.0) / 2.0)
	draw_circle(Vector2(x + 7, y + 11), 7.0, Ui.INK)
	draw_circle(Vector2(x + 7, y + 11), 5.0, Ui.PLAYER[player])
	x += 22.0
	for pair: Array in pairs:
		x += Ui.key(self, Vector2(x, y), pair[0]) + 6.0
		var text := tr(pair[1])
		Ui.small(self, Vector2(x, y + 17), text, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT, false)
		x += roundf(Ui.small_width(text)) + gap
