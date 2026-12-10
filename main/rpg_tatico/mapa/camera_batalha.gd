extends Node3D

# Pivô da câmera desliza até o alvo (o cursor) e gira 90° com Q / E..
@export var alvo: Node3D
@export var suavidade := 8.0 # maior = segue mais rápido
@export var tempo_giro := 0.25 # segundos para completar um giro de 90°

var _giro_alvo := 0.0 # ângulo (em Y) que o pivô está buscando
var _giro_atual := 0.0 # ângulo mostrado agora; nunca "dá a volta" como o rotation.y
var _tween_giro: Tween

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_giro_atual = rotation.y # parte do ângulo que está na cena
	_giro_alvo = _giro_atual # parte do ângulo que está na cena
	if alvo != null:
		global_position = _destino() # começa já centralizada, sem deslizar


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_action_just_pressed(&"girar_camera_esquerda"):
		girar(-1) # Q: câmera dá a volta no sentido horário (visto de cima)
	elif Input.is_action_just_pressed(&"girar_camera_direita"):
		girar(1) # E: sentido anti-horário
	
	if alvo == null:
		return
	global_position = global_position.lerp(_destino(), 1.0 - exp(-suavidade * delta))

## Gira o pivô 90° para um lado (1 = anti-horário, -1 = horário).
func girar(sentido: int) -> void:
	_giro_alvo += deg_to_rad(90.0) * sentido
	if _tween_giro != null:
		_tween_giro.kill() # apertou de novo no meio do giro: emenda no próximo
	
	# Tira as voltas completas dos dois ângulos juntos: a câmera não se mexe,
	# mas os valores ficam sempre perto de 0–360°.
	var voltas := floorf(_giro_atual / TAU) * TAU
	_giro_atual -= voltas
	_giro_alvo -= voltas
	
	_tween_giro = create_tween()
	_tween_giro.tween_method(_aplicar_giro, _giro_atual, _giro_alvo, tempo_giro) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _aplicar_giro(angulo: float) -> void:
	_giro_atual = angulo
	rotation.y = angulo

func _destino() -> Vector3:
	var d := alvo.global_position
	d.y = global_position.y # só desliza no chão, mantém a altura do pivô
	return d
