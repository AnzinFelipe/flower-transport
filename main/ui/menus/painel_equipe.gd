class_name PainelEquipe
extends HBoxContainer

@onready var membros: VBoxContainer = %Membros
@onready var nome_unidade: Label = %Nome
@onready var stats: Label = %Stats
@onready var contador: Label = %Contador
@onready var lista_flores: VBoxContainer = %ListaFlores
@onready var aviso: Label = %Aviso

var unidade_atual: DadoUnidade
var grupo := ButtonGroup.new()


func atualizar() -> void:
	limpar(membros)

	if GameManager.equipe.is_empty():
		nome_unidade.text = "Nenhum membro na equipe."
		stats.text = ""
		contador.text = ""
		limpar(lista_flores)
		return

	for unidade in GameManager.equipe:
		var botao := Button.new()
		botao.text = unidade.nome
		botao.toggle_mode = true
		botao.button_group = grupo
		botao.pressed.connect(selecionar.bind(unidade))
		membros.add_child(botao)

	if unidade_atual == null or not unidade_atual in GameManager.equipe:
		unidade_atual = GameManager.equipe[0]
	selecionar(unidade_atual)


func selecionar(unidade: DadoUnidade) -> void:
	unidade_atual = unidade
	var indice := GameManager.equipe.find(unidade)
	(membros.get_child(indice) as Button).set_pressed_no_signal(true)

	nome_unidade.text = unidade.nome
	stats.text = "Vida %d   Ataque %d   Defesa %d   Flora %d" % [
		unidade.vida,
		unidade.ataque,
		unidade.defesa,
		unidade.flora,
	]
	reconstruir_flores()


func reconstruir_flores() -> void:
	limpar(lista_flores)
	aviso.text = ""
	var equipadas := GameManager.flores_do_membro(unidade_atual)

	for flor in flores_disponiveis():
		var caixa := CheckButton.new()
		caixa.text = "%s   (dano %d, custo %d)" % [flor.nome, flor.dano, flor.custo_flora]
		caixa.set_pressed_no_signal(equipadas.has(flor))
		caixa.toggled.connect(alterou.bind(flor, caixa))
		lista_flores.add_child(caixa)

	atualizar_contador()


func flores_disponiveis() -> Array[DadoFlor]:
	var lista: Array[DadoFlor] = []
	for flor in GameManager.flores.keys():
		lista.append(flor)
	for flor in GameManager.flores_do_membro(unidade_atual):
		if not lista.has(flor):
			lista.append(flor)
	return lista


func alterou(ligado: bool, flor: DadoFlor, caixa: CheckButton) -> void:
	if ligado:
		if not GameManager.equipar_flor_membro(unidade_atual, flor):
			caixa.set_pressed_no_signal(false) # desfaz a marcação
			aviso.text = "Sem espaço. Desequipe outra flor primeiro."
			return
	else:
		GameManager.desequipar_flor_membro(unidade_atual, flor)
	aviso.text = ""
	atualizar_contador()


func atualizar_contador() -> void:
	contador.text = "Flores equipadas: %d/%d" % [
		GameManager.flores_do_membro(unidade_atual).size(),
		unidade_atual.quantidade_flores,
	]


func limpar(container: Container) -> void:
	for filho in container.get_children():
		container.remove_child(filho)
		filho.queue_free()
