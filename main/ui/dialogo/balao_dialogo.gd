class_name BalaoDialogo
extends CanvasLayer

@export var cores_personagens: Dictionary[String, Color] = { }

@export var dialogue_resource: DialogueResource
@export var start_from_cue: String = ""
@export var auto_start: bool = false
@export var will_block_other_input: bool = true
@export var next_action: StringName = &"ui_accept"
@export var skip_action: StringName = &"ui_cancel"

@onready var audio_stream_player: AudioStreamPlayer = %AudioStreamPlayer
@onready var balloon: Control = %Balloon
@onready var caixa: Control = %Caixa
@onready var deslize: Control = %Deslize
@onready var etiqueta_nome: Control = %EtiquetaNome
@onready var character_label: Label = %CharacterLabel
@onready var dialogue_label: DialogueLabel = %DialogueLabel
@onready var responses_menu: DialogueResponsesMenu = %ResponsesMenu
@onready var progress: Node2D = %Progress

var temporary_game_states: Array = []
var is_waiting_for_input: bool = false
var will_hide_balloon: bool = false
var locals: Dictionary = { }
var mutation_cooldown: Timer = Timer.new()
var _locale: String = TranslationServer.get_locale()
var _personagem_anterior := ""
var _fechando := false

var dialogue_line: DialogueLine:
	set(value):
		if value:
			dialogue_line = value
			apply_dialogue_line()
		else:
			fechar()
	get:
		return dialogue_line


func _ready() -> void:
	balloon.hide()
	Engine.get_singleton("DialogueManager").mutated.connect(_on_mutated)
	if responses_menu.next_action.is_empty():
		responses_menu.next_action = next_action
	mutation_cooldown.timeout.connect(_on_mutation_cooldown_timeout)
	add_child(mutation_cooldown)

	if auto_start:
		assert(
			is_instance_valid(dialogue_resource),
			DMConstants.get_error_message(DMConstants.ERR_MISSING_RESOURCE_FOR_AUTOSTART),
		)
		start()


func _process(_delta: float) -> void:
	if is_instance_valid(dialogue_line):
		progress.visible = (
			not dialogue_label.is_typing and dialogue_line.responses.size() == 0
			and not dialogue_line.has_tag("voice")
		)


func _unhandled_input(_event: InputEvent) -> void:
	if will_block_other_input:
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if (
		what == NOTIFICATION_TRANSLATION_CHANGED
		and _locale != TranslationServer.get_locale() and is_instance_valid(dialogue_label)
	):
		_locale = TranslationServer.get_locale()
		var visible_ratio: float = dialogue_label.visible_ratio
		await dialogue_line.refresh()
		if visible_ratio < 1:
			dialogue_label.skip_typing()


func start(
	with_dialogue_resource: DialogueResource = null,
	cue: String = "",
	extra_game_states: Array = [],
) -> void:
	temporary_game_states = [self] + extra_game_states
	is_waiting_for_input = false
	_fechando = false
	if is_instance_valid(with_dialogue_resource):
		dialogue_resource = with_dialogue_resource
	if not cue.is_empty():
		start_from_cue = cue
	dialogue_line = await dialogue_resource.get_next_dialogue_line(
		start_from_cue,
		temporary_game_states,
	)
	show()


func apply_dialogue_line() -> void:
	mutation_cooldown.stop()

	progress.hide()
	is_waiting_for_input = false
	balloon.focus_mode = Control.FOCUS_ALL
	balloon.grab_focus()

	var personagem := tr(dialogue_line.character, "dialogue")
	etiqueta_nome.visible = not personagem.is_empty()
	character_label.text = personagem
	if not personagem.is_empty():
		pintar_etiqueta(personagem)

	dialogue_label.hide()
	dialogue_label.dialogue_line = dialogue_line

	responses_menu.hide()
	responses_menu.responses = dialogue_line.responses

	var estava_escondido := not balloon.visible
	balloon.show()
	will_hide_balloon = false
	if estava_escondido:
		animar_entrada()
	elif personagem != _personagem_anterior and etiqueta_nome.visible:
		animar_troca_nome()
	_personagem_anterior = personagem

	dialogue_label.show()
	if not dialogue_line.text.is_empty():
		dialogue_label.type_out()
		await dialogue_label.finished_typing

	if dialogue_line.has_tag("voice"):
		audio_stream_player.stream = load(dialogue_line.get_tag_value("voice"))
		audio_stream_player.play()
		await audio_stream_player.finished
		next(dialogue_line.next_id)
	elif dialogue_line.responses.size() > 0:
		balloon.focus_mode = Control.FOCUS_NONE
		mostrar_respostas()
	elif dialogue_line.time != "":
		var time: float = (
			dialogue_line.text.length() * 0.02
			if dialogue_line.time == "auto"
			else dialogue_line \
					.time \
					.to_float()
		)
		await get_tree().create_timer(time).timeout
		next(dialogue_line.next_id)
	else:
		is_waiting_for_input = true
		balloon.focus_mode = Control.FOCUS_ALL
		balloon.grab_focus()


