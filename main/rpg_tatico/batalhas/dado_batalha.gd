class_name DadoBatalha
extends Resource

@export var id: StringName # Batalha_01 por exemplo
@export var nome: String = "Batalha padrão"
@export var inimigos: Array[DadoUnidade] = []

@export_group("Recompensas")
@export var flores_recompensa: Array[DadoFlor] = []
@export var itens_chave_recompensa: Array[DadoItemChave] = []
