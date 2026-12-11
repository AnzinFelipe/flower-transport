extends Node

signal inventario_mudou
signal batalha_iniciou(dado: DadoBatalha)
signal batalha_terminou(resultado: ResultadoBatalha)
signal missao_mudou(missao: DadoMissao)
signal missao_finalizada(missao: DadoMissao)
signal equipe_mudou

enum EstadoMissao {
	NAO_INICIADA,
	ATIVA,
	CONCLUIDA,
}

const CENA_BATALHA_2D: PackedScene = preload("res://main/rpg_tatico/batalhas/batalha_2d.tscn")

var equipe: Array[DadoUnidade] = []
var batalhas_vencidas: Dictionary = { } # pro jogo lembrar das batalhas que já foram vencidas
var flores: Dictionary = { } # flores que o player tem
var flores_equipadas: Dictionary = { } # flores equipadas por cada integrante da equipe
var itens_chave: Array[DadoItemChave] = [] # itens-chave que o player tem

var cena_3d: Node
var batalha: Batalha2D
var dado_atual: DadoBatalha
var transicao_comeco_batalha := false
var transicao_fim_batalha := false
var missao_atual: DadoMissao
var estado_missoes: Dictionary = { }
var conversas: Dictionary = { } # pro jogo lembrar se já conversou ou não com o npc


func _ready() -> void:
	criar_equipe()


func novo_jogo() -> void:
	if batalha != null:
		batalha.queue_free()
	batalha = null
	cena_3d = null
	dado_atual = null
	transicao_comeco_batalha = false
	transicao_fim_batalha = false

	batalhas_vencidas.clear()
	flores.clear()
	flores_equipadas.clear()
	itens_chave.clear()
	estado_missoes.clear()
	conversas.clear()
	missao_atual = null

	equipe.clear()
	criar_equipe()


func criar_equipe() -> void:
	equipe.append(preload("res://main/rpg_tatico/unidades/equipe/narciso/dados/dado_narciso.res"))
	equipe.append(preload("res://main/rpg_tatico/unidades/equipe/edoras/dados/dado_edoras.res"))
	equipe.append(preload("res://main/rpg_tatico/unidades/equipe/lumenil/dados/dado_lumenil.res"))
	equipe.append(preload("res://main/rpg_tatico/unidades/equipe/roderick/dados/dado_roderick.res"))
	adicionar_flor_inv(preload("res://main/itens/flores/dados/dado_alecrim_brejo.tres"))
	adicionar_flor_inv(preload("res://main/itens/flores/dados/dado_escudeira.tres"))
	adicionar_flor_inv(preload("res://main/itens/flores/dados/dado_giralua.tres"))
	adicionar_flor_inv(preload("res://main/itens/flores/dados/dado_lirio_vale.tres"))
	adicionar_flor_inv(preload("res://main/itens/flores/dados/dado_sabre_crepusculo.tres"))
	adicionar_flor_inv(preload("res://main/itens/flores/dados/dado_zefirante.tres"))
	for membro in equipe:
		slots_do_membro(membro)


func foi_vencida(id: StringName) -> bool: # vê se a batalha foi vencida
	return batalhas_vencidas.get(id, false)


func marcar_como_vencida(id: StringName) -> void: # marca batalha como vencida
	batalhas_vencidas[id] = true


func criar_batalha(dado: DadoBatalha) -> Batalha2D:
	var nova_batalha := CENA_BATALHA_2D.instantiate() as Batalha2D
	nova_batalha.setup(dado, equipe)
	nova_batalha.terminou.connect(finalizar_batalha)
	nova_batalha.pedir_reinicio.connect(reiniciar_batalha)
	get_tree().root.add_child(nova_batalha)
	return nova_batalha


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

	batalha = criar_batalha(dado)

	Controles.liberar_mouse()
	batalha_iniciou.emit(dado)

	await Transicoes.clarear()
	transicao_comeco_batalha = false


func finalizar_batalha(resultado: ResultadoBatalha) -> void:
	if transicao_fim_batalha or transicao_comeco_batalha:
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


func reiniciar_batalha() -> void:
	if batalha == null or transicao_comeco_batalha or transicao_fim_batalha:
		return

	transicao_comeco_batalha = true
	await Transicoes.escurecer()

	batalha.queue_free()
	batalha = criar_batalha(dado_atual)

	Controles.liberar_mouse()
	await Transicoes.clarear()
	transicao_comeco_batalha = false


func calcular_recompensas(dado: DadoBatalha) -> Dictionary:
	var primeira_vez := dado.id == &"" or not foi_vencida(dado.id)
	var flores_dadas: Array[DadoFlor] = []
	var itens_dados: Array[DadoItemChave] = []

	if primeira_vez:
		flores_dadas.assign(dado.flores_recompensa)
		for item in dado.itens_chave_recompensa:
			if not tem_item_chave(item.id):
				itens_dados.append(item)

	return { "primeira_vez": primeira_vez, "flores": flores_dadas, "itens_chave": itens_dados }


