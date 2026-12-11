class_name TelaAgradecimento
extends CanvasLayer

@export var missao: DadoMissao
@export var espera := 2.5
@export_file("*.tscn") var caminho_inicio: String

@onready var botao: Button = %Voltar
@onready var conteudo: CenterContainer = %Conteudo
@onready var fundo: TextureRect = %Fundo

var aberta := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	botao.pressed.connect(voltar_ao_menu)
	botao.mouse_entered.connect(Controles.focar_por_mouse.bind(botao))
	GameManager.missao_finalizada.connect(ao_concluir_missao)


func ao_concluir_missao(concluida: DadoMissao) -> void:
	if missao != null and concluida != missao:
		return
	await DialogueManager.dialogue_ended
	await get_tree().create_timer(espera).timeout
	abrir()


func abrir() -> void:
	if aberta:
		return
	aberta = true
	get_tree().paused = true
	Controles.liberar_mouse()

	fundo.modulate.a = 0.0
	conteudo.modulate.a = 0.0
	visible = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(fundo, "modulate:a", 1.0, 0.8)
	tween.tween_property(conteudo, "modulate:a", 1.0, 0.6)
	await tween.finished
	botao.grab_focus()


func fechar() -> void:
	aberta = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func voltar_ao_menu() -> void:
	if caminho_inicio.is_empty():
		push_error("tela_agradecimento: o caminho para o menu inicial está vazio")
		return
	aberta = false
	Transicoes.trocar_cena(caminho_inicio)


func _unhandled_input(_event: InputEvent) -> void:
	if aberta:
		get_viewport().set_input_as_handled()
