extends CharacterBody2D
class_name DragaoDoMarNPC
## NPC Histórico: Francisco José do Nascimento (Dragão do Mar)
## Atracado junto ao cais do Porto de Fortaleza em 1884.
## Padronizado na tecla E para dialogar com o jogador.

signal iniciou_conversa
signal concluiu_conversa

@onready var area_interacao: Area2D = get_node_or_null("AreaInteracao") as Area2D
@onready var label_indicador: Label = get_node_or_null("IndicadorInteracao") as Label
@onready var sprite_jangada: Sprite2D = get_node_or_null("SpriteJangada") as Sprite2D
@onready var audio_fala: AudioStreamPlayer2D = get_node_or_null("AudioFala") as AudioStreamPlayer2D

var _jogador_perto: bool = false
var _tempo_balanco: float = 0.0
var _pos_inicial_y: float = 0.0

const FALAS_DRAGAO: Array[String] = [
	"\"No porto do Ceará não se embarcam mais escravizados! Nem a ferro nem a fogo!\"",
	"Olá, jovem viajante! Você chegou ao cais de Fortaleza no calor histórico de 1884.",
	"Nós, jangadeiros e práticos da barra, fechamos o porto. Nenhuma jangada levará mais irmãos cativos aos navios negreiros do Sul.",
	"O Ceará foi a primeira província do Brasil a quebrar as correntes da escravidão, quatro anos antes da Lei Áurea!",
	"Se já reuniu os 3 fragmentos históricos pelo porto, siga até o portal dourado na ponta do cais e leve nossa memória de volta ao Museu!"
]


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	_pos_inicial_y = position.y
	if is_instance_valid(area_interacao):
		area_interacao.body_entered.connect(_on_body_entered)
		area_interacao.body_exited.connect(_on_body_exited)

	if is_instance_valid(label_indicador):
		label_indicador.text = "[ E ] Ouvir Dragão do Mar"
		label_indicador.visible = false
		label_indicador.modulate.a = 0.0


func _process(delta: float) -> void:
	_tempo_balanco += delta * 1.8
	position.y = _pos_inicial_y + sin(_tempo_balanco) * 4.0
	rotation = sin(_tempo_balanco * 0.7) * 0.015


func _unhandled_input(event: InputEvent) -> void:
	if not _jogador_perto:
		return

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("esta_aberta") and bool(inv.call("esta_aberta")):
		return

	var fase: Node = get_tree().current_scene
	if is_instance_valid(fase) and fase.has_method("pode_interagir_na_fase"):
		if not bool(fase.call("pode_interagir_na_fase")):
			return

	var pressionou_e: bool = false
	if InputMap.has_action("interagir") and event.is_action_pressed("interagir"):
		pressionou_e = true
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: InputEventKey = event as InputEventKey
		if k.keycode == KEY_E or k.physical_keycode == KEY_E:
			pressionou_e = true

	if pressionou_e:
		_iniciar_dialogo_com_dragao()
		get_viewport().set_input_as_handled()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "PlayerFase1" or body.name == "CharacterBody2D":
		_jogador_perto = true
		_mostrar_indicador(true)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "PlayerFase1" or body.name == "CharacterBody2D":
		_jogador_perto = false
		_mostrar_indicador(false)


func _mostrar_indicador(mostrar: bool) -> void:
	if is_instance_valid(label_indicador):
		var tween: Tween = create_tween()
		if mostrar:
			label_indicador.visible = true
			tween.tween_property(label_indicador, "modulate:a", 1.0, 0.2)
		else:
			tween.tween_property(label_indicador, "modulate:a", 0.0, 0.15)
			tween.tween_callback(func() -> void:
				if is_instance_valid(label_indicador):
					label_indicador.visible = false
			)


func _iniciar_dialogo_com_dragao() -> void:
	if is_instance_valid(audio_fala):
		audio_fala.play()
	var fase: Node = get_tree().current_scene
	if fase and fase.has_method("abrir_dialogo_npc"):
		fase.call("abrir_dialogo_npc", "Dragão do Mar (Chico da Matilde)", FALAS_DRAGAO)
	iniciou_conversa.emit()
