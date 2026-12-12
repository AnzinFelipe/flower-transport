@tool
class_name MarcadorObstaculo
extends MarcadorCelula

## Casa bloqueada (pedra, árvore, parede...). Ninguém passa nem para aqui.
## Com um Modelo, mostra o objeto 3D em cima da casa (no editor e no jogo).

@export var modelo: PackedScene:
	set(valor):
		modelo = valor
		_atualizar_modelo()
@export_range(0.1, 2.0) var escala_modelo := 0.6:
	set(valor):
		escala_modelo = valor
		_atualizar_modelo()

var _instancia: Node3D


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

	_atualizar_modelo()
	if not Engine.is_editor_hint() and modelo != null:
		visible = true # o MarcadorCelula esconde o nó inteiro, e a pedra precisa aparecer
		transparency = 0.0 if visivel_no_jogo else 1.0 # esconde só o quadrado cinza


func _atualizar_modelo() -> void:
	if not is_inside_tree():
		return
	if _instancia != null:
		_instancia.queue_free()
		_instancia = null
	if modelo == null:
		return
	_instancia = modelo.instantiate() as Node3D
	_instancia.scale = Vector3.ONE * escala_modelo
	# Gira cada pedra em múltiplos de 90°, de acordo com a casa: variedade, sempre igual.
	_instancia.rotation.y = ((celula.x * 7 + celula.y * 13) % 4) * PI / 2.0
	add_child(_instancia) # sem "owner": aparece no editor, mas não é salvo na cena
