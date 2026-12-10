extends MenuLateral

@onready var batalha: Batalha2D = get_parent()

@onready var aba_continuar: AbaLateral = %AbaContinuar
@onready var aba_equipe: AbaLateral = %AbaEquipe
@onready var aba_reiniciar: AbaLateral = %AbaReiniciar
@onready var aba_sair: AbaLateral = %AbaSair

@onready var painel_equipe: Control = %Equipe
@onready var texto_membros: Label = %Membros


func _ready() -> void:
	super()
	registrar_paineis({ aba_equipe: painel_equipe })

	aba_continuar.selecionada.connect(fechar)
	aba_reiniciar.selecionada.connect(reiniciar)
	aba_sair.selecionada.connect(sair)


func _exit_tree() -> void:
	if aberto:
		get_tree().paused = false


func pode_abrir() -> bool:
	return not batalha.resultado_mostrado


func ao_abrir() -> void:
	texto_membros.text = _montar_texto_equipe()


func _montar_texto_equipe() -> String:
	var linhas: PackedStringArray = ["Batalha: %s" % batalha.dado.nome, "", "Equipe:"]
	for membro in batalha.equipe:
		linhas.append("  - %s (HP %d)" % [membro.nome, membro.vida])
		linhas.append("      Flores: %s" % _nomes_das_flores(GameManager.flores_do_membro(membro)))
	linhas.append("")
	linhas.append("Inimigos:")
	for inimigo in batalha.dado.inimigos:
		linhas.append("  - %s (HP %d)" % [inimigo.nome, inimigo.vida])
		linhas.append("      Flores: %s" % _nomes_das_flores(inimigo.flores))
	return "\n".join(linhas)


func _nomes_das_flores(lista: Array[DadoFlor]) -> String:
	if lista.is_empty():
		return "nenhuma"
	var nomes: PackedStringArray = []
	for flor in lista:
		nomes.append(flor.nome)
	return ", ".join(nomes)


func reiniciar() -> void:
	fechar()
	batalha.reiniciar()


func sair() -> void:
	fechar()
	batalha.fugir()
