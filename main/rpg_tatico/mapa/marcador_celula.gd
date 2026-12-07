@tool
class_name MarcadorCelula
extends MeshInstance3D

## Marca uma casa do Tabuleiro (deve ser filho dele).
## No editor: arraste com o gizmo e ele gruda na casa mais próxima,
## ou digite a casa direto em "celula" no Inspector.

@export var celula := Vector2i.ZERO:
	set(valor):
		celula = valor
		_encaixar()
@export var visivel_no_jogo := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_notify_transform(true) # avisa quando o nó for movido
	_encaixar()
	if not Engine.is_editor_hint():
		visible = visivel_no_jogo

func _notification(what: int) -> void:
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
	var alvo := tabuleiro.celula_para_local(celula) + Vector3.UP * 0.005
	if not position.is_equal_approx(alvo): # evita loop de notificações
		position = alvo

func _tabuleiro() -> Tabuleiro:
	return get_parent() as Tabuleiro
