extends Node

signal batalha_iniciou(dado: DadoBatalha)
signal batalha_terminou(resultado: ResultadoBatalha)

const CENA_BATALHA_2D: PackedScene = preload("res://main/rpg_tatico/batalhas/batalha_2d.tscn")

var equipe: Array[DadoUnidade] = []
var flags: Dictionary = { } # pro jogo lembrar das batalhas que já foram vencidas

var cena_3d: Node
var batalha: Batalha2D
var dado_atual: DadoBatalha
var transicao_comeco_batalha := false
var transicao_fim_batalha := false


func _ready() -> void:
	equipe.append(preload("res://main/rpg_tatico/unidades/equipe/narciso/dados/dado_narciso.res"))


func tem_flag(id: StringName) -> bool:
	return flags.get(id, false)


func marcar_flag(id: StringName) -> void:
	flags[id] = true


func comecar_batalha(dado: DadoBatalha):
	if batalha != null or dado == null:
		return
	if transicao_comeco_batalha or transicao_fim_batalha:
		return

	transicao_comeco_batalha = true
	dado_atual = dado
	await Transicoes.escurecer()

	cena_3d = get_tree().current_scene
	suspender(cena_3d, true)

	batalha = CENA_BATALHA_2D.instantiate()
	batalha.setup(dado, equipe)
	batalha.terminou.connect(finalizar_batalha)
	get_tree().root.add_child(batalha)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	batalha_iniciou.emit(dado)

	await Transicoes.clarear()
	transicao_comeco_batalha = false


func finalizar_batalha(resultado: ResultadoBatalha) -> void:
	if transicao_fim_batalha:
		return
	transicao_fim_batalha = true
	await Transicoes.escurecer()

	batalha.queue_free()
	batalha = null

	suspender(cena_3d, false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	aplicar_resultado(resultado)
	batalha_terminou.emit(resultado)
	dado_atual = null

	await Transicoes.clarear()
	transicao_fim_batalha = false


func aplicar_resultado(resultado: ResultadoBatalha) -> void:
	if resultado.vitoria:
		if dado_atual.id != &"":
			marcar_flag(dado_atual.id)
	else:
		pass


func suspender(no: Node, suspenso: bool) -> void:
	if no == null:
		return
	if suspenso:
		no.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		no.process_mode = Node.PROCESS_MODE_INHERIT
	if "visible" in no:
		no.visible = not suspenso
