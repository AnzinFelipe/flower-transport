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

const TABELA_VANTAGEM := {
	Tipo.NEUTRO: { },
	Tipo.FOGO: { Tipo.AGUA: 0.5, Tipo.GELO: 2, Tipo.METAL: 2 },
	Tipo.AGUA: { Tipo.FOGO: 2, Tipo.GELO: 0.5, Tipo.ELETRICIDADE: 0.5, Tipo.METAL: 2 },
	Tipo.GELO: { Tipo.FOGO: 0.5, Tipo.AGUA: 2 },
	Tipo.ELETRICIDADE: { Tipo.AGUA: 2, Tipo.METAL: 2 },
	Tipo.VENTO: { Tipo.FOGO: 2, Tipo.METAL: 2 },
	Tipo.METAL: { Tipo.ELETRICIDADE: 0.5, Tipo.GELO: 2, Tipo.FOGO: 0.5 },
	Tipo.VENENO: { Tipo.METAL: 0.5, Tipo.LUNAR: 0, Tipo.SOLAR: 2 },
	Tipo.LUNAR: { Tipo.LUNAR: 0.5, Tipo.SOLAR: 2 },
	Tipo.SOLAR: { Tipo.LUNAR: 2, Tipo.SOLAR: 0.5 },
}

const TABELA_NOME := {
	Tipo.NEUTRO: "Neutro",
	Tipo.FOGO: "Fogo",
	Tipo.AGUA: "Água",
	Tipo.GELO: "Gelo",
	Tipo.ELETRICIDADE: "Eletricidade",
	Tipo.VENTO: "Vento",
	Tipo.METAL: "Metal",
	Tipo.VENENO: "Veneno",
	Tipo.LUNAR: "Lunar",
	Tipo.SOLAR: "Solar",
}

const TABELA_COR := {
	Tipo.NEUTRO: Color(0.65, 0.65, 0.65, 1.0),
	Tipo.FOGO: Color(0.722, 0.024, 0.243, 1.0),
	Tipo.AGUA: Color(0.0, 0.459, 0.855, 1.0),
	Tipo.GELO: Color(0.625, 0.916, 0.977, 1.0),
	Tipo.ELETRICIDADE: Color(0.846, 0.77, 0.002, 1.0),
	Tipo.VENTO: Color(0.812, 0.808, 0.604, 1.0),
	Tipo.METAL: Color(0.248, 0.248, 0.248, 1.0),
	Tipo.VENENO: Color(0.306, 0.584, 0.357, 1.0),
	Tipo.LUNAR: Color(0.244, 0.206, 0.594, 1.0),
	Tipo.SOLAR: Color(0.96, 0.518, 0.0, 1.0),
}


static func multiplicador(atacante: Tipo, defensor: Tipo) -> float:
	return TABELA_VANTAGEM.get(atacante, { }).get(defensor, 1.0)


static func multiplicar_elem(atacante: Tipo, defensor: Array[Tipo]) -> float:
	var total := 1.0
	for elem in defensor:
		total *= multiplicador(atacante, elem)
	return total


static func nome(tipo: Tipo) -> String:
	return TABELA_NOME.get(tipo, Tipo.keys()[tipo].capitalize())


static func cor(tipo: Tipo) -> Color:
	return TABELA_COR.get(tipo, Color.WHITE)
