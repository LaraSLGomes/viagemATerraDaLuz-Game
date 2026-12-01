extends Area2D
class_name ColecionavelFase1
## Artefato histórico coletável na Fase 1 (Dragão do Mar)
## Toca som de coleta, emite partículas, feedback de pontuação e registra no inventário da fase.

signal coletado(tipo_item: String, pontos: int)

@export var tipo_item: String = "chave" # "chave", "lupa", "carta"
@export var pontos: int = 100
@export var texto_nome: String = "Chave Antiga da Alfândega"

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var luz: PointLight2D = get_node_or_null("PointLight2D") as PointLight2D
@onready var som_coleta: AudioStreamPlayer2D = get_node_or_null("SomColeta") as AudioStreamPlayer2D

var _foi_coletado: bool = false
var _pos_inicial_y: float = 0.0
var _tempo_anim: float = 0.0


func _ready() -> void:
	_pos_inicial_y = position.y
	body_entered.connect(_on_body_entered)
	add_to_group("colecionavel")


func _process(delta: float) -> void:
	if _foi_coletado:
		return
	# Efeito de flutuação suave e rotação pendular
	_tempo_anim += delta * 2.8
	position.y = _pos_inicial_y + sin(_tempo_anim) * 6.0


func _on_body_entered(body: Node2D) -> void:
	if _foi_coletado:
		return
	if body.is_in_group("player") or body.name == "PlayerMuseu" or body.name == "CharacterBody2D":
		_coletar()


func _coletar() -> void:
	_foi_coletado = true
	coletado.emit(tipo_item, pontos)

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if not is_instance_valid(inv):
		var script_inv: Script = load("res://scripts/InventoryManager.gd") as Script
		if script_inv != null:
			inv = script_inv.new()
			inv.name = "InventoryManager"
			get_tree().root.add_child(inv)
	if is_instance_valid(inv) and inv.has_method("adicionar_item"):
		var icone_path: String = "res://assets/ui_mochila/fragmento_historia.png"
		var desc_item: String = "Artefato histórico coletado no porto de Fortaleza (1884)."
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
		inv.call("adicionar_item", "fase1_" + tipo_item, texto_nome, desc_item, "Artefato • 1884", icone_path, 1)

	if is_instance_valid(som_coleta):
		som_coleta.play()
	
	# Animação de pop e desvanecimento
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 40.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", scale * 1.3, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	
	tween.chain().tween_callback(queue_free)
