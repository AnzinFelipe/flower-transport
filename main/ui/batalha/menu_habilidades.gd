class_name MenuHabilidades
extends PanelContainer

signal habilidade_escolhida(habilidade: DadoHabilidade)

var habilidades: Array[DadoHabilidade] = []
var botoes: Array[Button] = []
var indice := 0

@onready var titulo: Label = %Titulo
@onready var opcoes: VBoxContainer = %Opcoes
@onready var detalhe: RichTextLabel = %Detalhe
var flora := 0


func _ready() -> void:
	hide()
	detalhe.add_theme_stylebox_override("normal", TextoDados.fundo_cartao(16.0, 0.06))


func abrir(texto_titulo: String, lista: Array[DadoHabilidade], flora_disponivel: int) -> void:
	titulo.text = texto_titulo
	flora = flora_disponivel
	for botao in botoes:
		botao.queue_free()
	botoes.clear()
	habilidades = lista

	for habilidade in habilidades:
		var botao := _criar_botao("%s  ·  %d flora" % [habilidade.nome, habilidade.custo_flora])
		botao.icon = TextoDados.icone_elemento(habilidade.elemento)
		botao.disabled = habilidade.custo_flora > flora
	if habilidades.is_empty():
		_criar_botao("").disabled = true

	detalhe.visible = not habilidades.is_empty()
	_destacar(0)
	show()


func fechar() -> void:
	hide()


func mover_selecao(passo: int) -> void:
	_destacar(wrapi(indice + passo, 0, botoes.size()))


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
	if i < habilidades.size():
		detalhe.text = TextoDados.golpe_batalha(habilidades[i], flora)
