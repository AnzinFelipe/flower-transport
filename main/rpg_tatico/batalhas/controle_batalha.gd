class_name ControleBatalha
extends Node

## Decide o que cada tecla faz em cada momento da batalha.

enum Estado {
	AGUARDANDO_INICIO,
	NAVEGANDO,
	MENU_ACOES,
	ESCOLHENDO_DESTINO,
	MOVENDO,
	ESCOLHENDO_HABILIDADE,
	ESCOLHENDO_ALVO,
	FASE_INIMIGA,
	FIM,
}

@export var mapa: MapaBatalha
@export var menu_acoes: MenuAcoes
@export var menu_habilidades: MenuHabilidades
@export var painel_unidade: PainelUnidade

var estado := Estado.AGUARDANDO_INICIO
var selecionado: MarcadorUnidade
var alcance: Tabuleiro.Alcance
var habilidade: DadoHabilidade
var casas_alvo: Array[Vector2i] = []
const FLORA_AO_DESCANSAR := 5 # quanto de flora o personagem recupera ao escolher Esperar

var ia: IAInimiga

func _ready() -> void:
	menu_acoes.acao_escolhida.connect(_ao_escolher_acao)
	menu_habilidades.habilidade_escolhida.connect(_ao_escolher_habilidade)
	mapa.cursor.celula_mudou.connect(_ao_mover_cursor)
	ia = IAInimiga.new()
	add_child(ia)
	ia.controle = self
	ia.mapa = mapa
	mapa.cursor.ativo = false # só anda depois de "Iniciar"
	painel_unidade.hide()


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
		var alvos := alvos_em(selecionado, habilidade, casa)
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

## Chamada pela Batalha2D quando o jogador aperta "Iniciar".
func comecar() -> void:
	estado = Estado.NAVEGANDO
	mapa.cursor.ativo = true
	_atualizar_painel()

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
	var usuario := selecionado
	executar_habilidade(usuario, habilidade, alvos)
	if estado == Estado.FIM:
		return

	mapa.cursor.ir_para(usuario.celula)
	mapa.cursor.ativo = false
	_depois_da_acao()


## Executa uma habilidade de qualquer unidade (aliada ou inimiga).
## É o ponto de entrada usado tanto pelo jogador quanto pela IA.
func executar_habilidade(
	usuario: MarcadorUnidade,
	hab: DadoHabilidade,
	alvos: Array[MarcadorUnidade],
) -> void:
	if not is_instance_valid(usuario):
		return

	var dado_usuario := usuario.dado()
	usuario.flora_atual = maxi(usuario.flora_atual - hab.custo_flora, 0)
	usuario.ja_agiu = true
	print("%s usou %s (%s)" % [dado_usuario.nome, hab.nome, Elementos.nome(hab.elemento)])

	for alvo in alvos:
		if not is_instance_valid(alvo) or alvo.vida_atual <= 0:
			continue
		if hab.alvo == DadoHabilidade.Alvo.ALIADO:
			_aplicar_cura(hab, alvo)
		else:
			_aplicar_dano(hab, dado_usuario, alvo)
	_atualizar_painel()

	mapa.tabuleiro.limpar_destaques()
	casas_alvo.clear()
	if habilidade == hab:
		habilidade = null

	if mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.INIMIGO).is_empty():
		_vencer()
		return
	if mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.ALIADO).is_empty():
		_derrota()


func _aplicar_dano(hab: DadoHabilidade, usuario: DadoUnidade, alvo: MarcadorUnidade) -> void:
	var defensor := alvo.dado()
	var mult := Combate.multiplicador(hab, defensor)
	var dano := Combate.calcular_dano(hab, usuario, defensor)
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


func _aplicar_cura(hab: DadoHabilidade, alvo: MarcadorUnidade) -> void:
	var cura := Combate.calcular_cura(hab)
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
	var altura := alvo.altura_visual() + 0.15
	NumeroFlutuante.mostrar(mapa, alvo.global_position + Vector3.UP * altura, texto, cor, escala)


## Mostra um aviso no topo da tela (quem desenha é a Batalha2D).
func avisar(texto: String, cor := Color(1.0, 0.9, 0.7)) -> void:
	var batalha := get_parent() as Batalha2D
	if batalha != null:
		batalha.mostrar_aviso(texto, cor)


