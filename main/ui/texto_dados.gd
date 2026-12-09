class_name TextoDados
extends RefCounted

const COR_NOME := "#ffd98a"
const COR_DESCRICAO := "#bfd6dc"
const COR_ROTULO := "#8fb3ba"


static func icone_elemento(tipo: Elementos.Tipo) -> Texture2D:
	var cor := Elementos.cor(tipo)
	var gradiente := Gradient.new()
	gradiente.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	gradiente.colors = PackedColorArray([cor, cor, Color(cor, 0.0)])
	var textura := GradientTexture2D.new()
	textura.gradient = gradiente
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(1.0, 0.5)
	textura.width = 14
	textura.height = 14
	return textura


static func elemento(tipo: Elementos.Tipo) -> String:
	return "[color=#%s]●[/color] %s" % [Elementos.cor(tipo).to_html(false), Elementos.nome(tipo)]


static func elementos_unidade(unidade: DadoUnidade) -> String:
	var partes: PackedStringArray = []
	for tipo in unidade.elementos():
		partes.append(elemento(tipo))
	return "   ".join(partes)


static func fundo_cartao(margem: float = 16.0, opacidade: float = 0.05) -> StyleBoxFlat:
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(1, 1, 1, opacidade)
	fundo.corner_radius_top_left = 18
	fundo.corner_radius_bottom_right = 18
	fundo.corner_detail = 8
	fundo.set_content_margin_all(margem)
	fundo.content_margin_left = margem + 4.0
	return fundo


static func info(rotulo: String, valor: String) -> String:
	return "[color=%s]%s:[/color]  %s" % [COR_ROTULO, rotulo, valor]


static func e_cura(dado: Resource) -> bool:
	return dado is DadoHabilidade and dado.alvo == DadoHabilidade.Alvo.ALIADO


static func rotulo_efeito(dado: Resource) -> String:
	return "Cura" if e_cura(dado) else "Dano"


static func nome_com_elemento(dado: Resource) -> String:
	return "[color=#%s]●[/color] [b]%s[/b]" % [
		Elementos.cor(dado.elemento).to_html(false),
		dado.nome,
	]


static func golpe(dado: Resource) -> String:
	var linhas: PackedStringArray = [
		"[font_size=28][b][color=%s]%s[/color][/b][/font_size]" % [COR_NOME, dado.nome],
		elemento(dado.elemento),
		"",
		info("Alvo", dado.nome_alvo()),
		info(rotulo_efeito(dado), str(dado.dano))
		+ "        " + info("Custo", str(dado.custo_flora)),
	]
	if not dado.descricao.is_empty():
		linhas.append("")
		linhas.append("[i][color=%s]%s[/color][/i]" % [COR_DESCRICAO, dado.descricao])
	return "\n".join(linhas)


static func golpe_cartao(dado: Resource, extra := "", prefixo := "") -> String:
	var primeira := prefixo + nome_com_elemento(dado)
	if not extra.is_empty():
		primeira += "   " + extra
	return "%s\n[font_size=19]%s   ·   %s\n%s   ·   %s[/font_size]" % [
		primeira,
		info("Elemento", Elementos.nome(dado.elemento)),
		info("Alvo", dado.nome_alvo()),
		info(rotulo_efeito(dado), str(dado.dano)),
		info("Custo", str(dado.custo_flora)),
	]


static func slot_cartao(indice: int, flor: DadoFlor) -> String:
	var numero := "[color=%s]%d[/color]   " % [COR_ROTULO, indice + 1]
	if flor == null:
		return numero + "[color=%s]— vazio —[/color]" % COR_ROTULO
	return golpe_cartao(flor, "", numero)


static func apagado(texto: String) -> String:
	return "[font_size=19][color=%s]%s[/color][/font_size]" % [COR_ROTULO, texto]


static func quebrar_linhas(texto: String, limite := 48) -> String:
	var linhas: PackedStringArray = []
	for paragrafo in texto.split("\n"):
		var atual := ""
		for palavra in paragrafo.split(" ", false):
			if atual.is_empty():
				atual = palavra
			elif atual.length() + 1 + palavra.length() > limite:
				linhas.append(atual)
				atual = palavra
			else:
				atual += " " + palavra
		linhas.append(atual)
	return "\n".join(linhas)


static func alcance(dado: DadoHabilidade) -> String:
	if dado.alcance_max == 0:
		return "Si mesmo"
	if dado.alcance_min == dado.alcance_max:
		return "%d" % dado.alcance_max
	return "%d a %d" % [dado.alcance_min, dado.alcance_max]


static func golpe_batalha(dado: DadoHabilidade, flora_disponivel: int) -> String:
	var linha_alcance := info("Alcance", alcance(dado))
	if dado.alvo == DadoHabilidade.Alvo.AREA:
		linha_alcance += "        " + info("Raio", "%d" % dado.raio_area)

	var linhas: PackedStringArray = [
		"[b][color=%s]%s[/color][/b]    %s" % [COR_NOME, dado.nome, elemento(dado.elemento)],
		info("Alvo", dado.nome_alvo()) + "        " + info(rotulo_efeito(dado), "%d" % dado.dano),
		linha_alcance,
		info("Custo", "%d flora" % dado.custo_flora),
	]
	if dado.custo_flora > flora_disponivel:
		linhas.append(
			"[color=#f2a7c3]Flora insuficiente (%d de %d)[/color]"
			% [flora_disponivel, dado.custo_flora]
		)
	if not dado.descricao.is_empty():
		linhas.append("")
		linhas.append("[i][color=%s]%s[/color][/i]" % [COR_DESCRICAO, dado.descricao])
	return "\n".join(linhas)
