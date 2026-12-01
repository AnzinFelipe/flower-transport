class_name DadoBatalha
extends Resource

@export var id: StringName # batalha_01 por exemplo
@export var nome: String = "Batalha padrão"
@export var inimigos: Array[DadoUnidade] = []

@export_group("Recompensas")
@export var flores_recompensa: Array[DadoFlor] = []
@export var itens_chave_recompensa: Array[DadoItemChave] = []
