extends Control

@export_file("*.tscn") var caminho_jogo: String

@onready var titulo: Label = %Titulo
@onready var botoes: VBoxContainer = %Botoes
@onready var iniciar: Button = %Iniciar
@onready var configs: Button = %Configs
@onready var menu_configuracoes: MenuConfiguracoes = %MenuConfiguracoes

var carregando := false


func _ready() -> void:
	Controles.liberar_mouse()
	menu_configuracoes.fechado.connect(fechar_configuracoes)
	for botao: Button in botoes.get_children():
		botao.mouse_entered.connect(Controles.focar_por_mouse.bind(botao))
	animar_entrada()


func animar_entrada() -> void:
	titulo.modulate.a = 0.0
	for botao in botoes.get_children():
		botao.modulate.a = 0.0

	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(titulo, "modulate:a", 1.0, 0.5)
	for botao in botoes.get_children():
		tween.tween_property(botao, "modulate:a", 1.0, 0.18)
	await tween.finished
	iniciar.grab_focus()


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


func _on_configs_pressed() -> void:
	botoes.visible = false
	menu_configuracoes.abrir()


func fechar_configuracoes() -> void:
	botoes.visible = true
	configs.grab_focus()


func _on_sair_pressed() -> void:
	get_tree().quit()
