class_name MenuAcoes
extends PanelContainer

## Menu das ações da unidade selecionada. Não lê o teclado sozinho:
## quem manda nele é o ControleBatalha (subir, descer, confirmar).

signal acao_escolhida(acao: StringName)

const ACOES: Array[StringName] = [&"mover", &"ataque", &"flor", &"item", &"descansar"]

var indice := 0

@onready var titulo: Label = %Titulo
@onready var botoes: Array[Button] = [%Mover, %Ataque, %Flor, %Item, %Descansar]

func _ready() -> void:
	hide()
	for botao in botoes:
		botao.focus_mode = Control.FOCUS_NONE # destaque é manual, não por foco
		botao.mouse_filter = Control.MOUSE_FILTER_IGNORE # mouse não destaca nem clica

func abrir(nome_unidade: String, bloqueadas: Array[StringName] = []) -> void:
	titulo.text = nome_unidade
	for i in botoes.size():
		botoes[i].disabled = ACOES[i] in bloqueadas
	indice = botoes.size() - 1 # assim o próximo passo cai na posição 0
	mover_selecao(1) # destaca a primeira opção disponível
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
	if not botoes[indice].disabled:
		acao_escolhida.emit(ACOES[indice])

func _destacar(i: int) -> void:
	indice = i
	for j in botoes.size():
		botoes[j].theme_type_variation = &"AbaMenuAtiva" if j == i else &"AbaMenu"
