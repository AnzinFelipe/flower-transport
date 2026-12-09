class_name PainelUnidade
extends PanelContainer

const COR_ALIADO := Color(0.6, 0.8, 1.0)
const COR_INIMIGO := Color(1.0, 0.6, 0.6)
const COR_VIDA := Color(0.85, 0.3, 0.35)
const COR_FLORA := Color(0.4, 0.8, 0.5)

@onready var retrato: TextureRect = %Retrato
@onready var nome: Label = %Nome
@onready var elementos: RichTextLabel = %Elementos
@onready var texto_vida: Label = %TextoVida
@onready var barra_vida: ProgressBar = %BarraVida
@onready var texto_flora: Label = %TextoFlora
@onready var barra_flora: ProgressBar = %BarraFlora
@onready var atributos: RichTextLabel = %Atributos


func _ready() -> void:
	hide()
	_estilizar_barra(barra_vida, COR_VIDA)
	_estilizar_barra(barra_flora, COR_FLORA)


func mostrar(marcador: MarcadorUnidade) -> void:
	var dado := marcador.dado()
	if dado == null:
		hide()
		return

	retrato.texture = dado.retrato
	retrato.visible = dado.retrato != null

	nome.text = dado.nome
	var cor_lado := COR_ALIADO if marcador.lado == MarcadorUnidade.Lado.ALIADO else COR_INIMIGO
	nome.add_theme_color_override("font_color", cor_lado)
	elementos.text = TextoDados.elementos_unidade(dado)

	texto_vida.text = "Vida  %d / %d" % [marcador.vida_atual, dado.vida]
	barra_vida.max_value = dado.vida
	barra_vida.value = marcador.vida_atual

	texto_flora.text = "Flora  %d / %d" % [marcador.flora_atual, dado.flora]
	barra_flora.max_value = dado.flora
	barra_flora.value = marcador.flora_atual

	atributos.text = "%s     %s     %s" % [
		TextoDados.info("Ataque", "%d" % dado.ataque),
		TextoDados.info("Defesa", "%d" % dado.defesa),
		TextoDados.info("Movimento", "%d" % dado.movimento),
	]
	show()


func _estilizar_barra(barra: ProgressBar, cor: Color) -> void:
	barra.show_percentage = false
	barra.custom_minimum_size.y = 12
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0, 0, 0, 0.35)
	fundo.set_corner_radius_all(4)
	var preenchimento := StyleBoxFlat.new()
	preenchimento.bg_color = cor
	preenchimento.set_corner_radius_all(4)
	barra.add_theme_stylebox_override("background", fundo)
	barra.add_theme_stylebox_override("fill", preenchimento)
