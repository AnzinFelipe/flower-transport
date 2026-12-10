class_name IAInimiga
extends Node

## Controla o turno de um inimigo.
##
## O inimigo avalia todas as casas que consegue alcançar com o seu movimento
## e todas as habilidades disponíveis. Ele prefere:
##   1. atacar (priorizando abates, alvos feridos e ataques em área);
##   2. curar, se não houver ataque possível;
##   3. avançar em direção ao aliado mais próximo.
##
## O controlador da batalha é quem executa as ações de verdade; esta classe
## apenas decide o plano e pede para o ControleBatalha aplicá-lo.

const BONUS_ABATE := 1000.0
const BONUS_VIDA_BAIXA := 20.0

# Ritmo da fase inimiga: pausas longas o bastante para o jogador acompanhar.
const TEMPO_POR_CASA := 0.2
const PAUSA_ANTES_DO_TURNO := 0.75
const PAUSA_ANTES_DO_MOVIMENTO := 0.45
const PAUSA_APOS_MOVIMENTO := 0.6
const PAUSA_ANTES_DO_ATAQUE := 0.75
const PAUSA_APOS_ATAQUE := 1.1
const PAUSA_SEM_ALVO := 0.6

var controle: Variant
var mapa: MapaBatalha


class Plano:
	var destino := Vector2i.ZERO
	var caminho: Array[Vector2i] = []
	var habilidade: DadoHabilidade
	var centro := Vector2i.ZERO
	var alvos: Array[MarcadorUnidade] = []
	var pontuacao := 0.0
	var dano_total := 0


func executar_turno(inimigo: MarcadorUnidade) -> void:
	if mapa == null or not is_instance_valid(inimigo):
		return

	var dado := inimigo.dado()
	if dado == null:
		return

	var aliados := mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.ALIADO)
	if aliados.is_empty():
		return

	mapa.cursor.ativo = false
	mapa.cursor.ir_para(inimigo.celula)
	var casa_inimigo: Array[Vector2i] = [inimigo.celula]
	mapa.tabuleiro.destacar(casa_inimigo, Tabuleiro.COR_MOVIMENTO)
	controle.avisar("Turno de %s" % dado.nome, Color(1.0, 0.72, 0.68))
	print(
		"[IA] Turno de %s (HP %d/%d, flora %d/%d)"
		% [dado.nome, inimigo.vida_atual, dado.vida, inimigo.flora_atual, dado.flora]
	)
	await _pausa(PAUSA_ANTES_DO_TURNO)

	var plano := _melhor_plano(inimigo, dado, aliados)

	if plano == null:
		await _avancar_sem_ataque(inimigo, dado, aliados)
		return

	if plano.destino != inimigo.celula:
		await _mover(inimigo, plano.destino)
	else:
		inimigo.ja_moveu = true

	if not _tem_alvos_validos(plano.alvos):
		mapa.tabuleiro.limpar_destaques()
		inimigo.vez_encerrada = true
		await _pausa(PAUSA_SEM_ALVO)
		return

	mapa.cursor.ir_para(plano.centro)

	var nomes: PackedStringArray = []
	for alvo in plano.alvos:
		if is_instance_valid(alvo):
			nomes.append(alvo.dado().nome)
	controle.avisar(
		"%s usa %s em %s" % [dado.nome, plano.habilidade.nome, ", ".join(nomes)],
		Color(1.0, 0.88, 0.45),
	)
	_mostrar_alvos(plano)
	await _pausa(PAUSA_ANTES_DO_ATAQUE)

	controle.executar_habilidade(inimigo, plano.habilidade, plano.alvos)

	if is_instance_valid(inimigo):
		inimigo.vez_encerrada = true
	await _pausa(PAUSA_APOS_ATAQUE)


func _avancar_sem_ataque(
	inimigo: MarcadorUnidade,
	dado: DadoUnidade,
	aliados: Array[MarcadorUnidade],
) -> void:
	var destino := _melhor_aproximacao(inimigo, dado, aliados)
	if destino == inimigo.celula:
		inimigo.ja_moveu = true
		mapa.tabuleiro.limpar_destaques()
		controle.avisar("%s não alcança ninguém" % dado.nome, Color(0.8, 0.82, 0.9))
		print("[IA] %s não encontrou um alvo ao alcance e permaneceu." % dado.nome)
	else:
		await _mover(inimigo, destino)

	inimigo.vez_encerrada = true
	await _pausa(PAUSA_SEM_ALVO)


# --- Planejamento ---------------------------------------------------------


