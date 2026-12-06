extends MenuLateral
## Menu aberto durante a batalha 2D. Navegação/controle ficam em MenuLateral.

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
	texto_membros.text = batalha.montar_texto_inicial()


func reiniciar() -> void:
	fechar()
	batalha.reiniciar()


func sair() -> void:
	fechar()
	batalha.fugir()
