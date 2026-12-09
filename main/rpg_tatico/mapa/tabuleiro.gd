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

const COR_MOVIMENTO := Color(0.3, 0.6, 1.0, 0.45)
const COR_ATAQUE := Color(1.0, 0.35, 0.3, 0.45)
const COR_AREA := Color(1.0, 0.6, 0.2, 0.6)
const COR_CURA := Color(0.3, 0.9, 0.4, 0.45)
const DIRECOES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var _destacadas: Array[Vector2i] = []


## Resultado de um cálculo de alcance.
class Alcance:
	var origem: Vector2i
	var destinos: Array[Vector2i] = [] # casas onde a unidade pode PARAR
	var veio_de := { } # rastro { casa: casa_anterior } - vai montar o caminho

	## Refaz o caminho de trás para frente: destino -> ... -> origem,
	## depois inverte. Não inclui a origem (a unidade já está lá).
	func caminho_ate(destino: Vector2i) -> Array[Vector2i]:
		var caminho: Array[Vector2i] = []
		var casa := destino
		while casa != origem:
			caminho.append(casa)
			casa = veio_de[casa]
		caminho.reverse()
		return caminho


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_reconstruir()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		# A grade é gerada por código: não precisa (nem deve) ir para o .tscn.
		celulas.multimesh = null
		celulas.material_override = null
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_reconstruir()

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
	var ponto = plano.intersects_ray(
		camera.project_ray_origin(mouse),
		camera.project_ray_normal(mouse),
	)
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

#--- Marcadores ---------


## Todos os marcadores de um lado, incluindo os que estão dentro de pastas.
func marcadores_unidade(lado: MarcadorUnidade.Lado) -> Array[MarcadorUnidade]:
	var lista: Array[MarcadorUnidade] = []
	for no in find_children("*", "", true, false):
		if no is MarcadorUnidade and no.lado == lado:
			lista.append(no)
	return lista


## Triângulo amarelo no editor se dois marcadores dividirem uma casa
## ou se dois aliados usarem o mesmo membro da equipe.
func _get_configuration_warnings() -> PackedStringArray:
	var avisos: PackedStringArray = []
	var casas := { }
	var membros := { }
	for no in find_children("*", "", true, false):
		if not (no is MarcadorUnidade or no is MarcadorObstaculo):
			continue
		if casas.has(no.celula):
			avisos.append(
				"%s e %s estão na mesma casa %s." % [casas[no.celula].name, no.name, no.celula]
			)
		casas[no.celula] = no
		if no is MarcadorUnidade and no.lado == MarcadorUnidade.Lado.ALIADO:
			if membros.has(no.indice_equipe):
				avisos.append(
					"%s e %s usam o mesmo membro da equipe (%d)."
					% [membros[no.indice_equipe].name, no.name, no.indice_equipe]
				)
			membros[no.indice_equipe] = no
	return avisos


func marcador_em(celula: Vector2i) -> MarcadorUnidade:
	for no in find_children("*", "", true, false):
		if no is MarcadorUnidade and no.celula == celula:
			return no
	return null

#--- Movimento ---------


## Busca em largura (BFS): espalha a partir da origem, um passo por vez,
## até gastar todo o movimento ou dar de cara com bloqueios.
func calcular_alcance(unidade: MarcadorUnidade, movimento: int) -> Alcance:
	var ocupacao := _ocupacao()
	var alcance := Alcance.new()
	alcance.origem = unidade.celula

	var passos := { unidade.celula: 0 }
	alcance.veio_de[unidade.celula] = unidade.celula
	var fila: Array[Vector2i] = [unidade.celula]

	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		if passos[atual] >= movimento:
			continue # acabou o movimento por este caminho
		for direcao in DIRECOES:
			var vizinha := atual + direcao
			if passos.has(vizinha) or not esta_dentro(vizinha):
				continue # já visitada ou fora do mapa
			if not _pode_passar(vizinha, unidade, ocupacao):
				continue
			passos[vizinha] = passos[atual] + 1
			alcance.veio_de[vizinha] = atual
			fila.append(vizinha)

	for casa in passos:
		if casa != unidade.celula and not ocupacao.has(casa): # só para em casa livre
			alcance.destinos.append(casa)
	return alcance


## Quem está em cada casa: { casa: marcador }.
func _ocupacao() -> Dictionary:
	var ocupacao := { }
	for no in find_children("*", "", true, false):
		if no is MarcadorUnidade or no is MarcadorObstaculo:
			ocupacao[no.celula] = no
	return ocupacao


func _pode_passar(casa: Vector2i, unidade: MarcadorUnidade, ocupacao: Dictionary) -> bool:
	if not ocupacao.has(casa):
		return true
	var outro: Node = ocupacao[casa]
	if outro is MarcadorObstaculo:
		return false
	return outro.lado == unidade.lado # aliado: passa por cima · inimigo: bloqueia


func casas_no_alcance(origem: Vector2i, minimo: int, maximo: int) -> Array[Vector2i]:
	var casas: Array[Vector2i] = []
	for dy in range(-maximo, maximo + 1):
		for dx in range(-maximo, maximo + 1):
			var distancia := absi(dx) + absi(dy)
			if distancia < minimo or distancia > maximo:
				continue
			var casa := origem + Vector2i(dx, dy)
			if esta_dentro(casa):
				casas.append(casa)
	return casas

#--- Destaques ---------


func destacar(casas: Array[Vector2i], cor: Color) -> void:
	for casa in casas:
		celulas.multimesh.set_instance_color(indice(casa), cor)
		_destacadas.append(casa)


func limpar_destaques() -> void:
	for casa in _destacadas:
		celulas.multimesh.set_instance_color(indice(casa), cor_celula)
	_destacadas.clear()
