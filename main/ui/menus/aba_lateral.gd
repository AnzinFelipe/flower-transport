class_name AbaLateral
extends Control

signal selecionada
signal focada

@export var texto: String = "Aba"
@export var recuo_foco: float = 24.0
@export var destrutiva := false
@export var texto_confirmacao: String = "Tem certeza? Confirme"

@onready var botao: Button = %Botao

var tween: Tween
var tween_entrada: Tween
var entrando := false
var destino_x := 0.0
var ativa := false
var confirmando := false


func _ready() -> void:
	botao.text = texto
	if destrutiva:
		botao.add_theme_color_override("font_color", Color(0.949, 0.655, 0.765))
	botao.pressed.connect(ao_pressionar)
	botao.focus_entered.connect(ao_focar)
	botao.focus_exited.connect(ao_desfocar)
	botao.mouse_entered.connect(ao_passar_mouse)


func ao_passar_mouse() -> void:
	Controles.focar_por_mouse(botao)


func focar() -> void:
	botao.grab_focus()


func entrar(atraso: float) -> void:
	marcar_ativa(false)
	cancelar_confirmacao()
	if tween:
		tween.kill()
	if tween_entrada:
		tween_entrada.kill()
	entrando = true
	destino_x = 0.0
	botao.position.x = -size.x
	botao.modulate.a = 0.0
	tween_entrada = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	tween_entrada.tween_property(botao, "position:x", 0.0, 0.28).set_delay(atraso)
	tween_entrada.tween_property(botao, "modulate:a", 1.0, 0.2).set_delay(atraso)
	tween_entrada.finished.connect(terminar_entrada)


func terminar_entrada() -> void:
	entrando = false
	if destino_x != botao.position.x:
		mover(destino_x)


func marcar_ativa(valor: bool) -> void:
	ativa = valor
	botao.theme_type_variation = &"AbaMenuAtiva" if ativa else &"AbaMenu"
	if not botao.has_focus():
		mover(recuo_foco if ativa else 0.0)


func ao_pressionar() -> void:
	if destrutiva and not confirmando:
		confirmando = true
		botao.text = texto_confirmacao
		return
	cancelar_confirmacao()
	selecionada.emit()


func cancelar_confirmacao() -> void:
	confirmando = false
	botao.text = texto


func ao_focar() -> void:
	mover(recuo_foco)
	focada.emit()


func ao_desfocar() -> void:
	cancelar_confirmacao()
	if not ativa:
		mover(0.0)


func mover(destino: float) -> void:
	destino_x = destino
	if entrando:
		return
	if tween:
		tween.kill()
	tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(botao, "position:x", destino, 0.12)
