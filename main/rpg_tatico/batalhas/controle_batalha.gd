class_name ControleBatalha
extends Node

## Decide o que cada tecla faz em cada momento da batalha.

enum Estado {
	NAVEGANDO,
	MENU_ACOES,
	ESCOLHENDO_DESTINO,
	MOVENDO,
	ESCOLHENDO_HABILIDADE,
	ESCOLHENDO_ALVO,
	FIM,
}

@export var mapa: MapaBatalha
@export var menu_acoes: MenuAcoes
@export var menu_habilidades: MenuHabilidades
@export var painel_unidade: PainelUnidade

var estado := Estado.NAVEGANDO
var selecionado: MarcadorUnidade
var alcance: Tabuleiro.Alcance
var habilidade: DadoHabilidade
var casas_alvo: Array[Vector2i] = []
const FLORA_AO_DESCANSAR := 3 # quanto de flora o personagem recupera ao escolher Esperar

func _ready() -> void:
	menu_acoes.acao_escolhida.connect(_ao_escolher_acao)
	menu_habilidades.habilidade_escolhida.connect(_ao_escolher_habilidade)
	mapa.cursor.celula_mudou.connect(_ao_mover_cursor)
	_atualizar_painel()


func _process(_delta: float) -> void:
	match estado:
		Estado.NAVEGANDO:
			_processar_navegacao()
		Estado.MENU_ACOES:
			_processar_menu()
		Estado.ESCOLHENDO_DESTINO:
			_processar_destino()
		Estado.ESCOLHENDO_HABILIDADE:
			_processar_habilidades()
		Estado.ESCOLHENDO_ALVO:
			_processar_alvo()
		_:
			pass

# --- Estados ----------


func _processar_navegacao() -> void:
	if not Input.is_action_just_pressed(&"confirmar"):
		return
	var marcador := mapa.tabuleiro.marcador_em(mapa.cursor.celula)
	if (
		marcador != null and marcador.lado == MarcadorUnidade.Lado.ALIADO
		and not marcador.vez_encerrada
	):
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


func _processar_habilidades() -> void:
	if Input.is_action_just_pressed(&"andar_frente"):
		menu_habilidades.mover_selecao(-1)
	elif Input.is_action_just_pressed(&"andar_tras"):
		menu_habilidades.mover_selecao(1)
	elif Input.is_action_just_pressed(&"confirmar"):
		menu_habilidades.confirmar()
	elif Input.is_action_just_pressed(&"cancelar"):
		menu_habilidades.fechar()
		estado = Estado.MENU_ACOES
		_abrir_menu()


func _processar_alvo() -> void:
	if Input.is_action_just_pressed(&"confirmar"):
		var casa := mapa.cursor.celula
		var alvos := _alvos_em(casa)
		if casa in casas_alvo and not alvos.is_empty():
			_usar_habilidade(alvos)
	elif Input.is_action_just_pressed(&"cancelar"):
		_cancelar_alvo()


func _atualizar_painel() -> void:
	var marcador := mapa.tabuleiro.marcador_em(mapa.cursor.celula)
	if marcador == null:
		marcador = selecionado
	if marcador == null:
		painel_unidade.hide()
	else:
		painel_unidade.mostrar(marcador)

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
		&"ataque":
			_abrir_habilidades("Ataques", selecionado.dado().ataques_padroes)
		&"flor":
			_abrir_habilidades("Flores", GameManager.flores_do_membro(selecionado.dado()))
		&"descansar":
			_descansar()
		_:
			print("%s escolheu: %s" % [_nome_do_aliado(selecionado), acao])
			_voltar_para_navegacao()


func _voltar_para_navegacao() -> void:
	menu_acoes.fechar()
	menu_habilidades.fechar()
	mapa.tabuleiro.limpar_destaques()
	alcance = null
	habilidade = null
	casas_alvo.clear()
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

	_depois_da_acao()

func _abrir_menu() -> void:
	menu_acoes.abrir(_nome_do_aliado(selecionado), _acoes_bloqueadas(selecionado))


func _abrir_habilidades(titulo: String, lista: Array) -> void:
	var habilidades: Array[DadoHabilidade] = []
	habilidades.assign(lista)
	var dado := selecionado.dado()
	menu_acoes.fechar()
	estado = Estado.ESCOLHENDO_HABILIDADE
	menu_habilidades.abrir(
		"%s  ·  Flora %d/%d" % [titulo, selecionado.flora_atual, dado.flora],
		habilidades,
		selecionado.flora_atual,
	)


