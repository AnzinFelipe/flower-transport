class_name PainelInicio
extends Control

## Faixa de início de batalha: título, "Iniciar" e "Tutorial" (tabela de controles).

signal iniciar

@onready var escurecer: ColorRect = $Escurecer
@onready var faixa: PanelContainer = %Faixa
@onready var conteudo: Control = %Conteudo
@onready var titulo: Label = %Titulo
@onready var botao_iniciar: Button = %Iniciar
@onready var botao_tutorial: Button = %Tutorial
@onready var painel_tutorial: PanelContainer = %PainelTutorial
@onready var texto_tutorial: RichTextLabel = %TextoTutorial
@onready var botao_voltar: Button = %Voltar

var _pronto := false # só aceita comandos depois da animação de entrada


func _ready() -> void:
	hide()
	painel_tutorial.hide()
	texto_tutorial.text = _texto_controles()
	botao_iniciar.pressed.connect(_ao_iniciar)
	botao_tutorial.pressed.connect(_abrir_tutorial)
	botao_voltar.pressed.connect(_fechar_tutorial)


func mostrar(nome_batalha: String) -> void:
	titulo.text = nome_batalha
	escurecer.modulate.a = 1.0
	show()
	await _animar_entrada()
	_pronto = true
	botao_iniciar.grab_focus()


## A/D trocam de botão e J confirma. Enter, Espaço e A já apertam o botão focado sozinhos.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _pronto:
		return
	if painel_tutorial.visible:
		if event.is_action_pressed(&"cancelar") or event.is_action_pressed(&"confirmar"):
			_fechar_tutorial()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"andar_esquerda"):
		botao_iniciar.grab_focus()
	elif event.is_action_pressed(&"andar_direita"):
		botao_tutorial.grab_focus()
	elif event.is_action_pressed(&"confirmar"):
		var foco := get_viewport().gui_get_focus_owner()
		if foco is Button and is_ancestor_of(foco):
			foco.pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


# --- Ações ----------

func _ao_iniciar() -> void:
	if not _pronto:
		return
	_pronto = false
	await _animar_saida()
	hide()
	iniciar.emit()


func _abrir_tutorial() -> void:
	faixa.hide()
	painel_tutorial.show()
	botao_voltar.grab_focus()


func _fechar_tutorial() -> void:
	painel_tutorial.hide()
	faixa.show()
	botao_tutorial.grab_focus()


# --- Animações ----------

func _animar_entrada() -> void:
	conteudo.modulate.a = 0.0
	await get_tree().process_frame # espera a faixa calcular o próprio tamanho
	faixa.pivot_offset = Vector2(0.0, faixa.size.y / 2.0) # cresce a partir da borda esquerda
	faixa.scale.x = 0.0
	var tween := create_tween()
	tween.tween_property(faixa, "scale:x", 1.0, 0.45) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(conteudo, "modulate:a", 1.0, 0.25) # depois: título e botões aparecem
	await tween.finished


func _animar_saida() -> void:
	faixa.pivot_offset = Vector2(faixa.size.x, faixa.size.y / 2.0) # agora encolhe para a direita
	var tween := create_tween()
	tween.tween_property(conteudo, "modulate:a", 0.0, 0.15)
	tween.tween_property(faixa, "scale:x", 0.0, 0.3) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(escurecer, "modulate:a", 0.0, 0.3)
	await tween.finished


# --- Tutorial ----------

func _texto_controles() -> String:
	var linhas := [
		["Mover o cursor e navegar nos menus", "W A S D", "Analógico esq."],
		["Selecionar personagem / confirmar", _tecla(&"confirmar", 0), _tecla(&"confirmar", 1)],
		["Cancelar / voltar", _tecla(&"cancelar", 0), _tecla(&"cancelar", 1)],
		["Girar câmera (anti-horário)", _tecla(&"girar_camera_esquerda", 0), _tecla(&"girar_camera_esquerda", 1)],
		["Girar câmera (horário)", _tecla(&"girar_camera_direita", 0), _tecla(&"girar_camera_direita", 1)],
		["Pausar", _tecla(&"menu", 0), _tecla(&"menu", 1)],
	]
	var cor := TextoDados.COR_ROTULO
	var texto := "[table=3]"
	texto += "[cell][color=%s]Ação[/color][/cell][cell][color=%s]Teclado[/color][/cell][cell][color=%s]Controle[/color][/cell]" % [cor, cor, cor]
	for linha in linhas:
		texto += "[cell]%s   [/cell][cell][b]%s[/b]   [/cell][cell][b]%s[/b][/cell]" % linha
	texto += "[/table]\n\n"
	texto += TextoDados.apagado("Cada personagem pode andar e agir uma vez por turno. Esperar encerra a vez e recupera flora.")
	return texto


func _tecla(acao: StringName, indice: int) -> String:
	return Controles.NOMES[acao][indice]
