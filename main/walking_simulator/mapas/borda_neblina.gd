@tool
extends Node3D

@export_group("Área")
# Tamanho do terreno em metros (X, Z): o "Total Size Meters" do terreno.
@export var tamanho_mapa := Vector2(160, 120):
	set(v):
		tamanho_mapa = v
		_mudou()
# Distância entre a borda do terreno e a parede invisível.
@export var margem := 15.0:
	set(v):
		margem = v
		_mudou()
# Altura das paredes e da neblina.
@export var altura := 40.0:
	set(v):
		altura = v
		_mudou()
# Onde paredes e neblina começam embaixo (um pouco abaixo do chão).
@export var base_y := -10.0:
	set(v):
		base_y = v
		_mudou()

@export_group("Neblina")
# Quantos metros antes da parede a neblina já começa (o jogador entra nela).
@export var entrada_neblina := 8.0:
	set(v):
		entrada_neblina = v
		_mudou()
# Quanto a neblina passa da borda do terreno para fora.
@export var extra_fora := 20.0:
	set(v):
		extra_fora = v
		_mudou()
# Quanto mais alto, mais fechada a neblina.
@export_range(0.0, 2.0, 0.01) var densidade := 0.25:
	set(v):
		densidade = v
		_mudou()
@export var cor := Color("c9d3da"):
	set(v):
		cor = v
		_mudou()
# Brilho próprio da neblina, pra ela não ficar escura na sombra.
@export var brilho := Color("2e3a44"):
	set(v):
		brilho = v
		_mudou()
# Quanto maior, mais suave a entrada da neblina (sem borda reta).
@export_range(0.0, 2.0, 0.01) var suavidade_bordas := 0.8:
	set(v):
		suavidade_bordas = v
		_mudou()
# Deixa a neblina mais densa perto do chão (0 = igual em toda a altura).
@export_range(0.0, 0.5, 0.005) var queda_com_altura := 0.03:
	set(v):
		queda_com_altura = v
		_mudou()

@export_group("Parede invisível")
@export var criar_paredes := true:
	set(v):
		criar_paredes = v
		_mudou()
# Camada de colisão das paredes. O personagem precisa ter essa camada na Collision Mask.
@export_flags_3d_physics var camada_colisao := 1:
	set(v):
		camada_colisao = v
		_mudou()

var _agendado := false


func _ready() -> void:
	gerar()


func _mudou() -> void:
	if not is_inside_tree() or _agendado:
		return
	_agendado = true
	gerar.call_deferred()


# Meia largura (X) e meia profundidade (Z) da área jogável.
func area_jogavel() -> Vector2:
	return Vector2(
		maxf(tamanho_mapa.x * 0.5 - margem, 1.0),
		maxf(tamanho_mapa.y * 0.5 - margem, 1.0),
	)


func gerar() -> void:
	_agendado = false
	for filho in get_children():
		if filho.name.begins_with("_Gerado"):
			remove_child(filho)
			filho.queue_free()

	var area := area_jogavel()
	var meio_mapa := tamanho_mapa * 0.5
	var centro_y := base_y + altura * 0.5

	# Neblina: uma caixa em cada lado. As caixas se cruzam nos cantos, que ficam mais fechados.
	var mat := FogMaterial.new()
	mat.density = densidade
	mat.albedo = cor
	mat.emission = brilho
	mat.edge_fade = suavidade_bordas
	mat.height_falloff = queda_com_altura

	var dentro_x := area.x - entrada_neblina
	var fora_x := meio_mapa.x + extra_fora
	var dentro_z := area.y - entrada_neblina
	var fora_z := meio_mapa.y + extra_fora
	var profundidade_total := tamanho_mapa.y + extra_fora * 2.0
	var largura_total := tamanho_mapa.x + extra_fora * 2.0

	for lado in [-1.0, 1.0]:
		var sufixo := "Menos" if lado < 0.0 else "Mais"
		_criar_volume(
			"_GeradoNeblinaX" + sufixo,
			Vector3(lado * (dentro_x + fora_x) * 0.5, centro_y, 0.0),
			Vector3(fora_x - dentro_x, altura, profundidade_total),
			mat,
		)
		_criar_volume(
			"_GeradoNeblinaZ" + sufixo,
			Vector3(0.0, centro_y, lado * (dentro_z + fora_z) * 0.5),
			Vector3(largura_total, altura, fora_z - dentro_z),
			mat,
		)

	# Parede invisível: 4 caixas de colisão logo depois da área jogável.
	if criar_paredes:
		var corpo := StaticBody3D.new()
		corpo.name = "_GeradoParedes"
		corpo.collision_layer = camada_colisao
		corpo.collision_mask = 0
		add_child(corpo)
		var esp := 2.0
		for lado in [-1.0, 1.0]:
			_criar_parede(
				corpo,
				Vector3(lado * (area.x + esp * 0.5), centro_y, 0.0),
				Vector3(esp, altura, area.y * 2.0 + esp * 2.0),
			)
			_criar_parede(
				corpo,
				Vector3(0.0, centro_y, lado * (area.y + esp * 0.5)),
				Vector3(area.x * 2.0 + esp * 2.0, altura, esp),
			)


func _criar_volume(nome: String, pos: Vector3, tam: Vector3, mat: FogMaterial) -> void:
	var vol := FogVolume.new()
	vol.name = nome
	vol.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	vol.size = tam
	vol.material = mat
	add_child(vol)
	vol.position = pos


func _criar_parede(corpo: StaticBody3D, pos: Vector3, tam: Vector3) -> void:
	var forma := BoxShape3D.new()
	forma.size = tam
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	cs.position = pos
