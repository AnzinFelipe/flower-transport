class_name AbaLateral
extends Control

signal selecionada
signal focada

@export var texto: String = "Aba"
@export var recuo_foco: float = 24.0

@onready var botao: Button = %Botao

var tween: Tween


func _ready() -> void:
	botao.text = texto
	botao.pressed.connect(selecionada.emit)
	botao.focus_entered.connect(ao_focar)
	botao.focus_exited.connect(mover.bind(0.0))
	botao.mouse_entered.connect(botao.grab_focus)


func focar() -> void:
	botao.grab_focus()


func entrar(atraso: float) -> void:
	botao.position.x = -size.x
	botao.modulate.a = 0.0
	if tween:
		tween.kill()
	tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(botao, "position:x", 0.0, 0.2).set_delay(atraso)
	tween.tween_property(botao, "modulate:a", 1.0, 0.2).set_delay(atraso)


func ao_focar() -> void:
	mover(recuo_foco)
	focada.emit()


func mover(destino: float) -> void:
	if tween:
		tween.kill()
	tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(botao, "position:x", destino, 0.12)
