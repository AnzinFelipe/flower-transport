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


static func golpe(dado: Resource) -> String:
	var linhas: PackedStringArray = [
		"[font_size=28][b][color=%s]%s[/color][/b][/font_size]" % [COR_NOME, dado.nome],
		elemento(dado.elemento),
		"",
		info("Alvo", dado.nome_alvo()),
		info("Dano", str(dado.dano)) + "        " + info("Custo", str(dado.custo_flora)),
	]
	if not dado.descricao.is_empty():
		linhas.append("")
		linhas.append("[i][color=%s]%s[/color][/i]" % [COR_DESCRICAO, dado.descricao])
	return "\n".join(linhas)


static func golpe_cartao(dado: Resource) -> String:
	return "[b]%s[/b]\n%s   ·   %s\n%s   ·   %s" % [
		dado.nome,
		elemento(dado.elemento),
		info("Alvo", dado.nome_alvo()),
		info("Dano", str(dado.dano)),
		info("Custo", str(dado.custo_flora)),
	]


static func flor_opcao(flor: DadoFlor, disponiveis: int) -> String:
	return "%s   ·   Elemento: %s   ·   Dano %d   ·   Custo %d   ·   ×%d" % [
		flor.nome,
		Elementos.nome(flor.elemento),
		flor.dano,
		flor.custo_flora,
		disponiveis,
	]
