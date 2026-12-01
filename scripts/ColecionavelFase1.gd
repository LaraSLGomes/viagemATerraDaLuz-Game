extends Area2D
class_name ColecionavelFase1
## Fragmento/Artefato histórico coletável na Fase 1 (Dragão do Mar).
## Exibe prompt [ E ] ao aproximar, adiciona direto ao InventoryManager com feedback visual e som.

signal coletado(tipo_item: String, pontos: int, nome_item: String)

@export var tipo_item: String = "chave" # "chave", "lupa", "carta"
@export var pontos: int = 100
@export var texto_nome: String = "Chave do Trapiche Alfandegário"
@export var textura_item: Texture2D

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var luz: PointLight2D = get_node_or_null("PointLight2D") as PointLight2D
@onready var particulas: CPUParticles2D = get_node_or_null("ParticulasBrilho") as CPUParticles2D
@onready var indicador_interacao: Label = get_node_or_null("IndicadorInteracao") as Label
@onready var som_coleta: AudioStreamPlayer2D = get_node_or_null("SomColeta") as AudioStreamPlayer2D

var _foi_coletado: bool = false
var _jogador_no_alcance: bool = false
var _pos_inicial_y: float = 0.0
var _tempo_anim: float = 0.0


func _ready() -> void:
	_pos_inicial_y = position.y
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	add_to_group("colecionavel")

	if is_instance_valid(sprite) and textura_item != null:
		sprite.texture = textura_item

	if is_instance_valid(indicador_interacao):
		indicador_interacao.text = "[ E ] Coletar %s" % texto_nome
		indicador_interacao.visible = false
		indicador_interacao.modulate.a = 0.0


func _process(delta: float) -> void:
	if _foi_coletado:
		return
	_tempo_anim += delta * 2.8
	if is_instance_valid(sprite):
		sprite.position.y = sin(_tempo_anim) * 5.0
	if is_instance_valid(luz):
		luz.energy = (1.55 if _jogador_no_alcance else 1.15) + sin(_tempo_anim * 1.4) * 0.2


func _unhandled_input(event: InputEvent) -> void:
	if _foi_coletado or not _jogador_no_alcance:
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
		_coletar()
		get_viewport().set_input_as_handled()


func _on_body_entered(body: Node2D) -> void:
	if _foi_coletado:
		return
	if body.is_in_group("player") or body.name == "PlayerFase1" or body.name == "CharacterBody2D":
		_jogador_no_alcance = true
		_mostrar_indicador(true)


func _on_body_exited(body: Node2D) -> void:
	if _foi_coletado:
		return
	if body.is_in_group("player") or body.name == "PlayerFase1" or body.name == "CharacterBody2D":
		_jogador_no_alcance = false
		_mostrar_indicador(false)


func _mostrar_indicador(mostrar: bool) -> void:
	if not is_instance_valid(indicador_interacao):
		return
	var tween: Tween = create_tween()
	if mostrar:
		indicador_interacao.visible = true
		tween.tween_property(indicador_interacao, "modulate:a", 1.0, 0.16)
	else:
		tween.tween_property(indicador_interacao, "modulate:a", 0.0, 0.14)
		tween.tween_callback(func() -> void:
			if is_instance_valid(indicador_interacao):
				indicador_interacao.visible = false
		)


func _coletar() -> void:
	_foi_coletado = true
	_jogador_no_alcance = false
	if is_instance_valid(indicador_interacao):
		indicador_interacao.visible = false

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if not is_instance_valid(inv):
		var script_inv: Script = load("res://scripts/InventoryManager.gd") as Script
		if script_inv != null:
			inv = script_inv.new()
			inv.name = "InventoryManager"
			get_tree().root.add_child(inv)
	if is_instance_valid(inv) and inv.has_method("adicionar_item"):
		var icone_path: String = "res://assets/ui_mochila/fragmento_historia.png"
		var desc_item: String = "Fragmento histórico coletado no Porto de Fortaleza (1884)."
		match tipo_item:
			"chave":
				icone_path = "res://assets/ui_mochila/chave_trapiche.png"
				desc_item = "Chave antiga do trapiche alfandegário de Fortaleza, símbolo da paralisação do porto pelos jangadeiros."
			"lupa":
				icone_path = "res://assets/ui_mochila/lupa_historiador.png"
				desc_item = "Lupa de pesquisador usada para inspecionar documentos e registros da abolição cearense."
			"carta":
				icone_path = "res://assets/ui_mochila/manifesto_1884.png"
				desc_item = "Manifesto abolicionista de 1884 declarando que no porto do Ceará não se embarcam mais escravizados."
		inv.call("adicionar_item", "fase1_" + tipo_item, texto_nome, desc_item, "Fragmento • 1884", icone_path, 1)

	coletado.emit(tipo_item, pontos, texto_nome)

	if is_instance_valid(som_coleta):
		som_coleta.play()

	if is_instance_valid(particulas):
		particulas.amount = 24
		particulas.explosiveness = 0.85

	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 48.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", scale * 1.35, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.38)
	tween.chain().tween_callback(queue_free)
