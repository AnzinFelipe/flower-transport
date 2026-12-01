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

@onready var pcam: PhantomCamera3D = %PhantomCamera3D
@onready var visual: Node3D = %MeshInstance3D

var estado: Estado = Estado.LIVRE
var sensibilidade_mouse: float = 0.002
var giro_horizontal: float = 0.0
var giro_vertical: float = 0.0


func _ready() -> void:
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
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif estado == Estado.DIALOGO:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Vector2.ZERO

	if estado == Estado.LIVRE:
		if Input.is_action_just_pressed("pular") and is_on_floor():
			velocity.y = JUMP_VELOCITY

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

		var angulo := atan2(-direction.x, -direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, angulo, VELOCIDADE_GIRO * delta)
	else:
		velocity.x = lerpf(velocity.x, 0.0, RETARDO * delta)
		velocity.z = lerpf(velocity.z, 0.0, RETARDO * delta)

	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if estado == Estado.LIVRE:
		if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			giro_horizontal -= event.screen_relative.x * sensibilidade_mouse
			giro_vertical -= event.screen_relative.y * sensibilidade_mouse
			giro_vertical = clampf(giro_vertical, deg_to_rad(-35), deg_to_rad(20))
			atualizar_camera()


func atualizar_camera() -> void:
	pcam.set_third_person_rotation_degrees(
		Vector3(rad_to_deg(giro_vertical), rad_to_deg(giro_horizontal), 0.0)
	)


func _input(_event: InputEvent) -> void:
	if estado == Estado.LIVRE:
		if Input.is_action_just_pressed("ui_cancel"):
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

		if Input.is_action_just_pressed("botao_esq_mouse"):
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
