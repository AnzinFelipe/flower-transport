class_name ControleBatalha
extends Node

## Decide o que cada tecla faz em cada momento da batalha.

enum Estado { NAVEGANDO, MENU_ACOES }

@export var mapa: MapaBatalha
@export var menu_acoes: MenuAcoes

var estado := Estado.NAVEGANDO
var selecionado: MarcadorUnidade

func _ready() -> void:
	menu_acoes.acao_escolhida.connect(_ao_escolher_acao)


func _process(_delta: float) -> void:
	match estado:
		Estado.NAVEGANDO:
			_processar_navegacao()
		Estado.MENU_ACOES:
			_processar_menu()


# --- Estados ----------

func _processar_navegacao() -> void:
	if not Input.is_action_just_pressed(&"confirmar"):
		return
	var marcador := mapa.tabuleiro.marcador_em(mapa.cursor.celula)
	if marcador != null and marcador.lado == MarcadorUnidade.Lado.ALIADO:
		_selecionar(marcador)

func _processar_menu() -> void:
	if Input.is_action_just_pressed(&"andar_frente"):
		menu_acoes.mover_selecao(-1)
	elif Input.is_action_just_pressed(&"andar_tras"):
		menu_acoes.mover_selecao(1)
	elif Input.is_action_just_pressed(&"confirmar"):
		menu_acoes.confirmar()
	elif Input.is_action_just_pressed(&"cancelar"):
		_voltar_para_navegacao()

# --- Transições ---------

func _selecionar(marcador: MarcadorUnidade) -> void:
	selecionado = marcador
	estado = Estado.MENU_ACOES
	mapa.cursor.ativo = false
	menu_acoes.abrir(_nome_do_aliado(marcador))

func _ao_escolher_acao(acao: StringName) -> void:
	# Por enquanto só confirma e fecha. Aqui vai entrar cada ação de verdade.
	print("%s escolheu: %s" % [_nome_do_aliado(selecionado), acao])
	_voltar_para_navegacao()

func _voltar_para_navegacao() -> void:
	menu_acoes.fechar()
	selecionado = null
	estado = Estado.NAVEGANDO
	mapa.cursor.ativo = true

func _nome_do_aliado(marcador: MarcadorUnidade) -> String:
	var equipe := GameManager.equipe
	if marcador.indice_equipe < equipe.size():
		return equipe[marcador.indice_equipe].nome
	return "Aliado %d" % marcador.indice_equipe
