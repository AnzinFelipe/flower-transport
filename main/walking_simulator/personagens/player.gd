class_name Player
extends CharacterBody3D

enum Estado {
	LIVRE,
	DIALOGO,
}

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const ACELERACAO = 10.0
const RETARDO = 12.0
const VELOCIDADE_GIRO = 12.0
const GIRO_CONTROLE_H = 3.2
const GIRO_CONTROLE_V = 2.0

@onready var pcam: PhantomCamera3D = %PhantomCamera3D
@onready var visual: Node3D = %MeshInstance3D

var estado: Estado = Estado.LIVRE
var sensibilidade_mouse: float = 0.002
var giro_horizontal: float = 0.0
var giro_vertical: float = 0.0
var inverter_y_controle := false
var segurando_pulo := false

@export var modelo: PackedScene
@export var escala_modelo := 0.58 # Narciso: 2,92 no Blender → 1,69 m

const ANIM_PARADO := &"Pose_Parado"
const ANIM_ANDAR := &"Anim_Andar"
const ANIM_PULAR := &"Anim_Pular"
const ANIM_CONVERSAR := &"Anim_Conversar"
const ANIM_CONCORDAR := &"Anim_Concordar"
const PULO_DECOLAGEM := 0.46 # s no Anim_Pular: momento em que o Narciso sai do chão
const PULO_POUSO := 1.04 # s: momento em que ele toca o chão de novo
const PULO_QUEDA := 0.88 # s: pose de descida, usada ao cair sem pular

var _no_ar_anim := false # a animação de ar já está tocando

var visual_animado: ModeloAnimado
var _tempo_no_ar := 0.0


func _ready() -> void:
	if modelo != null:
		visual_animado = ModeloAnimado.montar(
			visual, modelo, escala_modelo, [ANIM_PARADO, ANIM_ANDAR, ANIM_CONVERSAR]
		)
		visual_animado.ignorar_altura_do_root(ANIM_PULAR)
	atualizar_camera()
	mudar_estado(Estado.LIVRE)
	DialogueManager.dialogue_started.connect(
		func(_r):
			mudar_estado(Estado.DIALOGO),
	)
	DialogueManager.dialogue_ended.connect(
		func(_r):
			mudar_estado(Estado.LIVRE),
	)


func mudar_estado(novo: Estado) -> void:
	estado = novo
	if estado == Estado.LIVRE:
		segurando_pulo = Input.is_action_pressed("pular")
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif estado == Estado.DIALOGO:
		Controles.liberar_mouse()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("pular") and is_on_floor() and not segurando_pulo:
		velocity.y = JUMP_VELOCITY
		_comecar_pulo()

	var input_dir := Vector2.ZERO

	if estado == Estado.LIVRE:
		if segurando_pulo and not Input.is_action_pressed("pular"):
			segurando_pulo = false
		if Input.is_action_just_pressed("pular") and is_on_floor() and not segurando_pulo:
			velocity.y = JUMP_VELOCITY

		girar_camera_controle(delta)

		input_dir = Input.get_vector(
			"andar_esquerda",
			"andar_direita",
			"andar_frente",
			"andar_tras",
		)

	var giro_h_basis := Basis(Vector3.UP, giro_horizontal)
	var direction := (giro_h_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction:
		velocity.x = lerpf(velocity.x, direction.x * SPEED, ACELERACAO * delta)
		velocity.z = lerpf(velocity.z, direction.z * SPEED, ACELERACAO * delta)

		# A direção é do mundo, mas a rotação do visual é local ao Player (que pode estar girado no mapa).
		var direcao_local := global_basis.inverse() * direction
		var angulo := atan2(-direcao_local.x, -direcao_local.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, angulo, VELOCIDADE_GIRO * delta)
	else:
		velocity.x = lerpf(velocity.x, 0.0, RETARDO * delta)
		velocity.z = lerpf(velocity.z, 0.0, RETARDO * delta)

	move_and_slide()
	_atualizar_animacao(delta)


func _unhandled_input(event: InputEvent) -> void:
	if estado == Estado.LIVRE:
		if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			giro_horizontal -= event.screen_relative.x * sensibilidade_mouse
			giro_vertical -= event.screen_relative.y * sensibilidade_mouse
			giro_vertical = clampf(giro_vertical, deg_to_rad(-35), deg_to_rad(20))
			atualizar_camera()


func girar_camera_controle(delta: float) -> void:
	var olhar := Input.get_vector("olhar_esquerda", "olhar_direita", "olhar_cima", "olhar_baixo")
	if olhar == Vector2.ZERO:
		return
	if inverter_y_controle:
		olhar.y = -olhar.y
	giro_horizontal -= olhar.x * GIRO_CONTROLE_H * delta
	giro_vertical -= olhar.y * GIRO_CONTROLE_V * delta
	giro_vertical = clampf(giro_vertical, deg_to_rad(-35), deg_to_rad(20))
	atualizar_camera()


func atualizar_camera() -> void:
	pcam.set_third_person_rotation_degrees(
		Vector3(rad_to_deg(giro_vertical), rad_to_deg(giro_horizontal), 0.0)
	)


func virar_para(ponto: Vector3, duracao := 0.25) -> void:
	var direcao := to_local(ponto)
	direcao.y = 0.0
	if direcao.length_squared() < 0.0001:
		return
	var angulo := atan2(-direcao.x, -direcao.z)
	var destino := visual.rotation.y + wrapf(angulo - visual.rotation.y, -PI, PI)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(
		visual,
		"rotation:y",
		destino,
		duracao,
	)

func _comecar_pulo() -> void:
	if visual_animado == null:
		return
	# Faz o trecho "no ar" da animação durar o mesmo que o voo da física.
	var tempo_de_voo := 2.0 * JUMP_VELOCITY / get_gravity().length()
	var velocidade := (PULO_POUSO - PULO_DECOLAGEM) / tempo_de_voo
	visual_animado.tocar_trecho(ANIM_PULAR, PULO_DECOLAGEM, velocidade)
	_no_ar_anim = true


func _atualizar_animacao(delta: float) -> void:
	if visual_animado == null:
		return
	_tempo_no_ar = 0.0 if is_on_floor() else _tempo_no_ar + delta
	var movendo := Vector2(velocity.x, velocity.z).length() > 0.5

	if estado == Estado.DIALOGO:
		visual_animado.tocar(ANIM_CONVERSAR)
		return

	if _no_ar_anim:
		if is_on_floor(): # tocou o chão
			_no_ar_anim = false
			if movendo:
				visual_animado.tocar(ANIM_ANDAR)
			else:
				visual_animado.tocar_uma_vez(ANIM_PULAR, PULO_POUSO) # aterrissa e levanta
		return

	if _tempo_no_ar > 0.15: # caiu de um degrau sem pular
		_no_ar_anim = true
		visual_animado.tocar_trecho(ANIM_PULAR, PULO_QUEDA, 0.0) # congela na pose de descida
		return

	if movendo:
		visual_animado.parar_especial() # andar interrompe a aterrissagem
		visual_animado.tocar(ANIM_ANDAR)
	else:
		visual_animado.tocar(ANIM_PARADO)


## Chamado pelos diálogos (através do NPC) para o Narciso concordar com a cabeça.
func concordar() -> void:
	if visual_animado != null:
		visual_animado.tocar_uma_vez(ANIM_CONCORDAR)
