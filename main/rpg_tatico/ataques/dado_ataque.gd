class_name DadoAtaque
extends Resource

enum Alvo {
	INIMIGO,
	ALIADO,
	AREA,
}

const NOMES_ALVO := ["Inimigo", "Aliado", "Área"]

@export var nome: String = "Ataque padrão"

@export_group("Batalha")
@export var alvo: Alvo = Alvo.INIMIGO
@export var dano: int = 1
@export var custo_flora: int = 1
@export var elemento: Elementos.Tipo = Elementos.Tipo.NEUTRO
@export_multiline var descricao: String = ""
# Depois adicionar espaço na grid, efeito etc


func nome_alvo() -> String:
	return NOMES_ALVO[alvo]
