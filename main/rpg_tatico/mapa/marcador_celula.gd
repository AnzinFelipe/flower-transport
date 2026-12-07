@tool
class_name MarcadorCelula
extends MeshInstance3D

## Marca uma casa do Tabuleiro. Pode ficar dentro de nós organizadores
## (ex.: Tabuleiro/Aliados/...), desde que algum ancestral seja um Tabuleiro.
## No editor: arraste com o gizmo e ele gruda na casa mais próxima,
## ou digite a casa direto em "celula" no Inspector.

@export var celula := Vector2i.ZERO:
	set(valor):
		if valor == celula:
			return
		celula = valor
		_encaixar()
		if Engine.is_editor_hint():
			notify_property_list_changed() # atualiza o campo no Inspector

@export var visivel_no_jogo := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_notify_transform(true) # avisa quando o nó for movido
	_encaixar()
	if not Engine.is_editor_hint():
		visible = visivel_no_jogo

func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED:
		update_configuration_warnings()
		return
	if what != NOTIFICATION_TRANSFORM_CHANGED or not Engine.is_editor_hint():
		return
	var tabuleiro := _tabuleiro()
	if tabuleiro == null:
		return
	var nova := tabuleiro.mundo_para_celula(global_position)
	if nova != Tabuleiro.CELULA_INVALIDA and nova != celula:
		celula = nova # mudou de casa (o setter já encaixa)
	else:
		_encaixar() # mesma casa ou fora da grade: volta pro centro

func _encaixar() -> void:
	if not is_inside_tree():
		return # setter roda antes de entrar na árvore ao carregar a cena
	
	var tabuleiro := _tabuleiro()
	
	if tabuleiro == null:
		return
	var alvo := tabuleiro.celula_para_mundo(celula) + tabuleiro.global_basis.y * 0.005
	
	if not global_position.is_equal_approx(alvo): # evita loop de notificações
		global_position = alvo
	
	if Engine.is_editor_hint():
		tabuleiro.update_configuration_warnings() # Tabuleiro confere conflitos

func _tabuleiro() -> Tabuleiro:
	var no := get_parent()
	
	while no != null:
		if no is Tabuleiro:
			return no
		no = no.get_parent()
	
	return null

func _get_configuration_warnings() -> PackedStringArray:
	if _tabuleiro() == null:
		return ["MarcadorCelula precisa estar dentro de um nó Tabuleiro."]
	return []
