class_name Elementos
extends RefCounted

enum Tipo {
	NEUTRO,
	FOGO,
	AGUA,
	GELO,
	ELETRICIDADE,
	VENTO,
	METAL,
	VENENO,
	LUNAR,
	SOLAR,
}

const TABELA := {
	Tipo.NEUTRO: { },
	Tipo.FOGO: { Tipo.AGUA: 0.5, Tipo.GELO: 2, Tipo.METAL: 2 },
	Tipo.AGUA: { Tipo.FOGO: 2, Tipo.GELO: 0.5, Tipo.ELETRICIDADE: 0.5, Tipo.METAL: 2 },
	Tipo.GELO: { Tipo.FOGO: 0.5, Tipo.AGUA: 2 },
	Tipo.ELETRICIDADE: { Tipo.AGUA: 2, Tipo.METAL: 2 },
	Tipo.VENTO: { Tipo.FOGO: 2, Tipo.METAL: 2 },
	Tipo.VENENO: { Tipo.METAL: 0.5, Tipo.LUNAR: 0, Tipo.SOLAR: 2 },
	Tipo.LUNAR: { Tipo.LUNAR: 0.5, Tipo.SOLAR: 2 },
	Tipo.SOLAR: { Tipo.LUNAR: 2, Tipo.SOLAR: 0.5 },
}


static func multiplicador(atacante: Tipo, defensor: Tipo) -> float:
	return TABELA.get(atacante, { }).get(defensor, 1.0)


static func multiplicar_elem(atacante: Tipo, defensor: Array[Tipo]) -> float:
	var total := 1.0
	for elem in defensor:
		total *= multiplicador(atacante, elem)
	return total


static func nome(tipo: Tipo) -> String:
	return Tipo.keys()[tipo].capitalize()
