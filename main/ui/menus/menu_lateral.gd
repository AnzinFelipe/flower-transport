class_name MenuLateral
extends CanvasLayer

@onready var abas: VBoxContainer = %Abas
@onready var painel: PanelContainer = %Painel
@onready var dica: Label = %Dica

var paineis: Dictionary = { }
var aberto := false
var aba_ativa: AbaLateral
var dentro_do_painel := false
var foco_anterior: Control
var mouse_anterior := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	for aba in abas.get_children():
		aba.focada.connect(focar_aba.bind(aba))
	Controles.dispositivo_mudou.connect(atualizar_dica.unbind(1))
	Controles.dispositivo_mudou.connect(ao_mudar_dispositivo)
	atualizar_dica()


func registrar_paineis(novos: Dictionary) -> void:
	paineis = novos
	for aba in paineis:
		aba.selecionada.connect(ao_selecionar_aba_com_painel)


func ao_selecionar_aba_com_painel() -> void:
	if Controles.ultimo_foi_mouse:
		return
	entrar_no_painel()


#region Para sobrescrever

func pode_abrir() -> bool:
	return true


func ao_abrir() -> void:
	pass

#endregion


#region Input

func _input(event: InputEvent) -> void:
	if not aberto:
		return
	if dentro_do_painel and not Controles.usando_controle \
			and (event is InputEventMouseMotion or event is InputEventMouseButton):
		liberar_abas()
	conter_navegacao(event)


func conter_navegacao(event: InputEvent) -> void:
	if not prender_foco(abas, event, true):
		prender_foco(painel, event)


func _unhandled_input(event: InputEvent) -> void:
	if aberto:
		if event.is_action_pressed("ui_cancel"):
			if dentro_do_painel or foco_no_painel():
				voltar_para_abas()
			else:
				fechar()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("menu"):
			fechar()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("menu") and pode_abrir():
		abrir()
		get_viewport().set_input_as_handled()

#endregion


#region Abrir / fechar

func abrir() -> void:
	foco_anterior = get_viewport().gui_get_focus_owner()
	if foco_anterior != null:
		foco_anterior.release_focus()
	mouse_anterior = Input.mouse_mode
	ao_abrir()
	painel.visible = false
	aba_ativa = null
	liberar_abas()
	aberto = true
	visible = true
	get_tree().paused = true
	Controles.liberar_mouse()

	var atraso := 0.0
	for aba in abas.get_children():
		aba.entrar(atraso)
		atraso += 0.04

	await get_tree().create_timer(atraso + 0.25).timeout
	if aberto and get_viewport().gui_get_focus_owner() == null:
		abas.get_child(0).focar()


func fechar() -> void:
	aberto = false
	visible = false
	liberar_abas()
	get_tree().paused = false
	if mouse_anterior == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Controles.liberar_mouse()
	if is_instance_valid(foco_anterior) and foco_anterior.is_visible_in_tree():
		foco_anterior.grab_focus()
	foco_anterior = null

#endregion


#region Abas e painel

func focar_aba(aba: AbaLateral) -> void:
	var alvo: Control = paineis.get(aba)
	var estava_visivel := painel.visible
	painel.visible = alvo != null
	for p in paineis.values():
		p.visible = (p == alvo)
	aba_ativa = aba if alvo != null else null
	for a in abas.get_children():
		a.marcar_ativa(a == aba_ativa)
	if alvo != null and not estava_visivel:
		painel.modulate.a = 0.0
		create_tween().tween_property(painel, "modulate:a", 1.0, 0.15)


func entrar_no_painel() -> bool:
	if aba_ativa == null:
		return false
	var primeiro := primeiro_focavel(paineis[aba_ativa])
	if primeiro == null:
		return false
	dentro_do_painel = true
	for aba in abas.get_children():
		aba.botao.focus_mode = Control.FOCUS_NONE
	primeiro.grab_focus()
	return true


func voltar_para_abas() -> void:
	liberar_abas()
	if aba_ativa != null:
		aba_ativa.focar()
	else:
		abas.get_child(0).focar()


func liberar_abas() -> void:
	dentro_do_painel = false
	for aba in abas.get_children():
		aba.botao.focus_mode = Control.FOCUS_ALL


func aba_com_foco() -> AbaLateral:
	var foco := get_viewport().gui_get_focus_owner()
	for aba in paineis:
		if aba.botao == foco:
			return aba
	return null


func foco_no_painel() -> bool:
	var foco := get_viewport().gui_get_focus_owner()
	return foco != null and painel.is_ancestor_of(foco)


static func direcao_do_evento(event: InputEvent) -> int:
	if event.is_action_pressed("ui_up", true):
		return SIDE_TOP
	if event.is_action_pressed("ui_down", true):
		return SIDE_BOTTOM
	if event.is_action_pressed("ui_left", true):
		return SIDE_LEFT
	if event.is_action_pressed("ui_right", true):
		return SIDE_RIGHT
	return -1


static func prender_foco(area: Control, event: InputEvent, so_vertical := false) -> bool:
	var lado := direcao_do_evento(event)
	if lado == -1:
		return false
	var foco := area.get_viewport().gui_get_focus_owner()
	if foco == null or not area.is_ancestor_of(foco):
		return false
	if not (so_vertical and (lado == SIDE_LEFT or lado == SIDE_RIGHT)):
		var proximo := foco.find_valid_focus_neighbor(lado as Side)
		if proximo != null and area.is_ancestor_of(proximo):
			return false # anda normalmente dentro da área
	area.get_viewport().set_input_as_handled()
	return true


static func primeiro_focavel(no: Node) -> Control:
	var reserva: Control = null
	for filho in no.get_children():
		if filho is Control and not filho.is_visible_in_tree():
			continue
		if filho is Control and filho.focus_mode == Control.FOCUS_ALL:
			if not (filho is BaseButton and filho.disabled):
				return filho
			if reserva == null:
				reserva = filho
		var dentro := primeiro_focavel(filho)
		if dentro != null:
			if not (dentro is BaseButton and dentro.disabled):
				return dentro
			if reserva == null:
				reserva = dentro
	return reserva

#endregion


func ao_mudar_dispositivo(usando_controle: bool) -> void:
	if aberto and dentro_do_painel and not usando_controle:
		liberar_abas()


func atualizar_dica() -> void:
	if Controles.usando_controle:
		dica.text = "B  voltar   X  ver detalhes   Start  fechar"
	else:
		dica.text = "E  ver detalhes   Esc  voltar"
