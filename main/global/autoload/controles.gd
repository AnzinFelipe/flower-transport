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
}

const LIMITE_ANALOGICO := 0.5
const LIMITE_MOUSE := 4.0

var usando_controle := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	usando_controle = not Input.get_connected_joypads().is_empty()


func _process(_delta: float) -> void:
	if usando_controle and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	elif not usando_controle and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		mudar(true)
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > LIMITE_ANALOGICO:
			mudar(true)
	elif event is InputEventKey or event is InputEventMouseButton:
		mudar(false)
	elif event is InputEventMouseMotion:
		if event.relative.length() > LIMITE_MOUSE:
			mudar(false)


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
