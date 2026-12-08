class_name MenuAcoes
extends PanelContainer

## Menu das ações da unidade selecionada. Não lê o teclado sozinho:
## quem manda nele é o ControleBatalha (subir, descer, confirmar).

signal acao_escolhida(acao: StringName)

const ACOES: Array[StringName] = [&"mover", &"ataque", &"flor", &"item"]

var indice := 0

@onready var titulo: Label = %Titulo
@onready var botoes: Array[Button] = [%Mover, %Ataque, %Flor, %Item]

func _ready() -> void:
	hide()
	for botao in botoes:
		botao.focus_mode = Control.FOCUS_NONE # destaque é manual, não por foco
		botao.mouse_filter = Control.MOUSE_FILTER_IGNORE # mouse não destaca nem clica

func abrir(nome_unidade: String) -> void:
	titulo.text = nome_unidade
	_destacar(0)
	show()

func fechar() -> void:
	hide()

func mover_selecao(passo: int) -> void:
	_destacar(wrapi(indice + passo, 0, botoes.size())) # dá a volta no fim/início

func confirmar() -> void:
	acao_escolhida.emit(ACOES[indice])

func _destacar(i: int) -> void:
	indice = i
	for j in botoes.size():
		botoes[j].theme_type_variation = &"AbaMenuAtiva" if j == i else &"AbaMenu"
