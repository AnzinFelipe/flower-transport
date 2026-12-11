extends CanvasLayer

const VOLUME_MUDO := -60.0

var retangulo := ColorRect.new()
var volume_original := -2.0
var som_abafado := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	retangulo.color = Color.BLACK
	retangulo.modulate.a = 0.0
	retangulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(retangulo)
	retangulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func escurecer(duracao := 0.4) -> void:
	if not som_abafado:
		volume_original = AudioServer.get_bus_volume_db(0)
		som_abafado = true
	var t := create_tween().set_parallel()
	t.tween_property(retangulo, "modulate:a", 1.0, duracao)
	t.tween_method(definir_volume, AudioServer.get_bus_volume_db(0), VOLUME_MUDO, duracao)
	await t.finished


func clarear(duracao := 0.4) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(retangulo, "modulate:a", 0.0, duracao)
	if som_abafado:
		t.tween_method(definir_volume, VOLUME_MUDO, volume_original, duracao)
	await t.finished
	som_abafado = false


func trocar_cena(caminho: String, duracao := 0.4) -> void:
	await escurecer(duracao)
	get_tree().paused = false
	get_tree().change_scene_to_file(caminho)
	await get_tree().scene_changed
	for i in 3:
		await get_tree().process_frame
	await clarear(duracao)


func definir_volume(db: float) -> void:
	AudioServer.set_bus_volume_db(0, db)
