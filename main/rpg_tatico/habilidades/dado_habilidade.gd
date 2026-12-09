class_name DadoHabilidade
extends Resource

enum Alvo {
	INIMIGO,
	ALIADO,
	AREA,
}

const NOMES_ALVO := ["Inimigo", "Aliado", "Área"]

@export var nome: String = "Habilidade padrão"

@export_group("Batalha")
@export var alvo: Alvo = Alvo.INIMIGO
@export var dano: int = 1
@export var custo_flora: int = 1
@export var elemento: Elementos.Tipo = Elementos.Tipo.NEUTRO
@export_range(0, 10) var alcance_min: int = 1
@export_range(0, 10) var alcance_max: int = 1
@export_range(0, 5) var raio_area: int = 1 # Se o alvo for área

@export_multiline var descricao: String = ""


func nome_alvo() -> String:
	return NOMES_ALVO[alvo]
