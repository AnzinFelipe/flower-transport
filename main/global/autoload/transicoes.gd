extends CanvasLayer

var retangulo := ColorRect.new()


func _ready() -> void:
	layer = 100
	retangulo.color = Color.BLACK
	retangulo.modulate.a = 0.0
	retangulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(retangulo)
	retangulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func escurecer(duracao := 0.4) -> void:
	var t := create_tween()
	t.tween_property(retangulo, "modulate:a", 1.0, duracao)
	await t.finished


func clarear(duracao := 0.4) -> void:
	var t := create_tween()
	t.tween_property(retangulo, "modulate:a", 0.0, duracao)
	await t.finished


func trocar_cena(caminho: String, duracao := 0.4) -> void:
	await escurecer(duracao)
	get_tree().change_scene_to_file(caminho)
	await get_tree().scene_changed
	for i in 3:
		await get_tree().process_frame
	await clarear(duracao)
