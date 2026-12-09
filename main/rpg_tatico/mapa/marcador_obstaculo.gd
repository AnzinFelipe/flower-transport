@tool
class_name MarcadorObstaculo
extends MarcadorCelula

## Casa bloqueada (pedra, árvore, parede...). Ninguém passa nem para aqui.


func _ready() -> void:
	super()
	if mesh == null:
		var plano := PlaneMesh.new()
		plano.size = Vector2(0.8, 0.8)
		mesh = plano
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.63, 0.63, 0.63, 0.8)
	material_override = mat
