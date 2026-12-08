@tool
class_name MarcadorUnidade
extends MarcadorCelula

## Casa onde uma unidade começa a batalha.
## Aliado: escolhe o membro da equipe pela posição em GameManager.equipe.
## Inimigo: escolhe o DadoUnidade do inimigo.

enum Lado { ALIADO, INIMIGO }

const CORES := {
	Lado.ALIADO: Color(0.3, 0.6, 1.0, 0.7),
	Lado.INIMIGO: Color(1.0, 0.3, 0.3, 0.7),
}

@export var lado := Lado.ALIADO:
	set(valor):
		lado = valor
		if is_node_ready():
			_atualizar_visual()
		notify_property_list_changed() # mostra/esconde campos no Inspector
		update_configuration_warnings()

@export_range(0, 3) var indice_equipe := 0: # só para ALIADO
	set(valor):
		indice_equipe = valor
		_avisar_tabuleiro()

@export var unidade: DadoUnidade: # só para INIMIGO
	set(valor):
		unidade = valor
		update_configuration_warnings()

func dado() -> DadoUnidade:
	if lado == Lado.INIMIGO:
		return unidade
	var equipe := GameManager.equipe
	if indice_equipe < equipe.size():
		return equipe[indice_equipe]
	return null

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	super() # roda o _ready do MarcadorCelula (encaixe, visibilidade)
	_atualizar_visual()

func _atualizar_visual() -> void:
	if mesh == null:
		var plano := PlaneMesh.new()
		plano.size = Vector2(0.8, 0.8)
		mesh = plano
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = CORES[lado]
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
