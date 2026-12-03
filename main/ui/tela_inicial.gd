extends Control

@export_file("*.tscn") var caminho_jogo: String

var carregando := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_iniciar_pressed() -> void:
	if carregando:
		return
	if caminho_jogo.is_empty():
		push_error("tela_inicial: o caminho para o jogo está vazio")
		return
	carregando = true
	await Transicoes.escurecer()
	get_tree().change_scene_to_file(caminho_jogo)
	Transicoes.clarear()


func _on_sair_pressed() -> void:
	get_tree().quit()
