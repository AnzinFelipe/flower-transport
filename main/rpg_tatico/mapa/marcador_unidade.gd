@tool
class_name MarcadorUnidade
extends MarcadorCelula

## Casa onde uma unidade começa a batalha.
## Aliado: escolhe o membro da equipe pela posição em GameManager.equipe.
## Inimigo: escolhe o DadoUnidade do inimigo.

enum Lado {
	ALIADO,
	INIMIGO,
}

const CORES := { Lado.ALIADO: Color(0.3, 0.6, 1.0, 0.7), Lado.INIMIGO: Color(1.0, 0.3, 0.3, 0.7) }

@export var lado := Lado.ALIADO:
	set(valor):
		lado = valor
		if is_node_ready():
			_atualizar_visual()
		notify_property_list_changed() # mostra/esconde campos no Inspector
		update_configuration_warnings()

@export_range(0, 3) var indice_equipe := 0:
	# só para ALIADO
	set(valor):
		indice_equipe = valor
		_avisar_tabuleiro()

@export var unidade: DadoUnidade:
	# só para INIMIGO
	set(valor):
		unidade = valor
		update_configuration_warnings()

signal passo_dado(casa: Vector2i)

const TEMPO_POR_CASA := 0.12 # segundos para atravessar uma casa

var ja_moveu := false
var ja_agiu := false

var vez_encerrada := false: # só existe durante a batalha (não é @export)
	set(valor):
		vez_encerrada = valor
		if is_node_ready():
			_atualizar_visual()

var vida_atual := 0
var flora_atual := 0


func dado() -> DadoUnidade:
	if lado == Lado.INIMIGO:
		return unidade
	var equipe := GameManager.equipe
	if indice_equipe < equipe.size():
		return equipe[indice_equipe]
	return null


## Anda pelo caminho, uma casa por vez, e só termina quando chegar.
## Quem chama pode esperar com: await marcador.andar(caminho)
## `tempo_por_casa` permite deixar a caminhada mais lenta (usado pela IA).
func andar(caminho: Array[Vector2i], tempo_por_casa := TEMPO_POR_CASA) -> void:
	var tabuleiro := _tabuleiro()
	for casa in caminho:
		passo_dado.emit(casa)
		var alvo := tabuleiro.celula_para_mundo(casa) + tabuleiro.global_basis.y * 0.005
		var tween := create_tween()
		tween.tween_property(self, "global_position", alvo, tempo_por_casa)
		await tween.finished
	celula = caminho.back() # atualiza a casa lógica só no fim
	ja_moveu = true


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	super() # roda o _ready do MarcadorCelula (encaixe, visibilidade)
	_atualizar_visual()
	if not Engine.is_editor_hint():
		var d := dado()
		if d != null:
			vida_atual = d.vida
			flora_atual = d.flora


func receber_dano(valor: int) -> void:
	vida_atual = maxi(vida_atual - valor, 0)
	if vida_atual == 0:
		ser_derrotado()


func curar(valor: int) -> void:
	vida_atual = mini(vida_atual + valor, dado().vida)
	

func recuperar_flora(valor: int) -> int:
	var antes := flora_atual
	flora_atual = mini(flora_atual + valor, dado().flora)
	return flora_atual - antes

func ser_derrotado() -> void:
	print("%s foi derrotado!" % dado().nome)
	get_parent().remove_child(self)
	queue_free()


func _atualizar_visual() -> void:
	if mesh == null:
		var plano := PlaneMesh.new()
		plano.size = Vector2(0.8, 0.8)
		mesh = plano
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = CORES[lado].darkened(0.5) if vez_encerrada else CORES[lado]
	material_override = mat


## Esconde do Inspector o campo que não faz sentido para o lado escolhido.
func _validate_property(property: Dictionary) -> void:
	if property.name == "indice_equipe" and lado != Lado.ALIADO:
		property.usage = PROPERTY_USAGE_NO_EDITOR
	elif property.name == "unidade" and lado != Lado.INIMIGO:
		property.usage = PROPERTY_USAGE_NO_EDITOR


func _avisar_tabuleiro() -> void:
	if Engine.is_editor_hint() and is_inside_tree() and _tabuleiro() != null:
		_tabuleiro().update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
	var avisos: PackedStringArray = super()
	if lado == Lado.INIMIGO and unidade == null:
		avisos.append("Marcador de inimigo sem DadoUnidade definido.")
	return avisos
