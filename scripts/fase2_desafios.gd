extends Node
class_name Fase2Desafios
## Controla patrulhas, alertas, perigos e checkpoints apenas na Fase 2.

const PLAYER_PATH := NodePath("../MundoYSort/PlayerTopDown")
var jogador: CharacterBody2D
var checkpoint: Vector2
var _tempo_alerta := 0.0

func _ready() -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	_descobrir_nos(cena)
	jogador = cena.get_node_or_null("MundoYSort/PlayerTopDown") as CharacterBody2D
	if jogador != null:
		checkpoint = jogador.global_position
		jogador.add_to_group("jogador_fase2")
	for guarda in get_tree().get_nodes_in_group("guardas_fase2"):
		_configurar_guarda(guarda)
	for perigo in get_tree().get_nodes_in_group("perigos_fase2"):
		_configurar_perigo(perigo)
	for plataforma in get_tree().get_nodes_in_group("plataformas_instaveis_fase2"):
		_configurar_plataforma(plataforma)
	for gatilho in get_tree().get_nodes_in_group("gatilhos_pedra_fase2"):
		_configurar_pedra(gatilho)

func _descobrir_nos(no: Node) -> void:
	for filho: Node in no.get_children():
		var nome := String(filho.name).to_lower()
		if (nome.contains("cangaceiro") or nome.contains("guarda")) and filho is Node2D:
			filho.add_to_group("guardas_fase2")
			_criar_area_visao(filho as Node2D)
		elif (nome.contains("cacto") or nome.contains("espinho") or nome.contains("armadilha")) and filho is Node2D:
			filho.add_to_group("perigos_fase2")
			if filho is Sprite2D:
				_criar_area_dano(filho as Node2D)
		elif nome.contains("plataforma_suspensa") or nome.contains("plataforma_instavel"):
			filho.add_to_group("plataformas_instaveis_fase2")
		elif nome.contains("gatilho_teto") or nome.contains("gatilho_pedra"):
			filho.add_to_group("gatilhos_pedra_fase2")
		_descobrir_nos(filho)

func _criar_area_visao(guarda: Node2D) -> void:
	if guarda.has_node("CampoVisao"):
		return
	var area := Area2D.new()
	area.name = "CampoVisao"
	var forma := RectangleShape2D.new()
	forma.size = Vector2(170, 54)
	var colisao := CollisionShape2D.new()
	colisao.shape = forma
	colisao.position = Vector2(85, -20)
	area.add_child(colisao)
	guarda.add_child(area)

func _criar_area_dano(perigo: Node2D) -> void:
	if perigo.has_node("AreaDanoFase2"):
		return
	var area := Area2D.new()
	area.name = "AreaDanoFase2"
	var forma := CircleShape2D.new()
	forma.radius = 25.0
	var colisao := CollisionShape2D.new()
	colisao.shape = forma
	area.add_child(colisao)
	perigo.add_child(area)

func registrar_checkpoint(posicao: Vector2) -> void:
	checkpoint = posicao

func penalizar_jogador() -> void:
	if not is_instance_valid(jogador):
		return
	jogador.global_position = checkpoint
	jogador.velocity = Vector2.ZERO

func _configurar_guarda(guarda: Node2D) -> void:
	if guarda.has_meta("fase2_configurado"):
		return
	guarda.set_meta("fase2_configurado", true)
	var sentinela := SentinelaFase2.new()
	sentinela.controller = self
	sentinela.target = jogador
	sentinela.patrol_distance = 150.0
	guarda.add_child(sentinela)

func _configurar_perigo(no: Node2D) -> void:
	var area := no.get_node_or_null("AreaDanoFase2") as Area2D
	if area == null:
		_criar_area_dano(no)
		area = no.get_node_or_null("AreaDanoFase2") as Area2D
	if area == null or area.has_meta("conectada_fase2"):
		return
	area.set_meta("conectada_fase2", true)
	area.body_entered.connect(func(body: Node2D) -> void:
		if body == jogador:
			if body is CharacterBody2D:
				(body as CharacterBody2D).velocity = Vector2((body.global_position - no.global_position).normalized().x * 360.0, -180.0)
			penalizar_jogador.call_deferred())

func _configurar_plataforma(no: Node2D) -> void:
	var area := Area2D.new()
	area.name = "AtivadorPlataforma"
	var col := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(92, 26)
	col.shape = forma
	area.add_child(col)
	no.add_child(area)
	area.body_entered.connect(func(body: Node2D) -> void:
		if body != jogador or no.has_meta("caindo"):
			return
		no.set_meta("caindo", true)
		var origem := no.position
		var tw := no.create_tween()
		tw.tween_property(no, "position:x", origem.x + 4, 0.08).set_loops(5)
		await tw.finished
		var queda := no.create_tween()
		queda.tween_property(no, "position:y", origem.y + 500, 0.25)
		await queda.finished
		no.visible = false
		await no.get_tree().create_timer(3.0).timeout
		no.position = origem
		no.visible = true
		no.remove_meta("caindo"))

func _configurar_pedra(gatilho: Area2D) -> void:
	gatilho.body_entered.connect(func(body: Node2D) -> void:
		if body != jogador:
			return
		var pedra := gatilho.get_node_or_null("Pedra") as Node2D
		if pedra == null or pedra.has_meta("caindo"):
			return
		pedra.set_meta("caindo", true)
		var ini := pedra.position
		var tw := pedra.create_tween()
		tw.tween_property(pedra, "position:x", ini.x + 3, 0.06).set_loops(6)
		tw.tween_property(pedra, "position:y", ini.y + 280, 0.35)
		tw.tween_callback(func() -> void: pedra.queue_free()))

class SentinelaFase2:
	extends Node
	var controller: Fase2Desafios
	var target: CharacterBody2D
	var patrol_distance := 150.0
	var speed := 55.0
	var origin_x := 0.0
	var direction := 1.0
	var pause := 0.0
	var view: Area2D
	func _ready() -> void:
		origin_x = get_parent().position.x
		view = get_parent().get_node_or_null("CampoVisao") as Area2D
		if view == null:
			return
		view.body_entered.connect(_on_player_entered)
	func _process(delta: float) -> void:
		var guarda := get_parent() as Node2D
		if pause > 0:
			pause -= delta
			return
		guarda.position.x += direction * speed * delta
		if absf(guarda.position.x - origin_x) >= patrol_distance:
			direction *= -1
			guarda.position.x = origin_x + direction * patrol_distance
			guarda.scale.x = absf(guarda.scale.x) * direction
			pause = 0.6
		view.position.x = direction * 60
	func _on_player_entered(body: Node2D) -> void:
		if body == target and is_instance_valid(controller):
			controller.penalizar_jogador()