func _melhor_plano(
	inimigo: MarcadorUnidade,
	dado: DadoUnidade,
	aliados: Array[MarcadorUnidade],
) -> Plano:
	var alcance := mapa.tabuleiro.calcular_alcance(inimigo, dado.movimento)
	var destinos: Array[Vector2i] = [inimigo.celula]
	destinos.append_array(alcance.destinos)

	var melhor_ataque: Plano = null
	var melhor_suporte: Plano = null

	for destino in destinos:
		var caminho: Array[Vector2i] = []
		if destino != inimigo.celula:
			caminho = alcance.caminho_ate(destino)

		for hab in _habilidades_disponiveis(dado):
			if hab.custo_flora > inimigo.flora_atual:
				continue

			if hab.alvo == DadoHabilidade.Alvo.ALIADO:
				var plano_suporte := _avaliar_suporte(inimigo, hab, destino, caminho)
				if _melhor_que(plano_suporte, melhor_suporte):
					melhor_suporte = plano_suporte
			else:
				var plano_ataque := _avaliar_ataque(inimigo, hab, destino, caminho, aliados)
				if _melhor_que(plano_ataque, melhor_ataque):
					melhor_ataque = plano_ataque

	# Ataques sempre têm prioridade. Cura só entra quando não há como atacar.
	return melhor_ataque if melhor_ataque != null else melhor_suporte


func _habilidades_disponiveis(dado: DadoUnidade) -> Array[DadoHabilidade]:
	var lista: Array[DadoHabilidade] = []
	for ataque in dado.ataques_padroes:
		if ataque != null:
			lista.append(ataque)
	for flor in dado.flores:
		if flor != null:
			lista.append(flor)
	return lista


func _avaliar_ataque(
	inimigo: MarcadorUnidade,
	hab: DadoHabilidade,
	destino: Vector2i,
	caminho: Array[Vector2i],
	aliados: Array[MarcadorUnidade],
) -> Plano:
	var melhor: Plano = null

	if hab.alvo == DadoHabilidade.Alvo.AREA:
		var centros := mapa.tabuleiro.casas_no_alcance(destino, hab.alcance_min, hab.alcance_max)
		for centro in centros:
			var alvos: Array[MarcadorUnidade] = controle.alvos_em(inimigo, hab, centro)
			if alvos.is_empty():
				continue

			var plano := _novo_plano(destino, caminho, hab, centro)
			for alvo in alvos:
				if not is_instance_valid(alvo) or alvo.vida_atual <= 0:
					continue
				var dano := Combate.calcular_dano(hab, inimigo.dado(), alvo.dado())
				plano.dano_total += dano
				plano.pontuacao += _pontuar_dano(alvo, dano)
				plano.alvos.append(alvo)

			if plano.pontuacao > 0.0 and _melhor_que(plano, melhor):
				melhor = plano
	else:
		for alvo in aliados:
			if not is_instance_valid(alvo) or alvo.vida_atual <= 0:
				continue

			var distancia := _distancia(destino, alvo.celula)
			if distancia < hab.alcance_min or distancia > hab.alcance_max:
				continue

			var dano := Combate.calcular_dano(hab, inimigo.dado(), alvo.dado())
			if dano <= 0:
				continue

			var plano := _novo_plano(destino, caminho, hab, alvo.celula)
			plano.alvos.append(alvo)
			plano.dano_total = dano
			plano.pontuacao = _pontuar_dano(alvo, dano)

			if _melhor_que(plano, melhor):
				melhor = plano

	return melhor


func _avaliar_suporte(
	inimigo: MarcadorUnidade,
	hab: DadoHabilidade,
	destino: Vector2i,
	caminho: Array[Vector2i],
) -> Plano:
	var melhor: Plano = null

	for alvo in mapa.tabuleiro.marcadores_unidade(inimigo.lado):
		if not is_instance_valid(alvo) or alvo.vida_atual <= 0:
			continue

		var dado_alvo := alvo.dado()
		if dado_alvo == null:
			continue

		var falta := dado_alvo.vida - alvo.vida_atual
		var cura := mini(hab.dano, falta)
		if cura < 5:
			continue

		var distancia := _distancia(destino, alvo.celula)
		if distancia < hab.alcance_min or distancia > hab.alcance_max:
			continue

		var plano := _novo_plano(destino, caminho, hab, alvo.celula)
		plano.alvos.append(alvo)
		plano.pontuacao = float(cura)
		if alvo == inimigo:
			plano.pontuacao += 5.0 # prioriza curar a si mesmo

		if _melhor_que(plano, melhor):
			melhor = plano

	return melhor


func _novo_plano(
	destino: Vector2i,
	caminho: Array[Vector2i],
	hab: DadoHabilidade,
	centro: Vector2i,
) -> Plano:
	var plano := Plano.new()
	plano.destino = destino
	plano.caminho.assign(caminho)
	plano.habilidade = hab
	plano.centro = centro
	return plano


