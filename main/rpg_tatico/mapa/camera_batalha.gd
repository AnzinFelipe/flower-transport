extends Node3D

# Pivô da câmera desliza até o alvo (o cursor).
@export var alvo: Node3D
@export var suavidade := 8.0 # maior = segue mais rápido

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if alvo != null:
		global_position = _destino() # começa já centralizada, sem deslizar


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if alvo == null:
		return
	global_position = global_position.lerp(_destino(), 1.0 - exp(-suavidade * delta))

func _destino() -> Vector3:
	var d := alvo.global_position
	d.y = global_position.y # só desliza no chão, mantém a altura do pivô
	return d
