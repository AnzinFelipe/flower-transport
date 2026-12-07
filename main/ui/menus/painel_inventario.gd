class_name PainelInventario
extends HBoxContainer

@onready var abas: TabContainer = %AbasInventario
@onready var lista_flores: VBoxContainer = %ListaFlores
@onready var lista_itens: VBoxContainer = %ListaItens
@onready var detalhe: RichTextLabel = %DetalheInventario

const TEXTO_VAZIO := "[color=%s][i]Selecione um item para ver os detalhes.[/i][/color]"


func _ready() -> void:
	abas.get_tab_bar().focus_mode = Control.FOCUS_NONE
	detalhe.add_theme_stylebox_override("normal", TextoDados.fundo_cartao(24.0, 0.06))
	detalhe.size_flags_vertical = Control.SIZE_EXPAND_FILL
	abas.set_tab_title(1, "Itens-chave")
	abas.tab_changed.connect(trocou_aba)
	GameManager.inventario_mudou.connect(atualizar)
	GameManager.equipe_mudou.connect(atualizar)


func atualizar() -> void:
	reconstruir_flores()
	reconstruir_itens()
	limpar_detalhe()


func reconstruir_flores() -> void:
	limpar(lista_flores)

	if GameManager.flores.is_empty():
		lista_flores.add_child(rotulo_vazio("Nenhuma flor ainda."))
		return

	var tipos: Array[DadoFlor] = []
	for flor in GameManager.flores.keys():
		tipos.append(flor)
	tipos.sort_custom(
		func(a: DadoFlor, b: DadoFlor):
			return a.nome < b.nome,
	)

	for flor in tipos:
		var quantidade: int = GameManager.flores[flor]
		var livres = GameManager.quantidade_livre(flor)
		var linha := criar_linha("%s   ×%d   ·   %d livres" % [flor.nome, quantidade, livres])
		linha.icon = TextoDados.icone_elemento(flor.elemento)
		linha.focus_entered.connect(mostrar_detalhe_flor.bind(flor, quantidade))
		lista_flores.add_child(linha)


func mostrar_detalhe_flor(flor: DadoFlor, quantidade: int) -> void:
	var em_uso = GameManager.quantidade_equipada(flor)
	var linhas: PackedStringArray = [
		TextoDados.golpe(flor),
		"",
		TextoDados.info(
			"Quantidade",
			"%d   (%d em uso, %d livres)" % [quantidade, em_uso, quantidade - em_uso],
		),
		TextoDados.info("Equipada em", texto_equipada_em(flor)),
	]
	detalhe.text = "\n".join(linhas)


func texto_equipada_em(flor: DadoFlor) -> String:
	var usuarios: PackedStringArray = []
	for membro in GameManager.equipe:
		var n = GameManager.flores_do_membro(membro).count(flor)
		if n > 0:
			usuarios.append("%s x%d" % [membro.nome, n] if n > 1 else membro.nome)
	if usuarios.is_empty():
		return "ninguém"
	return ", ".join(usuarios)


func reconstruir_itens() -> void:
	limpar(lista_itens)

	if GameManager.itens_chave.is_empty():
		lista_itens.add_child(rotulo_vazio("Nenhum item-chave ainda."))
		return

	for item in GameManager.itens_chave:
		var linha := criar_linha(item.nome)
		linha.focus_entered.connect(mostrar_detalhe_item.bind(item))
		lista_itens.add_child(linha)


func mostrar_detalhe_item(item: DadoItemChave) -> void:
	detalhe.text = "[font_size=28][b][color=%s]%s[/color][/b][/font_size]\n\n%s" % [
		TextoDados.COR_NOME,
		item.nome,
		item.descricao,
	]


func criar_linha(texto: String) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
	botao.theme_type_variation = &"ItemLista"
	botao.mouse_entered.connect(Controles.focar_por_mouse.bind(botao))
	return botao


func rotulo_vazio(texto: String) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.theme_type_variation = &"TextoPainel"
	return rotulo


func limpar_detalhe() -> void:
	detalhe.text = TEXTO_VAZIO % TextoDados.COR_ROTULO


func trocou_aba(_indice: int) -> void:
	limpar_detalhe()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var direcao := 0
	if event.is_action_pressed("aba_anterior"):
		direcao = -1
	elif event.is_action_pressed("aba_proxima"):
		direcao = 1
	if direcao == 0:
		return
	get_viewport().set_input_as_handled()
	var foco := get_viewport().gui_get_focus_owner()
	var foco_aqui := foco == null or is_ancestor_of(foco)
	abas.current_tab = wrapi(abas.current_tab + direcao, 0, abas.get_tab_count())
	if foco_aqui:
		focar_lista_atual()


func focar_lista_atual() -> void:
	var lista := lista_flores if abas.current_tab == 0 else lista_itens
	var primeiro := MenuLateral.primeiro_focavel(lista)
	if primeiro != null:
		primeiro.grab_focus()
	else:
		var foco := get_viewport().gui_get_focus_owner()
		if foco != null:
			foco.release_focus()


func limpar(container: Container) -> void:
	for filho in container.get_children():
		container.remove_child(filho)
		filho.queue_free()