func _melhor_que(candidato: Plano, atual: Plano) -> bool:
	if candidato == null:
		return false
	if atual == null:
		return true
	if not is_equal_approx(candidato.pontuacao, atual.pontuacao):
		return candidato.pontuacao > atual.pontuacao
	if candidato.caminho.size() != atual.caminho.size():
		return candidato.caminho.size() < atual.caminho.size()
	if candidato.habilidade.custo_flora != atual.habilidade.custo_flora:
		return candidato.habilidade.custo_flora < atual.habilidade.custo_flora
	return candidato.dano_total > atual.dano_total


func _pontuar_dano(alvo: MarcadorUnidade, dano: int) -> float:
	if dano <= 0:
		return 0.0

	var pontos := float(dano)
	if dano >= alvo.vida_atual:
		pontos += BONUS_ABATE

	var vida_maxima := maxi(1, alvo.dado().vida)
	pontos += (1.0 - float(alvo.vida_atual) / float(vida_maxima)) * BONUS_VIDA_BAIXA
	return pontos


# --- Movimento ------------------------------------------------------------


func _melhor_aproximacao(
	inimigo: MarcadorUnidade,
	dado: DadoUnidade,
	aliados: Array[MarcadorUnidade],
) -> Vector2i:
	var alcance := mapa.tabuleiro.calcular_alcance(inimigo, dado.movimento)
	var melhor_destino := inimigo.celula
	var melhor_distancia := _distancia_minima(inimigo.celula, aliados)
	var melhor_passos := 0

	for destino in alcance.destinos:
		var distancia := _distancia_minima(destino, aliados)
		var passos := alcance.caminho_ate(destino).size()
		if distancia < melhor_distancia or (distancia == melhor_distancia and passos < melhor_passos):
			melhor_destino = destino
			melhor_distancia = distancia
			melhor_passos = passos

	return melhor_destino


func _mover(inimigo: MarcadorUnidade, destino: Vector2i) -> void:
	var dado := inimigo.dado()
	if dado == null:
		inimigo.ja_moveu = true
		return

	var alcance := mapa.tabuleiro.calcular_alcance(inimigo, dado.movimento)
	if destino not in alcance.destinos:
		inimigo.ja_moveu = true
		return

	var caminho := alcance.caminho_ate(destino)
	if caminho.is_empty():
		inimigo.ja_moveu = true
		return

	var origem := inimigo.celula
	mapa.cursor.ir_para(origem)
	mapa.tabuleiro.limpar_destaques()
	mapa.tabuleiro.destacar(caminho, Tabuleiro.COR_MOVIMENTO)
	controle.avisar("%s se move" % dado.nome, Color(0.75, 0.87, 1.0))
	await _pausa(PAUSA_ANTES_DO_MOVIMENTO)

	inimigo.passo_dado.connect(mapa.cursor.ir_para)
	await inimigo.andar(caminho, TEMPO_POR_CASA)
	if inimigo.passo_dado.is_connected(mapa.cursor.ir_para):
		inimigo.passo_dado.disconnect(mapa.cursor.ir_para)
	mapa.tabuleiro.limpar_destaques()

	print("[IA] %s moveu de %s para %s" % [dado.nome, origem, destino])
	await _pausa(PAUSA_APOS_MOVIMENTO)


## Acende as casas que o ataque vai atingir antes de executá-lo.
func _mostrar_alvos(plano: Plano) -> void:
	if plano.habilidade.alvo == DadoHabilidade.Alvo.AREA:
		mapa.tabuleiro.destacar(
			mapa.tabuleiro.casas_no_alcance(plano.centro, 0, plano.habilidade.raio_area),
			Tabuleiro.COR_AREA,
		)
		return

	var casas: Array[Vector2i] = []
	for alvo in plano.alvos:
		if is_instance_valid(alvo) and alvo.vida_atual > 0:
			casas.append(alvo.celula)
	var cor := (
		Tabuleiro.COR_CURA
		if plano.habilidade.alvo == DadoHabilidade.Alvo.ALIADO
		else Tabuleiro.COR_ATAQUE
	)
	mapa.tabuleiro.destacar(casas, cor)


# --- Utilidades -----------------------------------------------------------


func _tem_alvos_validos(alvos: Array[MarcadorUnidade]) -> bool:
	for alvo in alvos:
		if is_instance_valid(alvo) and alvo.vida_atual > 0:
			return true
	return false


func _distancia(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _distancia_minima(celula: Vector2i, aliados: Array[MarcadorUnidade]) -> int:
	var menor := 9999
	for aliado in aliados:
		if is_instance_valid(aliado):
			menor = mini(menor, _distancia(celula, aliado.celula))
	return menor


func _pausa(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout
