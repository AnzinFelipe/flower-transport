extends Camera3D

## Tira o "tremido" da renderização em baixa resolução:
## 1) encaixa a câmera na grade de pixels, para o cenário nunca ficar "entre" pixels;
## 2) compensa o pedaço que sobrou movendo a imagem final na tela, para o movimento continuar suave.

var _posicao_local: Vector3 # onde a câmera fica em relação ao pivô (sem encaixe)
var _container: SubViewportContainer
var _posicao_base_container: Vector2


func _ready() -> void:
	process_priority = 100 # roda depois dos outros nós (cursor e pivô já se moveram neste quadro)
	_posicao_local = position
	_container = get_viewport().get_parent() as SubViewportContainer
	if _container != null:
		# 1 pixel de folga em cada lado, para a imagem poder se mover sem mostrar borda vazia.
		var folga := float(_container.stretch_shrink)
		_container.offset_left = -folga
		_container.offset_top = -folga
		_container.offset_right = folga
		_container.offset_bottom = folga
		_posicao_base_container = _container.position


func _process(_delta: float) -> void:
	var pivo := get_parent() as Node3D
	var ideal := pivo.global_transform * _posicao_local # onde a câmera estaria sem encaixe
	var pixel := size / float(get_viewport().get_visible_rect().size.y) # tamanho de 1 pixel no mundo

	# Direções "direita" e "cima" da tela, no mundo.
	var direita := pivo.global_basis.x.normalized()
	var cima := pivo.global_basis.y.normalized()

	# Posição da câmera medida nessas direções, arredondada para pixels inteiros.
	var x := ideal.dot(direita)
	var y := ideal.dot(cima)
	var dx := snappedf(x, pixel) - x
	var dy := snappedf(y, pixel) - y
	global_position = ideal + direita * dx + cima * dy

	# O que sobrou do arredondamento vira um deslocamento da imagem na tela.
	if _container != null:
		var escala := float(_container.stretch_shrink)
		_container.position = _posicao_base_container + Vector2(
			roundf(dx / pixel * escala),
			roundf(-dy / pixel * escala),
		)
