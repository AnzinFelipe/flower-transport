class_name Batalha2D
extends Node2D

signal terminou(resultado: ResultadoBatalha)
signal pedir_reinicio

var dado: DadoBatalha
var equipe: Array[DadoUnidade]
var venceu := false
var resultado_mostrado := false # o menu de pausa usa isto para não abrir na tela de resultado

@onready var botao_vitoria: Button = %Vitoria
@onready var botao_derrota: Button = %Derrota
@onready var painel_resultado: PainelResultado = %PainelResultado
@onready var controle: ControleBatalha = $ControleBatalha

func setup(novo_dado: DadoBatalha, nova_equipe: Array[DadoUnidade]) -> void:
	dado = novo_dado
	equipe = nova_equipe


func _ready() -> void:
	painel_resultado.continuar.connect(_on_continuar_pressed)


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
