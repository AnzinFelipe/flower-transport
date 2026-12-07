class_name DadoMissao
extends Resource

@export var id: StringName # missao_00 por exemplo
@export var titulo: String = "Missão padrão"
@export_multiline var descricao: String = ""
@export var objetivo: String = ""
@export var item_necessario: DadoItemChave
