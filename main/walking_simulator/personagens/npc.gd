class_name Npc
extends StaticBody3D

@export var id: StringName
@export var virar_para_player := true
@export var voltar_direcao_original := true

@export var dialogo: DialogueResource
@export var inicio_dialogo: String = "start"
@export var missao: DadoMissao

@export var dica: String = "Aperte {interagir} para conversar"

@onready var camera_dialogo: PhantomCamera3D = get_node_or_null("%CameraDialogo")
@onready var texto: Label3D = %Texto
@onready var visual_npc: Node3D = %MeshInstance3D

var player: Player
var player_no_alcance := false
var falando := false
var rotacao_original := 0.0

@export var modelo: PackedScene
@export var escala_modelo := 0.64 # Magnolia: 2,78 no Blender → 1,78 m

const ANIM_PARADO := &"Pose_Parado"
const ANIM_CONVERSAR := &"Anim_Conversar"
const ANIM_COMEMORAR := &"Anim_Comemorar"

var visual_animado: ModeloAnimado


func _ready() -> void:
	texto.visible = false
	atualizar_dica()
	Controles.dispositivo_mudou.connect(atualizar_dica.unbind(1))
	if modelo != null:
		visual_animado = ModeloAnimado.montar(visual_npc, modelo, escala_modelo, [ANIM_PARADO, ANIM_CONVERSAR])
		visual_animado.especial_terminou.connect(_atualizar_animacao)
	_atualizar_animacao()

func _unhandled_input(event: InputEvent) -> void:
	if player_no_alcance and not falando and event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		iniciar_dialogo()


func iniciar_dialogo() -> void:
	if dialogo != null:
		falando = true
		_atualizar_animacao()
		texto.visible = false
		ligar_camera_dialogo(true)
		virar_um_pro_outro()
		DialogueManager.show_dialogue_balloon(dialogo, inicio_dialogo, [self])
		await DialogueManager.dialogue_ended
		ligar_camera_dialogo(false)
		if virar_para_player and voltar_direcao_original:
			girar_visual_npc(rotacao_original)
		falando = false
		_atualizar_animacao()
		texto.visible = player_no_alcance


func ligar_camera_dialogo(ligar: bool) -> void:
	if camera_dialogo == null or player == null:
		return
	if ligar:
		var alvos: Array[Node3D] = [self, player]
		camera_dialogo.look_at_targets = alvos
		camera_dialogo.priority = 10
	else:
		camera_dialogo.priority = 0


func virar_um_pro_outro() -> void:
	if player == null:
		return
	player.virar_para(global_position)
	if virar_para_player:
		rotacao_original = visual_npc.rotation.y
		var direcao := to_local(player.global_position)
		direcao.y = 0.0
		if direcao.length_squared() > 0.0001:
			girar_visual_npc(atan2(-direcao.x, -direcao.z))


func girar_visual_npc(angulo: float, duracao := 0.3) -> void:
	var destino := visual_npc.rotation.y + wrapf(angulo - visual_npc.rotation.y, -PI, PI)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT) \
			.tween_property(visual_npc, "rotation:y", destino, duracao)


func primeira_conversa() -> bool:
	return not GameManager.ja_conversou(id)


func marcar_conversa() -> void:
	GameManager.marcar_conversa(id)


func missao_ativa() -> bool:
	return missao != null and GameManager.missao_ativa(missao.id)


func missao_concluida() -> bool:
	return missao != null and GameManager.missao_concluida(missao.id)


func pode_entregar() -> bool:
	return GameManager.pode_concluir(missao)


func aceitar_missao() -> void:
	GameManager.aceitar_missao(missao)


func concluir_missao() -> void:
	GameManager.concluir_missao(missao)
	comemorar()


func _atualizar_animacao() -> void:
	if visual_animado != null:
		visual_animado.tocar(ANIM_CONVERSAR if falando else ANIM_PARADO)


## Podem ser chamadas pelos diálogos com "do comemorar()" e "do player_concordar()".
func comemorar() -> void:
	if visual_animado != null:
		visual_animado.tocar_uma_vez(ANIM_COMEMORAR)


func player_concordar() -> void:
	if player != null:
		player.concordar()


func _on_area_3d_body_entered(body: Node3D) -> void:
	if body is Player:
		player = body
		player_no_alcance = true
		texto.visible = true


func _on_area_3d_body_exited(body: Node3D) -> void:
	if body is Player:
		player_no_alcance = false
		texto.visible = false


func atualizar_dica() -> void:
	texto.text = Controles.formatar(dica)
