extends CanvasLayer

@onready var batalha: Batalha2D = get_parent()

@onready var abas: VBoxContainer = %Abas
@onready var aba_continuar: AbaLateral = %AbaContinuar
@onready var aba_equipe: AbaLateral = %AbaEquipe
@onready var aba_reiniciar: AbaLateral = %AbaReiniciar
@onready var aba_sair: AbaLateral = %AbaSair

@onready var painel: PanelContainer = %Painel
@onready var painel_equipe: Control = %Equipe
@onready var texto_membros: Label = %Membros

var paineis: Dictionary = { }
var aberto := false
var mouse_anterior := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	paineis = { aba_equipe: painel_equipe }

	for aba in abas.get_children():
		aba.focada.connect(focar_aba.bind(aba))

	aba_continuar.selecionada.connect(fechar)
	aba_reiniciar.selecionada.connect(reiniciar)
	aba_sair.selecionada.connect(sair)


func _exit_tree() -> void:
	if aberto:
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if aberto:
		fechar()
		get_viewport().set_input_as_handled()
	elif not batalha.resultado_mostrado:
		abrir()
		get_viewport().set_input_as_handled()


func abrir() -> void:
	mouse_anterior = Input.mouse_mode
	texto_membros.text = batalha.montar_texto_inicial()
	painel.visible = false
	aberto = true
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
	aberto = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = mouse_anterior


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


func reiniciar() -> void:
	fechar()
	batalha.reiniciar()


func sair() -> void:
	fechar()
	batalha.fugir()
