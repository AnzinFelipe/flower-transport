class_name Batalha2D
extends Node2D

signal terminou(resultado: ResultadoBatalha)
signal pedir_reinicio

var dado: DadoBatalha
var equipe: Array[DadoUnidade]
var venceu := false
var resultado_mostrado := false

@onready var info: Label = %Info
@onready var aviso: Label = %Aviso
@onready var mapa: MapaBatalha = $Fundo3d/SubViewportContainer/SubViewport/MapaBatalha
@onready var botao_vitoria: Button = %Vitoria
@onready var botao_derrota: Button = %Derrota
@onready var botao_continuar: Button = %Continuar

var _tween_aviso: Tween


func setup(novo_dado: DadoBatalha, nova_equipe: Array[DadoUnidade]) -> void:
	dado = novo_dado
	equipe = nova_equipe


func _ready() -> void:
	botao_continuar.visible = false
	aviso.modulate.a = 0.0
	info.text = montar_texto_inicial()
	botao_vitoria.grab_focus.call_deferred()


## Mostra uma mensagem curta no topo da tela (usada pela IA dos inimigos).
func mostrar_aviso(
	texto: String,
	cor := Color(1.0, 0.9, 0.7),
	duracao := 1.6,
) -> void:
	aviso.text = texto
	aviso.add_theme_color_override("font_color", cor)
	aviso.modulate.a = 1.0
	if _tween_aviso != null and _tween_aviso.is_valid():
		_tween_aviso.kill()
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(duracao)
	_tween_aviso.tween_property(aviso, "modulate:a", 0.0, 0.45)


func montar_texto_inicial() -> String:
	var linhas: PackedStringArray = ["Batalha: %s" % dado.nome, "", "Equipe:"]
	for membro in equipe:
		linhas.append("  - %s (HP %d)" % [membro.nome, membro.vida])
		linhas.append("      Flores: %s" % nomes_das_flores(GameManager.flores_do_membro(membro)))
	linhas.append("")
	linhas.append("Inimigos:")
	# O tabuleiro é a fonte da verdade: lista os inimigos que realmente estão nele.
	# `dado.inimigos` fica só como reserva para cenas sem marcadores.
	var inimigos := mapa.tabuleiro.marcadores_unidade(MarcadorUnidade.Lado.INIMIGO)
	if inimigos.is_empty():
		for inimigo in dado.inimigos:
			linhas.append("  - %s (HP %d)" % [inimigo.nome, inimigo.vida])
			linhas.append("      Flores: %s" % nomes_das_flores(inimigo.flores))
	else:
		for marcador in inimigos:
			var inimigo := marcador.dado()
			if inimigo == null:
				continue
			linhas.append("  - %s (HP %d)" % [inimigo.nome, marcador.vida_atual])
			linhas.append("      Flores: %s" % nomes_das_flores(inimigo.flores))
	return "\n".join(linhas)


func nomes_das_flores(lista: Array[DadoFlor]) -> String:
	if lista.is_empty():
		return "nenhuma"
	var nomes: PackedStringArray = []
	for flor in lista:
		nomes.append(flor.nome)
	return ", ".join(nomes)


func montar_texto_resultado(vitoria: bool) -> String:
	if not vitoria:
		return "Derrota.\n\nNenhuma recompensa."

	var rec := GameManager.calcular_recompensas(dado)
	var linhas: PackedStringArray = ["Vitória!", ""]

	if not rec["primeira_vez"]:
		linhas.append("Batalha já vencida antes: sem recompensas de flores.")
		linhas.append("")

	linhas.append("Flores:")
	if dado.flores_recompensa.is_empty():
		linhas.append("  (esta batalha não dá flores)")
	for flor in dado.flores_recompensa:
		if rec["primeira_vez"]:
			linhas.append("  [+] %s" % flor.nome)
		else:
			linhas.append("  [ ] %s (já recebida)" % flor.nome)

	linhas.append("")
	linhas.append("Itens-chave:")
	if dado.itens_chave_recompensa.is_empty():
		linhas.append("  (esta batalha não dá itens-chave)")
	for item in dado.itens_chave_recompensa:
		if rec["itens_chave"].has(item):
			linhas.append("  [+] %s" % item.nome)
		else:
			linhas.append("  [ ] %s (já possui)" % item.nome)

	return "\n".join(linhas)


func mostrar_resultado(vitoria: bool) -> void:
	resultado_mostrado = true
	venceu = vitoria
	info.text = montar_texto_resultado(vitoria)
	botao_vitoria.visible = false
	botao_derrota.visible = false
	botao_continuar.visible = true
	botao_continuar.grab_focus()


func terminar_batalha(vitoria: bool) -> void:
	var resultado := ResultadoBatalha.new()
	resultado.vitoria = vitoria
	terminou.emit(resultado)


func fugir() -> void:
	var resultado := ResultadoBatalha.new()
	resultado.vitoria = false
	resultado.fugiu = true
	terminou.emit(resultado)


func reiniciar() -> void:
	pedir_reinicio.emit()


func _on_vitoria_pressed() -> void:
	mostrar_resultado(true)


func _on_derrota_pressed() -> void:
	mostrar_resultado(false)


func _on_continuar_pressed() -> void:
	botao_continuar.disabled = true
	terminar_batalha(venceu)