func _ao_escolher_habilidade(escolhida: DadoHabilidade) -> void:
	habilidade = escolhida
	menu_habilidades.fechar()
	casas_alvo = mapa.tabuleiro.casas_no_alcance(
		selecionado.celula,
		habilidade.alcance_min,
		habilidade.alcance_max,
	)
	estado = Estado.ESCOLHENDO_ALVO
	mapa.cursor.ativo = true
	_pintar_mira()


func _cancelar_alvo() -> void:
	mapa.tabuleiro.limpar_destaques()
	casas_alvo.clear()
	habilidade = null
	mapa.cursor.ir_para(selecionado.celula)
	mapa.cursor.ativo = false
	estado = Estado.ESCOLHENDO_HABILIDADE
	menu_habilidades.show()


func _pintar_mira() -> void:
	mapa.tabuleiro.limpar_destaques()
	mapa.tabuleiro.destacar(casas_alvo, _cor_da_mira())
	if habilidade.alvo == DadoHabilidade.Alvo.AREA and mapa.cursor.celula in casas_alvo:
		mapa.tabuleiro.destacar(_area_em(mapa.cursor.celula), Tabuleiro.COR_AREA)


func _ao_mover_cursor(_casa: Vector2i) -> void:
	_atualizar_painel()
	if (
		estado == Estado.ESCOLHENDO_ALVO and habilidade != null
		and habilidade.alvo == DadoHabilidade.Alvo.AREA
	):
		_pintar_mira()


func _cor_da_mira() -> Color:
	if habilidade.alvo == DadoHabilidade.Alvo.ALIADO:
		return Tabuleiro.COR_CURA
	return Tabuleiro.COR_ATAQUE


func _area_em(centro: Vector2i) -> Array[Vector2i]:
	return mapa.tabuleiro.casas_no_alcance(centro, 0, habilidade.raio_area)


func _usar_habilidade(alvos: Array[MarcadorUnidade]) -> void:
	var usuario := selecionado.dado()
	selecionado.flora_atual -= habilidade.custo_flora
	selecionado.ja_agiu = true
	print("%s usou %s (%s)" % [usuario.nome, habilidade.nome, Elementos.nome(habilidade.elemento)])

	for alvo in alvos:
		if habilidade.alvo == DadoHabilidade.Alvo.ALIADO:
			_aplicar_cura(alvo)
		else:
			_aplicar_dano(usuario, alvo)
	_atualizar_painel()

	mapa.tabuleiro.limpar_destaques()
	casas_alvo.clear()
	habilidade = null

	if mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.INIMIGO).is_empty():
		_vencer()
		return

	mapa.cursor.ir_para(selecionado.celula)
	mapa.cursor.ativo = false
	_depois_da_acao()


func _aplicar_dano(usuario: DadoUnidade, alvo: MarcadorUnidade) -> void:
	var defensor := alvo.dado()
	var mult := Combate.multiplicador(habilidade, defensor)
	var dano := Combate.calcular_dano(habilidade, usuario, defensor)
	print(
		"  → %s: %d de dano (x%.1f). Vida: %d → %d/%d"
		% [
			defensor.nome,
			dano,
			mult,
			alvo.vida_atual,
			maxi(alvo.vida_atual - dano, 0),
			defensor.vida,
		]
	)
	var texto := "%d" % dano
	var cor := Color.WHITE
	var escala := 1.0
	if mult == 0.0:
		texto = "Imune"
		cor = Color(0.7, 0.7, 0.7)
	elif mult > 1.0:
		texto += "!"
		cor = Color(1.0, 0.85, 0.3)
		escala = 1.3
	elif mult < 1.0:
		cor = Color(0.75, 0.75, 0.85)
		escala = 0.85
	_mostrar_numero(alvo, texto, cor, escala)
	alvo.receber_dano(dano)


