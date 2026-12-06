class_name PainelInventario
extends VBoxContainer

@onready var abas: TabContainer = %AbasInventario
@onready var lista_flores: VBoxContainer = %ListaFlores
@onready var lista_itens: VBoxContainer = %ListaItens
@onready var detalhe: Label = %DetalheInventario


func _ready() -> void:
	abas.set_tab_title(1, "Itens-chave")
	abas.tab_changed.connect(trocou_aba)
	GameManager.inventario_mudou.connect(atualizar)
	GameManager.equipe_mudou.connect(atualizar)


func atualizar() -> void:
	reconstruir_flores()
	reconstruir_itens()
	detalhe.text = ""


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
		linha.focus_entered.connect(mostrar_detalhe_flor.bind(flor, quantidade))
		lista_flores.add_child(linha)


func mostrar_detalhe_flor(flor: DadoFlor, quantidade: int) -> void:
	var em_uso = GameManager.quantidade_equipada(flor)
	var linhas: PackedStringArray = [
		flor.nome,
		"Quantidade: %d  (%d em uso, %d livres)" % [quantidade, em_uso, quantidade - em_uso],
		"Dano %d   Custo %d" % [flor.dano, flor.custo_flora],
		texto_equipada_em(flor),
	]
	detalhe.text = "\n".join(linhas)


func texto_equipada_em(flor: DadoFlor) -> String:
	var usuarios: PackedStringArray = []
	for membro in GameManager.equipe:
		var n = GameManager.flores_do_membro(membro).count(flor)
		if n > 0:
			usuarios.append("%s x%d" % [membro.nome, n] if n > 1 else membro.nome)
	if usuarios.is_empty():
		return "Não equipada."
	return "Equipada em: " + ", ".join(usuarios)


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
	detalhe.text = "%s\n%s" % [item.nome, item.descricao]


func criar_linha(texto: String) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
	botao.theme_type_variation = &"ItemLista"
	botao.mouse_entered.connect(botao.grab_focus)
	return botao


func rotulo_vazio(texto: String) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.theme_type_variation = &"TextoPainel"
	return rotulo


func trocou_aba(_indice: int) -> void:
	detalhe.text = ""


## LB / RB (ou Q / E) trocam entre Flores e Itens-chave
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
	var tinha_foco_na_lista := is_ancestor_of(get_viewport().gui_get_focus_owner()) if get_viewport().gui_get_focus_owner() else false
	abas.current_tab = wrapi(abas.current_tab + direcao, 0, abas.get_tab_count())
	if tinha_foco_na_lista:
		var lista := lista_flores if abas.current_tab == 0 else lista_itens
		var primeiro := MenuLateral.primeiro_focavel(lista)
		if primeiro != null:
			primeiro.grab_focus()


func limpar(container: Container) -> void:
	for filho in container.get_children():
		container.remove_child(filho)
		filho.queue_free()
