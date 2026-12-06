class_name Npc
extends StaticBody3D

@export var dialogo: DialogueResource
@export var inicio_dialogo: String = "start"
@export var missao: DadoMissao

@export var dica: String = "Aperte {interagir} para começar o diálogo"

@onready var texto: Label3D = %Texto

var player_no_alcance := false
var falando := false


func _ready() -> void:
	texto.visible = false
	atualizar_dica()
	Controles.dispositivo_mudou.connect(atualizar_dica.unbind(1))


func _unhandled_input(event: InputEvent) -> void:
	if player_no_alcance and not falando and event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		iniciar_dialogo()


func iniciar_dialogo() -> void:
	if dialogo != null:
		falando = true
		texto.visible = false
		DialogueManager.show_dialogue_balloon(dialogo, inicio_dialogo, [self])
		await DialogueManager.dialogue_ended
		falando = false
		texto.visible = player_no_alcance


func aceitar_missao() -> void:
	GameManager.definir_missao(missao)


func concluir_missao() -> void:
	if GameManager.missao_atual == missao:
		GameManager.tirar_missao()


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body is Player:
		player_no_alcance = true
		texto.visible = true


func _on_area_3d_body_exited(body: Node3D) -> void:
	if body is Player:
		player_no_alcance = false
		texto.visible = false


func atualizar_dica() -> void:
	texto.text = Controles.formatar(dica)
