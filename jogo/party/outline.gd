class_name Outline
## Contorno colorido de quem está ao alcance da mão. Um material por jogador.

const SHADER := preload("res://party/outline.gdshader")

static var _ready_made: Array[ShaderMaterial] = []


static func of(player: int) -> ShaderMaterial:
	if _ready_made.is_empty():
		for color in Ui.PLAYER:
			var material := ShaderMaterial.new()
			material.shader = SHADER
			material.set_shader_parameter("line", color)
			_ready_made.append(material)
	return _ready_made[player]
