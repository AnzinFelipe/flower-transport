extends Node

signal dispositivo_mudou(usando_controle: bool)

const NOMES := {
	&"interagir": ["E", "X"],
	&"ui_accept": ["Enter", "A"],
	&"ui_cancel": ["Esc", "B"],
	&"menu": ["Esc", "Start"],
	&"pular": ["Espaço", "A"],
	&"aba_anterior": ["Q", "LB"],
	&"aba_proxima": ["E", "RB"],
	&"confirmar": ["J", "A"],
	&"cancelar": ["K", "B"],
	&"girar_camera_esquerda": ["Q", "LB"],
	&"girar_camera_direita": ["E", "RB"],
}

const LIMITE_ANALOGICO := 0.5
const LIMITE_MOUSE := 24.0
const IGNORAR_MOUSE_MS := 300

var usando_controle := false
var ultimo_foi_mouse := false

var _distancia_mouse := 0.0
var _modo_mouse_anterior := Input.MOUSE_MODE_VISIBLE
var _ignorar_mouse_ate := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	usando_controle = false


func liberar_mouse() -> void:
	if usando_controle:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		mandar_cursor_pro_canto.call_deferred()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func mandar_cursor_pro_canto() -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN:
		return
	_ignorar_mouse_ate = Time.get_ticks_msec() + IGNORAR_MOUSE_MS
	var viewport := get_viewport()
	viewport.warp_mouse(viewport.get_visible_rect().size - Vector2(24, 24))


func _process(_delta: float) -> void:
	if usando_controle and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		mandar_cursor_pro_canto()
	elif not usando_controle and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if Input.mouse_mode != _modo_mouse_anterior:
		_modo_mouse_anterior = Input.mouse_mode
		_ignorar_mouse_ate = Time.get_ticks_msec() + IGNORAR_MOUSE_MS
		_distancia_mouse = 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		usar_controle()
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > LIMITE_ANALOGICO:
			usar_controle()
	elif event is InputEventKey:
		ultimo_foi_mouse = false
		mudar(false)
	elif event is InputEventMouseButton:
		ultimo_foi_mouse = true
		mudar(false)
	elif event is InputEventMouseMotion:
		if not usando_controle:
			ultimo_foi_mouse = true
			return
		if Time.get_ticks_msec() < _ignorar_mouse_ate:
			return
		_distancia_mouse += event.relative.length()
		if _distancia_mouse > LIMITE_MOUSE:
			ultimo_foi_mouse = true
			mudar(false)
			focar_botao_sob_mouse.call_deferred()


func usar_controle() -> void:
	ultimo_foi_mouse = false
	_distancia_mouse = 0.0
	mudar(true)


func mudar(controle: bool) -> void:
	if controle == usando_controle:
		return
	usando_controle = controle
	dispositivo_mudou.emit(usando_controle)


func botao(acao: StringName) -> String:
	var nomes: Array = NOMES.get(acao, ["?", "?"])
	return nomes[1] if usando_controle else nomes[0]


func formatar(texto: String) -> String:
	for acao in NOMES:
		texto = texto.replace("{%s}" % acao, botao(acao))
	return texto


func focar_botao_sob_mouse() -> void:
	var embaixo := get_viewport().gui_get_hovered_control()
	if embaixo is BaseButton:
		focar_por_mouse(embaixo)


func focar_por_mouse(controle: Control) -> void:
	if usando_controle:
		return
	if controle.is_visible_in_tree() and controle.focus_mode != Control.FOCUS_NONE:
		controle.grab_focus()