func next(next_id: String) -> void:
	dialogue_line = await dialogue_resource.get_next_dialogue_line(next_id, temporary_game_states)


func pintar_etiqueta(personagem: String) -> void:
	var cor: Color = cores_personagens.get(personagem, cor_automatica(personagem))
	var estilo := etiqueta_nome.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	estilo.bg_color = cor
	estilo.border_color = cor.darkened(0.55)
	etiqueta_nome.add_theme_stylebox_override("panel", estilo)


func cor_automatica(nome: String) -> Color:
	var matiz := float(absi(nome.hash()) % 360) / 360.0
	return Color.from_hsv(matiz, 0.45, 0.55)


#region Animações

func animar_entrada() -> void:
	caixa.modulate.a = 0.0
	deslize.position.y = 40.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(caixa, "modulate:a", 1.0, 0.2)
	t.tween_property(deslize, "position:y", 0.0, 0.3)


func animar_troca_nome() -> void:
	etiqueta_nome.pivot_offset = etiqueta_nome.size / 2.0
	etiqueta_nome.scale = Vector2(0.85, 0.85)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) \
			.tween_property(etiqueta_nome, "scale", Vector2.ONE, 0.2)


func mostrar_respostas() -> void:
	responses_menu.show()
	var atraso := 0.0
	for item in responses_menu.get_menu_items():
		for conexao in item.mouse_entered.get_connections():
			item.mouse_entered.disconnect(conexao.callable)
		if not "Disallowed" in item.name:
			item.mouse_entered.connect(Controles.focar_por_mouse.bind(item))
		item.modulate.a = 0.0
		create_tween().tween_property(item, "modulate:a", 1.0, 0.15).set_delay(atraso)
		atraso += 0.05
	responses_menu.focus_first_item()


func fechar() -> void:
	if _fechando:
		return
	_fechando = true
	if owner != null:
		hide()
		return
	var t := create_tween().set_parallel()
	t.tween_property(caixa, "modulate:a", 0.0, 0.15)
	t.tween_property(responses_menu, "modulate:a", 0.0, 0.15)
	t.chain().tween_callback(queue_free)

#endregion


#region Sinais

func _on_mutation_cooldown_timeout() -> void:
	if will_hide_balloon:
		will_hide_balloon = false
		balloon.hide()


func _on_mutated(mutation: Dictionary) -> void:
	if not mutation.is_inline:
		is_waiting_for_input = false
		will_hide_balloon = true
		mutation_cooldown.start(0.1)


func _on_balloon_gui_input(event: InputEvent) -> void:
	if dialogue_label.is_typing:
		var mouse_was_clicked: bool = (
			event is InputEventMouseButton
			and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()
		)
		var skip_button_was_pressed: bool = (
			event.is_action_pressed(skip_action) or event.is_action_pressed(next_action)
		)
		if mouse_was_clicked or skip_button_was_pressed:
			get_viewport().set_input_as_handled()
			dialogue_label.skip_typing()
			return

	if not is_waiting_for_input:
		return
	if dialogue_line.responses.size() > 0:
		return

	get_viewport().set_input_as_handled()

	if (
		event is InputEventMouseButton and event.is_pressed()
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		next(dialogue_line.next_id)
	elif event.is_action_pressed(next_action) and get_viewport().gui_get_focus_owner() == balloon:
		next(dialogue_line.next_id)


func _on_responses_menu_response_selected(response: DialogueResponse) -> void:
	next(response.next_id)

#endregion
