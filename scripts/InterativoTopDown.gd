extends Area2D
class_name InterativoTopDown
## Elemento interativo modular para fases top-down (colecionável, ponto de puzzle/pista, NPC ou portal).

signal interagido(item: InterativoTopDown)

@export var id_interativo: String = "item_1"
@export var nome_exibicao: String = "Artefato Histórico"
@export_enum("objetivo", "npc", "pista", "portal") var tipo: String = "objetivo"
@export var texto_acao: String = "Examinar"
@export var textura: Texture2D
@export var offset_visual: Vector2 = Vector2(0, -28)
@export var escala_visual: Vector2 = Vector2.ONE
@export var flutuar: bool = true
@export var sem_brilho: bool = false
@export var cor_brilho: Color = Color(1.0, 0.88, 0.45, 1.0)
@export var energia_luz: float = 0.9
@export var autor_dialogo: String = ""
@export var falas_dialogo: PackedStringArray = PackedStringArray()
@export var falas_concluido: PackedStringArray = PackedStringArray()
@export var titulo_documento: String = ""
@export_multiline var texto_documento: String = ""
@export var som_interacao: AudioStream = preload("res://audios/itens/colecionavel_artefato.ogg")
@export var consumir_ao_interagir: bool = true
@export var bloqueado_inicialmente: bool = false

var concluido: bool = false
var _jogador_perto: bool = false
var _tempo_anim: float = 0.0
var _pos_base_sprite: Vector2 = Vector2.ZERO
var _sfx: AudioStreamPlayer2D

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var tag_dica: Label = get_node_or_null("TagInteracao") as Label
@onready var luz: PointLight2D = get_node_or_null("LuzDestaque") as PointLight2D
@onready var particulas: CPUParticles2D = get_node_or_null("ParticulasBrilho") as CPUParticles2D


func _ready() -> void:
	add_to_group("interativo_topdown")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_sfx = AudioStreamPlayer2D.new()
	_sfx.bus = &"efeitos"
	add_child(_sfx)

	var eh_personagem: bool = sem_brilho or tipo == "npc" or id_interativo.begins_with("npc_") or id_interativo == "entrega_jangadeiros"
	var eh_icone_coleta: bool = (tipo == "objetivo" and flutuar) or id_interativo.begins_with("coleta_")

	if is_instance_valid(sprite):
		if textura != null:
			sprite.texture = textura
		sprite.position = offset_visual
		if escala_visual != Vector2.ONE:
			sprite.scale = escala_visual
		elif eh_icone_coleta:
			sprite.scale = Vector2(0.65, 0.65)
		_pos_base_sprite = offset_visual

	if is_instance_valid(luz):
		if eh_personagem:
			luz.visible = false
			luz.energy = 0.0
		else:
			luz.color = cor_brilho
			luz.energy = 0.2 if bloqueado_inicialmente else energia_luz

	if is_instance_valid(tag_dica):
		tag_dica.visible = false
		tag_dica.text = "[ E ] %s" % texto_acao

	if is_instance_valid(particulas):
		if eh_personagem:
			particulas.emitting = false
			particulas.visible = false
		else:
			particulas.emitting = not bloqueado_inicialmente and (tipo == "objetivo" or tipo == "portal")

	if bloqueado_inicialmente and tipo == "portal":
		modulate.a = 0.35


func _process(delta: float) -> void:
	if flutuar and is_instance_valid(sprite) and not concluido:
		_tempo_anim += delta
		sprite.position.y = _pos_base_sprite.y + sin(_tempo_anim * 2.8) * 4.5


func desbloquear_portal() -> void:
	bloqueado_inicialmente = false
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.5)
	if is_instance_valid(luz):
		tw.tween_property(luz, "energy", 1.5, 0.5)
	if is_instance_valid(particulas):
		particulas.emitting = true


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_jogador_perto = true
		if not concluido and is_instance_valid(tag_dica):
			if tipo == "portal" and bloqueado_inicialmente:
				tag_dica.text = "Conclua os objetivos primeiro"
			else:
				tag_dica.text = "[ E ] %s" % texto_acao
			tag_dica.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_jogador_perto = false
		if is_instance_valid(tag_dica):
			tag_dica.visible = false


func tentar_interagir() -> bool:
	if not _jogador_perto:
		return false
	if concluido and (tipo == "objetivo" or consumir_ao_interagir):
		return false
	if tipo == "portal" and bloqueado_inicialmente:
		return false

	if is_instance_valid(_sfx) and som_interacao != null:
		_sfx.stream = som_interacao
		_sfx.play()

	if tipo == "objetivo":
		concluido = true
		if is_instance_valid(tag_dica):
			tag_dica.visible = false
		if is_instance_valid(particulas):
			particulas.emitting = false

	interagido.emit(self)

	if tipo == "objetivo" and consumir_ao_interagir:
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(self, "scale", Vector2(1.35, 1.35), 0.22).set_trans(Tween.TRANS_BACK)
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.chain().tween_callback(func() -> void: visible = false)
	elif tipo == "objetivo" and is_instance_valid(luz):
		var tw_luz: Tween = create_tween()
		tw_luz.tween_property(luz, "energy", 0.35, 0.35)

	return true
