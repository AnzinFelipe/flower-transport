extends MenuLateral

@export_file("*.tscn") var caminho_inicio: String

@onready var aba_continuar: AbaLateral = %AbaContinuar
@onready var aba_equipe: AbaLateral = %AbaEquipe
@onready var aba_inventario: AbaLateral = %AbaInventario
@onready var aba_missao: AbaLateral = %AbaMissao
@onready var aba_inicio: AbaLateral = %AbaInicio
@onready var aba_sair: AbaLateral = %AbaSair

@onready var painel_equipe: PainelEquipe = %Equipe
@onready var painel_inventario: PainelInventario = %Inventario
@onready var painel_missao: Control = %Missao

@onready var sem_missao: Label = %SemMissao
@onready var titulo_missao: Label = %Titulo
@onready var descricao_missao: Label = %Descricao
@onready var objetivo_missao: Label = %Objetivo

var em_dialogo := false


func _ready() -> void:
	super()
	registrar_paineis(
		{ aba_equipe: painel_equipe, aba_inventario: painel_inventario, aba_missao: painel_missao }
	)

	aba_inicio.selecionada.connect(ir_menu_inicial)
	aba_sair.selecionada.connect(get_tree().quit)
	aba_continuar.selecionada.connect(fechar)

	GameManager.missao_mudou.connect(atualizar_painel)
	DialogueManager.dialogue_started.connect(dialogo_comecou)
	DialogueManager.dialogue_ended.connect(dialogo_terminou)
	atualizar_painel(GameManager.missao_atual)


func pode_abrir() -> bool:
	return GameManager.pode_pausar() and not em_dialogo


func ao_abrir() -> void:
	atualizar_painel(GameManager.missao_atual)
	painel_equipe.atualizar()
	painel_inventario.atualizar()


func fechar() -> void:
	super()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func atualizar_painel(missao: DadoMissao) -> void:
	var tem_missao := missao != null
	sem_missao.visible = not tem_missao
	titulo_missao.visible = tem_missao
	descricao_missao.visible = tem_missao
	objetivo_missao.visible = tem_missao
	if tem_missao:
		titulo_missao.text = missao.titulo
		descricao_missao.text = missao.descricao
		objetivo_missao.text = "Objetivo: %s" % missao.objetivo


func dialogo_comecou(_resource: DialogueResource) -> void:
	em_dialogo = true


func dialogo_terminou(_resource: DialogueResource) -> void:
	em_dialogo = false


func ir_menu_inicial() -> void:
	if caminho_inicio.is_empty():
		push_error("menu_pausa: o caminho para o menu inicial está vazio")
		return
	aberto = false
	get_tree().paused = false
	visible = false
	await Transicoes.escurecer()
	get_tree().change_scene_to_file(caminho_inicio)
	Transicoes.clarear()
