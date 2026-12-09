class_name MenuHabilidades
extends PanelContainer

signal habilidade_escolhida(habilidade: DadoHabilidade)

var habilidades: Array[DadoHabilidade] = []
var botoes: Array[Button] = []
var indice := 0

@onready var titulo: Label = %Titulo
@onready var opcoes: VBoxContainer = %Opcoes


func _ready() -> void:
	hide()


func abrir(texto_titulo: String, lista: Array[DadoHabilidade], flora_disponivel: int) -> void:
	titulo.text = texto_titulo
	for botao in botoes:
		botao.queue_free()
	botoes.clear()
	habilidades = lista

	for habilidade in habilidades:
		var botao := _criar_botao("%s  ·  %d flora" % [habilidade.nome, habilidade.custo_flora])
		botao.disabled = habilidade.custo_flora > flora_disponivel # sem flora suficiente
	if habilidades.is_empty():
		_criar_botao("(nenhuma)").disabled = true

	indice = botoes.size() - 1
	mover_selecao(1)
	show()


func fechar() -> void:
	hide()


func mover_selecao(passo: int) -> void:
	var i := indice
	for _tentativa in botoes.size():
		i = wrapi(i + passo, 0, botoes.size())
		if not botoes[i].disabled:
			_destacar(i)
			return


func confirmar() -> void:
	if indice < habilidades.size() and not botoes[indice].disabled:
		habilidade_escolhida.emit(habilidades[indice])


func _criar_botao(texto: String) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
	botao.theme_type_variation = &"AbaMenu"
	botao.focus_mode = Control.FOCUS_NONE
	botao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opcoes.add_child(botao)
	botoes.append(botao)
	return botao


func _destacar(i: int) -> void:
	indice = i
	for j in botoes.size():
		botoes[j].theme_type_variation = &"AbaMenuAtiva" if j == i else &"AbaMenu"
