extends Area2D
class_name QuadroHistorico
## Componente de Quadro Histórico Interativo e Portal Sequencial do Museu.
## Padronizado na tecla E para examinar e entrar nos portais conforme a progressão do jogador.

signal jogador_aproximou(dados: Dictionary)
signal jogador_afastou

enum EstadoPortal { EXPOSICAO, BLOQUEADO, ATIVO, CONCLUIDO }

@export var id_obra: String = "obra_1"
@export var titulo_obra: String = "Dragão do Mar"
@export var autor_obra: String = "Acervo Histórico do Ceará"
@export var ano_obra: String = "Fortaleza • 1881–1884"
@export_multiline var descricao_obra: String = "Líder jangadeiro e herói abolicionista do Ceará."
@export var textura_quadro: Texture2D
@export var textura_hd: Texture2D
@export var escala_sprite: Vector2 = Vector2(0.32, 0.32)

# Configuração de Portal Sequencial
@export var eh_portal: bool = false
@export var ordem_portal: int = 0
@export var id_fase_portal: String = ""
@export var cena_destino_portal: String = ""

@onready var sprite_quadro: Sprite2D = get_node_or_null("SpriteQuadro") as Sprite2D
@onready var luz_spot: PointLight2D = get_node_or_null("LuzSpot") as PointLight2D
@onready var particulas_portal: CPUParticles2D = get_node_or_null("ParticulasPortal") as CPUParticles2D
@onready var selo_concluido: Sprite2D = get_node_or_null("SeloConcluido") as Sprite2D
@onready var badge_concluido: Label = get_node_or_null("BadgeConcluido") as Label
@onready var indicador_interacao: Label = get_node_or_null("IndicadorInteracao") as Label

var estado_portal: EstadoPortal = EstadoPortal.EXPOSICAO
var _jogador_no_alcance: bool = false
var _tempo_pulso: float = 0.0
var _brilho_final_ativo: bool = false


func _ready() -> void:
	add_to_group("quadros_museu")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if is_instance_valid(sprite_quadro):
		if textura_quadro != null:
			sprite_quadro.texture = textura_quadro
		sprite_quadro.scale = escala_sprite

	if is_instance_valid(indicador_interacao):
		indicador_interacao.visible = false
		indicador_interacao.modulate.a = 0.0

	definir_estado_portal(EstadoPortal.BLOQUEADO if eh_portal else EstadoPortal.EXPOSICAO)


func _process(delta: float) -> void:
	if not is_instance_valid(luz_spot):
		return
	if _brilho_final_ativo:
		_tempo_pulso += delta
		luz_spot.energy = 1.45 + sin(_tempo_pulso * 2.4) * 0.22
	elif estado_portal == EstadoPortal.ATIVO:
		_tempo_pulso += delta
		var base_e: float = 1.65 if _jogador_no_alcance else 1.25
		luz_spot.energy = base_e + sin(_tempo_pulso * 3.6) * 0.25
	elif estado_portal == EstadoPortal.CONCLUIDO:
		_tempo_pulso += delta
		var base_c: float = 1.45 if _jogador_no_alcance else 1.05
		luz_spot.energy = base_c + sin(_tempo_pulso * 2.0) * 0.12


func ativar_brilho_final() -> void:
	_brilho_final_ativo = true
	if is_instance_valid(indicador_interacao):
		indicador_interacao.visible = false
	if is_instance_valid(particulas_portal):
		particulas_portal.emitting = true
	if is_instance_valid(luz_spot):
		var tween: Tween = create_tween().set_parallel(true)
		tween.tween_property(luz_spot, "color", Color(1.0, 0.88, 0.46, 1.0), 0.9)
		tween.tween_property(luz_spot, "energy", 1.5, 0.9)


