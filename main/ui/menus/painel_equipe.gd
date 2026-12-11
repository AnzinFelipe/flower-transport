class_name PainelEquipe
extends HBoxContainer

@onready var membros: VBoxContainer = %Membros
@onready var nome_unidade: Label = %Nome
@onready var stats: RichTextLabel = %Stats
@onready var retrato: TextureRect = %Retrato
@onready var ataques: GridContainer = %Ataques
@onready var detalhe: Control = %Detalhe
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
var balao := BalaoDescricao.new()


func _ready() -> void:
	botao_voltar.pressed.connect(voltar_para_slots)
	montar_secoes()
	add_child(balao)
	get_viewport().gui_focus_changed.connect(
		func(_novo: Control):
			balao.esconder(),
	)
	visibility_changed.connect(balao.esconder)


func montar_secoes() -> void:
	if ataques.get_parent() != pagina_slots:
		ataques.reparent(pagina_slots)
	var ordem: Array[Control] = [
		criar_secao("Ataques:"),
		ataques,
		criar_secao("Flores armazenadas:"),
		slots_container,
	]
	for no in ordem:
		if no.get_parent() == null:
			pagina_slots.add_child(no)
		pagina_slots.move_child(no, -1)
	titulo_opcoes.theme_type_variation = &"TituloPainel"
	titulo_opcoes.add_theme_font_size_override("font_size", 22)


func criar_secao(texto: String) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.custom_minimum_size.y = 40
	linha.add_theme_constant_override("separation", 12)
	var titulo := Label.new()
	titulo.text = texto
	titulo.theme_type_variation = &"TituloPainel"
	titulo.add_theme_font_size_override("font_size", 22)
	titulo.size_flags_vertical = Control.SIZE_SHRINK_END
	var separador := HSeparator.new()
	separador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	separador.size_flags_vertical = Control.SIZE_SHRINK_END
	linha.add_child(titulo)
	linha.add_child(separador)
	return linha


func atualizar() -> void:
	limpar(membros)
	mostrar_pagina_slots()

	if GameManager.equipe.is_empty():
		nome_unidade.text = "Nenhum membro na equipe."
		stats.text = ""
		retrato.visible = false
		limpar(slots_container)
		limpar(ataques)
		return

	for unidade in GameManager.equipe:
		var botao := Button.new()
		botao.text = unidade.nome
		botao.toggle_mode = true
		botao.theme_type_variation = &"ItemLista"
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.button_group = grupo_membros
		botao.pressed.connect(escolher_membro.bind(unidade))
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
	retrato.texture = unidade.retrato
	retrato.visible = unidade.retrato != null
	stats.text = "%s\nVida: %d    Ataque: %d    Defesa: %d    Flora: %d" % [
		TextoDados.elementos_unidade(unidade),
		unidade.vida,
		unidade.ataque,
		unidade.defesa,
		unidade.flora,
	]
	reconstruir_slots()
	reconstruir_ataques()


func escolher_membro(unidade: DadoUnidade) -> void:
	selecionar(unidade)
	if not Controles.ultimo_foi_mouse and not botoes_slots.is_empty():
		botoes_slots[0].grab_focus()


func focar_membro_atual() -> void:
	var indice := GameManager.equipe.find(unidade_atual)
	if indice >= 0 and indice < membros.get_child_count():
		(membros.get_child(indice) as Control).grab_focus()


func reconstruir_slots() -> void:
	limpar(slots_container)
	botoes_slots.clear()
	var slots = GameManager.slots_do_membro(unidade_atual)

	for i in slots.size():
		var botao := criar_botao_cartao(TextoDados.slot_cartao(i, slots[i]))
		if slots[i] != null:
			definir_descricao(botao, slots[i].descricao)
		botao.pressed.connect(escolher_slot.bind(i))
		botao.mouse_entered.connect(focar_com_mouse.bind(botao))
		slots_container.add_child(botao)
		botoes_slots.append(botao)


func reconstruir_ataques() -> void:
	limpar(ataques)
	if unidade_atual.ataques_padroes.is_empty():
		var aviso := Label.new()
		aviso.text = "Nenhum ataque padrão."
		aviso.theme_type_variation = &"TextoPainel"
		ataques.add_child(aviso)
		return
	for ataque in unidade_atual.ataques_padroes:
		if ataque != null:
			var cartao := criar_botao_cartao(TextoDados.golpe_cartao(ataque, "", ""))
			definir_descricao(cartao, ataque.descricao)
			cartao.mouse_entered.connect(focar_com_mouse.bind(cartao))
			ataques.add_child(cartao)


const ALTURA_CARTAO := 100.0
const MARGEM_CARTAO := Vector4(20, 10, 16, 10)


