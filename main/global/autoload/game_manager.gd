extends Node

signal batalha_iniciou(dado: DadoBatalha)
signal batalha_terminou(resultado: ResultadoBatalha)

const CENA_BATALHA_2D: PackedScene = preload("res://main/rpg_tatico/batalhas/batalha_2d.tscn")

var equipe: Array[DadoUnidade] = []

var cena_3d: Node
var batalha: Node


func _ready() -> void:
	equipe.append(preload("res://main/rpg_tatico/unidades/equipe/narciso/dados/dado_narciso.res"))


func comecar_batalha(dado: DadoBatalha):
	if batalha == null and dado != null:
		cena_3d = get_tree().current_scene
		suspender(cena_3d, true)

		batalha = CENA_BATALHA_2D.instantiate()
		batalha.setup(dado, equipe)
		batalha.terminou.connect(finalizar_batalha)
		get_tree().root.add_child(batalha)

		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		batalha_iniciou.emit(dado)


func finalizar_batalha(resultado: ResultadoBatalha) -> void:
	batalha.queue_free()
	batalha = null

	suspender(cena_3d, false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	batalha_terminou.emit(resultado)


func suspender(no: Node, suspenso: bool) -> void:
	if no != null:
		if suspenso:
			no.process_mode = Node.PROCESS_MODE_DISABLED
		else:
			no.process_mode = Node.PROCESS_MODE_INHERIT
	if "visible" in no:
		no.visible = not suspenso
