class_name MenuConfiguracoes
extends PanelContainer

signal fechado

@onready var volume: HSlider = %Volume
@onready var valor_volume: Label = %ValorVolume
@onready var tela_cheia: CheckButton = %TelaCheia
@onready var voltar: Button = %Voltar


func _ready() -> void:
	visible = false
	volume.value = db_to_linear(AudioServer.get_bus_volume_db(0)) * 100.0
	atualizar_texto_volume(volume.value)
	tela_cheia.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

	volume.value_changed.connect(mudar_volume)
	tela_cheia.toggled.connect(mudar_tela_cheia)
	voltar.pressed.connect(fechar)


func abrir() -> void:
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
	volume.grab_focus()


func fechar() -> void:
	visible = false
	fechado.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


func mudar_volume(valor: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(valor / 100.0))
	AudioServer.set_bus_mute(0, valor <= 0.0)
	atualizar_texto_volume(valor)


func atualizar_texto_volume(valor: float) -> void:
	valor_volume.text = "%d%%" % roundi(valor)


func mudar_tela_cheia(ligada: bool) -> void:
	if ligada:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