func criar_botao_cartao(bbcode: String, desativado := false) -> Button:
	var botao := Button.new()
	botao.theme_type_variation = &"ItemLista"
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.custom_minimum_size = Vector2(180, ALTURA_CARTAO)
	botao.disabled = desativado

	var texto := criar_texto_cartao(bbcode)
	texto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texto.offset_left = MARGEM_CARTAO.x
	texto.offset_top = MARGEM_CARTAO.y
	texto.offset_right = -MARGEM_CARTAO.z
	texto.offset_bottom = -MARGEM_CARTAO.w
	if desativado:
		texto.modulate.a = 0.45
	botao.add_child(texto)
	texto.minimum_size_changed.connect(
		func():
			var altura := texto.get_combined_minimum_size().y + MARGEM_CARTAO.y + MARGEM_CARTAO.w
			botao.custom_minimum_size.y = maxf(ALTURA_CARTAO, altura),
	)
	return botao


const ESPERA_DESCRICAO_MOUSE := 0.4


func definir_descricao(controle: Control, descricao: String) -> void:
	if descricao.is_empty():
		return
	controle.set_meta("descricao", descricao)
	controle.mouse_entered.connect(mouse_entrou_descricao.bind(controle))
	controle.mouse_exited.connect(mouse_saiu_descricao.bind(controle))


func mouse_entrou_descricao(controle: Control) -> void:
	if Controles.usando_controle:
		return
	await get_tree().create_timer(ESPERA_DESCRICAO_MOUSE).timeout
	if not is_instance_valid(controle) or not controle.is_visible_in_tree():
		return
	if controle.get_global_rect().has_point(controle.get_global_mouse_position()):
		balao.mostrar(controle, controle.get_meta("descricao"))


func mouse_saiu_descricao(controle: Control) -> void:
	if balao.alvo == controle:
		balao.esconder()


func criar_texto_cartao(bbcode: String) -> RichTextLabel:
	var texto := RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.fit_content = true
	texto.scroll_active = false
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.text = bbcode
	return texto


func escolher_slot(indice: int) -> void:
	slot_atual = indice
	reconstruir_opcoes()
	mostrar_pagina_opcoes()
	var primeiro := MenuLateral.primeiro_focavel(pagina_opcoes)
	if primeiro == null:
		return
	primeiro.grab_focus()

	var rolagem := opcoes.get_parent() as ScrollContainer
	rolagem.scroll_vertical = 0
	await get_tree().process_frame
	if is_instance_valid(primeiro) and primeiro.has_focus():
		rolagem.ensure_control_visible(primeiro)


func reconstruir_opcoes() -> void:
	limpar(opcoes)
	var slots = GameManager.slots_do_membro(unidade_atual)
	titulo_opcoes.text = "Escolha uma flor para o slot %d" % (slot_atual + 1)

	if slots[slot_atual] != null:
		var retirar := Button.new()
		retirar.text = "Retirar flor"
		retirar.theme_type_variation = &"ItemLista"
		retirar.alignment = HORIZONTAL_ALIGNMENT_LEFT
		retirar.add_theme_color_override("font_color", Color(0.949, 0.655, 0.765))
		retirar.pressed.connect(equipar.bind(null))
		opcoes.add_child(retirar)

	var disponiveis := flores_disponiveis()
	if disponiveis.is_empty():
		var aviso := Label.new()
		aviso.text = "Nenhuma flor no inventário."
		aviso.theme_type_variation = &"TextoPainel"
		opcoes.add_child(aviso)

	for flor in disponiveis:
		var livres: int = GameManager.quantidade_livre(flor)
		var extra := "×%d disponíveis" % livres
		var desativado := flor == slots[slot_atual] or livres <= 0

		var botao := criar_botao_cartao(
			TextoDados.golpe_cartao(flor, TextoDados.apagado(extra)),
			desativado,
		)
		definir_descricao(botao, flor.descricao)
		if not desativado:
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


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not MenuLateral.prender_foco(membros, event, true):
		MenuLateral.prender_foco(detalhe, event)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var foco := get_viewport().gui_get_focus_owner()

	if event.is_action_pressed("interagir"):
		if foco != null and detalhe.is_ancestor_of(foco) and foco.has_meta("descricao"):
			if balao.visible and balao.alvo == foco:
				balao.esconder()
			else:
				balao.mostrar(foco, foco.get_meta("descricao"))
			get_viewport().set_input_as_handled()
		return

	if not event.is_action_pressed("ui_cancel"):
		return
	if balao.visible:
		balao.esconder()
		get_viewport().set_input_as_handled()
		return
	if escolhendo:
		voltar_para_slots()
	elif foco != null and pagina_slots.is_ancestor_of(foco):
		focar_membro_atual()
	else:
		return
	get_viewport().set_input_as_handled()


func focar_com_mouse(botao: Control) -> void:
	Controles.focar_por_mouse(botao)


func limpar(container: Container) -> void:
	for filho in container.get_children():
		container.remove_child(filho)
		filho.queue_free()
