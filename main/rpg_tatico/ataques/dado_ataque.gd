class_name DadoAtaque
extends Resource

enum Alvo {
	INIMIGO,
	ALIADO,
	AREA,
}

@export var nome: String = "Ataque padrão"

@export_group("Batalha")
@export var alvo: Alvo = Alvo.INIMIGO
@export var dano: int = 1
@export var custo_flora: int = 1
@export var elemento: Elementos.Tipo = Elementos.Tipo.NEUTRO
# Depois adicionar espaço na grid, efeito etc