func _aplicar_cura(alvo: MarcadorUnidade) -> void:
	var cura := Combate.calcular_cura(habilidade)
	var antes := alvo.vida_atual
	alvo.curar(cura)
	_mostrar_numero(alvo, "+%d" % (alvo.vida_atual - antes), Color(0.45, 1.0, 0.5))
	print(
		"  → %s: +%d de vida. Vida: %d → %d/%d"
		% [alvo.dado().nome, alvo.vida_atual - antes, antes, alvo.vida_atual, alvo.dado().vida]
	)

func _descansar() -> void:
	var recuperada := selecionado.recuperar_flora(FLORA_AO_DESCANSAR)
	_mostrar_numero(selecionado, "+%d flora" % recuperada, PainelUnidade.COR_FLORA)
	print("%s descansou e recuperou %d de flora (%d/%d)" % [
		_nome_do_aliado(selecionado), recuperada, selecionado.flora_atual, selecionado.dado().flora,
	])
	_encerrar_vez()
	_atualizar_painel()


func _mostrar_numero(alvo: MarcadorUnidade, texto: String, cor: Color, escala := 1.0) -> void:
	NumeroFlutuante.mostrar(mapa, alvo.global_position + Vector3.UP * 0.6, texto, cor, escala)


func _alvos_em(casa: Vector2i) -> Array[MarcadorUnidade]:
	var alvos: Array[MarcadorUnidade] = []
	match habilidade.alvo:
		DadoHabilidade.Alvo.INIMIGO:
			var marcador := mapa.tabuleiro.marcador_em(casa)
			if marcador != null and marcador.lado == MarcadorUnidade.Lado.INIMIGO:
				alvos.append(marcador)
		DadoHabilidade.Alvo.ALIADO:
			var marcador := mapa.tabuleiro.marcador_em(casa)
			if marcador != null and marcador.lado == MarcadorUnidade.Lado.ALIADO:
				alvos.append(marcador)
		DadoHabilidade.Alvo.AREA:
			for casa_area in _area_em(casa):
				var marcador := mapa.tabuleiro.marcador_em(casa_area)
				if marcador != null and marcador.lado == MarcadorUnidade.Lado.INIMIGO:
					alvos.append(marcador)
	return alvos


func _depois_da_acao() -> void:
	if _terminou(selecionado):
		_encerrar_vez()
	else:
		estado = Estado.MENU_ACOES
		_abrir_menu()


func _acoes_bloqueadas(marcador: MarcadorUnidade) -> Array[StringName]:
	var dado := marcador.dado()
	var bloqueadas: Array[StringName] = [&"item"]
	if marcador.ja_moveu:
		bloqueadas.append(&"mover")
	if marcador.ja_agiu or dado.ataques_padroes.is_empty():
		bloqueadas.append(&"ataque")
	if marcador.ja_agiu or GameManager.flores_do_membro(dado).is_empty():
		bloqueadas.append(&"flor")
	return bloqueadas


## A vez acabou quando não sobra nenhuma ação de verdade (mover, atacar ou usar flor).
func _terminou(marcador: MarcadorUnidade) -> bool:
	var bloqueadas := _acoes_bloqueadas(marcador)
	for acao: StringName in [&"mover", &"ataque", &"flor"]:
		if acao not in bloqueadas:
			return false
	return true

## Encerra a vez do personagem selecionado e confere se o turno acabou.
func _encerrar_vez() -> void:
	selecionado.vez_encerrada = true
	_voltar_para_navegacao()
	_verificar_fim_da_fase()

## Fim da batalha: trava os controles e esconde toda a interface da luta.
func encerrar() -> void:
	estado = Estado.FIM
	mapa.cursor.ativo = false
	mapa.cursor.visible = false
	mapa.tabuleiro.limpar_destaques()
	menu_acoes.fechar()
	menu_habilidades.fechar()
	painel_unidade.hide()

func _vencer() -> void:
	print("--- Vitória! ---")
	(get_parent() as Batalha2D).mostrar_resultado(true)


## PROVISÓRIO: quando todos os aliados encerraram a vez, começa uma nova rodada.
## Quando existir o turno dos inimigos, é aqui que ele vai entrar.
func _verificar_fim_da_fase() -> void:
	var aliados := mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.ALIADO)
	for aliado in aliados:
		if not aliado.vez_encerrada:
			return
	print("--- Todos os aliados encerraram a vez: nova rodada ---")
	for aliado in aliados:
		aliado.ja_moveu = false
		aliado.ja_agiu = false
		aliado.vez_encerrada = false
