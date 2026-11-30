extends CharacterBody2D
class_name DragaoDoMarNPC
## NPC Histórico: Francisco José do Nascimento (Dragão do Mar)
## Pilotando a jangada emblemática na praia do Mucuripe em 1884.
## Possui indicador de interação, balão/área de diálogo e sons originais de fala do jangadeiro.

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
	"\"No porto do Ceará não se embarcam mais escravos! Nem a ferro nem a fogo!\"",
	"Olá, jovem viajante! Você chegou à praia de Fortaleza bem no calor de janeiro de 1884.",
	"Nós, jangadeiros e práticos da barra, cerramos as ondas. Nenhuma jangada levará mais irmãos cativos aos navios negreiros do Sul.",
	"O Ceará foi a primeira terra deste Brasil a quebrar as correntes da escravidão, quatro anos antes da Lei Áurea!",
	"Leve este conhecimento de volta ao presente: a coragem coletiva de um povo constrói a verdadeira liberdade!"
]


func _ready() -> void:
	_pos_inicial_y = position.y
	if is_instance_valid(area_interacao):
		area_interacao.body_entered.connect(_on_body_entered)
		area_interacao.body_exited.connect(_on_body_exited)
	
	if is_instance_valid(label_indicador):
		label_indicador.visible = false
		label_indicador.modulate.a = 0.0


func _process(delta: float) -> void:
	# Simulação do balanço das ondas do mar na jangada
	_tempo_balanco += delta * 1.8
	position.y = _pos_inicial_y + sin(_tempo_balanco) * 5.0
	rotation = sin(_tempo_balanco * 0.7) * 0.02


func _unhandled_input(event: InputEvent) -> void:
	if _jogador_perto:
		if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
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
			tween.tween_callback(func() -> void: label_indicador.visible = false)


func _iniciar_dialogo_com_dragao() -> void:
	if is_instance_valid(audio_fala):
		audio_fala.play()
	var fase: Node = get_tree().current_scene
	if fase and fase.has_method("abrir_dialogo_npc"):
		fase.call("abrir_dialogo_npc", "Dragão do Mar (Chico da Matilde)", FALAS_DRAGAO)
	iniciou_conversa.emit()
