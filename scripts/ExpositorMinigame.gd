extends Area2D
class_name ExpositorMinigame
## Expositor / Pedestal interativo do Museu para Mini-games e Puzzles (Side Quests),
## substituindo quadros de parede por objetos temáticos no chão da galeria
## (ex.: Pedestal com o Livro Raro de Iracema e Vitrine dos Monólitos de Quixadá).

@export var id_obra: String = "iracema"
@export var titulo_obra: String = "A Lenda de Iracema"
@export var autor_obra: String = "Edição Rara • José de Alencar"
@export var ano_obra: String = "Mini-game Literário • Side Quest"
@export_multiline var descricao_obra: String = "Pedestal com edição rara de Iracema."
@export var textura_expositor: Texture2D
@export var textura_hd: Texture2D
@export var escala_sprite: Vector2 = Vector2(0.9, 0.9)

@export var id_fase_minigame: String = "fase_4_iracema"
@export var cena_destino_minigame: String = "res://cenas/fase_4_iracema.tscn"
@export var texto_prompt: String = "[ E ] Examinar / Jogar Puzzle"
@export var rotulo_badge: String = "MINI-GAME • PUZZLE"
@export var cor_luz_ativa: Color = Color(0.62, 0.96, 0.74, 1.0)

@onready var sprite_expositor: Sprite2D = get_node_or_null("SpriteExpositor") as Sprite2D
@onready var luz_expositor: PointLight2D = get_node_or_null("LuzExpositor") as PointLight2D
@onready var particulas: CPUParticles2D = get_node_or_null("ParticulasMagicas") as CPUParticles2D
@onready var selo_concluido: Sprite2D = get_node_or_null("SeloConcluido") as Sprite2D
@onready var badge_status: Label = get_node_or_null("BadgeStatus") as Label
@onready var indicador_interacao: Label = get_node_or_null("IndicadorInteracao") as Label

var concluido: bool = false
var _jogador_no_alcance: bool = false
var _tempo_pulso: float = 0.0


func _ready() -> void:
	add_to_group("expositores_minigame")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if is_instance_valid(sprite_expositor):
		if textura_expositor != null:
			sprite_expositor.texture = textura_expositor
		sprite_expositor.scale = escala_sprite

	if is_instance_valid(indicador_interacao):
		indicador_interacao.visible = false
		indicador_interacao.modulate.a = 0.0

	definir_concluido(false)


func _process(delta: float) -> void:
	if not is_instance_valid(luz_expositor):
		return
	_tempo_pulso += delta
	var base_e: float = 1.45 if _jogador_no_alcance else 1.05
	luz_expositor.energy = base_e + sin(_tempo_pulso * 3.0) * 0.18


func definir_concluido(esta_concluido: bool) -> void:
	concluido = esta_concluido
	if is_instance_valid(selo_concluido):
		selo_concluido.visible = concluido
	if is_instance_valid(particulas):
		particulas.emitting = true
	if is_instance_valid(luz_expositor):
		luz_expositor.color = Color(1.0, 0.86, 0.38, 1.0) if concluido else cor_luz_ativa
	if is_instance_valid(badge_status):
		badge_status.text = "CONCLUÍDO" if concluido else rotulo_badge
		badge_status.add_theme_color_override(
			"font_color",
			Color(1.0, 0.92, 0.52, 1.0) if concluido else Color(0.86, 1.0, 0.92, 1.0)
		)
	_atualizar_texto_prompt()


func _atualizar_texto_prompt() -> void:
	if not is_instance_valid(indicador_interacao):
		return
	if concluido:
		indicador_interacao.text = "[ E ] Rejogar Puzzle (Concluído)"
	else:
		indicador_interacao.text = texto_prompt


func _unhandled_input(event: InputEvent) -> void:
	if not _jogador_no_alcance:
		return

	var inv: Node = get_node_or_null("/root/InventoryManager")
	if is_instance_valid(inv) and inv.has_method("esta_aberta") and bool(inv.call("esta_aberta")):
		return

	var museu: Node = get_tree().current_scene
	if is_instance_valid(museu) and museu.has_method("pode_interagir_no_museu"):
		if not bool(museu.call("pode_interagir_no_museu")):
			return

	var pressionou_e: bool = false
	if InputMap.has_action("interagir") and event.is_action_pressed("interagir"):
		pressionou_e = true
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: InputEventKey = event as InputEventKey
		if k.keycode == KEY_E or k.physical_keycode == KEY_E:
			pressionou_e = true

	if pressionou_e:
		abrir_detalhes()
		get_viewport().set_input_as_handled()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "PlayerMuseu" or body.name == "CharacterBody2D":
		_jogador_no_alcance = true
		_atualizar_texto_prompt()
		_mostrar_indicador(true)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") or body.name == "PlayerMuseu" or body.name == "CharacterBody2D":
		_jogador_no_alcance = false
		_mostrar_indicador(false)


func _mostrar_indicador(mostrar: bool) -> void:
	if not is_instance_valid(indicador_interacao):
		return
	var tween: Tween = create_tween()
	if mostrar:
		indicador_interacao.visible = true
		tween.tween_property(indicador_interacao, "modulate:a", 1.0, 0.18)
	else:
		tween.tween_property(indicador_interacao, "modulate:a", 0.0, 0.14)
		tween.tween_callback(func() -> void:
			if is_instance_valid(indicador_interacao):
				indicador_interacao.visible = false
		)


func obter_dados() -> Dictionary:
	return {
		"id": id_obra,
		"titulo": titulo_obra,
		"autor": autor_obra,
		"ano": ano_obra,
		"descricao": descricao_obra,
		"textura": textura_expositor,
		"textura_hd": textura_hd if textura_hd != null else textura_expositor,
		"eh_portal": true,
		"eh_minigame": true,
		"portal_liberado": true,
		"portal_concluido": concluido,
		"ordem_portal": 0,
		"id_fase_portal": id_fase_minigame,
		"cena_destino": cena_destino_minigame,
	}


func abrir_detalhes() -> void:
	var museu: Node = get_tree().current_scene
	if museu and museu.has_method("exibir_modal_quadro"):
		museu.call("exibir_modal_quadro", obter_dados())
