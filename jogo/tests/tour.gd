extends Node
## Passeia pelas telas seguindo um roteiro, com teclas de verdade, e fotografa.
##
## Uso: godot --path jogo res://tests/tour.tscn -- pasta=C:/x "roteiro=ir:title;espera:1;foto:titulo;tecla:down"

const KEYS := {
	"enter": KEY_ENTER, "esc": KEY_ESCAPE, "up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT,
	"space": KEY_SPACE, "shift": KEY_SHIFT, "w": KEY_W, "a": KEY_A, "s": KEY_S, "d": KEY_D, "q": KEY_Q, "p": KEY_P,
	"f11": KEY_F11, "alt_enter": KEY_ENTER | KEY_MASK_ALT,
}


func _ready() -> void:
	var driver := Driver.new()
	driver.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(driver)


class Driver extends Node:
	var _folder := ""

	func _ready() -> void:
		Save.persistent = false
		Save.data = Save.DEFAULTS.duplicate(true)
		Save.data.settings.lang = "pt_BR"
		TranslationServer.set_locale("pt_BR")
		var script := ""
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("pasta="):
				_folder = arg.trim_prefix("pasta=")
			elif arg.begins_with("roteiro="):
				script = arg.trim_prefix("roteiro=")
		await get_tree().process_frame
		for step in script.split(";", false):
			var parts := step.strip_edges().split(":")
			await _do(parts[0], parts.slice(1))
		get_tree().quit()

	func _do(verb: String, args: PackedStringArray) -> void:
		var first := args[0] if not args.is_empty() else ""
		match verb:
			"ir": Game.go(first)
			"fase": Game.start_level(int(first))
			"infinito":
				Game.start_endless()
				Game.run.round_number = int(first)
				Game.run.trouble = args[1] if args.size() > 1 else ""
			"pontos": Party.now.add_score(int(first), Party.now.players[0].position + Vector2(0, -60))
			"relogio": Party.now.clock = first.to_float()
			"cascos": Party.now.cascos = int(first)
			"placar": Party.now.hud.visible = first == "1"
			"ajudas":
				Game.run = EndlessRun.new()
				Game.run.begin()
				for id in args.slice(1):
					Game.run.perks.append(id)
				Game.run.round_number = int(first)
				Game.run.finish_round(640, 9)
				Game.go("perks")
			"jogadores": Game.players = int(first)
			# aparelho:0:2 põe o jogador 1 no controle 2, com ou sem controle ligado.
			"aparelho": Controls.sources[int(first)] = int(args[1])
			"lang":
				Save.data.settings.lang = first
				TranslationServer.set_locale(first)
			"estrelas":
				# estrelas:3:1:2 grava 3 na fase 1, 1 na fase 2, 2 na fase 3.
				for i in args.size():
					Save.record(i, Game.players, int(args[i]), 200 + i * 130)
			"sabe": Save.data.seen[first] = true
			"seed":
				Party.fixed_seed = int(first)
				seed(int(first))
			"espera": await get_tree().create_timer(first.to_float()).timeout
			"tecla":
				for i in (int(args[1]) if args.size() > 1 else 1):
					_key(first, true)
					await get_tree().process_frame
					await get_tree().physics_frame
					_key(first, false)
					await get_tree().create_timer(0.12).timeout
			"segura":
				_key(first, true)
				await get_tree().create_timer(args[1].to_float()).timeout
				_key(first, false)
			"foto":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, first])
			"opcao": Save.set_setting(first, str_to_var(":".join(args.slice(1))))
			"perde_foco": get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			"janela":
				var window := get_window()
				print("%s: modo %d, janela %s, monitor %s, inteiro %s" % [first, window.mode, window.size, DisplayServer.screen_get_size(window.current_screen), window.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER])
			"recorde": print("%s: %s" % [first, JSON.stringify(Save.data.endless)])
			"diz":
				var scene := get_tree().current_scene
				var focus := get_viewport().gui_get_focus_owner()
				print("%s: cena %s, foco %s" % [first, scene.name if scene else "nenhuma", focus.get_class() + " " + str(focus.get("text")) if focus else "nenhum"])
			_: push_error("passo desconhecido: " + verb)

	func _key(id: String, down: bool) -> void:
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[id] & KEY_CODE_MASK
		event.keycode = KEYS[id] & KEY_CODE_MASK
		event.alt_pressed = KEYS[id] & KEY_MASK_ALT != 0
		event.pressed = down
		Input.parse_input_event(event)
