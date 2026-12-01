class_name DadoFlor
extends Resource

enum Alvo {
	INIMIGO,
	ALIADO,
	AREA,
}

@export var nome: String = "Flor padrão"

@export_group("Batalha")
@export var alvo: Alvo = Alvo.INIMIGO
@export var poder: int = 1
@export var custo_flora: int = 1
# Depois adicionar elemento, efeito etc
