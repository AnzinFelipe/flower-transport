class_name NumeroFlutuante
extends Label3D

const SUBIDA := 0.8
const DURACAO := 0.9
const ATRASO_SUMIR := 0.4


static func mostrar(
	pai: Node3D,
	posicao: Vector3,
	texto: String,
	cor: Color,
	escala := 1.0,
) -> void:
	var numero := NumeroFlutuante.new()
	numero.text = texto
	numero.modulate = cor
	numero.font_size = roundi(16 * escala)
	pai.add_child(numero)
	numero.global_position = posicao
	numero._animar()


func _init() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	pixel_size = 0.025
	outline_size = 6
	outline_modulate = Color.BLACK
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	render_priority = 10
	outline_render_priority = 9


func _animar() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y + SUBIDA, DURACAO) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, DURACAO - ATRASO_SUMIR).set_delay(ATRASO_SUMIR)
	tween.tween_property(self, "outline_modulate:a", 0.0, DURACAO - ATRASO_SUMIR).set_delay(
		ATRASO_SUMIR
	)
	tween.chain().tween_callback(queue_free)
