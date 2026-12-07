@tool
class_name Tabuleiro
extends Node3D

# Grade lógica (Vector2i) desenhada por cima do cenário 3D.
# A origem do nó é o canto da casa (0,0); X = colunas, Z = linhas.

const CELULA_INVALIDA := Vector2i(-1, -1)

@export var colunas := 20:
	set(valor):
		colunas = maxi(valor, 1)
		_reconstruir()

@export var linhas := 20:
	set(valor):
		linhas = maxi(valor, 1)
		_reconstruir()

@export var tamanho_celula := 1.0:
	set(valor):
		tamanho_celula = maxf(valor, 0.1)
		_reconstruir()

@export_range(0.0, 0.5) var espessura_linha := 0.08:
	set(valor):
		espessura_linha = valor
		_reconstruir()

@export var cor_celula := Color(1, 1, 1, 0.15):
	set(valor):
		cor_celula = valor
		_reconstruir()

@export var altura_grid := 0.02 # um pouco acima do chão para não piscar (z-fighting)

@onready var celulas: MultiMeshInstance3D = $Celulas

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_reconstruir()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

#--- Conversões ---------

func esta_dentro(celula: Vector2i) -> bool:
	return celula.x >= 0 and celula.y >= 0 and celula.x < colunas and celula.y < linhas

func indice(celula: Vector2i) -> int:
	return celula.y * colunas + celula.x

func celula_para_local(celula: Vector2i) -> Vector3:
	return Vector3(
		(celula.x + 0.5) * tamanho_celula,
		altura_grid,
		(celula.y + 0.5) * tamanho_celula,
	)
	
func celula_para_mundo(celula: Vector2i) -> Vector3:
	return to_global(celula_para_local(celula))

func mundo_para_celula(ponto: Vector3) -> Vector2i:
	var local := to_local(ponto)
	var celula := Vector2i(floori(local.x / tamanho_celula), floori(local.z / tamanho_celula))
	return celula if esta_dentro(celula) else CELULA_INVALIDA

func celula_sob_mouse() -> Vector2i:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return CELULA_INVALIDA
	var mouse := get_viewport().get_mouse_position()
	var plano := Plane(global_basis.y, global_position)
	var ponto = plano.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if ponto == null:
		return CELULA_INVALIDA
	return mundo_para_celula(ponto)

## Converte uma direção da TELA (W = (0,-1), D = (1,0)...) em um passo na GRADE,
## levando em conta para onde a câmera está olhando.
func direcao_da_tela(entrada: Vector2i) -> Vector2i:
	var camera := get_viewport().get_camera_3d()
	if camera == null or entrada == Vector2i.ZERO:
		return entrada
	var direita := camera.global_basis.x
	var frente := -camera.global_basis.z # "para dentro da tela" = cima da tela no chão
	var mundo := direita * entrada.x - frente * entrada.y
	var local := global_basis.inverse() * mundo
	# Ignora a altura e gira um tiquinho para desempatar quando a câmera está a 45° exatos.
	var plano := Vector2(local.x, local.z).rotated(0.01)
	if absf(plano.x) > absf(plano.y):
		return Vector2i(int(signf(plano.x)), 0)
	return Vector2i(0, int(signf(plano.y)))

#--- Visual -----------

func _reconstruir() -> void:
	if not is_node_ready():
		return # setters rodam antes do _ready ao carregar a cena

	var lado := tamanho_celula * (1.0 - espessura_linha)
	var malha := PlaneMesh.new()
	malha.size = Vector2(lado, lado)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true # precisa vir ANTES de instance_count
	mm.mesh = malha
	mm.instance_count = colunas * linhas

	for y in linhas:
		for x in colunas:
			var c := Vector2i(x, y)
			mm.set_instance_transform(indice(c), Transform3D(Basis.IDENTITY, celula_para_local(c)))
			mm.set_instance_color(indice(c), cor_celula)

	celulas.multimesh = mm
	celulas.material_override = _criar_material()

func _criar_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true # usa a cor de cada instância
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat
