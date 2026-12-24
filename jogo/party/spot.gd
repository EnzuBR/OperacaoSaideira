class_name Spot
extends Marker2D
## Lugar onde um convidado fica. Sentado, o corpo some atrás da mesa ou do encosto.

@export var seated := false
@export var look_up := false
## Quantos pixels o corpo desce quando está sentado.
@export var lower := 9.0

var taken: Guest


func _ready() -> void:
	add_to_group("lugar")
