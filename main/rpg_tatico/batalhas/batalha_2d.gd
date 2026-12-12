class_name Batalha2D
extends Node2D

signal terminou(resultado: ResultadoBatalha)
signal pedir_reinicio

var dado: DadoBatalha
var equipe: Array[DadoUnidade]
var venceu := false
var resultado_mostrado := false # o menu de pausa usa isto para não abrir na tela de resultado

@onready var aviso: Label = %Aviso
@onready var botao_vitoria: Button = %Vitoria
@onready var botao_derrota: Button = %Derrota
@onready var painel_resultado: PainelResultado = %PainelResultado
@onready var controle: ControleBatalha = $ControleBatalha
@onready var painel_inicio: PainelInicio = %PainelInicio

var batalha_iniciada := false

var _tween_aviso: Tween


func setup(novo_dado: DadoBatalha, nova_equipe: Array[DadoUnidade]) -> void:
	dado = novo_dado
	equipe = nova_equipe


func _ready() -> void:
	aviso.modulate.a = 0.0
	painel_resultado.continuar.connect(_on_continuar_pressed)
	painel_inicio.iniciar.connect(_ao_iniciar)
	painel_inicio.mostrar(dado.nome)


func _ao_iniciar() -> void:
	batalha_iniciada = true
	controle.comecar()


## Mostra uma mensagem curta no topo da tela (usada pela IA dos inimigos).
func mostrar_aviso(
	texto: String,
	cor := Color(1.0, 0.9, 0.7),
	duracao := 1.6,
) -> void:
	aviso.text = texto
	aviso.add_theme_color_override("font_color", cor)
	aviso.modulate.a = 1.0
	if _tween_aviso != null and _tween_aviso.is_valid():
		_tween_aviso.kill()
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(duracao)
	_tween_aviso.tween_property(aviso, "modulate:a", 0.0, 0.45)


func mostrar_resultado(vitoria: bool) -> void:
	if resultado_mostrado:
		return
	resultado_mostrado = true
	venceu = vitoria
	controle.encerrar()
	botao_vitoria.visible = false
	botao_derrota.visible = false
	painel_resultado.mostrar(vitoria, dado)


func terminar_batalha(vitoria: bool) -> void:
	var resultado := ResultadoBatalha.new()
	resultado.vitoria = vitoria
	terminou.emit(resultado)


func fugir() -> void:
	var resultado := ResultadoBatalha.new()
	resultado.vitoria = false
	resultado.fugiu = true
	terminou.emit(resultado)


func reiniciar() -> void:
	pedir_reinicio.emit()


func _on_vitoria_pressed() -> void:
	mostrar_resultado(true)


func _on_derrota_pressed() -> void:
	mostrar_resultado(false)


func _on_continuar_pressed() -> void:
	terminar_batalha(venceu)
