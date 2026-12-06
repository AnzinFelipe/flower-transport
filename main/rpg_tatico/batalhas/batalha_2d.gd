class_name Batalha2D
extends Node2D

signal terminou(resultado: ResultadoBatalha)
signal pedir_reinicio

var dado: DadoBatalha
var equipe: Array[DadoUnidade]
var venceu := false
var resultado_mostrado := false

@onready var info: Label = %Info
@onready var botao_vitoria: Button = %Vitoria
@onready var botao_derrota: Button = %Derrota
@onready var botao_continuar: Button = %Continuar


func setup(novo_dado: DadoBatalha, nova_equipe: Array[DadoUnidade]) -> void:
	dado = novo_dado
	equipe = nova_equipe


func _ready() -> void:
	botao_continuar.visible = false
	info.text = montar_texto_inicial()
	botao_vitoria.grab_focus.call_deferred()


func montar_texto_inicial() -> String:
	var linhas: PackedStringArray = ["Batalha: %s" % dado.nome, "", "Equipe:"]
	for membro in equipe:
		linhas.append("  - %s (HP %d)" % [membro.nome, membro.vida])
		linhas.append("      Flores: %s" % nomes_das_flores(GameManager.flores_do_membro(membro)))
	linhas.append("")
	linhas.append("Inimigos:")
	for inimigo in dado.inimigos:
		linhas.append("  - %s (HP %d)" % [inimigo.nome, inimigo.vida])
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
