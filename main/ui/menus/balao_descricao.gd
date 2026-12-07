class_name BalaoDescricao
extends PanelContainer

const LARGURA := 460.0

var texto: RichTextLabel
var alvo: Control


func _init() -> void:
	visible = false
	top_level = true
	z_index = 10
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.09, 0.145, 0.29, 0.97)
	fundo.border_color = Color(1, 0.851, 0.541, 0.8)
	fundo.set_border_width_all(2)
	fundo.corner_radius_top_left = 14
	fundo.corner_radius_bottom_right = 14
	fundo.corner_detail = 8
	fundo.content_margin_left = 18
	fundo.content_margin_right = 18
	fundo.content_margin_top = 12
	fundo.content_margin_bottom = 12
	fundo.shadow_color = Color(0, 0, 0, 0.4)
	fundo.shadow_size = 8
	fundo.shadow_offset = Vector2(0, 4)
	add_theme_stylebox_override("panel", fundo)

	texto = RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.fit_content = true
	texto.scroll_active = false
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size.x = LARGURA
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(texto)


func mostrar(controle: Control, descricao: String) -> void:
	alvo = controle
	texto.text = descricao
	modulate.a = 0.0
	visible = true
	reset_size()
	await get_tree().process_frame
	if not visible or alvo != controle:
		return
	posicionar()
	create_tween().tween_property(self, "modulate:a", 1.0, 0.12)


func esconder() -> void:
	visible = false
	alvo = null


func posicionar() -> void:
	if not is_instance_valid(alvo):
		esconder()
		return
	var tela := get_viewport_rect().size
	var pos := alvo.global_position + Vector2(0, alvo.size.y + 6)
	if pos.y + size.y > tela.y - 8:
		pos.y = alvo.global_position.y - size.y - 6
	pos.x = clampf(pos.x, 8, tela.x - size.x - 8)
	global_position = pos