func aplicar_resultado(resultado: ResultadoBatalha) -> void:
	if resultado.fugiu:
		return
	if resultado.vitoria:
		var recompensas := calcular_recompensas(dado_atual)
		for flor in recompensas["flores"]:
			adicionar_flor_inv(flor)
		for item in recompensas["itens_chave"]:
			adicionar_item_chave(item)

		if dado_atual.id != &"":
			marcar_como_vencida(dado_atual.id)
	else:
		#Aqui o game over
		pass


func adicionar_flor_inv(flor: DadoFlor, quantidade := 1) -> void:
	flores[flor] = flores.get(flor, 0) + quantidade
	inventario_mudou.emit()


func quantidade_equipada(flor: DadoFlor) -> int:
	var total := 0
	for unidade in equipe:
		total += slots_do_membro(unidade).count(flor)
	return total


func quantidade_livre(flor: DadoFlor) -> int:
	return flores.get(flor, 0) - quantidade_equipada(flor)


func slots_do_membro(unidade: DadoUnidade) -> Array[DadoFlor]:
	if not flores_equipadas.has(unidade):
		var novos: Array[DadoFlor] = []
		novos.resize(unidade.quantidade_flores)
		for i in mini(unidade.flores.size(), unidade.quantidade_flores):
			novos[i] = unidade.flores[i]
			flores[unidade.flores[i]] = flores.get(unidade.flores[i], 0) + 1
		flores_equipadas[unidade] = novos

	var slots: Array[DadoFlor] = flores_equipadas[unidade]
	if slots.size() != unidade.quantidade_flores:
		slots.resize(unidade.quantidade_flores)
	return slots


func flores_do_membro(unidade: DadoUnidade) -> Array[DadoFlor]:
	var lista: Array[DadoFlor] = []
	for flor in slots_do_membro(unidade):
		if flor != null:
			lista.append(flor)
	return lista


func equipar_no_slot(unidade: DadoUnidade, indice: int, flor: DadoFlor) -> bool:
	var slots := slots_do_membro(unidade)
	if indice < 0 or indice >= slots.size():
		return false
	if flor != null and flor != slots[indice] and quantidade_livre(flor) <= 0:
		return false
	slots[indice] = flor
	equipe_mudou.emit()
	return true


func adicionar_item_chave(item: DadoItemChave) -> void:
	if tem_item_chave(item.id):
		return
	itens_chave.append(item)
	inventario_mudou.emit()


func tem_item_chave(id: StringName) -> bool:
	for item in itens_chave:
		if item.id == id:
			return true
	return false


func remover_item_chave(id: StringName) -> void:
	for i in itens_chave.size():
		if itens_chave[i].id == id:
			itens_chave.remove_at(i)
			inventario_mudou.emit()
			return


func suspender(
	no: Node,
	suspenso: bool,
) -> void: # pausa o 3D para voltar de onde tava depois da batalha
	if no == null:
		return
	if suspenso:
		no.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		no.process_mode = Node.PROCESS_MODE_INHERIT
	if "visible" in no:
		no.visible = not suspenso


func definir_missao(missao: DadoMissao) -> void:
	missao_atual = missao
	missao_mudou.emit(missao)


func tirar_missao() -> void:
	definir_missao(null)


func estado_missao(id: StringName) -> EstadoMissao:
	return estado_missoes.get(id, EstadoMissao.NAO_INICIADA)


func missao_ativa(id: StringName) -> bool:
	return estado_missao(id) == EstadoMissao.ATIVA


func missao_concluida(id: StringName) -> bool:
	return estado_missao(id) == EstadoMissao.CONCLUIDA


func aceitar_missao(missao: DadoMissao) -> void:
	if missao == null or estado_missao(missao.id) != EstadoMissao.NAO_INICIADA:
		return
	estado_missoes[missao.id] = EstadoMissao.ATIVA
	definir_missao(missao)


func pode_concluir(missao: DadoMissao) -> bool:
	if missao == null or not missao_ativa(missao.id):
		return false
	return missao.item_necessario == null or tem_item_chave(missao.item_necessario.id)


func concluir_missao(missao: DadoMissao) -> void:
	if not pode_concluir(missao):
		return
	if missao.item_necessario != null:
		remover_item_chave(missao.item_necessario.id)
	estado_missoes[missao.id] = EstadoMissao.CONCLUIDA
	if missao_atual == missao:
		tirar_missao()
	missao_finalizada.emit(missao)


func ja_conversou(id_npc: StringName) -> bool:
	return conversas.get(id_npc, false)


func marcar_conversa(id_npc: StringName) -> void:
	conversas[id_npc] = true


func pode_pausar() -> bool:
	return batalha == null and not transicao_comeco_batalha and not transicao_fim_batalha