## Quem a habilidade atinge ao ser centrada em `casa`.
## Habilidades de dano (INIMIGO/AREA) atingem o lado oposto ao usuário;
## habilidades de cura (ALIADO) atingem o próprio lado.
func alvos_em(
	usuario: MarcadorUnidade,
	hab: DadoHabilidade,
	casa: Vector2i,
) -> Array[MarcadorUnidade]:
	var alvos: Array[MarcadorUnidade] = []
	var lado_alvo := usuario.lado
	if hab.alvo != DadoHabilidade.Alvo.ALIADO:
		lado_alvo = (
			MarcadorUnidade.Lado.INIMIGO
			if usuario.lado == MarcadorUnidade.Lado.ALIADO
			else MarcadorUnidade.Lado.ALIADO
		)

	match hab.alvo:
		DadoHabilidade.Alvo.AREA:
			for casa_area in mapa.tabuleiro.casas_no_alcance(casa, 0, hab.raio_area):
				var marcador := mapa.tabuleiro.marcador_em(casa_area)
				if marcador != null and marcador.lado == lado_alvo:
					alvos.append(marcador)
		_:
			var marcador := mapa.tabuleiro.marcador_em(casa)
			if marcador != null and marcador.lado == lado_alvo:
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
	if estado == Estado.FIM:
		return
	print("--- Vitória! ---")
	(get_parent() as Batalha2D).mostrar_resultado(true)


func _derrota() -> void:
	if estado == Estado.FIM:
		return
	estado = Estado.FIM
	mapa.cursor.ativo = false
	menu_acoes.fechar()
	menu_habilidades.fechar()
	print("--- Derrota... ---")
	(get_parent() as Batalha2D).mostrar_resultado(false)


## Quando todos os aliados encerraram a vez, começa a fase dos inimigos.
func _verificar_fim_da_fase() -> void:
	if estado == Estado.FIM or estado == Estado.FASE_INIMIGA:
		return

	var aliados := mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.ALIADO)
	if aliados.is_empty():
		_derrota()
		return
	for aliado in aliados:
		if not aliado.vez_encerrada:
			return
	_iniciar_fase_inimiga()


## Cada inimigo age uma vez: move em direção aos aliados e ataca quando pode.
func _iniciar_fase_inimiga() -> void:
	estado = Estado.FASE_INIMIGA
	selecionado = null
	alcance = null
	habilidade = null
	casas_alvo.clear()
	menu_acoes.fechar()
	menu_habilidades.fechar()
	mapa.tabuleiro.limpar_destaques()
	mapa.cursor.ativo = false
	# A IA dispensa o cursor amarelo: a câmera continua seguindo a ação,
	# mas quem mostra o deslocamento são os quadrados destacados no tabuleiro.
	mapa.cursor.visible = false
	print("--- Fase dos inimigos ---")
	avisar("Fase dos inimigos", Color(1.0, 0.62, 0.6))
	await get_tree().create_timer(0.5).timeout

	var inimigos := mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.INIMIGO)
	for inimigo in inimigos:
		if estado == Estado.FIM:
			return
		if not is_instance_valid(inimigo):
			continue

		inimigo.ja_moveu = false
		inimigo.ja_agiu = false
		inimigo.vez_encerrada = false
		await ia.executar_turno(inimigo)

		if estado == Estado.FIM:
			return
		if is_instance_valid(inimigo):
			inimigo.vez_encerrada = true
		if mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.ALIADO).is_empty():
			_derrota()
			return

	_comecar_nova_rodada()


## Devolve a vez aos aliados e reinicia as flags de todo mundo.
func _comecar_nova_rodada() -> void:
	print("--- Nova rodada ---")
	avisar("Sua vez", Color(0.72, 0.86, 1.0))
	var aliados := mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.ALIADO)
	for aliado in aliados:
		aliado.ja_moveu = false
		aliado.ja_agiu = false
		aliado.vez_encerrada = false
	for inimigo in mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.INIMIGO):
		inimigo.vez_encerrada = false

	estado = Estado.NAVEGANDO
	selecionado = null
	mapa.cursor.ativo = true
	mapa.cursor.visible = true
	if not aliados.is_empty():
		mapa.cursor.ir_para(aliados[0].celula)
	_atualizar_painel()
