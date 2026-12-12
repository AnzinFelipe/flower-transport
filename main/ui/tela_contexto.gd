extends Control

@export_file("*.tscn") var caminho_jogo: String
@export var espera_minima := 1.0

@onready var dica: Label = get_node_or_null("%Dica")

var pode_continuar := false
var saindo := false


func _ready() -> void:
	if dica != null:
		dica.modulate.a = 0.0
	await get_tree().create_timer(espera_minima).timeout
	pode_continuar = true
	if dica != null:
		create_tween().tween_property(dica, "modulate:a", 1.0, 0.5)


func _unhandled_input(event: InputEvent) -> void:
	if not pode_continuar or saindo:
		return
	var apertou: bool = (
		(
			event is InputEventKey or event is InputEventJoypadButton
			or event is InputEventMouseButton
		)
		and event.is_pressed() and not event.is_echo()
	)
	if apertou:
		saindo = true
		Transicoes.trocar_cena(caminho_jogo)
