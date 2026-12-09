class_name Combate
extends RefCounted


static func multiplicador(habilidade: DadoHabilidade, defensor: DadoUnidade) -> float:
	return Elementos.multiplicar_elem(habilidade.elemento, defensor.elementos())


static func calcular_dano(
	habilidade: DadoHabilidade,
	atacante: DadoUnidade,
	defensor: DadoUnidade,
) -> int:
	var mult := multiplicador(habilidade, defensor)
	if mult == 0.0:
		return 0
	var base := habilidade.dano + atacante.ataque - defensor.defesa
	return maxi(1, roundi(base * mult))


static func calcular_cura(habilidade: DadoHabilidade) -> int:
	return maxi(0, habilidade.dano)
