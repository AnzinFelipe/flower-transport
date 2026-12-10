class_name PainelResultado
extends Control

## Tela de fim de batalha: título, nome da batalha e recompensas.

signal continuar

const COR_DERROTA := Color("#f2a7c3")
const COR_NOVO := "#9be89b"

@onready var painel: PanelContainer = %PainelFimLuta
@onready var titulo: Label = %Titulo
@onready var subtitulo: Label = %Subtitulo
@onready var recompensas: RichTextLabel = %Recompensas
@onready var botao_continuar: Button = %Continuar


func _ready() -> void:
	hide()
	recompensas.add_theme_stylebox_override("normal", TextoDados.fundo_cartao(18.0, 0.06))
	botao_continuar.pressed.connect(_ao_continuar)

func mostrar(vitoria: bool, dado: DadoBatalha) -> void:
	titulo.text = "Vitória!" if vitoria else "Derrota"
	if vitoria:
		titulo.remove_theme_color_override("font_color")
	else:
		titulo.add_theme_color_override("font_color", COR_DERROTA)
	subtitulo.text = dado.nome
	recompensas.text = _texto_vitoria(dado) if vitoria else _texto_derrota()
	botao_continuar.disabled = false
	show()
	botao_continuar.grab_focus()
	_animar_entrada()

## J também continua, como no resto da batalha (Enter, Espaço e A já apertam o botão focado).
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"confirmar"):
		get_viewport().set_input_as_handled()
		_ao_continuar()

func _ao_continuar() -> void:
	if botao_continuar.disabled:
		return # evita continuar duas vezes (ex.: A do controle conta como clique E como confirmar)
	botao_continuar.disabled = true
	continuar.emit()

# --- Textos ----------

func _texto_vitoria(dado: DadoBatalha) -> String:
	var rec := GameManager.calcular_recompensas(dado)
	var linhas: PackedStringArray = []

	if not rec["primeira_vez"]:
		linhas.append(TextoDados.apagado("Batalha já vencida antes: sem novas recompensas."))
		linhas.append("")

	linhas.append("[color=%s]Flores[/color]" % TextoDados.COR_ROTULO)
	if dado.flores_recompensa.is_empty():
		linhas.append("   " + TextoDados.apagado("Esta batalha não dá flores"))
	for flor in dado.flores_recompensa:
		var linha := "   " + TextoDados.nome_com_elemento(flor)
		if rec["primeira_vez"]:
			linha += "   [color=%s]+ nova[/color]" % COR_NOVO
		else:
			linha += "   " + TextoDados.apagado("(já recebida)")
		linhas.append(linha)

	linhas.append("")
	linhas.append("[color=%s]Itens-chave[/color]" % TextoDados.COR_ROTULO)
	if dado.itens_chave_recompensa.is_empty():
		linhas.append("   " + TextoDados.apagado("Esta batalha não dá itens-chave"))
	for item in dado.itens_chave_recompensa:
		var linha := "   [b][color=%s]%s[/color][/b]" % [TextoDados.COR_NOME, item.nome]
		if rec["itens_chave"].has(item):
			linha += "   [color=%s]+ novo[/color]" % COR_NOVO
		else:
			linha += "   " + TextoDados.apagado("(já possui)")
		linhas.append(linha)

	return "\n".join(linhas)

func _texto_derrota() -> String:
	return "[center]%s[/center]" % TextoDados.apagado("Nenhuma recompensa.")


# --- Animação ----------

func _animar_entrada() -> void:
	modulate.a = 0.0
	await get_tree().process_frame # espera o painel calcular o próprio tamanho
	painel.pivot_offset = painel.size / 2.0 # cresce a partir do centro
	painel.scale = Vector2(0.9, 0.9)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.25)
	tween.tween_property(painel, "scale", Vector2.ONE, 0.3) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) # leve "pulo" no final
