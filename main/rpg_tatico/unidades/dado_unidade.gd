class_name DadoUnidade
extends Resource

@export var retrato: Texture2D
@export var sprite_batalha: Texture2D # imagem do personagem em pé no mapa
@export var nome: String = "Unidade padrão"
@export var descricao: String = "Descrição padrão"
@export var vida: int = 100
@export var ataque: int = 1
@export var defesa: int = 1
@export_range(1, 10) var movimento: int = 4
@export var elemento_1: Elementos.Tipo = Elementos.Tipo.NEUTRO
@export var elemento_2: Elementos.Tipo = Elementos.Tipo.NEUTRO
@export var flora: int = 10 #mana
@export var flores: Array[DadoFlor] = []
@export var quantidade_flores: int = 4
@export var ataques_padroes: Array[DadoAtaque] = []


func elementos() -> Array[Elementos.Tipo]:
	var lista: Array[Elementos.Tipo] = []
	lista.append(elemento_1)
	if elemento_2 != elemento_1:
		lista.append(elemento_2)
	return lista
