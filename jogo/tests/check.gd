extends Node
## Carrega todos os scripts e cenas do projeto e avisa o que não abre.
## Uso: godot --headless --path jogo res://tests/check.tscn


func _ready() -> void:
	var broken := 0
	var total := 0
	for path in _files("res://"):
		total += 1
		var resource: Resource = load(path)
		var good := resource != null
		if resource is GDScript:
			good = resource.can_instantiate()
		elif resource is PackedScene:
			good = resource.can_instantiate()
		if not good:
			broken += 1
			print("QUEBRADO ", path)
	print("CHECK %s: %d arquivos, %d com problema" % ["OK" if broken == 0 else "FALHOU", total, broken])
	get_tree().quit(mini(broken, 1))


func _files(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tscn", "tres"]:
			found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		if not sub.begins_with(".") and sub != "build":
			found.append_array(_files(folder.path_join(sub)))
	return found
