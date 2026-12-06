class_name PainelEquipe
extends HBoxContainer

@onready var membros: VBoxContainer = %Membros
@onready var nome_unidade: Label = %Nome
@onready var stats: Label = %Stats
@onready var pagina_slots: VBoxContainer = %PaginaSlots
@onready var slots_container: GridContainer = %Slots
@onready var pagina_opcoes: VBoxContainer = %PaginaOpcoes
@onready var titulo_opcoes: Label = %TituloOpcoes
@onready var opcoes: VBoxContainer = %Opcoes
@onready var botao_voltar: Button = %Voltar

var unidade_atual: DadoUnidade
var slot_atual := 0
var escolhendo := false
var grupo_membros := ButtonGroup.new()
var botoes_slots: Array[Button] = []


func _ready() -> void:
	botao_voltar.pressed.connect(voltar_para_slots)


func atualizar() -> void:
	limpar(membros)
	mostrar_pagina_slots()

	if GameManager.equipe.is_empty():
		nome_unidade.text = "Nenhum membro na equipe."
		stats.text = ""
		limpar(slots_container)
		return

	for unidade in GameManager.equipe:
		var botao := Button.new()
		botao.text = unidade.nome
		botao.toggle_mode = true
		botao.theme_type_variation = &"ItemLista"
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.button_group = grupo_membros
		botao.pressed.connect(selecionar.bind(unidade))
		botao.mouse_entered.connect(focar_com_mouse.bind(botao))
		membros.add_child(botao)

	if unidade_atual == null or not unidade_atual in GameManager.equipe:
		unidade_atual = GameManager.equipe[0]
	selecionar(unidade_atual)


func selecionar(unidade: DadoUnidade) -> void:
	unidade_atual = unidade
	slot_atual = 0
	mostrar_pagina_slots()

	var indice = GameManager.equipe.find(unidade)
	(membros.get_child(indice) as Button).set_pressed_no_signal(true)

	nome_unidade.text = unidade.nome
	stats.text = "Vida %d    Ataque %d    Defesa %d    Flora %d" % [
		unidade.vida,
		unidade.ataque,
		unidade.defesa,
		unidade.flora,
	]
	reconstruir_slots()


func reconstruir_slots() -> void:
	limpar(slots_container)
	botoes_slots.clear()
	var slots = GameManager.slots_do_membro(unidade_atual)

	for i in slots.size():
		var botao := Button.new()
		botao.custom_minimum_size = Vector2(180, 52)
		botao.theme_type_variation = &"ItemLista"
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.text = texto_slot(i, slots[i])
		botao.pressed.connect(escolher_slot.bind(i))
		botao.mouse_entered.connect(focar_com_mouse.bind(botao))
		slots_container.add_child(botao)
		botoes_slots.append(botao)


func texto_slot(indice: int, flor: DadoFlor) -> String:
	return "%d   %s" % [indice + 1, flor.nome if flor != null else "— vazio —"]


func escolher_slot(indice: int) -> void:
	slot_atual = indice
	reconstruir_opcoes()
	mostrar_pagina_opcoes()
	var primeiro := MenuLateral.primeiro_focavel(pagina_opcoes)
	if primeiro != null:
		primeiro.grab_focus()


func reconstruir_opcoes() -> void:
	limpar(opcoes)
	var slots = GameManager.slots_do_membro(unidade_atual)
	titulo_opcoes.text = "Flores para o espaço %d:" % (slot_atual + 1)

	if slots[slot_atual] != null:
		var esvaziar := Button.new()
		esvaziar.text = "Esvaziar espaço"
		esvaziar.theme_type_variation = &"ItemLista"
		esvaziar.alignment = HORIZONTAL_ALIGNMENT_LEFT
		esvaziar.add_theme_color_override("font_color", Color(0.949, 0.655, 0.765))
		esvaziar.pressed.connect(equipar.bind(null))
		opcoes.add_child(esvaziar)

	var disponiveis := flores_disponiveis()
	if disponiveis.is_empty():
		var aviso := Label.new()
		aviso.text = "Nenhuma flor no inventário."
		aviso.theme_type_variation = &"TextoPainel"
		opcoes.add_child(aviso)

	for flor in disponiveis:
		var total: int = GameManager.flores[flor]
		var livres = GameManager.quantidade_livre(flor)
		var botao := Button.new()
		botao.theme_type_variation = &"ItemLista"
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		botao.text = "%s   ·   dano %d   ·   custo %d   ·   livres %d/%d" % [
			flor.nome,
			flor.dano,
			flor.custo_flora,
			livres,
			total,
		]
		if flor == slots[slot_atual]:
			botao.text += "   [neste espaço]"
			botao.disabled = true
		elif livres <= 0:
			botao.text += "   [todas em uso]"
			botao.disabled = true
		else:
			botao.pressed.connect(equipar.bind(flor))
		opcoes.add_child(botao)


func equipar(flor: DadoFlor) -> void:
	GameManager.equipar_no_slot(unidade_atual, slot_atual, flor)
	voltar_para_slots()


func flores_disponiveis() -> Array[DadoFlor]:
	var lista: Array[DadoFlor] = []
	for flor in GameManager.flores.keys():
		if GameManager.flores[flor] > 0:
			lista.append(flor)
	lista.sort_custom(
		func(a: DadoFlor, b: DadoFlor):
			return a.nome < b.nome,
	)
	return lista


func mostrar_pagina_slots() -> void:
	escolhendo = false
	pagina_slots.visible = true
	pagina_opcoes.visible = false


func mostrar_pagina_opcoes() -> void:
	escolhendo = true
	pagina_slots.visible = false
	pagina_opcoes.visible = true


func voltar_para_slots() -> void:
	mostrar_pagina_slots()
	reconstruir_slots()
	botoes_slots[slot_atual].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if escolhendo and is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		voltar_para_slots()
		get_viewport().set_input_as_handled()


func focar_com_mouse(botao: Control) -> void:
	botao.grab_focus()


func limpar(container: Container) -> void:
	for filho in container.get_children():
		container.remove_child(filho)
		filho.queue_free()
