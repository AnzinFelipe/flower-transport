extends CanvasLayer

@export_file("*.tscn") var caminho_inicio: String

@onready var abas: VBoxContainer = %Abas
@onready var aba_continuar: AbaLateral = %AbaContinuar
@onready var aba_equipe: AbaLateral = %AbaEquipe
@onready var aba_inventario: AbaLateral = %AbaInventario
@onready var aba_missao: AbaLateral = %AbaMissao
@onready var aba_inicio: AbaLateral = %AbaInicio
@onready var aba_sair: AbaLateral = %AbaSair

@onready var painel: PanelContainer = %Painel
@onready var painel_equipe: PainelEquipe = %Equipe
@onready var painel_inventario: PainelInventario = %Inventario
@onready var painel_missao: Control = %Missao

@onready var sem_missao: Label = %SemMissao
@onready var titulo_missao: Label = %Titulo
@onready var descricao_missao: Label = %Descricao
@onready var objetivo_missao: Label = %Objetivo

var paineis: Dictionary = { }
var em_dialogo := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	paineis = {
		aba_equipe: painel_equipe,
		aba_inventario: painel_inventario,
		aba_missao: painel_missao,
	}

	for aba in abas.get_children():
		aba.focada.connect(focar_aba.bind(aba))

	aba_inicio.selecionada.connect(ir_menu_inicial)
	aba_sair.selecionada.connect(get_tree().quit)
	aba_continuar.selecionada.connect(fechar)

	GameManager.missao_mudou.connect(atualizar_painel)
	DialogueManager.dialogue_started.connect(dialogo_comecou)
	DialogueManager.dialogue_ended.connect(dialogo_terminou)
	atualizar_painel(GameManager.missao_atual)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		fechar()
		get_viewport().set_input_as_handled()
	elif GameManager.pode_pausar() and not em_dialogo:
		abrir()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	atualizar_painel(GameManager.missao_atual)
	painel_equipe.atualizar()
	painel_inventario.atualizar()
	painel.visible = false
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var atraso := 0.0
	for aba in abas.get_children():
		aba.entrar(atraso)
		atraso += 0.04

	await get_tree().create_timer(atraso + 0.25).timeout
	if visible:
		aba_continuar.focar()


func fechar() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func focar_aba(aba: AbaLateral) -> void:
	var alvo: Control = paineis.get(aba)
	var estava_visivel := painel.visible
	painel.visible = alvo != null
	for p in paineis.values():
		p.visible = (p == alvo)
	for a in abas.get_children():
		a.marcar_ativa(a == aba and alvo != null)
	if alvo != null and not estava_visivel:
		painel.modulate.a = 0.0
		create_tween().tween_property(painel, "modulate:a", 1.0, 0.15)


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
	get_tree().paused = false
	visible = false
	await Transicoes.escurecer()
	get_tree().change_scene_to_file(caminho_inicio)
	Transicoes.clarear()
