class_name ControleBatalha
extends Node

## Decide o que cada tecla faz em cada momento da batalha.

enum Estado { NAVEGANDO, MENU_ACOES, ESCOLHENDO_DESTINO, MOVENDO }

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
		Estado.MOVENDO:
			pass # animação rodando: ignora todos os controles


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
			_mover_para(casa)
	elif Input.is_action_just_pressed(&"cancelar"):
		_cancelar_movimento()

# --- Transições ---------

func _selecionar(marcador: MarcadorUnidade) -> void:
	selecionado = marcador
	estado = Estado.MENU_ACOES
	mapa.cursor.ativo = false
	_abrir_menu()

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
	_abrir_menu()

func _mover_para(destino: Vector2i) -> void:
	var caminho := alcance.caminho_ate(destino)
	mapa.tabuleiro.limpar_destaques()
	alcance = null
	estado = Estado.MOVENDO
	mapa.cursor.ativo = false

	selecionado.passo_dado.connect(mapa.cursor.ir_para) # cursor (e câmera) acompanham
	await selecionado.andar(caminho)
	selecionado.passo_dado.disconnect(mapa.cursor.ir_para)
	
	_verificar_fim_da_fase()
	if estado == Estado.MOVENDO: # a fase não acabou: volta ao menu do personagem
		estado = Estado.MENU_ACOES
		_abrir_menu()

func _abrir_menu() -> void:
	var bloqueadas: Array[StringName] = []
	if selecionado.ja_moveu:
		bloqueadas.append(&"mover")
	menu_acoes.abrir(_nome_do_aliado(selecionado), bloqueadas)

## PROVISÓRIO: quando todos os aliados encerraram a vez, começa uma nova rodada.
## Quando existir o turno dos inimigos, é aqui que ele vai entrar.
func _verificar_fim_da_fase() -> void:
	var aliados := mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.ALIADO)
	for aliado in aliados:
		if not aliado.vez_encerrada:
			return
	print("--- Todos os aliados encerraram suas ações: nova rodada ---")
	for aliado in aliados:
		aliado.ja_moveu = false
	_voltar_para_navegacao()