func definir_estado_portal(novo_estado: EstadoPortal) -> void:
	estado_portal = novo_estado
	match estado_portal:
		EstadoPortal.EXPOSICAO:
			if is_instance_valid(particulas_portal):
				particulas_portal.emitting = false
			if is_instance_valid(selo_concluido):
				selo_concluido.visible = false
			if is_instance_valid(badge_concluido):
				badge_concluido.visible = false
			if is_instance_valid(luz_spot):
				luz_spot.color = Color(1.0, 0.92, 0.72, 1.0)
				luz_spot.energy = 0.65
		EstadoPortal.BLOQUEADO:
			if is_instance_valid(particulas_portal):
				particulas_portal.emitting = false
			if is_instance_valid(selo_concluido):
				selo_concluido.visible = false
			if is_instance_valid(badge_concluido):
				badge_concluido.visible = false
			if is_instance_valid(luz_spot):
				luz_spot.color = Color(0.72, 0.78, 0.88, 1.0)
				luz_spot.energy = 0.4
		EstadoPortal.ATIVO:
			if is_instance_valid(particulas_portal):
				particulas_portal.emitting = true
			if is_instance_valid(selo_concluido):
				selo_concluido.visible = false
			if is_instance_valid(badge_concluido):
				badge_concluido.visible = false
			if is_instance_valid(luz_spot):
				luz_spot.color = Color(0.62, 0.94, 1.0, 1.0)
				luz_spot.energy = 1.35
		EstadoPortal.CONCLUIDO:
			if is_instance_valid(particulas_portal):
				particulas_portal.emitting = false
			if is_instance_valid(selo_concluido):
				selo_concluido.visible = true
			if is_instance_valid(badge_concluido):
				badge_concluido.visible = true
			if is_instance_valid(luz_spot):
				luz_spot.color = Color(1.0, 0.84, 0.36, 1.0)
				luz_spot.energy = 1.1

	_atualizar_texto_prompt()


func _atualizar_texto_prompt() -> void:
	if not is_instance_valid(indicador_interacao):
		return
	match estado_portal:
		EstadoPortal.ATIVO:
			indicador_interacao.text = "[ E ] Examinar / Entrar no Quadro"
		EstadoPortal.CONCLUIDO:
			indicador_interacao.text = "[ E ] Revisitar Obra (Concluído)"
		EstadoPortal.BLOQUEADO:
			indicador_interacao.text = "[ E ] Examinar Obra"
		_:
			indicador_interacao.text = "[ E ] Examinar"


func _unhandled_input(event: InputEvent) -> void:
	if not _jogador_no_alcance:
		return

	# Não dispara se a Mochila, opções ou modal já estiverem abertos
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
			tween.tween_property(indicador_interacao, "modulate:a", 1.0, 0.18)
		else:
			tween.tween_property(indicador_interacao, "modulate:a", 0.0, 0.14)
			tween.tween_callback(func() -> void: indicador_interacao.visible = false)

	if is_instance_valid(luz_spot) and estado_portal == EstadoPortal.EXPOSICAO:
		var tween_luz: Tween = create_tween()
		tween_luz.tween_property(luz_spot, "energy", 1.35 if mostrar else 0.65, 0.25)


func obter_dados() -> Dictionary:
	return {
		"id": id_obra,
		"titulo": titulo_obra,
		"autor": autor_obra,
		"ano": ano_obra,
		"descricao": descricao_obra,
		"textura": textura_quadro,
		"textura_hd": textura_hd if textura_hd != null else textura_quadro,
		"eh_portal": eh_portal,
		"portal_liberado": estado_portal == EstadoPortal.ATIVO or estado_portal == EstadoPortal.CONCLUIDO,
		"portal_concluido": estado_portal == EstadoPortal.CONCLUIDO,
		"ordem_portal": ordem_portal,
		"id_fase_portal": id_fase_portal,
		"cena_destino": cena_destino_portal,
	}


func abrir_detalhes() -> void:
	var museu: Node = get_tree().current_scene
	if museu and museu.has_method("exibir_modal_quadro"):
		museu.call("exibir_modal_quadro", obter_dados())
