extends Area2D
class_name QuadroHistorico
## Componente de Quadro Histórico Interativo do Museu
## Emite sinal e exibe destaque quando o jogador se aproxima.

signal jogador_aproximou(dados: Dictionary)
signal jogador_afastou

@export var id_obra: String = "obra_1"
@export var titulo_obra: String = "Arrasto das Jangadas"
@export var autor_obra: String = "Vicente Leite, 1928"
@export var ano_obra: String = "Acervo Fundação Edson Queiroz"
@export_multiline var descricao_obra: String = "Uma representação expressiva da bravura dos jangadeiros cearenses na costa de Fortaleza, ecoando a resistência histórica liderada por Francisco José do Nascimento, o Dragão do Mar."
@export var textura_quadro: Texture2D
@export var textura_hd: Texture2D

@onready var sprite_quadro: Sprite2D = get_node_or_null("SpriteQuadro") as Sprite2D
@onready var luz_spot: PointLight2D = get_node_or_null("LuzSpot") as PointLight2D
@onready var indicador_interacao: Label = get_node_or_null("IndicadorInteracao") as Label

var _jogador_no_alcance: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	if is_instance_valid(sprite_quadro) and textura_quadro != null:
		sprite_quadro.texture = textura_quadro
		
	if is_instance_valid(indicador_interacao):
		indicador_interacao.visible = false
		indicador_interacao.modulate.a = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _jogador_no_alcance:
		if event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
			abrir_detalhes()
			get_viewport().set_input_as_handled()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "PlayerMuseu" or body.name == "CharacterBody2D":
		_jogador_no_alcance = true
		_mostrar_indicador(true)
		jogador_aproximou.emit(obter_dados())


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "PlayerMuseu" or body.name == "CharacterBody2D":
		_jogador_no_alcance = false
		_mostrar_indicador(false)
		jogador_afastou.emit()


func _mostrar_indicador(mostrar: bool) -> void:
	if is_instance_valid(indicador_interacao):
		var tween: Tween = create_tween()
		if mostrar:
			indicador_interacao.visible = true
			tween.tween_property(indicador_interacao, "modulate:a", 1.0, 0.2)
		else:
			tween.tween_property(indicador_interacao, "modulate:a", 0.0, 0.15)
			tween.tween_callback(func() -> void: indicador_interacao.visible = false)
			
	if is_instance_valid(luz_spot):
		var tween_luz: Tween = create_tween()
		var energia_alvo: float = 1.6 if mostrar else 0.8
		tween_luz.tween_property(luz_spot, "energy", energia_alvo, 0.3)


func obter_dados() -> Dictionary:
	return {
		"id": id_obra,
		"titulo": titulo_obra,
		"autor": autor_obra,
		"ano": ano_obra,
		"descricao": descricao_obra,
		"textura": textura_quadro,
		"textura_hd": textura_hd if textura_hd != null else textura_quadro
	}


func abrir_detalhes() -> void:
	var museu: Node = get_tree().current_scene
	if museu and museu.has_method("exibir_modal_quadro"):
		museu.call("exibir_modal_quadro", obter_dados())
