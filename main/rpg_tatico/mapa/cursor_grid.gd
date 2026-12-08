class_name CursorGrid
extends MeshInstance3D

# Cursor da batalha: anda casa por casa com WASD / analógico.

signal celula_mudou(celula: Vector2i)

const ATRASO_REPETICAO := 0.25 # segurar a tecla: espera isso antes de repetir
const INTERVALO_REPETICAO := 0.08 # depois, anda uma casa a cada X segundos

@export var inicio: MarcadorCelula

var celula := Vector2i.ZERO
var _entrada_anterior := Vector2i.ZERO
var _tempo_repeticao := 0.0

var ativo := true:
	set(valor):
		ativo = valor
		set_process(valor) # desligado = não lê mais o teclado
		_entrada_anterior = Vector2i.ZERO

@onready var tabuleiro: Tabuleiro = get_parent()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	ir_para(inicio.celula if inicio != null else Vector2i.ZERO)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var entrada := _ler_entrada()
	
	if entrada == Vector2i.ZERO:
		_entrada_anterior = Vector2i.ZERO
		return
	
	if entrada != _entrada_anterior: # acabou de apertar (ou mudou de direção)
		_entrada_anterior = entrada
		_tempo_repeticao = ATRASO_REPETICAO
		mover(entrada)
		return

	_tempo_repeticao -= delta # está segurando
	if _tempo_repeticao <= 0.0:
		_tempo_repeticao += INTERVALO_REPETICAO
		mover(entrada)

func _ler_entrada() -> Vector2i:
	var v := Input.get_vector(&"andar_esquerda", &"andar_direita", &"andar_frente", &"andar_tras")
	if v.length() < 0.5:
		return Vector2i.ZERO
	if absf(v.y) >= absf(v.x): # diagonal no analógico: prioriza vertical
		return Vector2i(0, 1 if v.y > 0 else -1)
	return Vector2i(1 if v.x > 0 else -1, 0)

func mover(direcao_tela: Vector2i) -> void:
	var nova := celula + tabuleiro.direcao_da_tela(direcao_tela)
	if tabuleiro.esta_dentro(nova):
		ir_para(nova)

func ir_para(nova: Vector2i) -> void:
	celula = nova
	position = tabuleiro.celula_para_local(celula) + Vector3.UP * 0.01
	celula_mudou.emit(celula)
