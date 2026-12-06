class_name Batalha3D
extends Area3D

@export var batalha: DadoBatalha

@export var dica: String = "Aperte {interagir} para entrar na batalha"

@onready var texto: Label3D = %Texto

var player_no_alcance = false


func _ready() -> void:
	atualizar_dica()
	Controles.dispositivo_mudou.connect(atualizar_dica.unbind(1))


func _unhandled_input(event: InputEvent) -> void:
	if player_no_alcance and event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		GameManager.comecar_batalha(batalha)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		player_no_alcance = true
		texto.visible = true


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		player_no_alcance = false
		texto.visible = false


func atualizar_dica() -> void:
	texto.text = Controles.formatar(dica)
