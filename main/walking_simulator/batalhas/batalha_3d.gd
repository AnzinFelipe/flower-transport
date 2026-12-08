class_name Batalha3D
extends Area3D

@export var batalha: DadoBatalha

@export var dica: String = "Aperte {interagir} para entrar na batalha"

@onready var texto: Label3D = %Texto
@onready var luz: OmniLight3D = %Luz

var tempo := 0.0
var player_no_alcance = false
var intensidade_alvo := 1.0


func _ready() -> void:
	atualizar_dica()
	Controles.dispositivo_mudou.connect(atualizar_dica.unbind(1))


func _process(delta: float) -> void:
	tempo += delta
	var pulso := 0.5 + 0.5 * sin(tempo * 2.5)
	var energia := lerpf(1.0, 2.0, pulso) * intensidade_alvo
	luz.light_energy = lerpf(luz.light_energy, energia, 8.0 * delta)


func _unhandled_input(event: InputEvent) -> void:
	if player_no_alcance and event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		GameManager.comecar_batalha(batalha)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		intensidade_alvo = 1.6
		player_no_alcance = true
		texto.visible = true


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		intensidade_alvo = 1.0
		player_no_alcance = false
		texto.visible = false


func atualizar_dica() -> void:
	texto.text = Controles.formatar(dica)
