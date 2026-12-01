class_name DadoUnidade
extends Resource

@export var nome: String = "Unidade padrão"
@export var descricao: String = "Descrição padrão"
@export var vida: int = 100
@export var ataque: int = 1
@export var defesa: int = 1
@export var flora: int = 10 #mana
@export var flores: Array[DadoFlor] = []
