class_name Batalha2D
extends Node2D

signal terminou(resultado: ResultadoBatalha)

var dado: DadoBatalha
var equipe: Array[DadoUnidade]

@onready var info: Label = %Info


func setup(novo_dado: DadoBatalha, nova_equipe: Array[DadoUnidade]) -> void:
	dado = novo_dado
	equipe = nova_equipe


func _ready() -> void:
	var linhas: PackedStringArray = ["Batalha: %s" % dado.nome, "", "Equipe:"]
	for membro in equipe:
		linhas.append("  - %s (HP %d)" % [membro.nome, membro.vida])
	linhas.append("")
	linhas.append("Inimigos:")
	for i in dado.inimigos:
		linhas.append("  - %s (HP %d)" % [i.nome, i.vida])
	info.text = "\n".join(linhas)


func terminar_batalha(vitoria: bool) -> void:
	var resultado := ResultadoBatalha.new()
	resultado.vitoria = vitoria
	terminou.emit(resultado)


func _on_vitoria_pressed() -> void:
	print("Você venceu")
	terminar_batalha(true)


func _on_derrota_pressed() -> void:
	print("Você perdeu")
	terminar_batalha(false)
