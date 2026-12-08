class_name ControleBatalha
extends Node

## Decide o que cada tecla faz em cada momento da batalha.

enum Estado { NAVEGANDO, MENU_ACOES, ESCOLHENDO_DESTINO }

@export var mapa: MapaBatalha
@export var menu_acoes: MenuAcoes

var estado := Estado.NAVEGANDO
var selecionado: MarcadorUnidade
var alcance: Tabuleiro.Alcance


func _ready() -> void:
	menu_acoes.acao_escolhida.connect(_ao_escolher_acao)


func _process(_delta: float) -> void:
	match estado:
		Estado.NAVEGANDO:
			_processar_navegacao()
		Estado.MENU_ACOES:
			_processar_menu()
		Estado.ESCOLHENDO_DESTINO:
			_processar_destino()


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

func _processar_destino() -> void:
	if Input.is_action_just_pressed(&"confirmar"):
		var casa := mapa.cursor.celula
		if casa in alcance.destinos:
			print("%s vai para %s" % [_nome_do_aliado(selecionado), casa]) # próximo passo: andar
	elif Input.is_action_just_pressed(&"cancelar"):
		_cancelar_movimento()

# --- Transições ---------

func _selecionar(marcador: MarcadorUnidade) -> void:
	selecionado = marcador
	estado = Estado.MENU_ACOES
	mapa.cursor.ativo = false
	menu_acoes.abrir(_nome_do_aliado(marcador))

func _ao_escolher_acao(acao: StringName) -> void:
	match acao:
		&"mover":
			_comecar_movimento()
		_:
			print("%s escolheu: %s" % [_nome_do_aliado(selecionado), acao])
			_voltar_para_navegacao()

func _voltar_para_navegacao() -> void:
	menu_acoes.fechar()
	mapa.tabuleiro.limpar_destaques()
	alcance = null
	selecionado = null
	estado = Estado.NAVEGANDO
	mapa.cursor.ativo = true

func _nome_do_aliado(marcador: MarcadorUnidade) -> String:
	var dado := marcador.dado()
	return dado.nome if dado != null else "Aliado %d" % marcador.indice_equipe

func _comecar_movimento() -> void:
	alcance = mapa.tabuleiro.calcular_alcance(selecionado, selecionado.dado().movimento)
	mapa.tabuleiro.destacar(alcance.destinos, Tabuleiro.COR_MOVIMENTO)
	menu_acoes.fechar()
	estado = Estado.ESCOLHENDO_DESTINO
	mapa.cursor.ativo = true

func _cancelar_movimento() -> void:
	mapa.tabuleiro.limpar_destaques()
	alcance = null
	mapa.cursor.ir_para(selecionado.celula) # cursor volta para o personagem
	mapa.cursor.ativo = false
	estado = Estado.MENU_ACOES
	menu_acoes.abrir(_nome_do_aliado(selecionado))
