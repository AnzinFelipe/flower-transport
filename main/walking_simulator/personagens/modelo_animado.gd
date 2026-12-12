class_name ModeloAnimado
extends RefCounted

## Coloca um modelo .glb (com AnimationPlayer) dentro de um nó visual e controla as animações.

signal especial_terminou # uma animação "única" (concordar, comemorar) acabou

const MISTURA := 0.15 # segundos de transição suave entre animações

var anim: AnimationPlayer
var tocando_especial := false


static func montar(visual: Node3D, cena: PackedScene, escala: float, em_loop: Array[StringName]) -> ModeloAnimado:
	var modelo := cena.instantiate() as Node3D
	modelo.rotation.y = PI # os modelos olham para +Z; no jogo a frente é -Z
	modelo.scale = Vector3.ONE * escala
	modelo.position.y = -1.0 # pés na base da cápsula de colisão (altura 2, centrada na origem)
	visual.add_child(modelo)
	if visual is MeshInstance3D:
		(visual as MeshInstance3D).mesh = null # esconde a cápsula provisória

	var resultado := ModeloAnimado.new()
	resultado.anim = modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if resultado.anim == null:
		push_warning("ModeloAnimado: o modelo não tem AnimationPlayer.")
		return resultado
	for nome in em_loop:
		if resultado.anim.has_animation(nome):
			resultado.anim.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	resultado.anim.animation_finished.connect(resultado._ao_terminar)
	return resultado


## Animação "de base" (parado, andando, conversando...). Não recomeça se já estiver tocando.
func tocar(nome: StringName) -> void:
	if anim == null or tocando_especial or not anim.has_animation(nome):
		return
	if anim.assigned_animation == nome:
		return
	anim.speed_scale = 1.0
	anim.play(nome, MISTURA)


## Animação que toca uma vez (a partir de "inicio") por cima de tudo e depois devolve o controle.
func tocar_uma_vez(nome: StringName, inicio := 0.0) -> void:
	if anim == null or not anim.has_animation(nome):
		return
	tocando_especial = true
	anim.speed_scale = 1.0
	anim.play(nome, MISTURA)
	anim.seek(inicio, true)


## Toca uma animação a partir de um ponto, numa velocidade (0 = congela naquela pose).
func tocar_trecho(nome: StringName, inicio: float, velocidade := 1.0) -> void:
	if anim == null or not anim.has_animation(nome):
		return
	tocando_especial = false
	anim.play(nome, MISTURA)
	anim.seek(inicio, true)
	anim.speed_scale = velocidade


## Interrompe uma animação única (ex.: começou a andar no meio da aterrissagem).
func parar_especial() -> void:
	tocando_especial = false


## Desliga a subida do osso "root" numa animação (a física é que faz o personagem subir).
func ignorar_altura_do_root(nome: StringName) -> void:
	if anim == null or not anim.has_animation(nome):
		return
	var animacao := anim.get_animation(nome)
	for i in animacao.get_track_count():
		if animacao.track_get_type(i) == Animation.TYPE_POSITION_3D \
				and str(animacao.track_get_path(i)).ends_with(":root"):
			animacao.track_set_enabled(i, false)


func _ao_terminar(_nome: StringName) -> void:
	if tocando_especial:
		tocando_especial = false
		especial_terminou.emit()
